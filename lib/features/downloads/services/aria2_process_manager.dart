import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:path/path.dart' as p;

import 'android_saf_filesystem.dart';
import 'download_capability.dart';

/// Lifecycle manager for a local loopback-only `aria2c` daemon spawned on `full` builds.
class Aria2ProcessManager {
  Process? _process;
  Aria2RpcClient? _client;
  String? _binaryPath;
  String? _version;
  int? _port;
  String? _secret;

  /// Active RPC client connected to the managed `aria2c` process, if running.
  Aria2RpcClient? get client => _client;

  /// Resolved path of the running `aria2c` binary, if found.
  String? get binaryPath => _binaryPath;

  /// Reported aria2 version string when running.
  String? get version => _version;

  /// Whether the managed process is currently running and reachable.
  bool get isRunning => _process != null && _client != null;

  /// Purpose: Locate a bundled, user-configured, or system-installed `aria2c` binary.
  /// Inputs: Optional `customPath` configured by the user.
  /// Returns: Executable file path, or null when none is available on this device.
  /// Side effects: Probes filesystem paths or Android `nativeLibraryDir`.
  /// Notes: Never returns anything on `store` builds or iOS.
  static Future<String?> discoverBinary({String? customPath}) async {
    if (!DownloadCapability.supportsLocalAria2Process) return null;

    if (customPath != null && customPath.trim().isNotEmpty) {
      final f = File(customPath.trim());
      if (await f.exists()) return f.path;
    }

    if (Platform.isAndroid) {
      return AndroidDownloadsBridge.getNativeAria2Path();
    }

    if (Platform.isWindows) {
      final exeDir = p.dirname(Platform.resolvedExecutable);
      for (final candidate in [
        p.join(exeDir, 'bin', 'aria2c.exe'),
        p.join(exeDir, 'aria2c.exe'),
      ]) {
        if (await File(candidate).exists()) return candidate;
      }
      return _findOnPath('aria2c.exe');
    }

    if (Platform.isMacOS) {
      // `<App.app>/Contents/MacOS/MyAnime` -> `<App.app>/Contents/Helpers/aria2c`
      final contentsDir = p.dirname(p.dirname(Platform.resolvedExecutable));
      for (final candidate in [
        p.join(contentsDir, 'Helpers', 'aria2c'),
        '/opt/homebrew/bin/aria2c',
        '/usr/local/bin/aria2c',
      ]) {
        if (await File(candidate).exists()) return candidate;
      }
      return _findOnPath('aria2c');
    }

    return null;
  }

  static Future<String?> _findOnPath(String binaryName) async {
    final envPath = Platform.environment['PATH'] ?? '';
    final sep = Platform.isWindows ? ';' : ':';
    for (final dir in envPath.split(sep)) {
      if (dir.trim().isEmpty) continue;
      final candidate = File(p.join(dir.trim(), binaryName));
      if (await candidate.exists()) return candidate.path;
    }
    return null;
  }

  /// Purpose: Start a loopback-only `aria2c` process with a random per-session secret, speed/seeding/tracker options, and persistent session file.
  /// Inputs: Private `stateDir`, `stagingDir`, tuning parameters and optional `customBinaryPath`.
  /// Returns: Connected `Aria2RpcClient`, or null if no `aria2c` binary exists or startup failed.
  /// Side effects: Spawns `aria2c` child process and creates `aria2.session`.
  /// Notes: Always binds strictly to `127.0.0.1` (`--rpc-listen-all=false`); never exposes RPC to the LAN.
  Future<Aria2RpcClient?> start({
    required Directory stateDir,
    required Directory stagingDir,
    int maxConcurrentDownloads = 2,
    int maxOverallDownloadLimitKbps = 0,
    int maxOverallUploadLimitKbps = 0,
    int seedTimeMinutes = 0,
    double seedRatio = 0.0,
    int btMaxPeers = 55,
    List<String> trackers = const [],
    String? customBinaryPath,
  }) async {
    if (!DownloadCapability.supportsLocalAria2Process) return null;
    await stop();

    final binary = await discoverBinary(customPath: customBinaryPath);
    if (binary == null) return null;

    await stateDir.create(recursive: true);
    await stagingDir.create(recursive: true);
    final sessionFile = File(p.join(stateDir.path, 'aria2.session'));
    if (!await sessionFile.exists()) {
      await sessionFile.create(recursive: true);
    }

    final port = await _pickEphemeralLoopbackPort();
    final secret = _generateSecret();
    final cleanTrackers = trackers
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .join(',');
    final args = <String>[
      '--enable-rpc=true',
      '--rpc-listen-all=false',
      '--rpc-listen-port=$port',
      '--rpc-secret=$secret',
      '--dir=${stagingDir.path}',
      '--save-session=${sessionFile.path}',
      '--input-file=${sessionFile.path}',
      '--save-session-interval=10',
      '--continue=true',
      '--auto-file-renaming=false',
      '--allow-overwrite=true',
      '--bt-save-metadata=true',
      '--bt-metadata-only=false',
      '--enable-dht=true',
      '--enable-peer-exchange=true',
      '--seed-time=${seedTimeMinutes.clamp(0, 10080)}',
      if (seedRatio > 0) '--seed-ratio=${seedRatio.toStringAsFixed(2)}',
      '--bt-max-peers=${btMaxPeers.clamp(10, 200)}',
      '--max-overall-download-limit=${maxOverallDownloadLimitKbps > 0 ? '${maxOverallDownloadLimitKbps}K' : '0'}',
      '--max-overall-upload-limit=${maxOverallUploadLimitKbps > 0 ? '${maxOverallUploadLimitKbps}K' : '0'}',
      '--max-concurrent-downloads=${maxConcurrentDownloads.clamp(1, 8)}',
      if (cleanTrackers.isNotEmpty) '--bt-tracker=$cleanTrackers',
      '--file-allocation=none',
      '--console-log-level=warn',
      '--summary-interval=0',
    ];

    try {
      final proc = await Process.start(binary, args);
      // Drain stdout/stderr so OS pipe buffers never block aria2c.
      proc.stdout.drain<void>();
      proc.stderr.drain<void>();

      final client = Aria2RpcClient(
        endpoint: Uri.parse('http://127.0.0.1:$port/jsonrpc'),
        secret: secret,
        timeout: const Duration(seconds: 3),
      );

      String? version;
      for (var attempt = 0; attempt < 20; attempt++) {
        try {
          version = await client.getVersion();
          break;
        } catch (_) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
      }

      if (version == null) {
        client.close();
        proc.kill();
        return null;
      }

      _process = proc;
      _client = client;
      _binaryPath = binary;
      _version = version;
      _port = port;
      _secret = secret;

      unawaited(
        proc.exitCode.then((_) {
          if (_process == proc) {
            _process = null;
          }
        }),
      );
      return client;
    } catch (_) {
      return null;
    }
  }

  /// Purpose: Push updated concurrency, speed limits, peer limit, seeding, and trackers to a running `aria2c` live via RPC.
  /// Inputs: Optional runtime option values.
  /// Returns: Completion.
  /// Side effects: Sends `aria2.changeGlobalOption`.
  /// Notes: No-op when process is not running.
  Future<void> applyRuntimeOptions({
    required int maxConcurrentDownloads,
    required int maxOverallDownloadLimitKbps,
    required int maxOverallUploadLimitKbps,
    required int btMaxPeers,
    required List<String> trackers,
  }) async {
    final c = _client;
    if (c == null) return;
    final cleanTrackers = trackers
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .join(',');
    try {
      await c.changeGlobalOption({
        'max-concurrent-downloads': '${maxConcurrentDownloads.clamp(1, 8)}',
        'max-overall-download-limit': maxOverallDownloadLimitKbps > 0
            ? '${maxOverallDownloadLimitKbps}K'
            : '0',
        'max-overall-upload-limit': maxOverallUploadLimitKbps > 0
            ? '${maxOverallUploadLimitKbps}K'
            : '0',
        'bt-max-peers': '${btMaxPeers.clamp(10, 200)}',
        if (cleanTrackers.isNotEmpty) 'bt-tracker': cleanTrackers,
      });
    } catch (_) {}
  }

  /// Purpose: Gracefully save session and stop the managed `aria2c` process.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Calls `aria2.saveSession` + `aria2.shutdown`, kills fallback if unresponsive, closes HTTP client.
  /// Notes: Safe to call repeatedly.
  Future<void> stop() async {
    final proc = _process;
    final client = _client;
    _process = null;
    _client = null;
    _version = null;
    _port = null;
    _secret = null;

    if (client != null) {
      try {
        await client.saveSession();
      } catch (_) {}
      try {
        await client.shutdown();
      } catch (_) {}
      client.close();
    }

    if (proc != null) {
      try {
        await proc.exitCode.timeout(const Duration(seconds: 2));
      } catch (_) {
        proc.kill(ProcessSignal.sigterm);
      }
    }
  }

  static Future<int> _pickEphemeralLoopbackPort() async {
    final sock = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = sock.port;
    await sock.close();
    return port;
  }

  static String _generateSecret() {
    final rng = Random.secure();
    final bytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Diagnostic port (loopback only, never exposes secret).
  int? get loopbackPort => _port;

  /// Whether a per-session secret is configured.
  bool get hasSecret => _secret != null;
}
