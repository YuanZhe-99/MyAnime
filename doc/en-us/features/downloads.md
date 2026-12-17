# Downloads, Local Media & Auto-Organization

## 2.1.5 reliability

HTTP resumes validate Content-Range and length, request remaining segments and use If-Range when a validator is available. The primary cache is scoped to the selected root. Local and SMB writers acquire `.myanime_index.lock`, merge local edits into the latest index and verify the published bytes before deleting a move source. SAF serializes writes within the app. Retry a failed transfer after restoring access. If a crash leaves a lock, remove it only after all writers stop. Upgrade every writer for coordination.

Phase 2 introduces device-local episode downloads, configurable directory organization, offline playback with automatic sidecar subtitle discovery, and manual-copy auto-matching. The pure-Dart engine lives in the shared `MyApps-Downloads` submodule (`packages/myapps_downloads`); MyAnime adds platform bridges, Watch integration, and management UI.

## Platform and build-flavor scope

| Platform / Flavor | Support | Notes |
|---|---|---|
| Windows (`full`) | Supported | User-selected folder via native picker; x64 uses `media_kit`, ARM64 opens local files in the system media player instead of WebView. Auto-detects `aria2c` (app-private `myapps_downloads/bin`, `PATH`, WinGet, Scoop, Chocolatey, or custom path) and offers one-tap app-private install (zero system changes) or direct `winget` install in Download Settings. |
| macOS (`full`) | Supported | User-selected folder persisted via security-scoped bookmarks (`com.apple.security.files.user-selected.read-write` and `bookmarks.app-scope`). Auto-detects app-private `myapps_downloads/bin`, Homebrew/`PATH`, or custom `aria2c`, and offers one-tap app-private install inside the sandbox container (zero system changes) plus `brew install aria2` guidance. |
| Android (`full`) | Supported | Bundles statically-linked, 16 KB page-aligned `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) right inside the APK via `tool/build_android_aria2.sh`, uses system SAF folder picker (`ACTION_OPEN_DOCUMENT_TREE`, hinting `Movies/`) with persistable permissions, loopback Range streaming for `media_kit`, and `DownloadForegroundService` (`dataSync`). |
| iOS (`full` & `store`) | Deferred | Gated off by `DownloadCapability.isSupported`; no iOS download UI or binaries ship. |
| Any `store` build | Excluded | Gated off at runtime (`AppFlavor.isFull`) and verified at build time (`android/app/build.gradle.kts` excludes `**/libaria2c.so`, `tool/check_full_has_aria2.sh` verifies the `full` APK, and `tool/check_store_no_aria2.sh` inspects the `store` AAB). |

## Two-stage staging and organization

Downloads always run in two stages so half-finished `.aria2`/`.part` files never pollute the organized library:

1. **Private staging:** Active downloads write under `<ApplicationSupportDirectory>/myapps_downloads/staging/<taskId>/`.
2. **Finalize and organize:** When a download finishes, `DownloadManager` scans staging, ignores control/promo artifacts (`.aria2`, `.part`, `.torrent`, `PV`, `NCOP`, `NCED`), pairs sidecar subtitles (`.ass`, `.ssa`, `.srt`, `.vtt`, `.sub`), and moves each video plus its subtitles into the configured target library root (zero-copy rename on the same POSIX volume, or verified 256 KB streaming copy-and-delete across volumes, Android SAF, and SMB while emitting live byte transfer progress and speed on the task card and Android foreground notification). When `MediaLibraryHub` is active, `DownloadManager` runs with `manageInternalLibrary: false` and tags each entry with the active target library id/name so SMB downloads never create phantom `Local` entries.

### Configurable directory layout

Users can pick both the year/quarter format and the episode layout in **Settings › Downloads & Organization**, with a live path preview:

| Setting | Options | Example |
|---|---|---|
| `quarterFormat` | `yearSlashQ`, `yearQ`, `yearSlashMonth`, `none` | `2026/Q1`, `2026Q1`, `2026/01`, or omitted |
| `episodeLayout` | `episodeFolder`, `flatPrefixed`, `flatOriginal` | `E03/[Sub] Ep03.mkv`, `E03 - [Sub] Ep03.mkv`, or `[Sub] Ep03.mkv` |
| `includeSeasonSubfolder` | `true` / `false` | Adds `Season 2` subfolder for multi-season entries |

Undated records fall back to `Unsorted`. Segment sanitization strips OS-illegal characters and prefixes Windows reserved device names (`CON`, `NUL`, etc.).

## Download engines and crash recovery

- **Managed local `aria2c`:** On Android `full`, bundles PIE, 16 KB page-aligned `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) built from official `aria2` 1.37.0 + OpenSSL 3.5 LTS (`no-shared no-module` so the legacy provider is static) + zlib 1.3.1, automatically exports Android's system CA store into `<stateDir>/android_cacerts.pem` (`--ca-certificate`), and stores `dht.dat` in writable app state. On Windows and macOS `full`, discovers an app-private binary installed inside `<ApplicationSupportDirectory>/myapps_downloads/bin/` (one-tap SHA-256-verified download from `motrixapp/aria2` via `DesktopAria2Installer`, zero changes to system `PATH`/Registry/Homebrew and removable anytime), a bundled binary (`bin/aria2c.exe`, `Contents/Helpers/aria2c`), WinGet/Scoop/Chocolatey/Homebrew installs, a user-configured path, or `PATH`, plus direct `winget` install on Windows and `brew install aria2` guidance on macOS. Starts lazily on demand, bound strictly to `127.0.0.1` on an ephemeral port with a random per-session RPC secret and persistent `aria2.session`. Supports device-local download/upload speed limits (`maxOverallDownloadLimitKbps` / `maxOverallUploadLimitKbps`), BT sharing/seeding presets (`seedTimeMinutes` / `seedRatio`), per-task peer cap (`btMaxPeers`), and one-tap open-source tracker list updates defaulting to GitHub `ngosang/trackerslist` (`trackers_best.txt`, plus optional custom trackers), pushed live via `aria2.changeGlobalOption`.
- **Remote `aria2` RPC:** Connects to a user's PC/NAS aria2 JSON-RPC endpoint (URL and optional secret stored strictly locally in `downloads_config.json`).
- **Direct HTTP(S):** Pure-Dart `HttpDownloadBackend` with `.part` HTTP `Range` resume when no aria2 daemon is present.
- **Magnet `followedBy` and restart recovery:** `DownloadManager` follows aria2 magnet metadata GIDs (`followedBy`) to the actual payload GID. On restart or mobile resume (`AppLifecycleListener`), it reconciles persisted tasks against live aria2 state, re-submitting lost tasks into their original staging folders and finishing any interrupted organization.

## Manual-copy auto-matching and organization

Users who download episodes externally and copy them into the download root (or an external desktop folder) can open **Manage › Media Library › Organize** (`/media-library`) and tap **Incremental scan**:

- Download Tasks (`/downloads`, `DownloadTasksPage`) and Media Library (`/media-library`, `MediaLibraryPage`) live as dedicated sub-pages under the **Manage** tab, while **Settings › Downloads & Organization** (`DownloadSettingsPage`) holds configuration only. Both sub-pages expose direct AppBar shortcuts to each other and to `DownloadSettingsPage`. Download Tasks provides a one-tap **Clear completed** bar (removing completed task rows without touching media files); Media Library collapses all anime groups by default and supports Title, Recently added, and drag-and-drop **Custom order** sorting (persisted locally in `downloads_config.json`); and both pages plus Watch local/SMB cards lead with scannable season+episode headlines above smaller raw filenames so long release names never hide episode numbers.

- `matchLocalMediaFiles` parses episode/season markers, strips release noise (`1080p`, `HEVC`, CRC32, fansub tags), scores filename and parent-folder tokens against every anime's title, Japanese title, `externalMeta` aliases, season ordinal, and saved resource offset, and automatically pairs sibling sidecar subtitles.
- Every match is previewed with confidence (`Matched`, `Review`, `Unmatched`) and inline anime/episode override before any file moves.
- Users choose either **Organize & Move** (moves videos + subtitles into the configured template and aligns prefixed subtitle filenames) or **Link in place** (registers files for offline playback without moving them).

## Offline playback, subtitles, and sync isolation

- Episodes with local or SMB copies display an indicator badge on the Watch (`ResourcePicker`) episode grid and a **Local Ready / SMB** playback card (including saved playback resume progress bar and timestamp) that works across all enabled libraries.
- Right before playback, `MyAnimeDownloadService.buildPlayableMediaSource` refreshes sibling sidecar subtitles (tolerating transient listing errors) and populates `AnimeMediaSource.externalSubtitles`. On Android SAF and Android SMB, `SafStreamServer` and `SmbStreamServer` serve videos over loopback-only (`127.0.0.1`) HTTP Range URLs while tiny subtitle files are copied into a session cache. On Windows and macOS, SMB shares play directly via authenticated UNC paths or NetFS mounts.
- **Playback resume progress:** Synced playback progress uses a synthetic path-free logical identifier (`local://episode/<animeId>/<episode>` or `local://entry/<entryId>`), so local filesystem paths, SAF URIs, and stream tokens never enter `playback_progress.json`, WebDAV sync, backups, or ZIP exports. In parallel, each library's portable SQLite `.myanime_index.db` records optional per-entry resume metadata (`lastPositionMs`, `durationMs`, `lastPlayedAt`, cleared past 95%) that merges by newest `updatedAt` with `playback_progress.json` so resume points follow shared SMB/USB libraries as well as WebDAV sync and are displayed on both `MediaLibraryPage` and `ResourcePicker`.
- **Background library-to-library copy/move & Share/Export progress:** Users can copy (or move after verified copy) single episodes or entire anime groups between any mounted online libraries (for example `Local` → SMB) from `MediaLibraryPage` or `ResourcePicker`. Transfers run serially in the background inside `MyAnimeDownloadService`, keep Android's `DownloadForegroundService` alive, and appear in a collapsible progress tray at the top of `MediaLibraryPage`. Sharing or exporting virtual (SMB / Android SAF) entries displays a live, cancelable caching progress dialog explaining why remote media is being cached before launching the OS share sheet.

## Multi-library portable SQLite DB and synced SMB profiles

- **Multi-library support (`MediaLibraryHub`):** Users can mount a primary local folder, additional local drives/SAF folders, and multiple SMB/NAS shares simultaneously. One writable library (local or SMB) acts as the default target for new downloads, while all enabled libraries feed Watch and the Library tab (ordered with local offline copies ahead of SMB shares).
- **Portable per-library SQLite index DB (`.myanime_index.db`):** Each library stores a normalized SQLite 3 database (`library_meta`, `media_entries`, `media_subtitles` with `ON DELETE CASCADE`, `file_fingerprints`, indexed on `(anime_id, is_extra, episode)`, `release_key`, and `task_id`) inside `<LibraryRoot>/.myanime_index.db`. Live SQLite transactions always execute on the device-local working mirror (`<ApplicationSupportDirectory>/myapps_downloads/index_cache/index_<id>.db`, `PRAGMA journal_mode = DELETE`, closed between commits) and synchronize single-file atomic snapshots via `DownloadFilesystem.writeSidecarBytes` so SMB shares and Android SAF trees never suffer SQLite lock or WAL/SHM corruption.
  - **Automatic JSON → SQLite migration:** Mounting or refreshing any library containing a legacy `<LibraryRoot>/.myanime_index.json` (or local `index_<id>.json`) automatically imports all entries, subtitles, fingerprints, and resume metadata into SQLite, writes `.myanime_index.db`, and removes the obsolete `.json` file only after the `.db` write succeeds. If an older device writes a newer `.myanime_index.json` during a rolling upgrade, its changes are absorbed automatically into `.myanime_index.db`.
  - Opening MyAnime on another device connected to the same SMB share reads `.myanime_index.db` in one file read with zero folder scanning.
  - Incremental scanning compares `(relativePath, sizeBytes, modifiedAtMs)` fingerprints to skip unchanged files and only match new/changed videos.
  - Read-only NAS shares migrate legacy `.myanime_index.json` into the device-local SQLite mirror cache without attempting root writes or deletions.
- **Synced SMB profiles (`media_sources.json`):** Registered as the optional fifth conflict-free LWW sync module in `lib/app/data_modules.dart` (created only when an SMB library is saved). Syncs only non-secret SMB share definitions (`host`, `port`, `share`, `basePath`, `username`, `domain`, `layout`, `readOnly`); SMB passwords stay strictly device-local in `downloads_config.json`, and all tasks, local paths, sessions, portable DBs, and media remain excluded from sync, backups, and ZIP exports.
