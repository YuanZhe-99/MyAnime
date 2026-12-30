# MyAnime!!!!!

**MyAnime!!!!!** is a privacy-first cross-platform anime tracking, playback, and media-library companion for **Windows, macOS, Android, and iOS**, built with Flutter — with zero ads, zero analytics, and full local ownership of your data.

It combines a JST-aware broadcast calendar, multi-season series organization, statistics and rankings, optional device-first AI categories and recommendations, multi-source anime discovery, native offline playback with subtitles, `aria2`-backed episode downloads, multi-library SMB/NAS management, and per-record three-way merge WebDAV sync.

**[English Documentation](doc/en-us/README.md)** · **[中文文档](doc/zh-cn/README.md)** · **[User Guide](doc/en-us/user-guide.md)** · **[用户指南](doc/zh-cn/user-guide.md)** · **[Changelog](doc/en-us/version-history.md)**

---

## Supported Platforms

| Platform | Architectures | Package Formats | Notes |
|---|---|---|---|
| **Windows** | x64, ARM64 | Inno Setup installer (`.exe`) | System tray, launch at startup, Local HTTP API, UNC SMB libraries, one-tap app-private `aria2c` installer. Native `media_kit` playback on x64; ARM64 opens local files in the system media player |
| **macOS** | Apple silicon (`arm64`), Intel (`x64`) | `.dmg` (`MyAnime!!!!!.app`) | App Sandbox security-scoped folder bookmarks, `NetFS` SMB mounts, Apple Intelligence Foundation Models (macOS 26+), one-tap app-private `aria2c` installer |
| **Android** | `arm64-v8a`, `armeabi-v7a`, `x86_64` (Android 8.0+) | `.apk` (`full`), `.aab` (`store`) | Material You dynamic color (Android 12+), "Up next" home-screen widgets, AICore Gemini Nano, SAF & SMB2/SMB3 media libraries, bundled 16 KB-aligned `libaria2c.so` (`full` APK) |
| **iOS** | ARM64 (iOS 13.0+) | Sideload `.ipa` (`full`), App Store `.ipa` (`store`) | Home-screen & lock-screen WidgetKit widgets (iOS 14+), Apple Intelligence Foundation Models (iOS 26+), tracking, sync, backups, and `full`-build online search & resource browsing (downloads not available on iOS) |

### Build Flavors

| Flavor | Dart Define | Online Search & Episode Resources | Downloads & `aria2c` | Target Channels |
|---|---|---|---|---|
| `full` | `--dart-define=FLAVOR=full` (default) | Enabled | Windows, macOS, Android | GitHub Releases, desktop installers, direct APK, sideload IPA |
| `store` | `--dart-define=FLAVOR=store` | Excluded from UI | Excluded at compile & packaging time | App Store, Google Play |

## Key Features

### JST-Aware Schedule & Series Organization
- **Broadcast calendar**: Track daily airings in Japan Standard Time (including late-night `25:00` JST broadcast notation) with optional local-time grid conversion, localized or Japanese `日月火水木金土` weekday headers, per-episode watched / unwatched / skipped states, cumulative schedule week offsets, and daily reminders.
- **Quarter & Series views**: Browse by broadcast quarter (`YYYY Q1–Q4`) or switch to **View by series**, powered by automatic title/relation grouping and manual **Series Linking** curation, missing-sequel hints, local-archive tracking (`BD`/`WEB`, resolution, copy count, storage location), and transitive duplicate detection & merge.

### Multi-Source Discovery, Playback & Media Libraries (`full` Flavor)
- **Unified search & background updates**: Query `bangumi.tv`, MyAnimeList (Jikan), AniList, `acgsecrets.hk`, and `filmarks.com` in two cross-language rounds, merge high-confidence matches into one review card, and receive background metadata refresh plus non-destructive per-field update proposals.
- **Episode resources & native player**: Browse Anime Garden releases with ASCII and CJK fansub bracket recognition, sticky cross-episode filters, and interactive `Get / Real` episode offset alignment. Play episodes in the custom `media_kit` player with gesture & keyboard controls, embedded MKV/MP4 and external (`.ass`/`.ssa`/`.srt`/`.vtt`) subtitles, and automatic watched marking past 95%.
- **Downloads & multi-library SMB/NAS** *(Windows, macOS, Android)*: Two-stage private staging and configurable `Year/Quarter/Anime/Episode` directory templates powered by local `aria2c`, remote `aria2` JSON-RPC, or resumable HTTP(S). Mount local folders, Android SAF trees, and multiple SMB2/SMB3 NAS shares simultaneously with portable per-library `.myanime_index.db` SQLite databases, background library-to-library copy/move, manual-copy auto-matching, and password-free SMB profile sync.

### Statistics, Ranking & Optional AI
- **Analytics & share cards**: Inspect quarter, year, and all-time viewing summaries, scrollable trend charts, and personal or external database rankings (overall or 5 sub-scores), and export multi-page PNG share cards, `.myanimeitem` bundles, TXT lists, or LLM-friendly Markdown.
- **Optional AI assistance** *(off by default)*: Automatic 23-category classification, deterministic library recommendations with synced trash and pinning, optional short AI reasons, and Statistics insight cards — using **System AI** (Android AICore / Apple Foundation Models), **local GGUF models** (`llama.cpp`), or **user-configured online endpoints** (never used as an automatic fallback).

### Sync, Backups & Native Adaptive UI
- **Safe WebDAV sync & v2 backups**: Per-record three-way merge WebDAV sync across five data modules with remote `.lock` heartbeats and mandatory manual conflict resolution, plus content-addressed deduplicated v2 local backups that automatically pause auto-sync on restore to prevent accidental deletion propagation.
- **Adaptive Material 3 & Expressive design**: Shape-aware split panes and multi-column grids tailored for phones, foldables, tablets, and desktops; synced display name and circular avatar; Android & iOS "Up next" widgets; optional Kana quick-reference tab; and full localization in **English, Simplified Chinese (简体中文), Traditional Chinese (繁體中文), and Japanese (日本語)**.

## Installation & Quick Start

Download the latest release package for your platform from [GitHub Releases](https://github.com/YuanZhe-99/MyAnime/releases):

- **Windows**: Run `MyAnime_<version>_Setup.exe` (x64) or `MyAnime_<version>_arm64_Setup.exe` (ARM64).
- **macOS**: Open `MyAnime.dmg` and drag **MyAnime!!!!!** to `Applications`.
- **Android**: Install `app-release.apk` (`full` flavor) on Android 8.0 (API 26) or newer.
- **iOS**: Sideload `MyAnime_sideload.ipa` (`full` flavor) with AltStore, SideStore, or Sideloadly, or build and sign the `store` IPA with Xcode.

For step-by-step instructions on adding anime, setting up WebDAV sync, configuring `aria2c` and SMB NAS libraries, and customizing widgets, read the **[User Guide](doc/en-us/user-guide.md)** ([中文用户指南](doc/zh-cn/user-guide.md)).

### Desktop Local HTTP API Quick Reference

Desktop builds include an optional Local HTTP API server (off by default; enable in **Settings › Desktop › Local HTTP API**, default `127.0.0.1:7788`, with optional HTTP Basic Auth required for non-loopback LAN binding):

```bash
curl http://127.0.0.1:7788/ping                                               # Health check
curl "http://127.0.0.1:7788/anime/list?season=current"                        # List current-quarter anime & status counts
curl http://127.0.0.1:7788/anime/unwatched                                    # List aired unwatched episodes
curl "http://127.0.0.1:7788/anime/ranking?scoreSource=personal&limit=20"      # Query personal or external rankings
curl -X POST http://127.0.0.1:7788/anime/search \
  -H "Content-Type: application/json" -d '{"query":"Frieren","limit":5}'      # Multi-source anime search
```

## Build from Source

### Prerequisites

- **Flutter 3.50.4** with the bundled Dart SDK, including the `material_ui` localization generator
- Initialized Git submodules (`packages/myapps_*` are shared sibling submodules consumed as path dependencies):

```bash
git clone --recurse-submodules https://github.com/YuanZhe-99/MyAnime.git
# Or after a standard clone:
git submodule update --init --recursive
flutter pub get
```

### Verification & Build Commands

```bash
# Run documentation parity/link checks, static analysis, and unit/widget tests
dart run tool/check_docs.dart
flutter analyze
flutter test

# Windows x64 / ARM64 full installer (Inno Setup)
flutter build windows --release --dart-define=FLAVOR=full
iscc installer.iss          # x64 (use `iscc /DARM64 installer.iss` on Windows ARM64)

# macOS full DMG
flutter build macos --release --dart-define=FLAVOR=full
bash tool/check_weak_link.sh "build/macos/Build/Products/Release/MyAnime!!!!!.app"

# Android full APK (cross-compiles 16 KB-aligned libaria2c.so if not cached)
bash tool/build_android_aria2.sh
flutter build apk --release --dart-define=FLAVOR=full
bash tool/check_full_has_aria2.sh build/app/outputs/flutter-apk/app-release.apk

# Android store AAB & iOS full sideload build
flutter build appbundle --release --dart-define=FLAVOR=store
bash tool/check_store_no_aria2.sh build/app/outputs/bundle/release/app-release.aab
flutter build ios --release --no-codesign --dart-define=FLAVOR=full
bash tool/check_weak_link.sh build/ios/iphoneos/Runner.app
```

See [doc/en-us/ci-cd.md](doc/en-us/ci-cd.md) and [doc/en-us/platform-notes.md](doc/en-us/platform-notes.md) for platform toolchain notes and CI packaging details.

## Network Access & Privacy

MyAnime!!!!! stores your library locally and makes network requests only for features you use:
- **Public metadata & episode resources (`full` flavor only)**: Queries `bangumi.tv`, MyAnimeList (Jikan), AniList, `acgsecrets.hk`, `filmarks.com`, and Anime Garden (`api.animes.garden`) using only titles, public IDs, or saved source URLs — never personal viewing history, ratings, or notes. Excluded completely from `store` builds.
- **Downloads & NAS libraries (`full` flavor on Windows, macOS, Android)**: Connects only to BitTorrent/HTTP targets, SMB shares, or remote `aria2` endpoints you initiate or configure, plus user-triggered GitHub downloads for open-source tracker lists (`ngosang/trackerslist`) or SHA-256-verified app-private desktop `aria2c` binaries (`motrixapp/aria2`). SMB passwords, local paths, active tasks, and `.myanime_index.db` indexes stay strictly device-local.
- **WebDAV sync**: Talks exclusively to the WebDAV server you configure after per-device privacy acknowledgement.
- **Optional AI**: Off by default. System AI and local GGUF models (`llama.cpp`, downloaded from Hugging Face only on explicit tap) run strictly on-device; online AI providers are contacted only when explicitly configured, selected, and acknowledged per host.

For full details, see [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

## Documentation

- **For Users**: [User Guide](doc/en-us/user-guide.md) · [Downloads & Media Libraries](doc/en-us/features/downloads.md) · [WebDAV Sync](doc/en-us/sync.md) · [Backup & Restore](doc/en-us/backup-restore.md) · [Home-Screen Widgets](doc/en-us/features/home-screen-widgets.md) · [Privacy Policy](PRIVACY_POLICY.md)
- **For Developers**: [Documentation Map](doc/en-us/README.md) · [Architecture](doc/en-us/architecture.md) · [Module & Function Index](doc/en-us/functions/INDEX.md) · [Data Formats](doc/en-us/data-formats.md) · [Adaptive Layout](doc/en-us/adaptive-layout.md) · [Three-Way Merge](doc/en-us/algorithms/three-way-merge.md) · [On-Device & Local AI](doc/en-us/on-device-ai.md) · [Platform Notes](doc/en-us/platform-notes.md) · [CI/CD & Builds](doc/en-us/ci-cd.md) · [Version History](doc/en-us/version-history.md)
- **中文文档**: [文档首页](doc/zh-cn/README.md) · [用户指南](doc/zh-cn/user-guide.md) · [架构设计](doc/zh-cn/architecture.md) · [数据格式](doc/zh-cn/data-formats.md) · [平台说明](doc/zh-cn/platform-notes.md)

## Acknowledgements

- **Shared MyApps modules** — `MyApps-DATA`, `MyApps-UI`, `MyApps-AI`, `MyApps-Widget`, `MyApps-Resources`, and `MyApps-Downloads` (GPL-3.0).
- **[aria2](https://github.com/aria2/aria2)** & **[motrixapp/aria2](https://github.com/motrixapp/aria2)** — Multi-protocol download engine bundled in Android `full` builds and available as an optional app-private binary on desktop (GPL-2.0-or-later with OpenSSL exception).
- **[llama.cpp](https://github.com/ggml-org/llama.cpp)** — Local GGUF model inference runtime (MIT).
- **[OpenCC](https://github.com/BYVoid/OpenCC)** — Simplified/Traditional Chinese character conversion dictionaries (Apache-2.0).
- **[smbj](https://github.com/hierynomus/smbj)** — Android SMB2/SMB3 client library (Apache-2.0).

## License

MyAnime!!!!! is licensed under the [GNU General Public License v3.0](LICENSE).
