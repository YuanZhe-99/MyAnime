# lib/features/downloads/widgets/library_transfer_tray.dart

Shared collapsible banner widget (`LibraryTransferTray`) displaying active, completed, failed, and canceled background library-to-library copy/move tasks at the top of both `MediaLibraryPage` and `DownloadTasksPage`. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `LibraryTransferTray` | widget | A | Render the collapsible transfer progress card with live progress, speed, localized error messages, and cancel/retry/dismiss/clear-finished actions while preserving stable widget keys. |
| `LibraryTransferTray.localizeError` | static method | B | Translate canonical persisted transfer errors (interrupted, offline, unavailable) for the active locale while retaining appended diagnostic lines. |
