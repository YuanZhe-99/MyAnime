import 'dart:convert';
import 'dart:io';

import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:path/path.dart' as p;

const _prettyJson = JsonEncoder.withIndent('  ');

/// Canonical error recorded when an in-flight or queued library transfer is restored after interruption.
const interruptedLibraryTransferError =
    'Interrupted before completion. Tap Retry to upload from local library.';

/// Canonical error recorded when an auto-queued post-download SMB transfer starts while the share is offline.
const offlineLibraryTransferError =
    'Target library is offline. Saved locally; tap Retry to upload.';

/// Lifecycle state of one background library-to-library copy or move task.
enum LibraryTransferStatus { queued, transferring, completed, failed, canceled }

/// Background job copying or moving a media library entry (video + sidecar subtitles)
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
  final List<String> pendingTargetPaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Purpose: Represent one background library copy/move job with live byte progress and speed.
  /// Inputs: Unique `id`, `sourceEntry`, source/target library metadata, `deleteSourceAfterCopy` flag, status, progress counters, optional unindexed `pendingTargetPaths` written by a prior interrupted/failed attempt, and UTC timestamps.
  /// Returns: Immutable `LibraryTransferTask`.
  /// Side effects: None.
  /// Notes: Active and failed jobs are persisted strictly device-locally in `library_transfers.json`; never synced or written to backup archives.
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
    this.pendingTargetPaths = const [],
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
    List<String>? pendingTargetPaths,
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
    pendingTargetPaths: pendingTargetPaths ?? this.pendingTargetPaths,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Purpose: Serialize this transfer job to device-local JSON without ephemeral speed or partial-byte counters.
  /// Inputs: None.
  /// Returns: JSON map suitable for `library_transfers.json`.
  /// Side effects: None.
  /// Notes: Timestamps are serialized in UTC; never synced or backed up.
  Map<String, dynamic> toJson() => {
    'id': id,
    'sourceEntry': sourceEntry.toJson(),
    'sourceLibraryId': sourceLibraryId,
    'sourceLibraryName': sourceLibraryName,
    'targetLibraryId': targetLibraryId,
    'targetLibraryName': targetLibraryName,
    'deleteSourceAfterCopy': deleteSourceAfterCopy,
    'status': status.name,
    'totalBytes': totalBytes,
    if (error != null && error!.isNotEmpty) 'error': error,
    if (pendingTargetPaths.isNotEmpty) 'pendingTargetPaths': pendingTargetPaths,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  /// Purpose: Restore a `LibraryTransferTask` from device-local JSON.
  /// Inputs: Raw JSON value.
  /// Returns: Parsed `LibraryTransferTask`, or null if required fields are missing or invalid.
  /// Side effects: None.
  /// Notes: Unknown statuses fall back to `failed`.
  static LibraryTransferTask? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id'] as String?)?.trim();
    final sourceLibraryId = (raw['sourceLibraryId'] as String?)?.trim();
    final targetLibraryId = (raw['targetLibraryId'] as String?)?.trim();
    if (id == null ||
        id.isEmpty ||
        sourceLibraryId == null ||
        sourceLibraryId.isEmpty ||
        targetLibraryId == null ||
        targetLibraryId.isEmpty) {
      return null;
    }
    final sourceLibraryName =
        (raw['sourceLibraryName'] as String?)?.trim().isNotEmpty == true
        ? (raw['sourceLibraryName'] as String).trim()
        : sourceLibraryId;
    final targetLibraryName =
        (raw['targetLibraryName'] as String?)?.trim().isNotEmpty == true
        ? (raw['targetLibraryName'] as String).trim()
        : targetLibraryId;
    final sourceEntry = LocalLibraryEntry.fromJson(
      raw['sourceEntry'],
      defaultLibraryId: sourceLibraryId,
      defaultLibraryName: sourceLibraryName,
    );
    if (sourceEntry == null) return null;
    final status = LibraryTransferStatus.values.firstWhere(
      (s) => s.name == raw['status'],
      orElse: () => LibraryTransferStatus.failed,
    );
    final pendingPaths = <String>[];
    final rawPending = raw['pendingTargetPaths'];
    if (rawPending is List) {
      for (final item in rawPending) {
        if (item is String && item.trim().isNotEmpty) {
          pendingPaths.add(item.trim());
        }
      }
    }
    final now = DateTime.now().toUtc();
    return LibraryTransferTask(
      id: id,
      sourceEntry: sourceEntry,
      sourceLibraryId: sourceLibraryId,
      sourceLibraryName: sourceLibraryName,
      targetLibraryId: targetLibraryId,
      targetLibraryName: targetLibraryName,
      deleteSourceAfterCopy: raw['deleteSourceAfterCopy'] == true,
      status: status,
      totalBytes: (raw['totalBytes'] as num?)?.toInt() ?? 0,
      error: raw['error'] as String?,
      pendingTargetPaths: List.unmodifiable(pendingPaths),
      createdAt: DateTime.tryParse('${raw['createdAt'] ?? ''}')?.toUtc() ?? now,
      updatedAt: DateTime.tryParse('${raw['updatedAt'] ?? ''}')?.toUtc() ?? now,
    );
  }
}

/// Atomic local-only storage for unfinished and failed `LibraryTransferTask` records.
class LibraryTransferStore {
  final Directory stateDir;

  /// Purpose: Read and write `library_transfers.json` inside the private downloads state directory.
  /// Inputs: Device-local `stateDir`.
  /// Returns: `LibraryTransferStore`.
  /// Side effects: None until load/save.
  /// Notes: Stored outside `AnimeStorage.getAppDir()` so WebDAV sync, backups, and ZIP exports never touch it.
  const LibraryTransferStore(this.stateDir);

  /// File name persisted under `stateDir`.
  static const fileName = 'library_transfers.json';

  File get _file => File(p.join(stateDir.path, fileName));

  /// Purpose: Load persisted transfer records from disk.
  /// Inputs: None.
  /// Returns: Parsed list of `LibraryTransferTask` items (empty if absent or malformed).
  /// Side effects: Reads local disk.
  /// Notes: Never throws on corrupted JSON.
  Future<List<LibraryTransferTask>> load() async {
    try {
      if (!await _file.exists()) return const [];
      final decoded = jsonDecode(await _file.readAsString());
      if (decoded is! Map || decoded['transfers'] is! List) return const [];
      final out = <LibraryTransferTask>[];
      for (final item in decoded['transfers'] as List) {
        final parsed = LibraryTransferTask.fromJson(item);
        if (parsed != null) out.add(parsed);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Purpose: Persist active and failed transfer records atomically as pretty-printed JSON.
  /// Inputs: Ordered list of `tasks` (only `queued`, `transferring`, and `failed` rows are kept).
  /// Returns: Completion.
  /// Side effects: Writes `library_transfers.json` via temp-then-rename.
  /// Notes: Omits `completed` and `canceled` rows so the tray stays clean across restarts.
  Future<void> save(List<LibraryTransferTask> tasks) async {
    final persistable = [
      for (final t in tasks)
        if (t.isActive || t.status == LibraryTransferStatus.failed) t.toJson(),
    ];
    await stateDir.create(recursive: true);
    final tmp = File(
      '${_file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await tmp.writeAsString(
      _prettyJson.convert({'version': 1, 'transfers': persistable}),
      flush: true,
    );
    try {
      await tmp.rename(_file.path);
    } on FileSystemException {
      if (await _file.exists()) await _file.delete();
      await tmp.rename(_file.path);
    }
  }
}
