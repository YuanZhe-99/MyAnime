# Platform Notes

Platform-specific caveats, plus the desktop-only local API server, tray behavior, and
launch-at-startup handling. See [`architecture.md`](architecture.md) for build flavors and
[`features/multi-source-search.md`](features/multi-source-search.md) for how the API server
reuses the shared search service.

## Windows

- The Inno Setup installer is defined in `installer.iss`; output goes to `build/installer/`.
- The installer creates Start Menu shortcuts — shortcuts are **not** created programmatically.
- App icon: `windows/runner/resources/app_icon.ico`.
- File association: `.myanimeitem` -> `MyAnimeItem` -> `my_anime.exe "%1"`, via registry entries
  in `installer.iss`.
- Inno uses `#ifdef ARM64` to build both x64 and ARM64 installers from one script.

## macOS

- App name is `MyAnime!!!!!` in `macos/Runner/Configs/AppInfo.xcconfig`.
- `com.apple.security.network.client` must be present in both `DebugProfile.entitlements` and
  `Release.entitlements` for network access.
- Custom app icons are generated with `flutter_launcher_icons`.
- `.myanimeitem` file association uses UTI `com.yuanzhe.my-anime.myanimeitem` in `Info.plist`.
- On-device AI (1.6.0) uses the same plugin and weak-link rules as iOS below; the deployment target
  stays macOS 13.0.

## iOS

- `CFBundleDisplayName` is `MyAnime!!!!!` in `Info.plist`.
- HTTPS network access needs no special entitlement.
- iOS app icons use dedicated padded sources for default, dark, and tinted modes:
  `assets/icon/app_icon_ios.png`, `assets/icon/app_icon_ios_dark.png`,
  `assets/icon/app_icon_ios_tinted.png`.
- `.myanimeitem` file association uses the same UTI declarations as macOS.
- App Store IPA requires signing/provisioning and is not built by CI.
- **On-device AI (1.6.0):** Apple's Foundation Models framework is bridged by the local Flutter
  plugin `packages/myapps_ai/packages/myapps_ai_platform/` (a tracked directory, not a submodule), declared with
  `sharedDarwinSource: true` so one Swift source serves iOS and macOS. It registers the
  `com.yuanzhe.myapps_ai/genai` channel and exposes no Dart API; the Flutter tool integrates it like
  any other plugin, so no `project.pbxproj` was edited. FoundationModels is **weak-linked**
  (`s.weak_frameworks` in the podspec; under Swift Package Manager the `@available` guards make the
  linker weak-link it) and every use sits behind `#if canImport(FoundationModels)` and
  `@available(iOS 26.0, macOS 26.0, *)`, so the deployment target stays iOS 13.0 and the app still
  launches on iOS 18 and earlier. Building the bridge needs the Xcode 26 SDK; with an older SDK
  `canImport` is false and the plugin answers `unsupported`. No entitlement or `Info.plist` key is
  needed. See [`on-device-ai.md`](on-device-ai.md).
- **Home-screen widgets:** the `UpNextWidget` WidgetKit app extension (`ios/UpNextWidget/`,
  bundle id `com.yuanzhe.myAnime.UpNextWidget`, deployment target iOS 14) is a hand-added target in
  `project.pbxproj`, embedded by Runner's *Embed Foundation Extensions* phase, which sits before
  *Thin Binary* to avoid Xcode's build-cycle error. Runner and the extension share the App Group
  `group.com.yuanzhe.myAnime` (`Runner/Runner.entitlements`, `UpNextWidget/UpNextWidget.entitlements`);
  a signed build needs that App Group enabled on both App IDs, while the CI `--no-codesign` build
  does not. Runner stays at iOS 13.0 and links WidgetKit with `-weak_framework WidgetKit`. Since
  1.9.5 the shared `myapps_widget` plugin (MyApps-Widget, registered by the generated plugin
  registrant in `didInitializeImplicitFlutterEngine`) writes the App Group and calls `WidgetCenter`
  behind `#available(iOS 14.0, *)`; the extension compiles
  `packages/myapps_widget/apple/MyAppsWidgetKit/MyAppsWidgetKit.swift` through a file reference. The
  third-party `home_widget` plugin is not used: it requires iOS 14 and pulls Glance/Compose into
  Android. See [`shared-widget.md`](shared-widget.md) and
  [`features/home-screen-widgets.md`](features/home-screen-widgets.md).

## Android

- `android/app/build.gradle.kts` should use `import java.util.Properties`.
- **Home-screen widgets:** two RemoteViews `AppWidgetProvider`s (`widget/UpNextWidgetProvider.kt`,
  2×2; `widget/UpNextStripWidgetProvider.kt`, 2×1) registered in `AndroidManifest.xml`, with no
  extra Gradle dependency. Colors come from `res/values*/widget_colors.xml`: Material You system
  colors in `values-v31`/`values-night-v31`, seed-derived Material 3 tones below Android 12. The
  corner radius is `system_app_widget_background_radius` on Android 12+. Since 1.9.5 the shared
  `myapps_widget` plugin stores the envelope in the private `myapps_widget` shared preferences and
  broadcasts the redraw; both providers extend its `EnvelopeWidgetProvider`. Widget layouts may use only `@RemoteView` classes
  (`FrameLayout`, `LinearLayout`, `TextView`, `ImageView`, …): a plain `<View>` spacer made the
  launcher reject the 2×2 widget with "Couldn't add widget" in 1.9.2. See
  [`features/home-screen-widgets.md`](features/home-screen-widgets.md).
- **Kotlin migration state (app side migrated):** Gradle wrapper `9.3.1`, AGP `9.1.1`, and the app
  no longer applies `kotlin-android`. The Kotlin `jvmTarget` is set by a top-level
  `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` block — deliberately **not**
  `jvmToolchain` (which requires a real JDK 17 install) and **not** `kotlinOptions` (removed).
  `android/gradle.properties` keeps the Flutter-migrator compat flags `android.builtInKotlin=false`
  and `android.newDsl=false`, because several plugins still apply Kotlin Gradle Plugin (KGP)
  directly — setting `builtInKotlin=true` breaks every KGP-applying plugin (verified). Keep
  `org.jetbrains.kotlin.android` declared (`apply false`) in `settings.gradle.kts`; KGP-applying
  plugins resolve it from there.
- **`file_picker` is pinned to exactly `10.3.7`** (not a caret constraint) because it is the last
  release that both applies KGP itself (required while `builtInKotlin=false`) *and* compiles
  against `flutter.compileSdkVersion` (required by AGP 9 AAR metadata checks). `10.3.9+` and
  `11.x` rely on AGP's built-in Kotlin and fail to compile in compat mode; `10.3.2` and older pin
  `compileSdk 34` and fail the metadata check. Its Dart API is `FilePicker.platform.*`.
- Keystore properties should use nullable casts such as `as String?`.
- Core library desugaring is enabled.
- **`minSdk` is 26 since 1.6.0**, set explicitly in `defaultConfig` instead of
  `flutter.minSdkVersion` (24), because the ML Kit GenAI library requires API 26. This drops
  Android 7.0 and 7.1. `tools:overrideLibrary` with run-time guards was rejected: it risks
  class-verification crashes on API 24 and 25.
- **On-device AI dependencies are pinned exactly:** `com.google.mlkit:genai-prompt:1.0.0-beta4` (a
  beta API with no deprecation policy) and `org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2`.
  Both build on the current toolchain (AGP 9.1.1, KGP 2.2.20, `builtInKotlin=false`).
- **R8 keep rules:** the release build type adds `proguardFiles("proguard-rules.pro")`.
  `android/app/proguard-rules.pro` keeps `com.google.mlkit.**`,
  `com.google.android.gms.internal.mlkit_**` and `kotlinx.coroutines.**` (without them a release
  build fails at run time in a way that looks like an unsupported device, while debug builds work),
  and keeps `com.hierynomus.**`, `net.engio.mbassy.**` and `*Annotation*` while suppressing R8
  warnings for `org.bouncycastle.**` and optional Java EE `javax.el.**` references from
  `mbassador`'s unused `ElFilter`.
- `AndroidManifest.xml` has `<package android:name="com.google.android.aicore"/>` in `<queries>`, so
  the AICore version is visible on API 30 and later.
- `GenAiChannel` (`packages/myapps_ai/packages/myapps_ai_platform/android/src/main/kotlin/com/yuanzhe/myapps_ai/GenAiChannel.kt`) is attached in
  `MainActivity.configureFlutterEngine` next to the share and file-open channels and detached in
  `onDestroy`, which closes the AICore client. See [`on-device-ai.md`](on-device-ai.md).
- Signing is optional locally via `key.properties`; CI uses GitHub Secrets.
- `FileProvider` and `FLAG_ACTIVITY_NEW_TASK` support share/import flows (see
  [`features/share-and-import.md`](features/share-and-import.md)).

## Dynamic color (1.7.0)

The app uses stock Material 3 colors generated from one seed color (deep purple, `AppTheme.seedColor`). Both interface styles (Material 3 and the default Expressive, 1.7.1) share these colors.
On **Android 12 and newer** the `dynamic_color` plugin supplies the wallpaper-derived (Material You)
scheme and the app uses it instead of the seed, in light and dark. On **Android 11 and older**, **iOS**,
**Windows**, **macOS** and any other platform the seed scheme applies.

Desktop is excluded on purpose. On Windows and macOS the plugin does not return a wallpaper palette; it
returns the system **accent color**, and using that would replace the app's own seed color, so each app
in the series would look like whatever accent the user picked instead of keeping its identity.
`MyAnimeApp.build` therefore passes the plugin's schemes to `AppTheme` only when
`!kIsWeb && defaultTargetPlatform == TargetPlatform.android` (see
[`functions/app/app.md`](functions/app/app.md) and [`functions/app/theme.md`](functions/app/theme.md)).
Android dynamic color has not been verified on a device yet.

## Desktop API server, tray, and launch-at-startup

`local_api_server.dart` is a **desktop-only** Shelf server. It is disabled by default and
controlled from Settings.

- Default listen address: `localhost`.
- Default port: `7788`.
- Users may set `0.0.0.0` for LAN access.
- Non-loopback listening requires API credentials; an unsafe non-localhost startup without
  credentials is refused outright.
- Browser requests must come from a local origin (1.6.7): an `Origin` header other than `http`/`https`
  on `localhost` or a loopback IP gets `403` for every method and no CORS headers. Requests without an
  `Origin` header (curl, scripts) are unaffected; an allowed origin is echoed back rather than `*`.
- When credentials **are** configured, HTTP Basic Auth is required for every non-`OPTIONS`
  request, **including loopback** — so a page on an allowed local origin still cannot read the API
  without them. Without credentials configured, loopback requests are allowed and non-loopback
  requests are rejected.

### Endpoints

| Endpoint | Notes |
| --- | --- |
| `GET /ping` | Health check |
| `POST /anime/search` | Calls `AnimeSearchService.searchAll()` — see [`features/multi-source-search.md`](features/multi-source-search.md) |
| `POST /anime/add` | Add an anime record |
| `GET /anime/list` | Returns `{total, counts, data}` |
| `GET /anime/unwatched` | Unwatched aired episodes |
| `GET /anime/history` | Returns `{total, counts, data}` |
| `GET /anime/ranking` | Rated anime, returns `{total, filters, sort, limit, data}` |

- Anime API item JSON includes the derived `status` (`completed`, `watching`, `dropped`, or
  `notStarted`), progress counts, URLs, cover path, notes, modified timestamp, and an optional
  rating summary, while preserving older fields for backward compatibility.
- `/anime/ranking` filters include all/quarter/year/range, anime type, rating field, sort order,
  and result limit.
- `/anime/ranking` also takes `scoreSource=personal|external` (default `personal`) and, with
  `external`, an optional `externalSource=<name>` to pin one database instead of averaging every
  source that scored the anime. Both are echoed back in `sort`. The default keeps every existing
  client's answer unchanged; `externalSource` without `scoreSource=external` is a `400`.
- Season filters include `current`, `YYYYQn`, `unassigned`, and `all`; `all` may sample returned
  rows while still keeping full counts accurate.
- API date serialization converts JST-derived episode dates to UTC strings with a trailing `Z`.

### Tray and startup

`tray_service.dart` handles desktop tray behavior: Show, Quit, minimize-to-tray, close-to-tray, and
macOS/Linux/Windows branches. `launch_at_startup` (the package) handles desktop auto-start.

## Connectivity detection

`connectivity_plus` (added in 1.5.0) gates the background metadata updater. It supports all four
target platforms and comes from the same `plus` family already in use (`share_plus`,
`package_info_plus`, `wakelock_plus`), so it needs no per-platform wiring beyond `pub get`. On
Android it merges its own `ACCESS_NETWORK_STATE` permission into the manifest.

**It reports the link type, not whether the link is metered.** This limit is real and worth stating
plainly, because the setting it drives is called "don't use cellular data":

- A device on a phone's Wi-Fi hotspot reports `wifi` while the uplink is cellular. Undetectable.
- A mobile VPN may report `vpn` and mask the underlying transport.
- Android exposes a correct answer through `NetworkCapabilities.NET_CAPABILITY_NOT_METERED`, but
  `connectivity_plus` does not surface it.

So the `noCellular` policy is a good heuristic, not a guarantee. A plugin failure is treated as
"allowed" rather than blocking the feature on a platform that cannot answer. See
[`features/metadata-auto-update.md`](features/metadata-auto-update.md).


## Player dependencies (1.6.4)

The macOS implementation is vendored from the published 1.2.0-beta.3 archive with the patch from upstream PR [#2870](https://github.com/pichillilorenzo/flutter_inappwebview/pull/2870), immutable commit `8db1d528a2dc467112ec5e1a5233172f3dd828b4`. Xcode 26.6 rejects the published 1.2.0-beta.3 implementation: its presentation-context protocol conformance is available from macOS 10.14, but the required method is marked 10.15. The patch moves the conformance into a 10.15-available provider, retains it for the session lifetime and releases it on disposal. The upstream Git tree omits six Swift files present in the archive, so the complete published runtime is retained in `packages/flutter_inappwebview_macos`. Only this macOS package uses the path override; replace it with an official release containing the fix when available. The app's minimum macOS version remains 13.0.

media_kit 1.2.6 / media_kit_video 2.0.1 provide native playback; since 1.6.5 the app draws its own controls over media_kit's `Video` and keeps its wakelock, pause-in-background and fullscreen behavior; flutter_inappwebview 6.2.0-beta.3 provides the fallback. Windows needs NuGet at build time and WebView2 at runtime. Upstream media_kit_libs_windows_video 1.0.11 ships x64-only libmpv/ANGLE. The vendored MIT package preserves upstream x64 checksums and builds a registration stub on ARM64; media_kit_video then uses its upstream no-library stub. ARM64 selects the website player before attempting media resolution. Other native initialization or decoding failures also fall back. Missing WebView support exposes an explicit browser button. Keep the existing MSVC coroutine compatibility define used by CI (`CL: /D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` in `build.yml`). A local Windows build with MSVC 14.51 needs the same define in the `CL` environment variable, plus `/FS` when a previous failed build left a compiler holding the plugin's PDB: `$env:CL = '/FS /D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS'`.

WebView is pinned to 6.2.0-beta.3 because stable 6.1.5 uses an Android ProGuard API removed by this project's AGP 9.1.1; the [upstream release fixes AGP 9 compatibility](https://pub.dev/packages/flutter_inappwebview/versions/6.2.0-beta.3/changelog). Treat the prerelease dependency as a platform acceptance risk until device playback is verified.

## Phase 2 downloads and platform storage

- **Windows (`full`):** User-chosen local folders via native directory picker and SMB shares via authenticated UNC paths (`SmbConnector`). On Windows ARM64, where upstream `media_kit_libs_windows_video` lacks libmpv, `MyAnimeDownloadService.openLocalEntryInPlayer` opens local files directly in the system default media player instead of falling back to WebView. `Aria2ProcessManager.discoverBinary` checks app-private `<ApplicationSupportDirectory>/myapps_downloads/bin/aria2c.exe`, WinGet (`%LOCALAPPDATA%\Microsoft\WinGet\Links\aria2c.exe`), Scoop, Chocolatey, and `PATH`; `DownloadSettingsPage` offers both one-tap app-private install (`DesktopAria2Installer`, zero system environment changes, native x64/ARM64 static `motrixapp/aria2`) and direct `winget install aria2.aria2`.
- **macOS (`full`):** `DebugProfile.entitlements` and `Release.entitlements` declare `com.apple.security.files.user-selected.read-write` and `com.apple.security.files.bookmarks.app-scope`; `AppDelegate.swift` (`com.yuanzhe.my_anime/downloads_macos`) persists and restores security-scoped bookmarks across restarts, mounts SMB shares via `NetFS`, and supports Finder reveal. Because macOS builds run inside App Sandbox, `DownloadSettingsPage` offers one-tap app-private install directly into the sandbox container (`<ApplicationSupportDirectory>/myapps_downloads/bin/aria2c`, ad-hoc signed standalone `arm64`/`x64` binary with zero non-system dylibs) alongside copyable `brew install aria2` Terminal guidance.
- **Android (`full`):** `DownloadsChannel.kt` (`com.yuanzhe.my_anime/downloads`) uses SAF (`ACTION_OPEN_DOCUMENT_TREE`, hinting `Movies/`), persists URI permissions, connects to SMB2/SMB3 shares via `smbj` (`SmbManager.kt`), streams SAF/SMB videos to `media_kit` through loopback-only `SafStreamServer` / `SmbStreamServer`, and drives `DownloadForegroundService` (`foregroundServiceType="dataSync"`). `tool/build_android_aria2.sh` cross-compiles PIE, 16 KB page-aligned `libaria2c.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) from official `aria2` 1.37.0 + OpenSSL 3.5 LTS (`no-shared no-module`) + zlib 1.3.1 into `android/app/src/full/jniLibs/` (gitignored, cached in CI). `android/app/build.gradle.kts` bundles those binaries with `useLegacyPackaging = true` on `FLAVOR=full` and always excludes `**/libaria2c.so` on `FLAVOR=store`; CI enforces both sides with `tool/check_full_has_aria2.sh` and `tool/check_store_no_aria2.sh`. At runtime `Aria2ProcessManager` exports Android's system CA store into `<stateDir>/android_cacerts.pem` for `--ca-certificate` and stores `dht.dat` in writable app state.
- **iOS:** Phase 2 downloads are deferred and disabled by `DownloadCapability.isSupported`; `Info.plist` file sharing remains off. See [`features/downloads.md`](features/downloads.md).
