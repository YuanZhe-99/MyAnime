# lib/features/downloads/services/download_config.dart

Strictly device-local download configuration model (`DownloadSettings`) and atomic JSON store (`DownloadConfigStore`) saved in private application-support storage (`downloads_config.json`), completely excluded from WebDAV sync, backups, and ZIP exports.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadEngineMode` | enum | B | Select between `managedLocal` aria2c and `remoteRpc`. |
| `MediaLibrarySortMode` | enum | B | Select anime-group ordering on `MediaLibraryPage`: `title`, `recent`, or `custom`. |
| `DownloadSettings` | class | A | Carry folder path/SAF URI, macOS bookmark, `LibraryLayoutConfig`, auto-organize toggle, engine settings, concurrency cap, `librarySortMode`, and `libraryCustomOrder`. |
| `DownloadSettings.copyWith` | method | B | Return an updated copy with explicit clear flags. |
| `DownloadSettings.toJson` / `fromJson` | methods | B | Serialize and restore device-local JSON with safe defaults. |
| `DownloadConfigStore` | class | B | Atomically read and write `downloads_config.json` inside private state dir. |
