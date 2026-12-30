# Architecture

After the user enables [WebDAV v2](sync.md), `animeWorkspace` owns registered reads and writes, images, backups and transfers. Existing model codecs validate data and the worker persists record changes and pending state together. The original file storage rules below apply to installations that have not switched.

This document specifies the application shell, build flavors, state management, localization, repository layout, shared submodules, and cross-cutting invariants of **MyAnime!!!!!**. For the persisted data schemas see [`data-formats.md`](data-formats.md), and for the WebDAV synchronization pipeline see [`sync.md`](sync.md).

## App shell

- `lib/main.dart` — Application bootstrap: desktop window and system tray initialization, daily reminder scheduling, WebDAV auto-sync startup, home-screen widget refresh wiring, and (`full` flavor only) background metadata updater startup.
- `lib/app/app.dart` — Root `MyAnimeApp` widget wrapping `MaterialApp.router` inside `DynamicColorBuilder`, custom desktop scroll drag devices (mouse, trackpad, touch), theme, and localization delegates.
- `lib/app/router.dart` — Declarative routing built on `go_router`. A `ShellRoute` hosts the primary navigation tabs inside `ShellScaffold`:
  - **Home** (`/home`, `home_page.dart`)
  - **Manage** (`/manage`, `management_page.dart`)
  - **Stats** (`/stats`, `statistics_page.dart`)
  - **Kana** (`/kana`, `kana_page.dart`) — Active only while **Settings › General › Kana quick reference** is enabled; otherwise `/kana` redirects to `/home` (see [`features/kana-reference.md`](features/kana-reference.md)).
  - **Settings** (`/settings`, `settings_page.dart`)

  Full-window routes pushed alongside the shell handle anime details (`/anime/detail/:id`), adding or matching anime (`/anime/edit`, `/anime/edit/:id` — opening `AnimeMatchPage` in `full` builds and `AnimeEditPage` in `store` builds), metadata update review (`/metadata-updates`), recommendations and recommendation trash (`/recommendations`, `/recommendations/trash`), duplicate detection (`/duplicate-check`), and (`full` builds on Windows, macOS, and Android) download tasks (`/downloads`) and media libraries (`/media-library`, redirecting to `/home` whenever `DownloadCapability.isSupported` is false).
- `lib/app/theme.dart` — Material 3 theme facade delegating to `myapps_ui` with deep-purple seed `0xFF673AB7`, supporting both the default **Expressive** style (rounder corners, morphing buttons, emphasized headings, compact floating navigation bar) and classic **Material 3**, plus Android 12+ Material You wallpaper colors.
- `lib/app/flavor.dart` — Compile-time build flavor selector (`AppFlavor`).
- `lib/app/data_modules.dart` — Single source of truth registering synced and backed-up `DataModule` descriptors over `AnimeStorage`.

## Build flavors

`lib/app/flavor.dart` controls feature reachability by distribution channel:

| Flavor | Dart define | Online search, episode resources & downloads | Distribution |
| --- | --- | --- | --- |
| `full` | `--dart-define=FLAVOR=full` (default) | Enabled (downloads on Windows, macOS, Android; iOS excluded) | GitHub Releases, desktop installers, direct APK, sideload IPA |
| `store` | `--dart-define=FLAVOR=store` | Disabled in UI; native `libaria2c.so` excluded from packaging | Google Play and App Store builds |

Online anime search, episode resource adapters, and download/library management must never be reachable from `store` builds. Store-reachable callers gate explicitly on `AppFlavor.isFull` (and `DownloadCapability.isSupported` for downloads). Lower-level utilities such as `AnimeSearchService` and `MetadataUpdateService` are flavor-agnostic by design so desktop-only surfaces like `LocalApiServer` can call them directly. See [`features/multi-source-search.md`](features/multi-source-search.md) and [`features/downloads.md`](features/downloads.md).

## State management and localization

- **State management**: `flutter_riverpod` throughout. Do not introduce `provider` or `bloc` for application state.
- **Localization (`lib/l10n/`)**: Four supported UI locales — English (`app_en.arb`, authoritative template), Simplified Chinese (`app_zh.arb`), Traditional Chinese (`app_zh_TW.arb`), and Japanese (`app_ja.arb`), compiled via `flutter gen-l10n`.

## Repository structure

```text
lib/
  main.dart
  app/                        # MyAnimeApp, AppFlavor, GoRouter, AppTheme, DataModule registry
  features/
    ai/                       # System AI, local llama.cpp & online AI routing, caches, settings UI
    anime/
      models/                 # Anime, AnimeCategory, AnimeEpisode, PlaybackProgress, MetadataUpdate
      services/               # AnimeStorage, AnimeSearchService, MetadataUpdateService, SeriesIndex, playback
      views/                  # Home, Manage, Stats, Detail, Match/Edit, Watch ResourcePicker, native player
    categories/               # Deterministic + optional AI category resolution and CategorizeNowTile
    downloads/                # aria2c lifecycle, desktop installer, SAF/SMB/bookmark bridges, library UI
    kana/                     # Optional hiragana/katakana quick-reference page
    profile/                  # App storage, picker, and Riverpod adapters over myapps_profile
    recommendations/          # Deterministic ranking, AI pitch prompts, sequel fetcher, synced trash & pins
    settings/                 # Settings hub, Backup & Restore, Widget preview/scale, Privacy & License pages
  shared/
    providers/                # Device-local AppSettings & AppSettingsNotifier
    services/                 # WebDAV/Backup/ZIP/AutoSync/Widget facades, Share, Import, Reminders, Tray, API
    utils/                    # Adaptive layout math, JST clock, OpenCC conversion, season ordinals, colors
    views/                    # WebDAVConfigPage
    widgets/                  # ShellScaffold, adaptive tile rows, action sheets, duplicate check, import flow
  l10n/                       # ARB catalogs and generated localizations
packages/
  myapps_data/                # Submodule: WebDAV sync, v2 backup & blob GC, ZIP transfer, auto-sync engines
  myapps_ui/                  # Submodule: Material 3 / Expressive theme, adaptive layout, navigation, profile
  myapps_ai/                  # Submodule: Android AICore / Apple Foundation Models, llama.cpp, online sources
  myapps_widget/              # Submodule: Android & iOS home-screen widget envelope bridge and preview UI
  myapps_resources/           # Submodule: five metadata adapters, candidate merging, Anime Garden resource adapter
  myapps_downloads/           # Submodule: aria2 RPC, HTTP resume, template organizer, .myanime_index.db hub
  flutter_inappwebview_macos/ # Vendored macOS WebView override (Xcode 26.6 protocol availability fix)
  media_kit_libs_windows_video/ # Vendored Windows media_kit override (x64 libmpv + native ARM64 stub)
test/                         # Unit, widget, layout, and WebDAV/backup golden test suites
tool/                         # check_docs.dart, OpenCC generator, icon generators, CI weak-link & aria2 checks
```

See [`functions/INDEX.md`](functions/INDEX.md) for the complete module-by-module directory and primary entry declarations.

## Shared submodules and service facades

All six shared `MyApps-*` libraries are embedded under `packages/` as Git submodules using relative URLs (`../MyApps-*.git` in `.gitmodules`), resolving automatically against whichever remote (`origin` or `github`) a clone tracks without hardcoding hostnames. Fresh clones require `git clone --recurse-submodules` or `git submodule update --init --recursive`.

- **`myapps_data`** owns the WebDAV wire transport, `.lock` lifecycle and heartbeats, transaction journal, `.sync_base/` snapshots, three-way merge engine, content-addressed v2 backup store, allowlisted ZIP transfer, and auto-sync scheduler. MyAnime registers five ordered modules in `lib/app/data_modules.dart`:
  1. `anime_data.json` (core anime library)
  2. `recommendations.json` (synced recommendation trash, pins, Related cards, and missing-sequel metadata)
  3. `playback_progress.json` (in-app playback resume points)
  4. `profile.json` (synced display name and circular avatar reference)
  5. `media_sources.json` (optional password-free SMB server profiles)
- **Frozen app facades**: `WebDAVService`, `BackupService`, `ImportExportService`, `AutoSyncService`, and `HomeWidgetService` preserve stable public APIs for app call sites and tests while delegating engine logic to the shared packages. Shared behavior changes belong in the owning submodule, published and tagged on both remotes before advancing the submodule pointer here.
- For UI, AI, and widget ownership boundaries, see [`shared-ui.md`](shared-ui.md), [`shared-ai.md`](shared-ai.md), and [`shared-widget.md`](shared-widget.md).

## Core architectural rules

- **Single adaptive layout authority**: Split-pane decisions, navigation rail thresholds, and multi-column capacities go exclusively through `lib/shared/utils/adaptive_layout.dart` (see [`adaptive-layout.md`](adaptive-layout.md)). Never introduce ad-hoc inline width breakpoints in views, and measure column capacity against `shellContentWidth` (or `LayoutBuilder` inside nested panes) rather than raw screen width.
- **Storage root indirection**: Route app data file I/O through `AnimeStorage.getAppDir()` so custom desktop storage paths migrate and operate transparently. Device-local large artifacts (`ai_models/`, `myapps_downloads/`, `<LibraryRoot>/.myanime_index.db`) live outside registered sync/backup modules by design.
- **Pretty-printed JSON**: Format all persisted JSON with `JsonEncoder.withIndent('  ')` so unchanged merged files match local bytes and take the raw-equality fast path during WebDAV sync.
- **UTC timestamps for cross-device state**: Always store `modifiedAt` and sync module timestamps in UTC (`DateTime.now().toUtc()`). Background cache refreshes (`patchExternalMeta`, `patchSeasonLabels`, resource cache refreshes) must preserve existing `modifiedAt` values so cached public data never resurrects deleted records or triggers false edit conflicts.
- **JST broadcast math vs. local reminder clock**: Broadcast dates and late-night `25:00` slots are computed in Japan Standard Time (`lib/shared/utils/jst_time.dart`), whereas daily notification triggers compare against the device's local timezone (`flutter_timezone`).
- **Forward-compatible JSON (`extraJson`)**: Every persisted model preserves unrecognized JSON keys (and unparseable typed values) in `extraJson` across load, edit, merge, and save so older builds never strip fields written by newer builds.
