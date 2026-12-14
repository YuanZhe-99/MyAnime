import 'package:flutter/services.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

/// Result returned when the user selects an Android SAF folder (e.g. `Movies/MyAnime`).
typedef AndroidSafTreeSelection = ({String treeUri, String label});

/// MethodChannel bridge to Android SAF, foreground-service notifications, and full-build `libaria2c.so`.
class AndroidDownloadsBridge {
  static const _channel = MethodChannel('com.yuanzhe.my_anime/downloads');

  /// Purpose: Open the Android system folder picker (`ACTION_OPEN_DOCUMENT_TREE`) with persisted read/write permissions.
  /// Inputs: None.
  /// Returns: Selected `{treeUri, label}` or null if canceled.
  /// Side effects: Launches Android folder picker and takes persistable URI permission.
  /// Notes: Hints the picker toward `Movies/` when available.
  static Future<AndroidSafTreeSelection?> pickDirectory() async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'pickDirectory',
    );
    if (res == null) return null;
    final uri = res['treeUri'] as String?;
    if (uri == null || uri.isEmpty) return null;
    return (treeUri: uri, label: (res['label'] as String?) ?? 'Folder');
  }

  /// Purpose: Verify that the app still holds persisted read+write access to a SAF tree URI.
  /// Inputs: `treeUri`.
  /// Returns: `true` if permission is still active.
  /// Side effects: Queries Android `ContentResolver.persistedUriPermissions`.
  /// Notes: None.
  static Future<bool> hasPersistedPermission(String treeUri) async {
    try {
      final ok = await _channel.invokeMethod<bool>('hasPersistedPermission', {
        'treeUri': treeUri,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Purpose: Return the executable path to full-flavor-bundled `libaria2c.so`, or null if absent.
  /// Inputs: None.
  /// Returns: Absolute native library path or null.
  /// Side effects: Checks `nativeLibraryDir`.
  /// Notes: Always returns null in `store` builds where `libaria2c.so` is excluded.
  static Future<String?> getNativeAria2Path() async {
    try {
      return await _channel.invokeMethod<String>('getNativeAria2Path');
    } catch (_) {
      return null;
    }
  }

  /// Purpose: Update or stop the Android download foreground service notification.
  /// Inputs: Active task count, top task title, and progress (`0..100` or `-1` indeterminate).
  /// Returns: Completion.
  /// Side effects: Starts/updates `DownloadForegroundService` when `activeCount > 0`, stops when `0`.
  /// Notes: Best-effort; swallows platform exceptions safely.
  static Future<void> updateForegroundService({
    required int activeCount,
    String title = '',
    int progress = -1,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateForegroundService', {
        'activeCount': activeCount,
        'title': title,
        'progress': progress,
      });
    } catch (_) {}
  }

  /// Purpose: Register a SAF video file with the local loopback HTTP Range server for `media_kit` playback.
  /// Inputs: Persisted `treeUri` and forward-slash `relativePath`.
  /// Returns: Ephemeral `http://127.0.0.1:<port>/media/<token>` URL.
  /// Side effects: Starts the loopback server lazily in Kotlin.
  /// Notes: Never persisted or accessible off-device.
  static Future<String> registerStream(
    String treeUri,
    String relativePath,
  ) async {
    final url = await _channel.invokeMethod<String>('registerStream', {
      'treeUri': treeUri,
      'relativePath': relativePath,
    });
    if (url == null || url.isEmpty) {
      throw StateError('Failed to create local SAF stream URL');
    }
    return url;
  }
}

/// `DownloadFilesystem` backed by a persisted Android SAF `content://` directory tree.
class AndroidSafFilesystem implements DownloadFilesystem {
  static const _channel = MethodChannel('com.yuanzhe.my_anime/downloads');

  final String treeUri;

  /// Purpose: Adapt a user-selected Android SAF tree (such as `Movies/MyAnime`) to `DownloadFilesystem`.
  /// Inputs: Persisted SAF `treeUri`.
  /// Returns: `AndroidSafFilesystem`.
  /// Side effects: None until operations run.
  /// Notes: Always returns null from `resolveDirectLocalPath`; playback uses `AndroidDownloadsBridge.registerStream`.
  const AndroidSafFilesystem(this.treeUri);

  @override
  Future<List<FsEntry>> listFilesRecursive({String? underRelativeDir}) async {
    final raw = await _channel.invokeListMethod<dynamic>('listFilesRecursive', {
      'treeUri': treeUri,
      'underRelativeDir': underRelativeDir,
    });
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
    final ok = await _channel.invokeMethod<bool>('exists', {
      'treeUri': treeUri,
      'relativePath': relativePath,
    });
    return ok == true;
  }

  @override
  Future<int> fileSize(String relativePath) async {
    final sz = await _channel.invokeMethod<num>('fileSize', {
      'treeUri': treeUri,
      'relativePath': relativePath,
    });
    return sz?.toInt() ?? 0;
  }

  @override
  Future<String> importLocalFile(
    String localSourcePath,
    String targetRelativeDir,
    String targetFileName, {
    bool moveSource = true,
  }) async {
    final rel = await _channel.invokeMethod<String>('importLocalFile', {
      'treeUri': treeUri,
      'localSourcePath': localSourcePath,
      'targetRelativeDir': targetRelativeDir,
      'targetFileName': targetFileName,
      'moveSource': moveSource,
    });
    if (rel == null || rel.isEmpty) {
      throw StateError('SAF import returned empty relative path');
    }
    return rel;
  }

  @override
  Future<String> moveFile(
    String fromRelativePath,
    String toRelativeDir,
    String toFileName,
  ) async {
    final rel = await _channel.invokeMethod<String>('moveFile', {
      'treeUri': treeUri,
      'fromRelativePath': fromRelativePath,
      'toRelativeDir': toRelativeDir,
      'toFileName': toFileName,
    });
    if (rel == null || rel.isEmpty) {
      throw StateError('SAF move returned empty relative path');
    }
    return rel;
  }

  @override
  Future<void> copyOut(String relativePath, String destinationLocalPath) async {
    await _channel.invokeMethod<void>('copyOut', {
      'treeUri': treeUri,
      'relativePath': relativePath,
      'destinationLocalPath': destinationLocalPath,
    });
  }

  @override
  Future<bool> deleteFile(String relativePath) async {
    final ok = await _channel.invokeMethod<bool>('deleteFile', {
      'treeUri': treeUri,
      'relativePath': relativePath,
    });
    return ok == true;
  }

  @override
  String? resolveDirectLocalPath(String relativePath) => null;

  @override
  Future<String?> readSidecarFile(String fileName) async {
    try {
      return await _channel.invokeMethod<String>('readSidecarFile', {
        'treeUri': treeUri,
        'fileName': fileName,
      });
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeSidecarFile(String fileName, String content) async {
    try {
      final ok = await _channel.invokeMethod<bool>('writeSidecarFile', {
        'treeUri': treeUri,
        'fileName': fileName,
        'content': content,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}
