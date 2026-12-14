# lib/features/downloads/services/download_service.dart

Application singleton (`MyAnimeDownloadService`) bridging `myapps_downloads`'s `DownloadManager` with platform storage (Windows, macOS bookmarks, Android SAF), lazy local/remote `aria2` lifecycle, Android foreground-service notifications, manual-copy scanning, and offline playback. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MyAnimeDownloadService.ensureInitialized` | method | A | Initialize device-local state/staging, restore bookmarks/SAF, recover interrupted tasks, and probe aria2. |
| `MyAnimeDownloadService.updateSettings` | method | A | Persist `DownloadSettings` and reconfigure filesystem, layout, or aria2 connection. |
| `MyAnimeDownloadService.pickDownloadDirectory` / `resetDownloadDirectory` | methods | A | Select or reset the library root via native picker, macOS bookmark, or Android SAF. |
| `MyAnimeDownloadService.hintFromAnime` / `candidateFromAnime` | static methods | B | Project MyAnime `Anime` records into `DownloadAnimeHint` and `AnimeMatchCandidate`. |
| `MyAnimeDownloadService.enqueueRelease` / `enqueueManualUri` | methods | A | Lazily attach aria2 when needed and enqueue a release target or manual magnet/HTTP URI. |
| `MyAnimeDownloadService.scanForLocalMedia` / `applyOrganizeProposals` | methods | A | Scan download root or external folder, match manually copied videos + subtitles, and move or link in place. |
| `MyAnimeDownloadService.buildPlayableMediaSource` | method | A | Refresh sidecar subtitles and build session-only `AnimeMediaSource` (direct path or Android SAF loopback stream). |
| `MyAnimeDownloadService.logicalUrlFor` | static method | A | Produce path-free `local://` identifier so local paths never leak into synced `playback_progress.json`. |
| `MyAnimeDownloadService.openLocalEntryInPlayer` | method | A | Launch offline playback in `AnimePlayerPage` (or system player on Windows ARM64). |
| `MyAnimeDownloadService.installAppPrivateAria2` / `removeAppPrivateAria2` / `installAria2ViaPackageManager` | methods | A | Install or remove app-private desktop `aria2c` under `<ApplicationSupportDirectory>/myapps_downloads/bin/`, or run Windows `winget` installation and reconnect. |
| `MyAnimeDownloadService.onAppResumed` / `shutdown` | methods | B | Reconcile tasks on mobile foreground resume and save/stop local aria2 on exit. |
