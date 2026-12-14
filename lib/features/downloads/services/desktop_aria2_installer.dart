import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'download_capability.dart';

/// Descriptor for a SHA-256-verified standalone desktop `aria2c` release archive.
class DesktopAria2Artifact {
  final Abi abi;
  final String versionTag;
  final String url;
  final String sha256;
  final bool isTarGz;
  final String binaryFileName;

  /// Purpose: Describe a pinned standalone desktop `aria2c` archive for app-private installation.
  /// Inputs: Target `abi`, `versionTag`, archive `url`, expected lowercase `sha256`, archive format `isTarGz`, and extracted `binaryFileName`.
  /// Returns: `DesktopAria2Artifact`.
  /// Side effects: None.
  /// Notes: None.
  const DesktopAria2Artifact({
    required this.abi,
    required this.versionTag,
    required this.url,
    required this.sha256,
    required this.isTarGz,
    required this.binaryFileName,
  });
}

/// Installer for desktop `aria2c` supporting either isolated app-private installation
/// inside MyAnime's app-support directory (zero system environment changes) or
/// system package manager installation (`winget` on Windows / `brew` command on macOS).
class DesktopAria2Installer {
  DesktopAria2Installer._();

  /// Release tag used for pinned desktop standalone binaries.
  static const String pinnedVersionTag = 'v1.37.0-motrix.28';

  /// Official release listing URL opened when users prefer manual download.
  static final Uri releasesPageUri = Uri.parse(
    'https://github.com/motrixapp/aria2/releases/latest',
  );

  /// Purpose: Return the pinned standalone `aria2c` release artifact for a desktop `Abi`.
  /// Inputs: Target `Abi` (defaults to `Abi.current()` when omitted).
  /// Returns: Matching `DesktopAria2Artifact` for Windows/macOS x64/arm64, or null on other platforms.
  /// Side effects: None.
  /// Notes: Uses official `motrixapp/aria2` static builds (zero external DLL/dylib dependencies, native OS TLS trust store, ad-hoc signed on macOS).
  static DesktopAria2Artifact? artifactForAbi([Abi? abi]) {
    final target = abi ?? Abi.current();
    const base =
        'https://github.com/motrixapp/aria2/releases/download/$pinnedVersionTag';
    return switch (target) {
      Abi.windowsX64 => const DesktopAria2Artifact(
        abi: Abi.windowsX64,
        versionTag: pinnedVersionTag,
        url: '$base/aria2c-1.37.0-motrix.28-win32-x64.zip',
        sha256:
            '05d1116cb253eef51f1b5b3c8e98d47aed2ed299495114ab68e130855cffe7f6',
        isTarGz: false,
        binaryFileName: 'aria2c.exe',
      ),
      Abi.windowsArm64 => const DesktopAria2Artifact(
        abi: Abi.windowsArm64,
        versionTag: pinnedVersionTag,
        url: '$base/aria2c-1.37.0-motrix.28-win32-arm64.zip',
        sha256:
            '2436c89f061aac48bd22b1361b1c0fe741ad2488cd08bab2ec832dcbd35243ec',
        isTarGz: false,
        binaryFileName: 'aria2c.exe',
      ),
      Abi.macosArm64 => const DesktopAria2Artifact(
        abi: Abi.macosArm64,
        versionTag: pinnedVersionTag,
        url: '$base/aria2c-1.37.0-motrix.28-darwin-arm64.tar.gz',
        sha256:
            '6b80f9ac0b8b2b4a328985848ed8ca520be1716d52f7286981c1c5d8765699ea',
        isTarGz: true,
        binaryFileName: 'aria2c',
      ),
      Abi.macosX64 => const DesktopAria2Artifact(
        abi: Abi.macosX64,
        versionTag: pinnedVersionTag,
        url: '$base/aria2c-1.37.0-motrix.28-darwin-x64.tar.gz',
        sha256:
            'ef0abfc7e6cfce64053b10c15deb3422656169f3736c02766a3a10a5e514eeb2',
        isTarGz: true,
        binaryFileName: 'aria2c',
      ),
      _ => null,
    };
  }

  /// Purpose: Return the file location of MyAnime's app-private desktop `aria2c` executable.
  /// Inputs: Writable `binDir` (`<ApplicationSupportDirectory>/myapps_downloads/bin`) and optional `isWindows` override.
  /// Returns: `File` handle pointing to `aria2c.exe` (Windows) or `aria2c` (macOS).
  /// Side effects: None.
  /// Notes: Never writes outside `binDir`; does not alter system `PATH` or registry.
  static File privateBinaryFile(Directory binDir, {bool? isWindows}) {
    final win = isWindows ?? Platform.isWindows;
    return File(p.join(binDir.path, win ? 'aria2c.exe' : 'aria2c'));
  }

  /// Purpose: Return the OS-appropriate system package manager install command for desktop users.
  /// Inputs: Optional `isWindows` override.
  /// Returns: `'winget install aria2.aria2'` on Windows or `'brew install aria2'` on macOS.
  /// Side effects: None.
  /// Notes: None.
  static String packageManagerCommand({bool? isWindows}) =>
      (isWindows ?? Platform.isWindows)
      ? 'winget install aria2.aria2'
      : 'brew install aria2';

  /// Purpose: Download, SHA-256-verify, and extract standalone `aria2c` into MyAnime's app-private directory.
  /// Inputs: Target `binDir`, optional `onProgress` callback, optional HTTP `client` and `artifactOverride` for testing.
  /// Returns: Installed executable `File`.
  /// Side effects: Downloads release archive over HTTPS, writes executable atomically inside `binDir`, and sets `+x` on macOS.
  /// Notes: Refuses to run on `store` builds, iOS, or Android; never alters system `PATH`, Registry, or Homebrew.
  static Future<File> installAppPrivate({
    required Directory binDir,
    void Function(double? progress, int receivedBytes, int? totalBytes)?
    onProgress,
    http.Client? client,
    DesktopAria2Artifact? artifactOverride,
  }) async {
    if (!DownloadCapability.supportsLocalAria2Process) {
      throw StateError('Local aria2c installation is disabled on this build.');
    }
    final artifact = artifactOverride ?? artifactForAbi();
    if (artifact == null) {
      throw UnsupportedError(
        'App-private aria2c installer is only available on Windows and macOS.',
      );
    }

    final ownedClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      final request = http.Request('GET', Uri.parse(artifact.url));
      final response = await httpClient.send(request);
      if (response.statusCode != 200) {
        throw HttpException(
          'HTTP ${response.statusCode} downloading aria2c archive',
          uri: Uri.parse(artifact.url),
        );
      }

      final totalBytes = response.contentLength;
      final builder = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in response.stream) {
        builder.add(chunk);
        received += chunk.length;
        final fraction = (totalBytes != null && totalBytes > 0)
            ? (received / totalBytes).clamp(0.0, 1.0)
            : null;
        onProgress?.call(fraction, received, totalBytes);
      }
      final archiveBytes = builder.takeBytes();

      final actualSha = sha256.convert(archiveBytes).toString().toLowerCase();
      if (actualSha != artifact.sha256.toLowerCase()) {
        throw StateError(
          'SHA-256 mismatch for aria2c archive (expected ${artifact.sha256}, got $actualSha)',
        );
      }

      final extractedBytes = _extractBinaryFromArchive(
        archiveBytes,
        isTarGz: artifact.isTarGz,
        expectedFileName: artifact.binaryFileName,
      );
      if (extractedBytes == null || extractedBytes.isEmpty) {
        throw StateError(
          'Archive did not contain ${artifact.binaryFileName}',
        );
      }

      await binDir.create(recursive: true);
      final targetFile = File(p.join(binDir.path, artifact.binaryFileName));
      final tempFile = File('${targetFile.path}.tmp');
      await tempFile.writeAsBytes(extractedBytes, flush: true);
      if (await targetFile.exists()) {
        await _deleteWithRetry(targetFile);
      }
      await tempFile.rename(targetFile.path);

      if (!artifact.binaryFileName.endsWith('.exe') &&
          (Platform.isMacOS || Platform.isLinux)) {
        final chmod = await Process.run('/bin/chmod', [
          '755',
          targetFile.path,
        ]);
        if (chmod.exitCode != 0) {
          throw StateError('chmod failed (${chmod.exitCode}): ${chmod.stderr}');
        }
      }

      return targetFile;
    } finally {
      if (ownedClient) httpClient.close();
    }
  }

  static Uint8List? _extractBinaryFromArchive(
    Uint8List archiveBytes, {
    required bool isTarGz,
    required String expectedFileName,
  }) {
    final Archive archive;
    if (isTarGz) {
      final tarBytes = GZipDecoder().decodeBytes(archiveBytes);
      archive = TarDecoder().decodeBytes(tarBytes);
    } else {
      archive = ZipDecoder().decodeBytes(archiveBytes);
    }
    final targetLower = expectedFileName.toLowerCase();
    for (final entry in archive) {
      if (!entry.isFile) continue;
      final baseName = p.basename(entry.name).toLowerCase();
      if (baseName == targetLower) {
        return entry.content;
      }
    }
    return null;
  }

  /// Purpose: Delete the app-private desktop `aria2c` executable from `binDir`.
  /// Inputs: App-private `binDir` and optional `isWindows` override.
  /// Returns: `true` if a binary was removed, `false` if none was installed.
  /// Side effects: Removes the binary file and prunes `binDir` if empty.
  /// Notes: Never affects system-installed `aria2c`.
  static Future<bool> uninstallAppPrivate(
    Directory binDir, {
    bool? isWindows,
  }) async {
    final binFile = privateBinaryFile(binDir, isWindows: isWindows);
    var removed = false;
    if (await binFile.exists()) {
      await _deleteWithRetry(binFile);
      removed = true;
    }
    final tmpFile = File('${binFile.path}.tmp');
    if (await tmpFile.exists()) {
      await _deleteWithRetry(tmpFile);
    }
    try {
      if (await binDir.exists() && await binDir.list().isEmpty) {
        await binDir.delete();
      }
    } catch (_) {}
    return removed;
  }

  static Future<void> _deleteWithRetry(File file) async {
    for (var attempt = 0; attempt < 10; attempt++) {
      try {
        if (await file.exists()) {
          await file.delete();
        }
        return;
      } on FileSystemException {
        if (attempt == 9) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  /// Purpose: Invoke Windows `winget` directly to install system-wide `aria2.aria2`.
  /// Inputs: None.
  /// Returns: Record `({bool ok, String message})` summarizing execution outcome.
  /// Side effects: Runs `winget install` subprocess on Windows (no-op with guidance on macOS sandbox).
  /// Notes: macOS App Sandbox blocks running Homebrew outside the container; macOS users should either use app-private install or run `brew install aria2` in Terminal.
  static Future<({bool ok, String message})> installViaPackageManager() async {
    if (!DownloadCapability.supportsLocalAria2Process) {
      return (ok: false, message: 'Unsupported on this build.');
    }
    if (Platform.isWindows) {
      try {
        final result = await Process.run(
          'winget',
          const [
            'install',
            '--id',
            'aria2.aria2',
            '--exact',
            '--accept-source-agreements',
            '--accept-package-agreements',
            '--disable-interactivity',
          ],
        );
        if (result.exitCode == 0) {
          return (ok: true, message: 'winget install completed');
        }
        final stderrText = '${result.stderr}'.trim();
        final stdoutText = '${result.stdout}'.trim();
        final detail = stderrText.isNotEmpty
            ? stderrText
            : (stdoutText.isNotEmpty
                  ? stdoutText.split('\n').last.trim()
                  : 'exit code ${result.exitCode}');
        return (ok: false, message: detail);
      } on ProcessException {
        return (
          ok: false,
          message:
              'winget not available; use app-private install or GitHub download',
        );
      }
    }
    if (Platform.isMacOS) {
      return (
        ok: false,
        message:
            'macOS App Sandbox blocks running brew directly; run `brew install aria2` in Terminal or use app-private install.',
      );
    }
    return (ok: false, message: 'Package manager install unavailable.');
  }
}
