# lib/features/downloads/models/library_transfer_task.dart

In-memory background job descriptor (`LibraryTransferTask` and `LibraryTransferStatus`) tracking a media library entry being copied or moved (video + sidecar subtitles) from one mounted library (for example `Local`) into another writable mounted library (for example an SMB share). Never persisted to synced WebDAV modules or backup archives. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `LibraryTransferStatus` | enum | B | Lifecycle states (`queued`, `transferring`, `completed`, `failed`, `canceled`) for a background library copy/move job. |
| `LibraryTransferTask` | class | A | Immutable transfer job holding source entry, source/target library metadata, move flag, live byte counters, speed, and error state. |
| `LibraryTransferTask.progress` / `isActive` / `isTerminal` / `displayLabel` | getters | B | Derive UI progress fraction (`0.0..1.0` or null), activity status, and compact display title. |
| `LibraryTransferTask.copyWith` | method | B | Produce an updated immutable copy during progress updates and status transitions. |
