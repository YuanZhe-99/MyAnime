import 'dart:async';

import 'package:flutter/services.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

/// Result returned when the user selects an Android SAF folder (e.g. `Movies/MyAnime`).
typedef AndroidSafTreeSelection = ({String treeUri, String label});

/// MethodChannel bridge to Android SAF, foreground-service notifications, transfer progress, and full-build `libaria2c.so`.
class AndroidDownloadsBridge {
  static const _channel = MethodChannel('com.yuanzhe.my_anime/downloads');
  static final Map<String, TransferProgressCallback> _transferListeners = {};
  static bool _handlerInstalled = false;
  static int _transferSeq = 0;

  static void _ensureHandlerInstalled() {
    if (_handlerInstalled) return;
    _handlerInstalled = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onTransferProgress') {
        final args = call.arguments;
        if (args is Map) {
          final id = args['transferId'] as String?;
          final transferred = (args['transferredBytes'] as num?)?.toInt() ?? 0;
          final total = (args['totalBytes'] as num?)?.toInt() ?? 0;
          if (id != null) {
            final cb = _transferListeners[id];
            if (cb != null) {
              try {
                cb(transferred, total);
              } on TransferCanceledException {
                unawaited(cancelTransfer(id));
              } catch (_) {}
            }
          }
        }
      }
      return null;
    });
  }

  /// Purpose: Register a temporary byte-level progress callback for one Android native SMB/SAF transfer.
  /// Inputs: `onProgress` callback and optional explicit `transferId`.
  /// Returns: Transfer id to pass into the native MethodChannel call.
  /// Side effects: Installs the channel callback handler on first call and stores `onProgress` until unregistered.
  /// Notes: Always pair with `unregisterTransferProgress(id)` in a `finally` block.
  static String registerTransferProgress(
    TransferProgressCallback onProgress, {
    String? transferId,
  }) {
    _ensureHandlerInstalled();
    final id =
        transferId ??
        'xfer_${DateTime.now().microsecondsSinceEpoch}_${++_transferSeq}';
    _transferListeners[id] = onProgress;
    return id;
  }

  /// Purpose: Unregister a finished Android native transfer progress listener.
  /// Inputs: `transferId`.
  /// Returns: None.
  /// Side effects: Removes the callback from the active listener map.
  /// Notes: Safe no-op if already removed.
  static void unregisterTransferProgress(String transferId) {
    _transferListeners.remove(transferId);
  }

  /// Purpose: Request immediate cancellation of an in-flight Android native SMB or SAF file transfer.
  /// Inputs: `transferId`.
  /// Returns: Completion.
  /// Side effects: Flags `transferId` canceled in Kotlin so the transfer loop aborts and deletes partial files.
  /// Notes: Swallows platform exceptions safely.
  static Future<void> cancelTransfer(String transferId) async {
    try {
      await _channel.invokeMethod<void>('cancelTransfer', {
        'transferId': transferId,
      });
    } catch (_) {}
  }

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

  /// Purpose: Update or stop the Android download/transfer foreground service notification.
  /// Inputs: Active task count, top task title, progress (`0..100` or `-1` indeterminate), and optional `contentTitle`.
  /// Returns: Completion.
  /// Side effects: Starts/updates `DownloadForegroundService` when `activeCount > 0`, stops when `0`.
  /// Notes: Best-effort; swallows platform exceptions safely.
  static Future<void> updateForegroundService({
    required int activeCount,
    String title = '',
    int progress = -1,
    String? contentTitle,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateForegroundService', {
        'activeCount': activeCount,
        'title': title,
        'progress': progress,
        if (contentTitle != null && contentTitle.isNotEmpty)
          'contentTitle': contentTitle,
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
      final rel = await _channel.invokeMethod<String>('importLocalFile', {
        'treeUri': treeUri,
        'localSourcePath': localSourcePath,
        'targetRelativeDir': targetRelativeDir,
        'targetFileName': targetFileName,
        'moveSource': moveSource,
        'transferId': ?activeId,
      });
      if (rel == null || rel.isEmpty) {
        throw StateError('SAF import returned empty relative path');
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
      await _channel.invokeMethod<void>('copyOut', {
        'treeUri': treeUri,
        'relativePath': relativePath,
        'destinationLocalPath': destinationLocalPath,
        'transferId': ?activeId,
      });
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

  @override
  Future<Uint8List?> readSidecarBytes(String fileName) async {
    try {
      return await _channel.invokeMethod<Uint8List>('readSidecarBytes', {
        'treeUri': treeUri,
        'fileName': fileName,
      });
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeSidecarBytes(String fileName, Uint8List bytes) async {
    try {
      final ok = await _channel.invokeMethod<bool>('writeSidecarBytes', {
        'treeUri': treeUri,
        'fileName': fileName,
        'bytes': bytes,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteSidecarFile(String fileName) async {
    try {
      final ok = await _channel.invokeMethod<bool>('deleteSidecarFile', {
        'treeUri': treeUri,
        'fileName': fileName,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}
