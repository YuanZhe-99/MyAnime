# MyAnime!!!!! — Your Anime Tracking Companion

A clean, privacy-first anime tracking app for **Windows, Android, iOS, and macOS** — with zero ads, zero analytics, and full local ownership of your library.

## Features

- **JST-Aware Calendar & Episode Tracking** — See which anime air each day, track unwatched episodes at a glance, mark episodes watched / unwatched / skipped, adjust schedule week offsets, set daily reminders, and handle Japan's late-night `25:00` JST broadcast format (with optional local-time grid and Japanese 日月火水木金土 labels).
- **Seasonal & Series Management** — Browse by airing quarter or switch to **View by series** with automatic and user-curated multi-season **Series Linking**, missing-sequel hints, global search, local-archive metadata, and duplicate detection / merge.
- **Statistics & Ranking** — Review quarter / year / all-time summary counts and scrollable trend charts, rank anime by personal overall/sub-scores or external database scores, share ranking cards, and optionally generate AI insight cards.
- **Unified Multi-Source Search & Auto-Updates** *(full flavor only)* — Search `bangumi.tv`, MyAnimeList (Jikan), AniList, `acgsecrets.hk`, and `filmarks.com` in one merged cross-source workflow (`AnimeMatchPage`), with background metadata refresh and per-field update review proposals.
- **Watch, Resources & Offline Playback** *(full flavor only)* — Pluggable episode resource discovery (Anime Garden with ASCII and Chinese/CJK fansub bracket recognition, sticky cross-episode filters, and interactive `Get / Real` episode alignment), native `media_kit` playback with custom controls, embedded and external subtitle tracks (`.ass`/`.ssa`/`.srt`/`.vtt`), and synced + portable playback resume.
- **Downloads, Multi-Library & SMB/NAS** *(Windows, macOS, and Android `full` builds; iOS deferred)* — Two-stage staging and configurable `Year/Quarter/Anime/Episode` directory organization powered by `aria2` JSON-RPC (bundled 16 KB-aligned `libaria2c.so` on Android; one-tap app-private install or `winget`/`brew` on desktop), remote `aria2` RPC, or resumable HTTP(S). Mount local folders, Android SAF trees, and multiple SMB2/SMB3 NAS shares simultaneously with portable SQLite `.myanime_index.db` databases (automatically migrating legacy `.myanime_index.json`), default-collapsed anime groups with custom drag-and-drop ordering, background library-to-library copy/move, manual-copy incremental auto-matching, scannable season+episode headlines, one-tap clearing of completed tasks, and password-free SMB server profile sync (`media_sources.json`).
- **Optional AI Features** *(off by default)* — Automatic categories, library-based recommendations, and Statistics insight cards backed by System AI (Android AICore / Apple Foundation Models), local GGUF models (`llama.cpp`), or user-configured online endpoints.
- **Adaptive Layout & Material 3 Expressive** — Responsive multi-column lists and split-pane layouts for foldables, tablets, and desktops; Expressive and classic Material 3 interface styles; Android 12+ dynamic wallpaper colors; configurable bottom or side navigation.
- **Synced Profile & Home-Screen Widgets** — Synced display name and circular avatar; Android and iOS "Up next" home-screen widgets (2×2 and 2×1 strip) with adjustable text size.
- **WebDAV Cloud Sync, Backups & Sharing** — Per-record three-way merge WebDAV sync with manual conflict resolution, deduplicated v2 local backups with safe auto-sync handling on restore, ZIP and LLM-friendly Markdown export/import, `.myanimeitem` single/bundle sharing, desktop Local HTTP API, system tray & launch-at-startup, and an optional Kana quick-reference tab.
- **Multi-Language** — English, Japanese, Simplified Chinese, Traditional Chinese.

## Build Flavors

| Flavor | Description | Online Search & Resources | Downloads & `aria2c` |
|--------|-------------|---------------------------|----------------------|
| `full` | All features enabled — for direct distribution (GitHub Releases, desktop installers, direct APK, sideload IPA) | Yes | Windows, macOS, Android (iOS deferred) |
| `store` | App Store / Google Play compliant — online search, resource adapters, downloads UI, and native `aria2c` binaries excluded | No | Excluded at compile & packaging time |

The flavor is controlled via `--dart-define=FLAVOR=store|full` (default: `full`).

## Platforms

| Platform | Artifact | Flavor | Notes |
|----------|----------|--------|-------|
| Windows (x64) | Inno Setup installer (`MyAnime_x.x.x_Setup.exe`) | full | Full features including native `media_kit` playback, SMB UNC, and desktop `aria2c` installer |
| Windows (ARM64) | Inno Setup installer (`MyAnime_x.x.x_arm64_Setup.exe`) | full | Local media opens in the system media player (no x64 `libmpv` DLLs bundled); native ARM64 `aria2c` installer |
| Android | APK (`app-release.apk`) | full | Bundles 16 KB-aligned `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`), SAF, SMB2/3, home-screen widgets |
| Android | AAB (`app-release.aab`) | store | Online search, resources, downloads, and `libaria2c.so` excluded (verified by CI) |
| iOS | Sideload IPA (`MyAnime_sideload.ipa`) | full | Tracking, sync, AI, widgets, online search & resources; Phase 2 downloads deferred |
| iOS | App Store IPA | store | Requires Apple signing & provisioning profile |
| macOS | DMG (`MyAnime.dmg`) | full | App Sandbox security-scoped folder bookmarks, NetFS SMB mount, app-private `aria2c` installer |

## Build

Prerequisites: **Flutter 3.44.2** (Dart SDK `^3.11.3`) and initialized git submodules (`packages/myapps_*` are sibling submodules consumed as path dependencies):

```bash
git clone --recurse-submodules https://github.com/YuanZhe-99/MyAnime.git
# or, after a plain clone:
git submodule update --init --recursive
flutter pub get
```

```bash
# ── Full flavor (direct distribution) ──

# Windows x64 installer
flutter build windows --release --dart-define=FLAVOR=full
iscc installer.iss

# Windows ARM64 installer (run on Windows ARM64 with Flutter stable cloned from git)
flutter build windows --release --dart-define=FLAVOR=full
iscc /DARM64 installer.iss

# Android APK (full — build 16 KB-aligned libaria2c.so first if jniLibs/ is empty)
bash tool/build_android_aria2.sh
flutter build apk --release --dart-define=FLAVOR=full
bash tool/check_full_has_aria2.sh build/app/outputs/flutter-apk/app-release.apk

# iOS Sideload (.app archive → install via AltStore / Sideloadly / etc.)
flutter build ios --release --no-codesign --dart-define=FLAVOR=full
bash tool/check_weak_link.sh build/ios/iphoneos/Runner.app
mkdir -p build/ios/ipa/Payload
cp -r build/ios/iphoneos/Runner.app build/ios/ipa/Payload/
cd build/ios/ipa && zip -r MyAnime_sideload.ipa Payload && cd -

# macOS DMG
flutter build macos --release --dart-define=FLAVOR=full
bash tool/check_weak_link.sh "build/macos/Build/Products/Release/MyAnime!!!!!.app"
create-dmg \
  --volname "MyAnime!!!!!" \
  --app-drop-link 400 150 \
  "build/macos/MyAnime.dmg" \
  "build/macos/Build/Products/Release/MyAnime!!!!!.app"

# ── Store flavor (App Store / Google Play) ──

# Android AAB (store — excludes online search, downloads, and libaria2c.so)
flutter build appbundle --release --dart-define=FLAVOR=store
bash tool/check_store_no_aria2.sh build/app/outputs/bundle/release/app-release.aab

# iOS App Store (requires signing & provisioning profile)
flutter build ipa --release --dart-define=FLAVOR=store
# Upload build/ios/ipa/*.ipa via Transporter or `xcrun altool`

# Windows (for testing only)
flutter build windows --release --dart-define=FLAVOR=store
```

## Documentation

- [Documentation Index (English)](doc/en-us/README.md) · [文档目录（简体中文）](doc/zh-cn/README.md)
- [Architecture](doc/en-us/architecture.md) · [Data Formats](doc/en-us/data-formats.md) · [WebDAV Sync](doc/en-us/sync.md) · [Downloads & Media Libraries](doc/en-us/features/downloads.md)
- [Version History](doc/en-us/version-history.md)
- [Privacy Policy](PRIVACY_POLICY.md)

## License

This project is licensed under the [GNU General Public License v3.0](LICENSE).
