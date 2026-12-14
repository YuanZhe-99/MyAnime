# MyAnime v2.0.0 roadmap

Baseline `1.9.10+96` (`aab867d`). Both shared packages start as independent Dart libraries. Cross-platform release checks remain open.

## Phase 1 · MyApps-Resources · v2.0.0

- [x] P1.1 — Use Dart HTTP with the [official API](https://animes.garden/openapi.json). Validate paginated responses, timeouts, invalid data and bounded 429 retry.
- [x] P1.2 — Prefer confirmed bindings, then Bangumi ID, multilingual aliases and season dates. Ask before accepting ambiguous matches. Test identical titles across seasons.
- [x] P1.3 — Map releases in MyApps-Resources without changing episode IDs. Test `[03v2]`, `S02E03`, confirmed offsets, ranges, gaps, fractional episodes and extras. Exclude PV/NCOP/NCED. Deduplicate only reliable normalized InfoHashes.
- [x] P1.4 — In full builds, use ResourcePicker for source selection, team/language/quality filters, size sorting and opening resource pages. Preferences affect ranking only. No streaming or download dependency.
- [ ] P1.5 — Test old data, two-device binding conflicts, bounded cache expiry and refresh, backup and restore. Review the data format before registering sync changes in `lib/app/data_modules.dart`. Verify store routes, deep links and background tasks cannot query resources on Windows, macOS, Android or iOS.

Live sample on 2026-12-13 — `GET https://api.animes.garden/resources?page=1&pageSize=2` returned `status`, `resources`, `pagination` and `filter`. The first item had `subjectId` but lacked `metadata`. `subject=630160&page=2&pageSize=2` returned two matching IDs and `pagination.complete=false`. A final page reported `complete=true`. Provider rate limits may vary.

Android 16 (Pixel 9a emulator) verified automatic lookup, manual binding, per-episode counts, team filtering, saved preferences, corrections and cache writes. Windows host tests cover the adapter switch, offline expiry, sync conflicts, backup restore and store gating. Native Apple builds and live multi-device WebDAV remain unverified.

## 2.0.1 · Unified Search, Matching, Watch & Phase 2 Seams

Home and details share `openAnimeWatch` on the root navigator. Full builds present a decluttered Watch screen (compact source + custom HTTP(S) chip, full-width equal-column episode grid that collapses series above 24 episodes, narrower foldable left pane, copyable BEP-9 magnet links via `ResourceAdapter.downloadTarget`) and delegate binding, multi-select provider matching, custom `watchUrl` clearing (`AnimeEpisodeService.editWatchPage`) and the interactive `Get / Real` alignment slider (`EpisodeOffsetAligner`, with previous-season auto-offset) to the unified full-screen `AnimeMatchPage`. `AnimeMatchPage` merges high-confidence cross-source search hits (`MetadataClient.mergeResults`) into one card per anime and fuses consensus/divergent field picking, cover gallery and inline manual entry with multi-provider resource binding. Mixed continuous and explicit season-relative (`SxxExx`) numbering coexist seamlessly. Store builds skip online search and resource adapters, opening only valid custom links while ignoring retired `anime1.me` hosts.

## Phase 2 · MyApps-Downloads

- [x] Pre-Phase-2 magnet target seam: `Release.magnetUri` and `ResourceAdapter.downloadTarget` expose canonical tracker-free BEP-9 magnet URIs (and future direct HTTP media targets) without writing private tracker tokens to synced cache.
- [x] Pre-Phase-2 player subtitle seam: `AnimeMediaSource.externalSubtitles`, `AnimeSubtitleTrack`, `MediaKitAnimePlayer`, `AnimePlayerControls` and `AnimePlayerPage` support switching embedded MKV/MP4 subtitle tracks and loading external `.ass`/`.ssa`/`.srt`/`.vtt` files.
- [x] Core `MyApps-Downloads` package (`packages/myapps_downloads`): aria2 JSON-RPC 2.0 client with magnet `followedBy` GID chaining and restart recovery, resumable pure-Dart HTTP(S) downloader, configurable `Year/Quarter/Anime/Episode` directory templates (`QuarterFormat` × `EpisodeLayout`), automatic sidecar subtitle discovery, manual-copy auto-matching and organization (`matchLocalMediaFiles`), portable per-library incremental index DB (`.myanime_index.json`), multi-library hub (`MediaLibraryHub`), export, and managed-copy cleanup.
- [x] Platform integration (Windows, macOS, Android `full` builds; iOS deferred, `store` excluded): multi-library support (primary local + extra local folders + multiple SMB/NAS shares with password-free sync via `media_sources.json`), macOS security-scoped folder bookmarks & NetFS SMB mounting, Windows UNC SMB & ARM64 external-player fallback for local files, Android SAF (`ACTION_OPEN_DOCUMENT_TREE`, hinting `Movies/`), Android `smbj` SMB2/SMB3 with loopback HTTP Range streaming (`SafStreamServer` / `SmbStreamServer`) and `DownloadForegroundService`, path-free `local://` synced progress keys, Gradle `libaria2c.so` store-flavor exclusion plus `tool/check_store_no_aria2.sh`.

See [`features/downloads.md`](features/downloads.md). Native macOS bookmark runtime checks and live multi-device WebDAV sync remain unverified in this Windows environment.
