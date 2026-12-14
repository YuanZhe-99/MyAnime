# lib/features/downloads/views/downloads_page.dart

Thin compatibility entry delegating `initialTab == 0` to `DownloadTasksPage` and `initialTab >= 1` to `MediaLibraryPage`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadsPage` | widget | B | Forward legacy callers to `DownloadTasksPage` or `MediaLibraryPage`. |
