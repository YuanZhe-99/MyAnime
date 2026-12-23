# Shared Home-Screen Widget Foundations (`MyApps-Widget`)

Android and iOS home-screen widget envelope serialization, native storage transport, placed-size queries, pending-action queues, and preview UI controls live in the `MyApps-Widget` Git submodule (`packages/myapps_widget`, relative URL `../MyApps-Widget.git`, pinned at `v0.2.0`). For user-facing widget behavior and MyAnime!!!!!'s payload schema, see [`features/home-screen-widgets.md`](features/home-screen-widgets.md).

## Ownership

MyAnime!!!!! depends on `packages/myapps_widget/packages/myapps_widget` (method-channel bridge and Android/iOS native plugin) and `packages/myapps_widget/packages/myapps_widget_ui` (preview card container and text-scale slider controls), both backed by `myapps_widget_core` (documented under `packages/myapps_widget/doc/en-us/`).

- **Owned by `MyApps-Widget`**: The versioned outer envelope schema (`v`, `kind`, `pv`, `generatedAt`, `textScale`, `privacy`, `refreshAt`, `payload`), tolerant Dart/Kotlin/Swift readers, method channel `com.yuanzhe.myapps_widget/bridge`, Android `EnvelopeStore` / `EnvelopeWidgetProvider`, iOS `MyAppsWidgetKit.swift` App Group reader and `WidgetCenter.shared.reloadTimelines(ofKind:)`, `placedSizes` launcher dimension queries, and `WidgetPreviewSurface`.
- **Owned by MyAnime!!!!!**:
  - `HomeWidgetService` (`lib/shared/services/home_widget_service.dart`) as the stable application facade (`isSupported`, `init`, `notifyDataChanged`, `refresh`, `placedSizes`, `labelsFor`, `buildSnapshot`, `jstToUtc`, `clampTextScale`, `kind = 'myanime.upNext'`, `appGroupId = 'group.com.yuanzhe.myAnime'`).
  - The `myanime.upNext` payload (`pv = 1`: `timeZone`, `airedUnwatched`, `queueSize`, `episodes`, `labels`, `stripTextScale`).
  - Native widget views: Android `UpNextWidgetProvider` (2×2) and `UpNextStripWidgetProvider` (2×1) with RemoteViews XML layouts and Material You colors, plus the iOS `UpNextWidget` WidgetKit extension (`ios/UpNextWidget/UpNextWidget.swift`).
  - `HomeWidgetSettingsPage` and `HomeWidgetPreview` (`widgetTextScale` and `widgetStripTextScale`), plus GPL-3.0 attribution on `LicensePage`.

## Transport, storage keys, and legacy fallback

| Platform | Storage Location | Envelope Key | Redraw Mechanism |
|---|---|---|---|
| **Android** | Private `myapps_widget` `SharedPreferences` | `envelope.myanime.upNext` | `EnvelopeStore.requestUpdate` broadcasts to `UpNextWidgetProvider` and `UpNextStripWidgetProvider` |
| **iOS** | App Group `group.com.yuanzhe.myAnime` `UserDefaults` | `myapps_widget.envelope.myanime.upNext` | `WidgetCenter.shared.reloadTimelines(ofKind: "MyAnimeUpNextWidget")` (`#available(iOS 14.0, *)`) |

If no envelope exists yet (for example immediately after upgrading an older installation before the app opens once), both native readers fall back to the legacy flat `myanime_widget_snapshot` record. Envelopes with an unrecognized newer outer version (`tooNew`) or corrupt JSON render the widget's clean empty state rather than crashing the launcher or extension.

## Verification

Run `flutter analyze` and `flutter test test/home_widget_service_test.dart test/widget_text_scale_prefs_test.dart` after modifying `HomeWidgetService` or upgrading `packages/myapps_widget`. Native Kotlin and Swift integration is compiled across Android and iOS jobs in `.github/workflows/build.yml`; physical launcher placement and lock-screen rendering require target Android and iOS devices.
