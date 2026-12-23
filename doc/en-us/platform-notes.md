# Platform Notes

This document summarizes concrete operating-system integration mechanisms, toolchain constraints, desktop background services, and current platform limitations across **Windows, macOS, iOS, and Android**. See [`architecture.md`](architecture.md) for `full` vs. `store` build flavors and [`ci-cd.md`](ci-cd.md) for release build commands.

## Windows

- **Packaging & architecture support**: Inno Setup (`installer.iss`, output under `build/installer/`) builds native **x64** (`iscc installer.iss`) and **ARM64** (`iscc /DARM64 installer.iss`) installers from a single script. Installers create Start Menu shortcuts and register the `.myanimeitem` file association (`MyAnimeItem` → `my_anime.exe "%1"`). Application icon: `windows/runner/resources/app_icon.ico`.
- **MSVC toolchain flag**: Windows builds set `CL=/D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` (add `/FS` locally if a prior interrupted build locked a plugin PDB) while WinRT plugin headers still reference `<experimental/coroutine>`. On Windows ARM64 hosts, clone the pinned Flutter stable tag via Git rather than using the x64 zip archive so Flutter downloads native `windows-arm64` engine artifacts.
- **Media playback (`media_kit` & WebView2)**: Native in-app video playback uses `media_kit` (`1.2.6`) / `media_kit_video` (`2.0.1`) with custom `AnimePlayerControls`, falling back to `flutter_inappwebview` (`6.2.0-beta.3`, requiring NuGet at build time and Edge WebView2 at runtime). Because upstream `media_kit_libs_windows_video` (`1.0.11`) distributes x64 `libmpv`/ANGLE DLLs only, the vendored override at `packages/media_kit_libs_windows_video` preserves x64 binaries on x64 and compiles a clean no-library registration stub on **Windows ARM64** (never bundling x64 DLLs in ARM64 installers). On Windows ARM64, online web pages use WebView2 and local/SMB video entries open directly in the system default media player.
- **Downloads & storage (`full` flavor)**: Local folders use the native directory picker; SMB shares connect via authenticated UNC paths (`SmbConnector`). `Aria2ProcessManager` discovers `aria2c.exe` in app-private `<ApplicationSupportDirectory>/myapps_downloads/bin/`, WinGet, Scoop, Chocolatey, or `PATH`, and `DownloadSettingsPage` offers one-tap SHA-256-verified app-private installation (`DesktopAria2Installer`, native x64 and ARM64 binaries from `motrixapp/aria2`, zero system `PATH`/Registry edits) alongside `winget install aria2.aria2`.

## macOS

- **App bundle & App Sandbox**: Bundle name is `MyAnime!!!!!` (`macos/Runner/Configs/AppInfo.xcconfig`), minimum deployment target **macOS 13.0**. Both `DebugProfile.entitlements` and `Release.entitlements` include `com.apple.security.network.client`, `com.apple.security.files.user-selected.read-write`, and `com.apple.security.files.bookmarks.app-scope`. `.myanimeitem` files register under UTI `com.yuanzhe.my-anime.myanimeitem` in `Info.plist`.
- **WebView override**: `packages/flutter_inappwebview_macos` vendors `1.2.0-beta.3` with upstream PR [#2870](https://github.com/pichillilorenzo/flutter_inappwebview/pull/2870) (`8db1d528a2dc467112ec5e1a5233172f3dd828b4`), fixing an `@available(macOS 10.15, *)` protocol conformance error under Xcode 26.6 while keeping the app's macOS 13.0 deployment target.
- **Downloads & SMB (`full` flavor)**: `AppDelegate.swift` (`com.yuanzhe.my_anime/downloads_macos`) persists and restores security-scoped folder bookmarks across launches, mounts SMB shares via `NetFS`, and reveals files in Finder. `DownloadSettingsPage` offers one-tap app-private installation of standalone ad-hoc-signed `arm64`/`x64` `aria2c` binaries inside the sandbox container (`<ApplicationSupportDirectory>/myapps_downloads/bin/aria2c`) alongside `brew install aria2` guidance.
- **System AI**: Shares the `myapps_ai_platform` Darwin bridge and `FoundationModels` weak-linking contract with iOS (`@available(macOS 26.0, *)`, verified in CI by `tool/check_weak_link.sh`).

## iOS

- **Bundle, icons & deployment target**: `CFBundleDisplayName` is `MyAnime!!!!!`, minimum deployment target **iOS 13.0**. App icons use padded default, dark, and tinted sources (`assets/icon/app_icon_ios*.png` via `tool/generate_ios_icons.dart` and `flutter_launcher_icons`), and `.myanimeitem` shares the macOS UTI declaration. Signed App Store IPAs require Apple signing and provisioning profiles outside CI; CI packages an unsigned `full`-flavor sideload IPA (`MyAnime_sideload.ipa`).
- **Home-screen & lock-screen widgets**: The `UpNextWidget` WidgetKit extension (`ios/UpNextWidget/`, bundle ID `com.yuanzhe.myAnime.UpNextWidget`, deployment target **iOS 14.0**, embedded before *Thin Binary*) shares App Group `group.com.yuanzhe.myAnime` with `Runner` (which weak-links `WidgetKit` so iOS 13 launch compatibility is preserved). `myapps_widget` writes widget envelopes to the App Group `UserDefaults` and reloads `MyAnimeUpNextWidget` timelines (see [`shared-widget.md`](shared-widget.md) and [`features/home-screen-widgets.md`](features/home-screen-widgets.md)).
- **System AI (`FoundationModels`)**: Bridged by `packages/myapps_ai/packages/myapps_ai_platform/` (`sharedDarwinSource: true`, channel `com.yuanzhe.myapps_ai/genai`), guarded by `#if canImport(FoundationModels)` and `@available(iOS 26.0, macOS 26.0, *)`, and weak-linked (`tool/check_weak_link.sh` verifies `LC_LOAD_WEAK_DYLIB` in CI so builds launch cleanly on iOS 18 and earlier). Apple Private Cloud Compute entitlements are intentionally omitted.
- **Downloads**: Episode download and multi-library features are disabled on iOS (`DownloadCapability.isSupported == false`); tracking, sync, backups, widgets, AI, and `full`-build online search and resource browsing are supported.

## Android

- **Toolchain & SDK floor**: `minSdk = 26` (Android 8.0, required by ML Kit GenAI), Gradle `9.3.1`, Android Gradle Plugin `9.1.1`, Kotlin `jvmTarget = JvmTarget.JVM_17` via `compilerOptions` (with core library desugaring enabled). `android/gradle.properties` retains `android.builtInKotlin=false` and `android.newDsl=false` (with `org.jetbrains.kotlin.android` declared `apply false` in `settings.gradle.kts`) while upstream Flutter plugins still apply the Kotlin Gradle Plugin directly.
- **Pinned dependencies & R8 rules**:
  - `file_picker` is pinned to exact `10.3.7` (the last release that applies KGP for `builtInKotlin=false` while compiling against `flutter.compileSdkVersion` for AGP 9 AAR checks).
  - `flutter_inappwebview` uses `6.2.0-beta.3` for AGP 9 ProGuard compatibility.
  - System AI pins `com.google.mlkit:genai-prompt:1.0.0-beta4` and `kotlinx-coroutines-android:1.10.2`, with `<package android:name="com.google.android.aicore"/>` declared in `AndroidManifest.xml` `<queries>`.
  - `android/app/proguard-rules.pro` preserves ML Kit (`com.google.mlkit.**`, `com.google.android.gms.internal.mlkit_**`), `kotlinx.coroutines.**`, and SMB (`com.hierynomus.**`, `net.engio.mbassy.**`, `*Annotation*`) classes under R8 release shrinking.
- **Home-screen widgets**: `UpNextWidgetProvider` (2×2) and `UpNextStripWidgetProvider` (2×1) extend `myapps_widget`'s `EnvelopeWidgetProvider` using standard `@RemoteView` widgets (`FrameLayout`, `LinearLayout`, `TextView`, `ImageView` — never plain `<View>`, which launchers reject) and Material You `values-v31` / seed fallback colors.
- **Downloads, SAF, SMB & bundled `aria2c` (`full` flavor)**:
  - `DownloadsChannel.kt` (`com.yuanzhe.my_anime/downloads`) manages persistable SAF folder trees (`ACTION_OPEN_DOCUMENT_TREE`), SMB2/SMB3 shares via `smbj` (`SmbManager.kt`), loopback-only (`127.0.0.1`) HTTP Range video streaming (`SafStreamServer` / `SmbStreamServer`), and `DownloadForegroundService` (`dataSync`).
  - `tool/build_android_aria2.sh` compiles PIE, **16 KB page-aligned** `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) from `aria2` 1.37.0 + static OpenSSL 3.5 LTS + zlib 1.3.1 into `android/app/src/full/jniLibs/`. `FLAVOR=full` packages them with `useLegacyPackaging = true` (verified by `tool/check_full_has_aria2.sh`, exporting system CAs to `android_cacerts.pem` at runtime), whereas `FLAVOR=store` excludes `**/libaria2c.so` (verified by `tool/check_store_no_aria2.sh`).

## Dynamic color

`MyAnimeApp.build` applies wallpaper-derived palettes from `dynamic_color` **only on Android 12+** (`!kIsWeb && defaultTargetPlatform == TargetPlatform.android`). Windows and macOS are intentionally excluded because `dynamic_color` reports the OS accent color rather than a wallpaper palette there, which would override MyAnime!!!!!'s deep-purple brand identity (`AppTheme.seedColor`).

## Desktop API server, tray, and launch-at-startup

`lib/shared/services/local_api_server.dart` runs an optional **desktop-only** Shelf HTTP server (disabled by default; default `localhost:7788`):

- **Access control**: Listening on non-loopback addresses (such as `0.0.0.0`) requires Basic Auth credentials and refuses unsafe unauthenticated startup. When credentials are configured, HTTP Basic Auth is enforced on **every** non-`OPTIONS` request, including loopback.
- **Browser origin protection**: Requests carrying an `Origin` header from anything other than `http`/`https` on `localhost` or a loopback IP receive `403` with no CORS headers (CLI scripts and `curl` without `Origin` are unaffected; allowed local origins are echoed explicitly rather than `*`).

### Endpoints

| Endpoint | Notes |
| --- | --- |
| `GET /ping` | Health check |
| `POST /anime/search` | Multi-source search via `AnimeSearchService.searchAll()` (`query`, optional `language`, `limit`) |
| `POST /anime/add` | Create a new local anime record |
| `GET /anime/list` | Returns `{total, counts, data}` (`season`: `current`, `YYYYQn`, `unassigned`, `all`) |
| `GET /anime/unwatched` | Currently aired unwatched episodes (JST dates serialized as UTC ISO-8601 `Z`) |
| `GET /anime/history` | Returns `{total, counts, data}` for completed/watched history |
| `GET /anime/ranking` | Rated anime `{total, filters, sort, limit, data}` (`scoreSource=personal\|external`, optional `externalSource`) |

### Tray and startup

`lib/shared/services/tray_service.dart` manages desktop system-tray menus (Show / Quit), minimize-to-tray, and close-to-tray across Windows, macOS, and Linux branches; `launch_at_startup` configures per-user login auto-start.

## Connectivity detection

`connectivity_plus` gates unattended background metadata updates (`noCellular` on mobile by default). Because the plugin reports transport link type (`wifi`, `mobile`, `ethernet`, `vpn`) rather than OS metered-network flags (`NET_CAPABILITY_NOT_METERED`), a Wi-Fi tether/hotspot or active VPN cannot be distinguished from unmetered Wi-Fi — a limitation stated explicitly in both Settings and [`features/metadata-auto-update.md`](features/metadata-auto-update.md).

## Verification scope and current hardware gaps

Automated unit, widget, golden, and multi-viewport adaptive layout tests execute cross-platform via `flutter test`, and GitHub Actions compiles release artifacts across Android (`full` APK + `store` AAB with `aria2c` inclusion/exclusion gates), Windows x64, Windows ARM64, iOS (`full` sideload IPA + `FoundationModels` weak-link gate), and macOS (`full` DMG + `FoundationModels` weak-link gate). Physical on-device AICore / Apple Intelligence inference, Android 12+ live wallpaper dynamic color, and multi-host live SMB/WebDAV hardware acceptance require real target hardware when modifying native channels or media engines.
