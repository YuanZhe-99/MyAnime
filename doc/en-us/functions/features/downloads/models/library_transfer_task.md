# lib/features/downloads/models/library_transfer_task.dart

Background job descriptor (`LibraryTransferTask`, `LibraryTransferStatus`) and atomic local-only store (`LibraryTransferStore`) tracking a media library entry being copied or moved (video + sidecar subtitles) from one mounted library (for example `Local`) into another writable mounted library (for example an SMB share). Unfinished and failed jobs persist strictly locally in `library_transfers.json` and are never written to synced WebDAV modules or backup archives. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `LibraryTransferStatus` | enum | B | Lifecycle states (`queued`, `transferring`, `completed`, `failed`, `canceled`) for a background library copy/move job. |
| `LibraryTransferTask` | class | A | Immutable transfer job holding source entry, source/target library metadata, move flag, live byte counters, speed, error state, and unpublished `pendingTargetPaths` for remnant cleanup. |
| `LibraryTransferTask.progress` / `isActive` / `isTerminal` / `displayLabel` | getters | B | Derive UI progress fraction (`0.0..1.0` or null), activity status, and compact display title. |
| `LibraryTransferTask.copyWith` | method | B | Produce an updated immutable copy during progress updates and status transitions. |
| `LibraryTransferTask.toJson` / `fromJson` | methods | B | Serialize/restore transfer jobs with UTC timestamps and `pendingTargetPaths` without ephemeral speed or partial-byte counters. |
| `LibraryTransferStore` | class | A | Atomically read and write `library_transfers.json` (pretty-printed JSON) under the private downloads state directory, keeping only active and failed rows; canonical error constants `interruptedLibraryTransferError` and `offlineLibraryTransferError` identify restart-interrupted and offline-target failures. |
