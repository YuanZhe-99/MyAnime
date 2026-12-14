import 'dart:io';

import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:path/path.dart' as p;

import 'android_smb_filesystem.dart';
import 'macos_downloads_bridge.dart';

/// Cross-platform SMB share connector turning `SmbSourceConfig` + device-local password
/// into a live `DownloadFilesystem` on Windows, macOS, and Android.
class SmbConnector {
  /// Purpose: Connect to an SMB share and return a ready `DownloadFilesystem`.
  /// Inputs: Password-free `config` and optional device-local `password`.
  /// Returns: `DownloadFilesystem` (`AndroidSmbFilesystem` on Android, mounted `LocalDirectoryFilesystem` on Windows/macOS).
  /// Side effects: Authenticates UNC share on Windows, mounts via NetFS on macOS, or wraps `smbj` on Android.
  /// Notes: Throws on unreachable/unauthorized shares.
  static Future<DownloadFilesystem> connect(
    SmbSourceConfig config, {
    String? password,
  }) async {
    if (Platform.isAndroid) {
      return AndroidSmbFilesystem(config, password: password);
    }
    if (Platform.isWindows) {
      final dir = await _connectWindowsUnc(config, password: password);
      return LocalDirectoryFilesystem(dir);
    }
    if (Platform.isMacOS) {
      final mounted = await MacOsDownloadsBridge.mountSmbShare(
        host: config.host,
        port: config.port,
        share: config.share,
        username: config.username,
        password: password,
      );
      if (mounted == null || mounted.isEmpty) {
        throw StateError('Failed to mount SMB share on macOS');
      }
      final sub = config.normalizedBasePath;
      final dir = sub.isEmpty
          ? Directory(mounted)
          : Directory(p.joinAll([mounted, ...sub.split('/')]));
      if (!await dir.exists()) {
        throw FileSystemException('SMB folder not found after mount', dir.path);
      }
      return LocalDirectoryFilesystem(dir);
    }
    throw UnsupportedError('SMB is not supported on this platform');
  }

  /// Purpose: Test an SMB connection and return a short human-readable status message.
  /// Inputs: `config` and optional `password`.
  /// Returns: Status summary string.
  /// Side effects: Authenticates and lists the share root.
  /// Notes: Throws descriptive errors on failure.
  static Future<String> testConnection(
    SmbSourceConfig config, {
    String? password,
  }) async {
    if (Platform.isAndroid) {
      final fs = AndroidSmbFilesystem(config, password: password);
      return fs.testConnection();
    }
    final fs = await connect(config, password: password);
    final entries = await fs.listFilesRecursive();
    return 'Connected (${entries.length} files)';
  }

  static Future<Directory> _connectWindowsUnc(
    SmbSourceConfig config, {
    String? password,
  }) async {
    final uncShare = '\\\\${config.host}\\${config.share}';
    final sub = config.normalizedBasePath;
    final fullPath = sub.isEmpty
        ? uncShare
        : '$uncShare\\${sub.replaceAll('/', '\\')}';
    final targetDir = Directory(fullPath);

    // If Windows already holds an active SMB session, verify accessibility directly first.
    if (await targetDir.exists()) {
      return targetDir;
    }

    // Authenticate with `net use` via stdin/args when credentials are supplied.
    final user = config.username?.trim() ?? '';
    final fullUser =
        (config.domain != null &&
            config.domain!.trim().isNotEmpty &&
            user.isNotEmpty)
        ? '${config.domain!.trim()}\\$user'
        : user;
    final args = <String>[
      'use',
      uncShare,
      if (password != null && password.isNotEmpty) password,
      if (fullUser.isNotEmpty) '/user:$fullUser',
      '/persistent:no',
    ];
    final res = await Process.run('net', args);
    if (res.exitCode != 0 && !await targetDir.exists()) {
      final err = '${res.stderr}'.trim();
      throw StateError(
        err.isNotEmpty
            ? err
            : 'Windows SMB connection failed (exit ${res.exitCode})',
      );
    }
    if (!await targetDir.exists()) {
      throw FileSystemException('SMB folder not found', targetDir.path);
    }
    return targetDir;
  }
}
