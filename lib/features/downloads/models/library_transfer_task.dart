import 'package:myapps_downloads/myapps_downloads.dart';

/// Lifecycle state of one background library-to-library copy or move task.
enum LibraryTransferStatus { queued, transferring, completed, failed, canceled }

/// In-memory background job copying or moving a media library entry (video + sidecar subtitles)
/// from one mounted library (e.g. `Local`) into another writable library (e.g. an SMB share).
class LibraryTransferTask {
  final String id;
  final LocalLibraryEntry sourceEntry;
  final String sourceLibraryId;
  final String sourceLibraryName;
  final String targetLibraryId;
  final String targetLibraryName;
  final bool deleteSourceAfterCopy;
  final LibraryTransferStatus status;
  final int transferredBytes;
  final int totalBytes;
  final int speedBytesPerSec;
  final String? error;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Purpose: Represent one background library copy/move job with live byte progress and speed.
  /// Inputs: Unique `id`, `sourceEntry`, source/target library metadata, `deleteSourceAfterCopy` flag, status, progress counters, and UTC timestamps.
  /// Returns: Immutable `LibraryTransferTask`.
  /// Side effects: None.
  /// Notes: Lives in memory only; never synced or written to backup archives.
  const LibraryTransferTask({
    required this.id,
    required this.sourceEntry,
    required this.sourceLibraryId,
    required this.sourceLibraryName,
    required this.targetLibraryId,
    required this.targetLibraryName,
    this.deleteSourceAfterCopy = false,
    required this.status,
    this.transferredBytes = 0,
    this.totalBytes = 0,
    this.speedBytesPerSec = 0,
    this.error,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Whether this transfer is currently queued or running.
  bool get isActive =>
      status == LibraryTransferStatus.queued ||
      status == LibraryTransferStatus.transferring;

  /// Whether this transfer has reached a terminal state.
  bool get isTerminal =>
      status == LibraryTransferStatus.completed ||
      status == LibraryTransferStatus.failed ||
      status == LibraryTransferStatus.canceled;

  /// Progress fraction in `0.0..1.0`, or null while indeterminate.
  double? get progress {
    if (status == LibraryTransferStatus.completed) return 1.0;
    if (totalBytes <= 0) return null;
    return (transferredBytes / totalBytes).clamp(0.0, 1.0);
  }

  /// Short human-readable episode label for tray display.
  String get displayLabel {
    final ep = sourceEntry.isExtra
        ? 'SP'
        : (sourceEntry.episode != null
              ? 'E${sourceEntry.episode.toString().padLeft(2, '0')}'
              : '');
    if (sourceEntry.animeTitle.isNotEmpty && ep.isNotEmpty) {
      return '${sourceEntry.animeTitle} · $ep';
    }
    if (sourceEntry.animeTitle.isNotEmpty) return sourceEntry.animeTitle;
    return sourceEntry.media.fileName;
  }

  /// Purpose: Return a copy with updated progress, status, or error fields.
  /// Inputs: Selected overrides and optional `clearError` flag.
  /// Returns: Updated `LibraryTransferTask`.
  /// Side effects: None.
  /// Notes: Preserves source/target identities and creation timestamp.
  LibraryTransferTask copyWith({
    LibraryTransferStatus? status,
    int? transferredBytes,
    int? totalBytes,
    int? speedBytesPerSec,
    String? error,
    bool clearError = false,
    DateTime? updatedAt,
  }) => LibraryTransferTask(
    id: id,
    sourceEntry: sourceEntry,
    sourceLibraryId: sourceLibraryId,
    sourceLibraryName: sourceLibraryName,
    targetLibraryId: targetLibraryId,
    targetLibraryName: targetLibraryName,
    deleteSourceAfterCopy: deleteSourceAfterCopy,
    status: status ?? this.status,
    transferredBytes: transferredBytes ?? this.transferredBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
    error: clearError ? null : (error ?? this.error),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
