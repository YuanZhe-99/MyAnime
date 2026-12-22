import 'package:flutter/services.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

import 'android_saf_filesystem.dart';

/// `DownloadFilesystem` backed by Android's Kotlin `smbj` SMB2/SMB3 bridge.
class AndroidSmbFilesystem implements IndexLockFilesystem {
  static const _channel = MethodChannel('com.yuanzhe.my_anime/downloads');

  final SmbSourceConfig config;
  final String? password;

  /// Purpose: Adapt an SMB2/SMB3 share on Android to `DownloadFilesystem`.
  /// Inputs: Password-free `config` and optional device-local `password`.
  /// Returns: `AndroidSmbFilesystem`.
  /// Side effects: None until operations execute.
  /// Notes: Playback uses `registerStream()` over loopback `127.0.0.1` HTTP Range streaming.
  const AndroidSmbFilesystem(this.config, {this.password});

  /// Purpose: Coordinate portable database writes with other SMB clients using an exclusive lock file with lease metadata.
  /// Inputs: Optional UTF-8 `payload` storing lock owner token and UTC timestamp.
  /// Returns: Whether this client created the exclusive lock.
  /// Side effects: Creates a root lock through the SMB bridge.
  /// Notes: The shared engine releases the lock after readback.
  @override
  Future<bool> tryLockIndex({String? payload}) async =>
      await _channel.invokeMethod<bool>(
        'smbTryLockIndex',
        _baseArgs({
          'fileName': indexLockName,
          if (payload != null && payload.isNotEmpty) 'payload': payload,
        }),
      ) ==
      true;

  /// Purpose: Query the SMB server's last-modified UTC timestamp for `.myanime_index.lock`.
  /// Inputs: None.
  /// Returns: UTC `DateTime`, or null if absent or unreadable.
  /// Side effects: Queries SMB metadata through `DownloadsChannel`.
  /// Notes: Enables safe stale-lock expiry of legacy empty lock files.
  @override
  Future<DateTime?> indexLockModifiedAt() async {
    try {
      final ms = await _channel.invokeMethod<num>(
        'smbSidecarModifiedAt',
        _baseArgs({'fileName': indexLockName}),
      );
      if (ms == null || ms <= 0) return null;
      return DateTime.fromMillisecondsSinceEpoch(ms.toInt(), isUtc: true);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _baseArgs([Map<String, dynamic> extra = const {}]) => {
    'host': config.host,
    'port': config.port,
    'share': config.share,
    'basePath': config.normalizedBasePath,
    if (config.username != null && config.username!.isNotEmpty)
      'username': config.username,
    if (password != null && password!.isNotEmpty) 'password': password,
    if (config.domain != null && config.domain!.isNotEmpty)
      'domain': config.domain,
    ...extra,
  };

  /// Purpose: Verify SMB connectivity and share accessibility.
  /// Inputs: None.
  /// Returns: Diagnostic summary string from Kotlin `SmbManager`.
  /// Side effects: Opens and closes a short-lived SMB session.
  /// Notes: Throws `PlatformException` on auth/network failure.
  Future<String> testConnection() async {
    final msg = await _channel.invokeMethod<String>(
      'smbTestConnection',
      _baseArgs(),
    );
    return msg ?? 'Connected';
  }

  /// Purpose: Register an SMB video file with the loopback HTTP Range server for `media_kit`.
  /// Inputs: Forward-slash `relativePath`.
  /// Returns: Ephemeral `http://127.0.0.1:<port>/smb/<token>` playback URL.
  /// Side effects: Lazily starts `SmbStreamServer` in Kotlin.
  /// Notes: Never persisted or accessible off-device.
  Future<String> registerStream(String relativePath) async {
    final url = await _channel.invokeMethod<String>(
      'smbRegisterStream',
      _baseArgs({'relativePath': relativePath}),
    );
    if (url == null || url.isEmpty) {
      throw StateError('Failed to register SMB playback stream');
    }
    return url;
  }

  @override
  Future<List<FsEntry>> listFilesRecursive({String? underRelativeDir}) async {
    final raw = await _channel.invokeListMethod<dynamic>(
      'smbListFilesRecursive',
      _baseArgs({'underRelativeDir': underRelativeDir}),
    );
    if (raw == null) return const [];
    final entries = <FsEntry>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final rel = item['relativePath'] as String?;
      if (rel == null || rel.isEmpty) continue;
      final ms = (item['modifiedAtMs'] as num?)?.toInt();
      entries.add(
        FsEntry(
          relativePath: rel,
          sizeBytes: (item['sizeBytes'] as num?)?.toInt() ?? 0,
          modifiedAt: ms != null && ms > 0
              ? DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
              : null,
        ),
      );
    }
    entries.sort((a, b) => a.relativePath.compareTo(b.relativePath));
    return entries;
  }

  @override
  Future<bool> exists(String relativePath) async {
    final ok = await _channel.invokeMethod<bool>(
      'smbExists',
      _baseArgs({'relativePath': relativePath}),
    );
    return ok == true;
  }

  @override
  Future<int> fileSize(String relativePath) async {
    final sz = await _channel.invokeMethod<num>(
      'smbFileSize',
      _baseArgs({'relativePath': relativePath}),
    );
    return sz?.toInt() ?? 0;
  }

  @override
  Future<String> importLocalFile(
    String localSourcePath,
    String targetRelativeDir,
    String targetFileName, {
    bool moveSource = true,
    TransferProgressCallback? onProgress,
    String? transferId,
  }) async {
    final activeId = onProgress != null
        ? AndroidDownloadsBridge.registerTransferProgress(
            onProgress,
            transferId: transferId,
          )
        : transferId;
    try {
      final rel = await _channel.invokeMethod<String>(
        'smbImportLocalFile',
        _baseArgs({
          'localSourcePath': localSourcePath,
          'targetRelativeDir': targetRelativeDir,
          'targetFileName': targetFileName,
          'moveSource': moveSource,
          'transferId': ?activeId,
        }),
      );
      if (rel == null || rel.isEmpty) {
        throw StateError('SMB import returned empty relative path');
      }
      return rel;
    } on PlatformException catch (e) {
      if (e.code == 'TRANSFER_CANCELLED') {
        throw const TransferCanceledException();
      }
      rethrow;
    } finally {
      if (activeId != null) {
        AndroidDownloadsBridge.unregisterTransferProgress(activeId);
      }
    }
  }

  @override
  Future<String> moveFile(
    String fromRelativePath,
    String toRelativeDir,
    String toFileName,
  ) async {
    final rel = await _channel.invokeMethod<String>(
      'smbMoveFile',
      _baseArgs({
        'fromRelativePath': fromRelativePath,
        'toRelativeDir': toRelativeDir,
        'toFileName': toFileName,
      }),
    );
    if (rel == null || rel.isEmpty) {
      throw StateError('SMB move returned empty relative path');
    }
    return rel;
  }

  @override
  Future<void> copyOut(
    String relativePath,
    String destinationLocalPath, {
    TransferProgressCallback? onProgress,
    String? transferId,
  }) async {
    final activeId = onProgress != null
        ? AndroidDownloadsBridge.registerTransferProgress(
            onProgress,
            transferId: transferId,
          )
        : transferId;
    try {
      await _channel.invokeMethod<void>(
        'smbCopyOut',
        _baseArgs({
          'relativePath': relativePath,
          'destinationLocalPath': destinationLocalPath,
          'transferId': ?activeId,
        }),
      );
    } on PlatformException catch (e) {
      if (e.code == 'TRANSFER_CANCELLED') {
        throw const TransferCanceledException();
      }
      rethrow;
    } finally {
      if (activeId != null) {
        AndroidDownloadsBridge.unregisterTransferProgress(activeId);
      }
    }
  }

  @override
  Future<bool> deleteFile(String relativePath) async {
    final ok = await _channel.invokeMethod<bool>(
      'smbDeleteFile',
      _baseArgs({'relativePath': relativePath}),
    );
    return ok == true;
  }

  @override
  String? resolveDirectLocalPath(String relativePath) => null;

  @override
  Future<String?> readSidecarFile(String fileName) async {
    try {
      return await _channel.invokeMethod<String>(
        'smbReadSidecarFile',
        _baseArgs({'fileName': fileName}),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeSidecarFile(String fileName, String content) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'smbWriteSidecarFile',
        _baseArgs({'fileName': fileName, 'content': content}),
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Purpose: Distinguish missing indexes from SMB read errors.
  /// Inputs: Root sidecar name.
  /// Returns: Bytes or null if absent.
  /// Side effects: Reads over SMB.
  /// Notes: Propagate I/O failures to prevent replacing an unreadable database.
  @override
  Future<Uint8List?> readSidecarBytes(String fileName) =>
      _channel.invokeMethod<Uint8List>(
        'smbReadSidecarBytes',
        _baseArgs({'fileName': fileName}),
      );

  @override
  Future<bool> writeSidecarBytes(String fileName, Uint8List bytes) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'smbWriteSidecarBytes',
        _baseArgs({'fileName': fileName, 'bytes': bytes}),
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteSidecarFile(String fileName) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'smbDeleteSidecarFile',
        _baseArgs({'fileName': fileName}),
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}
