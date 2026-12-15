# MyAnime!!!!! Documentation (Concepts)

**MyAnime!!!!!** (five exclamation marks in every user-facing name — app title, installer
metadata, macOS bundle name, iOS display name, and window titles) is a privacy-first anime
tracking app. It combines a JST-aware calendar, seasonal quarter and series management, series
linking, statistics and ranking, automatic categories and recommendations (with optional system,
local, or online AI), unified multi-source anime search and background updates, pluggable episode
resource discovery (Anime Garden), native offline playback with subtitles and synced/portable
resume, Phase 2 downloads and multi-library SMB/NAS management (Windows, macOS, and Android `full`
builds), daily reminders, Android/iOS home-screen widgets, synced user profiles, share/export
flows, WebDAV sync, local backup, a desktop local API server, tray behavior, launch-at-startup,
and an optional kana quick-reference module (off by default since 1.6.0).

- **Author / package id:** `yuanzhe`, `com.yuanzhe.my_anime`
- **License:** GPL-3.0
- **Platforms:** Windows, Android, iOS, macOS (Linux project files exist and some desktop services
  have Linux branches, but Linux is not a primary release target; Web is not targeted)
- **Framework:** Flutter, Dart SDK `^3.11.3`; CI uses Flutter `3.44.2`

This tree holds **concept** documentation — architecture, data formats, algorithms, and worked
examples — written for humans and agents who need to understand *why* the app behaves the way it
does. Function-by-function API documentation lives separately under
[`functions/`](functions/) (indexed in [`functions/INDEX.md`](functions/INDEX.md)) and translation
rules live in [`translation-guide.md`](translation-guide.md).

**These docs are the authoritative description of the code.** The repository's `AGENTS.md` is
deliberately limited to instructions for agents — workflow, authoring rules, the behavior contract,
and the release process — and points here for everything else. When code changes, these pages are
updated first; when docs and code disagree, verify against the code and then fix the page.

Shared engines and foundations live in six sibling git submodules under `packages/`:

- `packages/myapps_data` — shared WebDAV sync, backup, and ZIP engines (documented at
  `packages/myapps_data/doc/en-us/`).
- `packages/myapps_ui` — shared Material 3 / Expressive theme, adaptive layout, navigation shell,
  and synced profile library (`shared-ui.md`).
- `packages/myapps_ai` — shared system/local (`llama.cpp`) / online AI runtime and UI
  (`shared-ai.md`).
- `packages/myapps_widget` — shared home-screen widget envelope transport (`shared-widget.md`).
- `packages/myapps_resources` — provider-independent metadata aggregation, candidate merging,
  episode resource adapters (Anime Garden), and auto-fetch planning (`packages/myapps_resources/README.md`).
- `packages/myapps_downloads` — pure-Dart `aria2` JSON-RPC / HTTP(S) download manager,
  configurable directory organization, manual-copy matcher, portable `.myanime_index.db` SQLite DB, and
  multi-library hub (`packages/myapps_downloads/README.md`).

## Contents

### Core concepts

- [`architecture.md`](architecture.md) — app shell, state management, navigation, l10n, repository
  layout, shared submodules, and the core architectural rules the whole codebase follows.
- [`adaptive-layout.md`](adaptive-layout.md) — the app-wide split-pane, multi-column, and
  navigation-rail rules for phones, foldables, tablets, and desktops.
- [`data-formats.md`](data-formats.md) — the `Anime` model's fields, on-disk JSON formats, and the
  full persisted-data inventory (what's synced, what's device-local).
- [`sync.md`](sync.md) — the WebDAV sync algorithm end to end: locking, download, three-way merge,
  conflict handling, retries, heartbeats, image sync, auto-sync triggers, and all five registered
  modules (`anime_data.json`, `recommendations.json`, `playback_progress.json`, `profile.json`,
  and optional `media_sources.json`).
- [`backup-restore.md`](backup-restore.md) — local backup format v2 (content-addressed image
  blobs, GC, retention), restore safety rules, and ZIP/Markdown import-export.
- [`platform-notes.md`](platform-notes.md) — Windows/macOS/iOS/Android platform caveats, Phase 2
  storage/aria2c notes, and the desktop local API server, tray, and launch-at-startup behavior.
- [`on-device-ai.md`](on-device-ai.md) — on-device AI platform facts (Android AICore, Apple
  Foundation Models), the policy, the code layout, weak linking, and the device checklist.
- [`shared-ui.md`](shared-ui.md) — MyApps-UI ownership (theme, adaptive layout, navigation shell,
  settings widgets, and shared profile).
- [`shared-ai.md`](shared-ai.md) — MyApps-AI ownership (system AI, local GGUF models, online
  sources, and privacy gates).
- [`shared-widget.md`](shared-widget.md) — MyApps-Widget ownership and envelope transport.
- [`ci-cd.md`](ci-cd.md) — CI jobs and workflow caveats, the build/verify command set, `tool/`
  scripts, and fresh-clone (submodule) steps.
- [`roadmap.md`](roadmap.md) — MyAnime v2 roadmap covering Phase 1 (`MyApps-Resources`), unified
  matching/Watch, and Phase 2 (`MyApps-Downloads`) delivery and remaining live-device checks.
- [`version-history.md`](version-history.md) — release-by-release summary. Worth checking before
  changing a behavior that looks odd; several entries record deliberate safety fixes.

### Feature areas

- [`features/anime-tracking.md`](features/anime-tracking.md) — the `Anime` model and quarter
  placement/tracking logic.
- [`features/series-linking.md`](features/series-linking.md) — series linking (1.6.0): automatic
  grouping of a work's seasons, manual curation, the series card and the `seriesLink` field.
- [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md) — automatic
  categories (1.6.0): the taxonomy, genre mapping, on-device AI gap-filling, the `categories` field
  and the `ai_insights.json` cache; recommendations (1.6.0): deterministic ranking from the library,
  optional AI reasons, and the synced *Not interested* trash.
- [`features/home-management-statistics.md`](features/home-management-statistics.md) — the Home,
  Manage, and Stats tabs (including series view, AI insight cards, and Downloads / Media Library
  entry points).
- [`features/kana-reference.md`](features/kana-reference.md) — the UI-only kana quick-reference
  module, off by default since 1.6.0.
- [`features/profile.md`](features/profile.md) — the synced profile (1.7.0): display name and avatar, where they appear, editing, avatar processing, and sync.
- [`features/multi-source-search.md`](features/multi-source-search.md) — multi-source anime
  search, dedup, fuzzy matching, unified candidate merging, and flavor gating.
- [`features/metadata-auto-update.md`](features/metadata-auto-update.md) — background metadata
  refresh/discovery queues, opt-in resource auto-fetch, rate limits, network policy, and update
  review proposals.
- [`features/watch-url-lookup.md`](features/watch-url-lookup.md) — episode playback, mapping,
  native player controls, embedded/external subtitles, synced + portable playback resume, and
  `ResourcePicker` watch integration (Anime1.me removed in 1.9.9).
- [`features/downloads.md`](features/downloads.md) — Phase 2 downloads, two-stage organization,
  bundled Android / isolated desktop `aria2c`, multi-library local/SAF/SMB support, portable SQLite
  `.myanime_index.db` DB (auto-migrating legacy `.myanime_index.json`), background library copy/move, manual-copy auto-matching, and
  password-free `media_sources.json` sync.
- [`features/share-and-import.md`](features/share-and-import.md) — share/export flows and
  `.myanimeitem` file import/export.
- [`features/duplicate-detection.md`](features/duplicate-detection.md) — duplicate grouping and
  merge logic.
- [`features/reminders.md`](features/reminders.md) — mobile/desktop reminder notification
  scheduling.
- [`features/home-screen-widgets.md`](features/home-screen-widgets.md) — the Android/iOS "Up next"
  widgets (2×2 and the 2×1 strip): what they show, the snapshot format, and native refresh.

### Algorithms

- [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md) — a deep dive on the generic
  `mergeRecords<T>` engine that backs WebDAV sync.

### Worked examples

- [`examples/sync-walkthrough.md`](examples/sync-walkthrough.md) — a concrete two-device sync
  scenario, from auto-resolve through to a manual conflict resolution.
- [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md) — a concrete
  backup/corruption/restore scenario, including the WebDAV auto-sync interplay.

## Related trees

- [`functions/INDEX.md`](functions/INDEX.md) — per-source-file Function Explanation Layer pages
  (Tier A/B declaration tables mirroring `lib/`).
- [`../zh-cn/README.md`](../zh-cn/README.md) — Simplified Chinese mirror of this documentation
  tree, kept in 1:1 structural parity per [`translation-guide.md`](translation-guide.md).
