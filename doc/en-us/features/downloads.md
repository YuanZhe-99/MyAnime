# Downloads, Multi-Library Media & Auto-Organization

MyAnime!!!!! provides device-local episode downloading, two-stage directory organization, offline playback with automatic sidecar subtitles, multi-library local/SAF/SMB management, and manual-copy auto-matching. The core engine lives in `packages/myapps_downloads` (`MyApps-Downloads`), while `lib/features/downloads/` supplies platform bridges, background transfer queues, and UI (see [`../functions/INDEX.md`](../functions/INDEX.md)).

## Platform and build-flavor scope

| Platform / Flavor | Support | Implementation Notes |
|---|---|---|
| **Windows (`full`)** | Supported | Native folder picker and authenticated UNC SMB shares (`SmbConnector`). Auto-discovers `aria2c.exe` (app-private `myapps_downloads/bin/`, WinGet, Scoop, Chocolatey, `PATH`, or custom path) and offers one-tap SHA-256-verified app-private installation (`DesktopAria2Installer`) or `winget install aria2.aria2`. Native `media_kit` playback on x64; ARM64 opens local/SMB files in the system media player. |
| **macOS (`full`)** | Supported | App Sandbox security-scoped folder bookmarks (`AppDelegate.swift`) and `NetFS` SMB mounts. Auto-discovers app-private `myapps_downloads/bin/aria2c`, Homebrew/`PATH`, or custom path, offering one-tap app-private sandbox installation alongside `brew install aria2` guidance. |
| **Android (`full`)** | Supported | Bundles PIE, 16 KB page-aligned `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) built via `tool/build_android_aria2.sh` with exported system CA certificates (`android_cacerts.pem`), persistable SAF trees, `smbj` SMB2/SMB3 shares, loopback HTTP Range streaming (`SafStreamServer` / `SmbStreamServer`), and `DownloadForegroundService`. |
| **iOS (`full` & `store`)** | Disabled | `DownloadCapability.isSupported` returns `false`; no download UI or binaries are included. |
| **Any `store` build** | Excluded | Hidden at runtime (`AppFlavor.isFull`) and stripped from packaging (`android/app/build.gradle.kts` excludes `**/libaria2c.so`, enforced in CI by `tool/check_store_no_aria2.sh`). |

## Two-stage staging and directory templates

Active downloads never write partial `.aria2` or `.part` files directly into media libraries:

1. **Private staging**: Downloads write to `<ApplicationSupportDirectory>/myapps_downloads/staging/<taskId>/`.
2. **Verified finalize & local-first SMB routing**: On completion, `DownloadManager` filters out control/promo artifacts (`.aria2`, `.part`, `.importing`, `.torrent`, `PV`, `NCOP`, `NCED`), pairs sidecar subtitles (`.ass`, `.ssa`, `.srt`, `.vtt`, `.sub`), copies media to the destination via hidden `.<name>.<ts>.importing` temporary files, verifies final byte lengths and index publication (`onEntryOrganized`), and removes staged files only after publication succeeds. When the default target library is an **SMB** share, completed downloads always land in `local_default` first for immediate offline availability and automatically enqueue a verified background move (`deleteSourceAfterCopy: true`) to SMB.

Users configure folder layouts in **Settings › Downloads & Organization** with a live path preview (`Unsorted` fallback for undated titles; OS-illegal characters and Windows reserved device names sanitized automatically):

| Setting | Options | Example |
|---|---|---|
| `quarterFormat` | `yearSlashQ`, `yearQ`, `yearSlashMonth`, `none` | `2026/Q1`, `2026Q1`, `2026/01`, or omitted |
| `episodeLayout` | `episodeFolder`, `flatPrefixed`, `flatOriginal` | `E03/[Sub] Ep03.mkv`, `E03 - [Sub] Ep03.mkv`, or `[Sub] Ep03.mkv` |
| `includeSeasonSubfolder` | `true` / `false` | Optional `Season 2` subfolder for multi-season series |

## Download engines and crash recovery

- **Managed local `aria2c`**: Launches lazily on `127.0.0.1` with an ephemeral port, per-session random RPC secret, and persistent `aria2.session`. Supports global download/upload speed caps, BitTorrent seeding time/ratio presets, peer limits, and one-tap tracker updates (`ngosang/trackerslist`, applied live via `aria2.changeGlobalOption`).
- **Remote `aria2` JSON-RPC**: Connects to an external PC/NAS `aria2` endpoint (credentials kept device-local in `downloads_config.json`).
- **Resumable HTTP(S)**: Pure-Dart `HttpDownloadBackend` validating `Content-Range` and total length and sending `If-Range` validators (`*.validator.part` in staging) when resuming partial segments.
- **Magnet `followedBy` & reconciliation**: Tracks magnet metadata GIDs to payload GIDs and reconciles persisted tasks on startup or foreground resume. Retrying (`resume()`) or reconciling tasks with already-completed staging media re-runs organization directly without re-downloading, while `cleanupOrphanStaging()` preserves `failed` task staging folders and active transfer scratch directories.

## Management UI and manual-copy auto-matching

**Manage** provides dedicated top-bar shortcuts to **Download Tasks** (`/downloads`, featuring one-tap **Clear completed** list cleanup that keeps downloaded files intact) and **Media Library** (`/media-library`, default-collapsed anime groups sortable by **Title**, **Recently added**, or device-local drag-and-drop **Custom order**), both leading with localized season+episode headlines (`media_display_label.dart`) above raw filenames:

- **Incremental scan & organize (`matchLocalMediaFiles`)**: Scans a mounted library or external folder using `(relativePath, sizeBytes, modifiedAtMs)` fingerprints to skip unchanged files, strips release noise (`1080p`, `HEVC`, CRC32, fansub tags), scores tokens against library titles, aliases, season ordinals, and resource offsets, pairs sibling subtitles, previews confidence (`Matched`, `Review`, `Unmatched`) with inline overrides, and offers **Organize & Move** or **Link in place**.

## Offline playback, subtitles, and background library transfers

- **Offline & SMB playback**: Mounted episodes surface a badge on Watch (`ResourcePicker`) and a **Local Ready / SMB** card. `buildPlayableMediaSource` refreshes sibling sidecar subtitles right before opening `AnimePlayerPage`. Synced resume points use path-free `local://` keys in `playback_progress.json` and merge by newest `updatedAt` with per-entry resume fields stored inside each library's portable `.myanime_index.db`.
- **Background library-to-library copy/move**: Users can copy or move episodes or whole anime groups between online writable libraries (persisted device-locally in `library_transfers.json`, displayed in the collapsible `LibraryTransferTray` on both Media Library and Download Tasks, and keeping Android's `DownloadForegroundService` active). Interrupted transfers restore as `failed` for one-tap **Retry** (which auto-reconnects offline SMB shares and carries updated playback progress). Destination writes clean stale `.importing` files and unindexed `pendingTargetPaths` remnants (probing the remote index read-only first so files published by another device are never touched) and delete move sources only after verifying both destination byte length and index publication.
- **Virtual media share/export**: Sharing or exporting Android SAF or SMB files displays a live, cancelable caching progress dialog before opening the system share sheet.

## Multi-library portable SQLite DB, lock recovery, and synced SMB profiles

- **Portable `.myanime_index.db`**: `MediaLibraryHub` maintains a normalized single-file SQLite 3 database (`library_meta` with `uuid` and `revision`, `media_entries`, cascading `media_subtitles`, `file_fingerprints`) at `<LibraryRoot>/.myanime_index.db`. Live SQLite queries execute on a root-scoped local mirror (`index_cache/`, `PRAGMA journal_mode = DELETE`) and publish atomically via sidecar bytes so NAS shares and SAF trees never suffer SQLite WAL/SHM corruption, while any second device mounting the same SMB share recognizes the entire library in one read. Legacy `.myanime_index.json` files migrate automatically to `.myanime_index.db` on mount (degrading gracefully to the local mirror on read-only shares).
- **Index writer lock (`.myanime_index.lock`) & safe deletion**: Local and SMB writers coordinate concurrent updates with `.myanime_index.lock` carrying JSON lease metadata (`token` + UTC `createdAt`, 60-second TTL), re-read and merge the latest index before publishing, confirm lock ownership prior to writing `.myanime_index.db`, and verify owner tokens with up to 3 deletion retries on release. Abandoned locks past the 60 s TTL (including legacy 0-byte locks via `indexLockModifiedAt`, defending against future-skewed NAS clocks) are re-verified after brief jitter and reclaimed automatically. `MediaLibraryHub.deleteEntry()` persists `.myanime_index.db` **before** deleting backing video/subtitle files and rolls back in-memory removal if root persistence fails (`LibraryIndexDb.lastSaveError`).
- **Password-free SMB profile sync (`media_sources.json`)**: Registered as the optional fifth sync module in `lib/app/data_modules.dart`, syncing non-secret SMB share definitions (`host`, `port`, `share`, `basePath`, `username`, `domain`, `layout`, `readOnly`) via conflict-free LWW merge while keeping SMB passwords, download queues, local paths, and `.myanime_index.db` files strictly device-local.
