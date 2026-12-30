# CI/CD and Build Commands

This document describes the GitHub Actions release pipeline (`.github/workflows/build.yml`), submodule initialization, local verification gates, and `tool/` maintenance scripts.

## Fresh clone and submodules

All six shared `MyApps-*` libraries under `packages/` are Git submodules configured with relative sibling URLs (`../MyApps-*.git`). A plain `git clone` leaves those directories empty and causes `flutter pub get` to fail:

```bash
git clone --recurse-submodules https://github.com/YuanZhe-99/MyAnime.git
# Or after a plain clone:
git submodule update --init --recursive
flutter pub get
```

## GitHub Actions workflow (`.github/workflows/build.yml`)

Triggered on `v*` tag pushes to `github` and manual `workflow_dispatch` runs (`FLUTTER_VERSION: '3.50.4'`). This toolchain generates the localization delegates for `material_ui`. Every checkout step passes `submodules: recursive`, resolving relative submodule URLs against the public `YuanZhe-99` GitHub repositories using the default `GITHUB_TOKEN`.

### Pipeline jobs

- **`android` (`ubuntu-latest`)**:
  - Restores or compiles PIE, 16 KB page-aligned `libaria2c.so` binaries (`arm64-v8a`, `armeabi-v7a`, `x86_64`) via `tool/build_android_aria2.sh` (`actions/cache@v6`).
  - Installs a Gradle init script (`~/.gradle/init.d/maven-central-mirror.init.gradle`) rewriting Maven Central requests across root, plugin, and `flutter_tools` included builds to Google's Maven Central mirror (`https://maven-central.storage-download.googleapis.com/maven2/`) to avoid shared-runner HTTP 429 throttling, and caches `~/.gradle/caches` + `~/.gradle/wrapper`.
  - Decodes optional signing secrets (`KEYSTORE_BASE64`, `STORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` routed via job `env`).
  - Builds the `full` release APK (`--dart-define=FLAVOR=full`), verifies `libaria2c.so` bundling and 16 KB alignment with `tool/check_full_has_aria2.sh`, builds the `store` release AAB (`--dart-define=FLAVOR=store`), and verifies complete `aria2c` exclusion with `tool/check_store_no_aria2.sh`.
- **`windows-x64` (`windows-latest`)**: Builds `flutter build windows --release --dart-define=FLAVOR=full` with `CL=/D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` and packages the x64 installer via Inno Setup (`iscc installer.iss`).
- **`windows-arm64` (`windows-11-arm`)**: Clones the exact Flutter stable tag (`--branch $env:FLUTTER_VERSION --depth 1` — never `master`, and not the x64 zip archive) so Flutter fetches native `windows-arm64` engine artifacts with stable DLL hashes, builds `--dart-define=FLAVOR=full`, and packages the ARM64 installer (`iscc /DARM64 installer.iss`).
- **`ios` (`macos-latest`)**: Builds `flutter build ios --release --no-codesign --dart-define=FLAVOR=full`, verifies `FoundationModels` weak linking with `tool/check_weak_link.sh build/ios/iphoneos/Runner.app`, and packages `MyAnime_sideload.ipa`.
- **`macos` (`macos-latest`)**: Builds `flutter build macos --release --dart-define=FLAVOR=full`, locates `"MyAnime!!!!!.app"` under `build/macos/Build/Products/Release` (always quoted because of `!!!!!`), runs `tool/check_weak_link.sh`, and packages `MyAnime.dmg` via `create-dmg`.
- **`release` (`ubuntu-latest`, tag pushes only)**: Collects all five build artifacts (`.apk`, `.aab`, x64 `.exe`, ARM64 `.exe`, `.ipa`, `.dmg`) and publishes the GitHub Release via `softprops/action-gh-release@v3`.

### Workflow maintenance notes

- Keep `FLUTTER_VERSION` aligned with `pubspec.yaml`'s Dart SDK constraint, and test workflow changes via `workflow_dispatch` before pushing a release tag.
- Route GitHub `secrets` through job-level `env` variables rather than referencing `secrets.*` directly inside step `if:` expressions.
- Retain `android.builtInKotlin=false` and `android.newDsl=false` in `android/gradle.properties` until every upstream Android plugin used by the app migrates off direct Kotlin Gradle Plugin application (see [`platform-notes.md`](platform-notes.md#android)).

## Local verification and build commands

```powershell
# Documentation parity & link verification, static analysis, and automated tests
dart run tool/check_docs.dart
flutter pub get
flutter analyze
flutter test
flutter test test/anime_json_test.dart
flutter gen-l10n

# Release packaging examples
flutter build apk --release --dart-define=FLAVOR=full
flutter build appbundle --release --dart-define=FLAVOR=store
flutter build windows --release --dart-define=FLAVOR=full
iscc installer.iss
iscc /DARM64 installer.iss
```

Always run `dart run tool/check_docs.dart` whenever documentation changes, and include `flutter test test/anime_json_test.dart` whenever data models or sync logic change. When building Windows locally under newer MSVC toolchains, set `$env:CL = '/FS /D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS'`.

## `tool/` scripts

| Script | Purpose |
|---|---|
| `tool/check_docs.dart` | Verifies 1:1 file parity, heading hierarchy, table row counts, and byte-identical code blocks between `doc/en-us/` and `doc/zh-cn/`, single-file `functions/INDEX.md` module uniqueness, remote-host masking, and all relative Markdown links and heading anchors. |
| `tool/gen_chinese_convert.dart` | Offline deterministic generator building `lib/shared/utils/chinese_convert_data.dart` from `tool/data/opencc/` (`STCharacters.txt`, `TSCharacters.txt`) and `tool/data/legacy_st_pairs.txt` (`dart run tool/gen_chinese_convert.dart --commit <sha>`). |
| `tool/generate_ios_icons.dart` | Generates padded default, dark, and tinted iOS icon sources from `assets/icon/app_icon.png` (follow with `dart run flutter_launcher_icons`). |
| `tool/gen_ico.dart` | Generates multi-resolution Windows `.ico` icon assets. |
| `tool/check_weak_link.sh` | macOS/iOS CI check walking Mach-O binaries with `otool -l` to confirm `FoundationModels` is linked via `LC_LOAD_WEAK_DYLIB` (never `LC_LOAD_DYLIB` or omitted). |
| `tool/build_android_aria2.sh` | Cross-compiles SHA-256-verified, PIE, 16 KB page-aligned Android `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`, API 26) from `aria2` 1.37.0, static OpenSSL 3.5 LTS, and zlib 1.3.1 into `android/app/src/full/jniLibs/`. |
| `tool/check_full_has_aria2.sh` | Verifies that the `full` Android APK bundles `libaria2c.so` for all three ABIs with 16 KB ELF `LOAD` alignment on 64-bit targets. |
| `tool/check_store_no_aria2.sh` | Verifies that the `store` Android AAB contains zero `aria2` native binaries. |
| `tool/test_acgsecrets.dart` | Standalone diagnostic script for validating `acgsecrets.hk` seasonal JSON-LD parsing. |
