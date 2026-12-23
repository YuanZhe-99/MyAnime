# MyAnime!!!!! Documentation

**MyAnime!!!!!** (spelled with five exclamation marks in all user-facing titles, bundle names, and installers) is a privacy-first anime tracking, playback, and media-library management app for **Windows, macOS, Android, and iOS**, built with Flutter.

`doc/en-us/` is the authoritative English specification and `doc/zh-cn/` is its complete Simplified Chinese structural mirror, validated by `dart run tool/check_docs.dart`.

## Guides and Reference

| Document | Audience | Covers |
|---|---|---|
| [user-guide.md](user-guide.md) | Users | Installation, `full` vs. `store` builds, adding & matching anime, JST calendar, Watch & playback, `aria2c` downloads & SMB/NAS libraries, AI setup, WebDAV sync, backups, Local HTTP API |
| [architecture.md](architecture.md) | Developers | App shell, routes, build flavors, Riverpod state, l10n, repository layout, shared submodules, cross-cutting rules |
| [functions/INDEX.md](functions/INDEX.md) | Developers | Module-by-module directory of responsibilities and primary entry declarations across `lib/`, `packages/`, and `tool/` |
| [adaptive-layout.md](adaptive-layout.md) | Developers | Shape-aware split gate (`600 × 480`, aspect `0.82`), foldable & tablet behavior, column capacity, navigation placement, Expressive floating bar insets |
| [data-formats.md](data-formats.md) | Developers | `Anime` model schema, `extraJson` unknown-field preservation, UTC & JSON conventions, full persisted-data inventory (synced vs. device-local), `.myanimeitem` format |
| [sync.md](sync.md) | Users & Developers | 10-step WebDAV sync flow, `.lock` lease & 20 s heartbeat, per-record three-way merge, manual conflict resolution, image sync, privacy notice, all five registered modules |
| [backup-restore.md](backup-restore.md) | Users & Developers | Backup format v2 (`backups/blobs/` SHA-256 deduplication & reference-counted GC), corrupt-bundle protection, restore auto-sync safety contract, ZIP & Markdown export/import |
| [platform-notes.md](platform-notes.md) | Users & Developers | Concrete OS mechanisms, toolchain constraints, player & download backends, Desktop Local HTTP API, tray/startup, and known platform limitations across Windows, macOS, iOS, and Android |
| [on-device-ai.md](on-device-ai.md) | Users & Developers | AI privacy gates, request queue, Android ML Kit GenAI (AICore), Apple Foundation Models & weak linking, Statistics insight cards, device verification checklist |
| [shared-ui.md](shared-ui.md) | Developers | `MyApps-UI` integration: Material 3 & Expressive themes, adaptive layout primitives, navigation shell, settings controls, and `myapps_profile` adapters |
| [shared-ai.md](shared-ai.md) | Developers | `MyApps-AI` integration: system AI channel, local `llama.cpp` GGUF model management, online AI sources & device-local `SecretStore` |
| [shared-widget.md](shared-widget.md) | Developers | `MyApps-Widget` integration: envelope transport, bridge channel, preview controls, legacy snapshot fallback, and native widget renderers |
| [ci-cd.md](ci-cd.md) | Developers & Maintainers | GitHub Actions release pipeline, recursive submodule checkout, local build & verification commands, and `tool/` scripts |
| [features/anime-tracking.md](features/anime-tracking.md) | Users & Developers | Cour quarter placement, JST air dates & `25:00` late-night rollover, viewing status derivation, personal vs. database ratings, local-archive metadata, detail/edit two-pane layouts |
| [features/home-management-statistics.md](features/home-management-statistics.md) | Users & Developers | Home calendar, Management quarter & series views, adaptive View & filters controls, Statistics trend charts, personal & external Ranking views, row actions |
| [features/series-linking.md](features/series-linking.md) | Users & Developers | Automatic multi-season grouping (database relations, legacy titles, base-title keys), derived season labels, manual series curation, missing-sequel hints |
| [features/categories-and-recommendations.md](features/categories-and-recommendations.md) | Users & Developers | 23-category taxonomy, user/genre/AI resolution, deterministic library recommendations, AI reasons, pinning, missing-sequel cards, synced trash & detail-page Related cards |
| [features/multi-source-search.md](features/multi-source-search.md) | Developers | Five metadata providers, two-round cross-language search, `acgsecrets.hk` season caching, relevance scoring, by-URL refresh, `AppFlavor.isFull` gating |
| [features/metadata-auto-update.md](features/metadata-auto-update.md) | Developers | Foreground/background refresh & discovery queues, `modifiedAt` preservation, confidence thresholds, rate limits & backoff, link-type network policy, manual scan |
| [features/watch-url-lookup.md](features/watch-url-lookup.md) | Users & Developers | Unified Watch screen (`ResourcePicker`), Anime Garden release filters & multi-page cache, custom `media_kit` controls, embedded/external subtitles, synced & portable playback resume |
| [features/downloads.md](features/downloads.md) | Users & Developers | Two-stage staging & folder templates, bundled Android / app-private desktop `aria2c`, HTTP(S) resume, local/SAF/SMB multi-library `.myanime_index.db` SQLite DBs, `.myanime_index.lock` recovery, background library transfers, `media_sources.json` |
| [features/profile.md](features/profile.md) | Users & Developers | Synced display name & circular avatar, EXIF-aware isolate processing, interactive full-screen avatar cropper, conflict-free field-level LWW sync |
| [features/home-screen-widgets.md](features/home-screen-widgets.md) | Users & Developers | Android RemoteViews & iOS WidgetKit "Up next" widgets (2×2 and 2×1 / lock-screen strip), independent text-size scaling & live previews, 8-day offline lookahead envelope |
| [features/share-and-import.md](features/share-and-import.md) | Users & Developers | Single-anime & multi-page statistics/ranking PNG image cards, `.myanimeitem` v1/v2 export & personal-data stripping, TXT export, inbound file import & conflict merge |
| [features/duplicate-detection.md](features/duplicate-detection.md) | Developers | Transitive union-find duplicate grouping and field-by-field / whole-subrecord merge precedence |
| [features/reminders.md](features/reminders.md) | Developers | Content-aware 7-day mobile `zonedSchedule` notifications (IANA timezone) and desktop 60-second `local_notifier` checks |
| [features/kana-reference.md](features/kana-reference.md) | Users & Developers | Optional UI-only hiragana/katakana gojuon, dakuten, yoon, and pronunciation quick-reference tab |
| [algorithms/three-way-merge.md](algorithms/three-way-merge.md) | Developers | Generic `mergeRecords<T>` three-way merge algorithm, absence-based deletion semantics, identical-content conflict suppression, and `mergeAnimeData` unknown-JSON preservation |
| [examples/sync-walkthrough.md](examples/sync-walkthrough.md) | Developers | End-to-end two-device WebDAV sync trace covering one-sided auto-resolve and two-sided manual conflict finalization |
| [examples/backup-restore-walkthrough.md](examples/backup-restore-walkthrough.md) | Developers | End-to-end v2 backup deduplication, corrupt-bundle GC protection, and WebDAV auto-sync safety during restore |
| [translation-guide.md](translation-guide.md) | Contributors | Structural mirror rules between `doc/en-us/` and `doc/zh-cn/`, style conventions, and shared + MyAnime-specific English–Chinese terminology glossary |
| [version-history.md](version-history.md) | Users & Developers | Chronological release notes and historical design context |

## Tracked Toolchain and Shared Submodules

| Component | Version | Source of Truth |
|---|---|---|
| Dart SDK / CI Flutter | `^3.11.3` / `3.44.2` | `pubspec.yaml` / `.github/workflows/build.yml` |
| `myapps_data` | `v1.2.0` | `packages/myapps_data` submodule |
| `myapps_ui` (`myapps_ui`, `myapps_adaptive`, `myapps_profile`) | `v0.1.8` | `packages/myapps_ui` submodule |
| `myapps_ai` (system AI, `llama.cpp`, online sources) | `v0.6.5` | `packages/myapps_ai` submodule |
| `myapps_widget` (`myapps_widget`, `myapps_widget_ui`) | `v0.2.0` | `packages/myapps_widget` submodule |
| `myapps_resources` (metadata & episode resource adapters) | `v1.1.1` | `packages/myapps_resources` submodule |
| `myapps_downloads` (`aria2` RPC, HTTP resume, `.myanime_index.db` hub) | `v1.2.3` | `packages/myapps_downloads` submodule |
| Bundled Android `aria2` / OpenSSL / zlib (`full` flavor) | `1.37.0` / `3.5.10` / `1.3.1` | `tool/build_android_aria2.sh` |
