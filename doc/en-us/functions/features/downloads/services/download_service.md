# lib/features/downloads/services/download_service.dart

Application singleton (`MyAnimeDownloadService`) bridging `myapps_downloads`'s `DownloadManager` with platform storage (Windows, macOS bookmarks, Android SAF), lazy local/remote `aria2` lifecycle, Android foreground-service notifications, manual-copy scanning, and offline playback. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MyAnimeDownloadService._filesystemForEntry` | method | A | Return no filesystem for an offline library. Only managers without a hub use the default filesystem. |
| `MyAnimeDownloadService._executeLibraryTransfer` | method | A | Clean unindexed destination remnants (verified via a read-only remote index probe), refresh latest local playback progress, track unpublished `pendingTargetPaths`, check destination video and subtitle sizes, verify index publication, and recheck cancellation and mount identity before deleting the source; clean up unpublished uploads on pre-index failure/cancel. |
| `MyAnimeDownloadService.handleOrganizedEntry` | method | A | Record a newly organized entry into its hub library; when a downloaded entry lands in `local_default` while the default target is SMB, automatically enqueue a persistent move to SMB (or record a retryable `failed` transfer when offline). |
| `MyAnimeDownloadService.ensureInitialized` | method | A | Initialize device-local state/staging, restore bookmarks/SAF, restore persisted `library_transfers.json` (marking interrupted active tasks as `failed`), route `DownloadManager` to a local library (so SMB targets land in `local_default` first), recover interrupted tasks, and probe aria2. |
| `MyAnimeDownloadService.updateSettings` | method | A | Persist `DownloadSettings` and reconfigure filesystem, layout, or aria2 connection. |
| `MyAnimeDownloadService.pickDownloadDirectory` / `resetDownloadDirectory` | methods | A | Select or reset the library root via native picker, macOS bookmark, or Android SAF. |
| `MyAnimeDownloadService.hintFromAnime` / `candidateFromAnime` | static methods | B | Project MyAnime `Anime` records into `DownloadAnimeHint` and `AnimeMatchCandidate`. |
| `MyAnimeDownloadService.enqueueRelease` / `enqueueManualUri` | methods | A | Lazily attach aria2 when needed and enqueue a release target or manual magnet/HTTP URI. |
| `MyAnimeDownloadService.clearCompletedTasks` | method | A | Clear all completed task records from the queue list in one batch without deleting any media files or library entries. |
| `MyAnimeDownloadService.scanForLocalMedia` / `applyOrganizeProposals` | methods | A | Scan download root or external folder, match manually copied videos + subtitles, and move or link in place. |
| `MyAnimeDownloadService.buildPlayableMediaSource` | method | A | Refresh sidecar subtitles and build session-only `AnimeMediaSource` (direct path or Android SAF loopback stream). |
| `MyAnimeDownloadService.logicalUrlFor` | static method | A | Produce path-free `local://` identifier so local paths never leak into synced `playback_progress.json`. |
| `MyAnimeDownloadService.openLocalEntryInPlayer` | method | A | Launch offline/SMB playback in `AnimePlayerPage` (deduplicated playlist, portable + synced resume hooks, or system player on Windows ARM64). |
| `MyAnimeDownloadService.enqueueLibraryTransfer` / `enqueueLibraryTransferBatch` / `cancelLibraryTransfer` / `retryLibraryTransfer` | methods | A | Manage the non-blocking persisted background serial queue copying/moving episodes + sidecar subtitles between mounted libraries with live byte progress, Android foreground-service support, and automatic SMB reconnect on retry when offline. |
| `MyAnimeDownloadService.writableTargetLibraries` / `dismissLibraryTransfer` / `clearFinishedLibraryTransfers` | methods | B | Query online writable destination libraries and prune finished items from the shared transfer tray (best-effort deleting unindexed destination remnants for failed/canceled jobs). |
| `MyAnimeDownloadService.requiresTempCopyToShare` / `prepareEntryForShare` / `revealOrShareEntry` | methods | A | Reveal local files or prepare SMB/SAF media with a live, cancelable caching progress dialog before opening the system share sheet. |
| `MyAnimeDownloadService.setLibrarySortMode` / `setLibraryCustomOrder` | methods | B | Persist device-local `MediaLibraryPage` sort mode and drag-and-drop custom anime order in `downloads_config.json` without remounting libraries. |
| `MyAnimeDownloadService.effectivePlaybackProgress` / `recordEntryPlaybackProgress` | methods | A | Merge synced `playback_progress.json` with portable `.myanime_index.db` resume points by newest `updatedAt` and persist entry playback progress. |
| `MyAnimeDownloadService.installAppPrivateAria2` / `removeAppPrivateAria2` / `installAria2ViaPackageManager` | methods | A | Install or remove app-private desktop `aria2c` under `<ApplicationSupportDirectory>/myapps_downloads/bin/`, or run Windows `winget` installation and reconnect. |
| `MyAnimeDownloadService.onAppResumed` / `shutdown` | methods | B | Reconcile tasks on mobile foreground resume and save/stop local aria2 on exit. |
