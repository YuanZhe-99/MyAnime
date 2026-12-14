# lib/features/downloads/views/download_tasks_page.dart

Dedicated download-queue sub-page under Management (`/downloads`, gated by `DownloadCapability.isSupported`). Displays live aggregate speed, active/paused/completed/failed task controls, manual magnet/HTTP creation, and direct AppBar shortcuts to `MediaLibraryPage` and `DownloadSettingsPage`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadTasksPage` | widget | A | Standalone download queue sub-page (hidden on store builds and iOS). |
| `_DownloadTasksPageState._showAddManualDialog` | method | B | Open self-contained `_AddManualDownloadDialog` to enqueue a magnet or HTTP(S) URI. |
| `_DownloadTasksPageState._buildTaskCard` | method | B | Render per-task download progress or live staging-to-SMB/library upload progress bar, target library badge, speed/peers, and Pause/Resume/Retry/Cancel/Play/Remove actions. |
