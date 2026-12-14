# Architecture

See the [v2.0.0 roadmap](roadmap.md) for planned resource matching and the later download phase.

P3 shared profile ownership and adapters: [shared-ui.md](shared-ui.md). Existing formats and module order are retained.

P2 uses shared navigation and measured content constraints; see [shared-ui.md](shared-ui.md).

Shared theme and adaptive foundations now come from MyApps-UI; see
[shared-ui.md](shared-ui.md) for ownership, integration and update order.

This page describes the app shell, state management approach, navigation, localization, and the
repository layout, plus the cross-cutting architectural rules from `AGENTS.md`'s "Core
Architecture" section. See [`data-formats.md`](data-formats.md) for the data model and
[`sync.md`](sync.md) for the sync subsystem built on top of this shell.

## App shell

- `lib/main.dart` — app entry point.
- `lib/app/app.dart` — root `MaterialApp`/`App` widget wiring.
- `lib/app/router.dart` — navigation, built on `go_router`. The router uses a `ShellRoute` wrapping
  the navigation tabs — rendered, by default (Settings › General › Navigation position, 1.7.2), as a bottom bar on every window: the compact floating bar of the default Expressive interface style (`_ExpressiveNavBar`, redesigned in 1.7.2; pages draw behind it and leave room with `navBarAwarePadding`) or the classic `NavigationBar` for the Material 3 style; the same setting can move it to a side
  `NavigationRail` (on the left or right) on windows from 600 logical pixels up, or on every window, see [`adaptive-layout.md`](adaptive-layout.md):
  - Home (`/home`, `home_page.dart`)
  - Manage (`/manage`, `management_page.dart`)
  - Stats (`/stats`, `statistics_page.dart`)
  - Kana (`/kana`, `kana_page.dart`) — only while **Settings › General › Kana quick reference** is
    on; off by default since 1.6.0, when `/kana` redirects to `/home` (see
    [`features/kana-reference.md`](features/kana-reference.md))
  - Settings (`/settings`, `settings_page.dart`)

  Non-tab routes (anime detail, anime edit/add, metadata-update review, recommendations,
  duplicate-check) are declared alongside the shell route and pushed on top of it (e.g.
  `/anime/detail/:id`, `/anime/edit`, `/anime/edit/:id`, `/metadata-updates`, `/recommendations`,
  `/duplicate-check`). `/recommendations` (1.6.0) is reached only from the Home app-bar action shown
  while recommendations are on (see
  [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)).
- `lib/app/theme.dart` — the visual system: Google Material 3 (`ThemeData` with `ColorScheme.fromSeed`) in two interface styles since 1.7.1, stock Material 3 and the default Expressive approximation; Android 12+ may override the seed with wallpaper colors through `dynamic_color`.
- `lib/app/flavor.dart` — build flavor logic (see below).

## Build flavors

Flavor logic lives in `lib/app/flavor.dart` and gates which features are reachable depending on
distribution channel:

| Flavor | Dart define | Online search | Distribution |
| --- | --- | --- | --- |
| `full` | `--dart-define=FLAVOR=full` | Enabled | GitHub Releases, sideload builds, direct APK, desktop installers |
| `store` | `--dart-define=FLAVOR=store` | Disabled in store-facing UI | Google Play and App Store builds |

Online anime search must stay hidden from store builds. UI gates use `AppFlavor.isFull` (see
`anime_edit_page.dart`). `AnimeSearchService` itself does **not** enforce flavor gating — it's a
shared utility — so every new store-reachable caller must gate access explicitly. The desktop
local API server (see [`platform-notes.md`](platform-notes.md)) can call
`AnimeSearchService.searchAll()` because it's a desktop-only feature, not a store/mobile surface.
See [`features/multi-source-search.md`](features/multi-source-search.md) for the search sources
themselves.

## State management

State management uses `flutter_riverpod` throughout. Provider and Bloc are not used, and should
not be introduced for normal changes.

## Localization (l10n)

- Supported languages: English, Japanese, Simplified Chinese, Traditional Chinese.
- The ARB template is `lib/l10n/app_en.arb`.
- Generated localization files live under `lib/l10n/`.

## Repository structure

```text
lib/
  main.dart
  app/
    app.dart
    flavor.dart
    router.dart
    theme.dart
  features/
    ai/                       # on-device AI layer (1.6.0)
      services/
        ai_insights_cache.dart  # ai_insights.json, the per-device AI cache (1.6.0)
        genai_backend.dart
        on_device_ai_service.dart
        output_validation.dart
        prompt_templates.dart   # versioned classification prompt (1.6.0)
      widgets/ai_settings_tiles.dart
    anime/
      models/
        anime.dart
        anime_category.dart     # category taxonomy and genre mapping (1.6.0)
      services/
        anime_search_service.dart
        anime_storage.dart
        series_service.dart     # series grouping and curation (1.6.0)
      views/
        home_page.dart
        management_page.dart
        statistics_page.dart
        quarter_picker_dialog.dart
        anime_detail_page.dart
        anime_edit_page.dart
        anime_search_dialog.dart
        category_widgets.dart   # category chips and editor (1.6.0)
        series_widgets.dart     # series card and manage sheet (1.6.0)
    categories/               # automatic categories (1.6.0)
      services/category_service.dart
      widgets/categorize_now_tile.dart
    downloads/                # device-local Phase 2 downloads, multi-library DBs & synced SMB profiles
      models/
        synced_media_sources.dart
      services/
        android_saf_filesystem.dart
        android_smb_filesystem.dart
        aria2_process_manager.dart
        desktop_smb_connector.dart
        download_capability.dart
        download_config.dart
        download_service.dart
        macos_downloads_bridge.dart
        media_sources_merge.dart
        media_sources_store.dart
      views/
        download_settings_page.dart
        download_tasks_page.dart
        downloads_page.dart
        media_library_page.dart
    kana/views/kana_page.dart
    profile/                  # synced display name and avatar (1.7.0)
      models/profile_data.dart
      services/
        profile_merge.dart
        profile_store.dart
      providers/profile_provider.dart
      views/
        profile_avatar.dart
        profile_header.dart
    recommendations/          # recommendations (1.6.0)
      services/
        recommendation_service.dart  # deterministic ranking
        reason_prompt.dart
        ai_reason_service.dart       # optional on-device AI reasons
      views/recommendations_page.dart
    settings/views/
      backup_page.dart
      license_page.dart
      privacy_policy_page.dart
      settings_page.dart
  shared/
    providers/app_settings.dart
    services/
      auto_sync_service.dart
      backup_service.dart
      duplicate_service.dart
      file_open_service.dart
      home_widget_service.dart  # Android/iOS home-screen widgets (MyApps-Widget facade)
      image_service.dart
      import_export_service.dart
      local_api_server.dart
      reminder_service.dart
      share_service.dart
      sync_merge.dart
      sync_progress.dart
      sync_wake_lock.dart
      tray_service.dart
      webdav_service.dart
    utils/
      chinese_convert.dart
      chinese_convert_data.dart
      jst_time.dart
      season_label.dart       # season ordinals, markers, next label (1.6.0)
      status_colors.dart      # completed/dropped colors from the scheme (1.7.0)
    views/webdav_config_page.dart
    widgets/
      duplicate_check_page.dart
      import_bundle_dialog.dart
  l10n/
```

Primary tests (mirroring the structure above where relevant):

- `test/anime_json_test.dart` — unknown JSON preservation and auto-resolved sync merge behavior.
- `test/backup_service_test.dart` — backup format v2 blob dedup, reference-counted blob GC, legacy
  inline-image restore, image-name sanitization, restore validation, corrupt-bundle detection.
- `test/audit_fixes_test.dart` — identical-content conflict suppression and forward-snapped
  episode air dates.
- `test/duplicate_service_test.dart` — duplicate detection (same-id, same-url,
  same-title-season), transitive grouping, and merge semantics.
- `test/bundle_import_test.dart` — `.myanimeitem` v1 backward compatibility, v2 multi-anime bundle
  format, and export personal-data stripping.
- `test/local_archive_ui_test.dart` — Local Archive section rendering, the archived switch, the
  source dropdown, and the archive enum label helpers.
- `test/anime_storage_test.dart` — the serialized write queues: parallel `addOrUpdate` and config setters,
  `updateRecord` from the fresh record, `extraJson` through bundle operations, no leftover temp file (1.6.7).
- `test/local_api_server_test.dart` — the local API's browser-origin policy (1.6.7).
- `test/home_events_test.dart` — the home calendar's airing index against the per-day scan (1.6.7).
- `test/golden/webdav_golden_test.dart` — five request-sequence / on-disk-format goldens (first sync, conflict
  finalize, force upload, backup v2 layout, ZIP entry list); the shared engines' full scenario matrix lives in
  `myapps_data`.
- `test/on_device_ai_test.dart` and `test/ai_settings_tiles_ui_test.dart` — the on-device AI gate,
  status mapping, queue, pacing and output parsing against a fake backend, and the Settings rows per
  platform (1.6.0).
- `test/categories_test.dart` — the category taxonomy and ARB completeness, genre mapping, the
  resolution order, golden prompt strings, fingerprinting, the AI cache load/save/prune, the
  `categories` JSON round trip (including `[]` and unknown ids), the classifier's gates and the
  chips and editor widgets (1.6.0).

`tool/` contains ad hoc scripts (icon generation, search-source validation, the Chinese
conversion-table generator) that are not part of
the release-critical path. The exception is `tool/check_weak_link.sh`, which the iOS and macOS CI
jobs run (see [`ci-cd.md`](ci-cd.md)).

Outside `lib/`, the repo carries two local Dart packages under `packages/`, both path dependencies
in `pubspec.yaml`: `packages/myapps_data`, the shared engine submodule described below, and
`packages/myapps_ai/packages/myapps_ai_platform` (1.6.0), a tracked local Flutter plugin that bridges Apple's
Foundation Models framework on iOS and macOS. The Android counterpart is
`packages/myapps_ai/packages/myapps_ai_platform/android/src/main/kotlin/com/yuanzhe/myapps_ai/GenAiChannel.kt`. See
[`on-device-ai.md`](on-device-ai.md) and [`platform-notes.md`](platform-notes.md).

## Shared package (`myapps_data`)

The WebDAV sync engine, backup engine, ZIP transfer engine, and auto-sync scheduler are **not in this
repo**. They live in the shared `myapps_data` package, embedded at `packages/myapps_data` as a git
submodule and consumed as a pub path dependency. MyAnime, MyDay, and MyDevice all use it, which is
what keeps their wire format, backup format, and lock semantics interoperable.

- **What stays here:** all models, `AnimeStorage`, the `mergeAnimeData` wrapper, the Markdown export,
  and every page.
- **What moved:** the transport, lock lifecycle, merge pipeline, `.sync_base` snapshots, image sync,
  backup bundle and blob store, ZIP allowlist, and sync scheduling.
- **The seam:** [`functions/app/data_modules.md`](functions/app/data_modules.md) declares the
  `StorageAdapter` over `AnimeStorage` plus the `DataModule`s describing `anime_data.json`, since
  1.6.2 `recommendations.json`, since 1.6.5 `playback_progress.json` and since 1.7.0 `profile.json`, in that order (four modules). It is the
  single source of truth for the data-file names and backup module keys.
- **The facades:** `WebDAVService`, `BackupService`, `ImportExportService`, and `AutoSyncService`
  keep their previous public APIs and delegate to the package. Their shapes are deliberately frozen
  so call sites and tests keep working; behavior changes belong in the package.

`.gitmodules` uses the relative URL `../MyApps-DATA.git`, so it resolves against whichever remote a
clone tracks — Gitea clones fetch from Gitea, GitHub clones from GitHub, and no host name is ever
committed. Fresh clones need `git clone --recurse-submodules` or `git submodule update --init`.

## Core architectural rules

These rules apply across the whole codebase and are worth internalizing before reading any single
feature area:

- **State management:** `flutter_riverpod`; no Provider or Bloc for normal changes.
- **Navigation:** `go_router` with a `ShellRoute` and the four or five tabs listed above.
- **Visual system:** Google Material 3 — `ColorScheme.fromSeed` from one seed color (`AppTheme.seedColor`), in two interface styles since 1.7.1 (stock Material 3, or the default **Expressive**, a theme-level approximation with rounder shapes, bolder titles and the compact floating navigation bar; same colors in both), plus `dynamic_color` wallpaper colors on Android 12+ only (since 1.7.0; `flex_color_scheme` was removed). See [`functions/app/theme.md`](functions/app/theme.md).
- **Responsive layout:** one shared rule decides when the UI may split into panes or columns, and
  how many columns a list gets; a second, width-only rule says when a window is wide enough for navigation to sit at the
  side or along the bottom. Both live in `shared/utils/adaptive_layout.dart` and are derived in
  [`adaptive-layout.md`](adaptive-layout.md). **Do not add a new inline width breakpoint** — as of
  1.5.4 there is not a single one left in `lib/`. Measure capacity against `shellContentWidth`,
  never the raw screen width, because the navigation rail is not the page's to spend.
- **File I/O:** should go through `AnimeStorage.getAppDir()` so custom storage paths (see
  `storage_config.json` in [`data-formats.md`](data-formats.md)) work consistently.
- **JSON formatting:** output is pretty-printed with `JsonEncoder.withIndent('  ')` everywhere data
  is written to disk — this matters for sync, since it lets an unchanged file hit a raw-equality
  fast path (see [`sync.md`](sync.md)).
- **Timestamps:** the anime model's timestamps use UTC, usually `DateTime.now().toUtc()`.
  Local-time `modifiedAt` values would break sync conflict detection, since three-way merge
  compares `modifiedAt` across devices in different timezones.
- **Calendar/airing logic:** JST-aware, through `shared/utils/jst_time.dart`. Reminder time
  comparison, by contrast, uses local system time, not JST — see
  [`features/reminders.md`](features/reminders.md).
- **Unknown JSON fields:** preserved via the `extraJson` pattern (see
  [`data-formats.md`](data-formats.md)) so older app versions don't delete newer fields during
  normal saves, imports, or sync merges.


## Episode playback (1.6.4)

Full-build watch actions use a shared episode-directory route and native-player route. Episode mapping is pure and source-bound; media credentials are session-only. The local Windows media library override disables x64 binaries on ARM64, which uses WebView playback. The Anime1.me provider was removed in 1.9.9 after the site shut down; the generic episode-mapping layer, native player, controls, and synced playback progress remain for future sources.

Since 1.6.5 the native route draws the app's own controls over media_kit's video (`anime_player_controls.dart`) and records a synced resume point through `PlaybackProgressService` into `playback_progress.json`, the third registered data module. Passing 95% of an episode marks it watched. The episode-directory route follows the shared split rule on foldables and wide windows.

AI source routing and WebDAV device consent: see [shared-ai.md](shared-ai.md) and [sync.md](sync.md).

Home-screen widget transport (MyApps-Widget, 1.9.5): see [shared-widget.md](shared-widget.md).

## Anime Garden · 2.0.0

Full builds open Anime Garden from anime details and look up Bangumi IDs, aliases and seasons. The source picker is independent of the single-link player. Optional `resource:animeGarden` extensions on each anime carry confirmed bindings, numbering offsets, preferences and a bounded first page of metadata. They inherit record-level conflict prompts, WebDAV, backup and ZIP behavior. Cached results expire after one hour and refresh on demand. Store builds preserve data and disable access and requests.

Each source implements `ResourceAdapter` and registers a factory in `resourceSources`. Adapters own transport, authentication, matching, pagination and link validation. Bindings and caches are isolated by `resource:<source key>`.

## 2.0.1 · Auto Fetch

MyApps-Resources owns five metadata adapters, title matching and automatic task ranking. MyAnime owns connectivity, conversion, review and persistence. Foreground tasks prioritize missing fields and time waiting. Each anime has a 30-minute cooldown. Rolling limits are 12 tasks per 15 minutes and 48 per 24 hours. One task can contact multiple sources. Refresh, discovery and resource attempts have independent clocks. Force scan bypasses automatic budgets, freshness and backoff while preserving pacing and review. Resource updates are opt-in and inherit network policy. Cache-only writes preserve anime timestamps.
