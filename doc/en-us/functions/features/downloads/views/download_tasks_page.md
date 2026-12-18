# lib/features/downloads/views/download_tasks_page.dart

Dedicated download-queue sub-page under Management (`/downloads`, gated by `DownloadCapability.isSupported`). Displays the shared collapsible `LibraryTransferTray` (even when the download queue is empty, keeping active/failed SMB transfers visible and retryable), aggregate active download + transfer count in the AppBar, live aggregate speed, a one-tap **Clear completed** bar (removing completed task rows without touching media files), active/paused/completed/failed task controls, scannable anime+season+episode headlines with small release filenames underneath, manual magnet/HTTP creation, and direct AppBar shortcuts to `MediaLibraryPage` and `DownloadSettingsPage`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadTasksPage` | widget | A | Standalone download queue sub-page (hidden on store builds and iOS). |
| `_DownloadTasksPageState._clearCompletedTasks` | method | B | Clear all completed tasks from the queue list without deleting files and show confirmation feedback. |
| `_DownloadTasksPageState._showAddManualDialog` | method | B | Open self-contained `_AddManualDownloadDialog` to enqueue a magnet or HTTP(S) URI. |
| `_DownloadTasksPageState._buildTaskCard` | method | B | Render per-task anime+season+episode headline, secondary filename, download or live staging-to-SMB/library upload progress bar, target library badge, speed/peers, and Pause/Resume/Retry/Cancel/Play/Remove actions. |
