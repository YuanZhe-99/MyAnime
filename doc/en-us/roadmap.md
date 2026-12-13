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

## Phase 2 · MyApps-Downloads · later release

Test aria2 task recovery, completed-file playback and subtitles, export and cleanup of managed copies. Keep tasks, paths, sessions and media out of sync, backups and ZIP exports. Verify mobile lifecycle and Windows ARM64 playback separately. Exclude native download binaries from store builds.
