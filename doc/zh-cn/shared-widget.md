# 共享桌面小组件基础（`MyApps-Widget`）

Android 与 iOS 桌面小组件的外层封装序列化、原生存储桥接、已放置尺寸查询、待处理交互队列以及设置预览控件统一维护在 `MyApps-Widget` Git 子模块中（`packages/myapps_widget`，相对路径 `../MyApps-Widget.git`，当前固定于 `v0.2.0`）。面向用户的桌面小组件展示逻辑与 MyAnime!!!!! 专属 `payload` 格式见 [`features/home-screen-widgets.md`](features/home-screen-widgets.md)。

## 职责边界

MyAnime!!!!! 依赖 `packages/myapps_widget/packages/myapps_widget`（方法通道桥接及 Android/iOS 原生插件）与 `packages/myapps_widget/packages/myapps_widget_ui`（预览卡片容器与字号缩放滑块），二者底层共用 `myapps_widget_core`（详见 `packages/myapps_widget/doc/en-us/`）。

- **`MyApps-Widget` 负责**：带版本号的外层封装格式（`v`、`kind`、`pv`、`generatedAt`、`textScale`、`privacy`、`refreshAt`、`payload`）、Dart/Kotlin/Swift 三端容错读取器、方法通道 `com.yuanzhe.myapps_widget/bridge`、Android `EnvelopeStore` / `EnvelopeWidgetProvider`、iOS `MyAppsWidgetKit.swift` App Group 读取器与 `WidgetCenter.shared.reloadTimelines(ofKind:)`、`placedSizes` 启动器实测尺寸查询以及 `WidgetPreviewSurface`。
- **MyAnime!!!!! 负责**：
  - 保持公开接口稳定的门面 `HomeWidgetService`（`lib/shared/services/home_widget_service.dart`：`isSupported`、`init`、`notifyDataChanged`、`refresh`、`placedSizes`、`labelsFor`、`buildSnapshot`、`jstToUtc`、`clampTextScale`、`kind = 'myanime.upNext'`、`appGroupId = 'group.com.yuanzhe.myAnime'`）。
  - `myanime.upNext` 业务负载（`pv = 1`：`timeZone`、`airedUnwatched`、`queueSize`、`episodes`、`labels`、`stripTextScale`）。
  - 原生渲染端：Android `UpNextWidgetProvider`（2×2）与 `UpNextStripWidgetProvider`（2×1）及其 RemoteViews XML 布局和 Material You 配色，以及 iOS `UpNextWidget` WidgetKit 扩展（`ios/UpNextWidget/UpNextWidget.swift`）。
  - `HomeWidgetSettingsPage` 与 `HomeWidgetPreview`（`widgetTextScale` 与 `widgetStripTextScale`），以及 `LicensePage` 上的 GPL-3.0 署名。

## 传输存储键与旧快照回退

| 平台 | 存储位置 | 外层封装键名 | 刷新机制 |
|---|---|---|---|
| **Android** | 私有 `myapps_widget` `SharedPreferences` | `envelope.myanime.upNext` | `EnvelopeStore.requestUpdate` 向 `UpNextWidgetProvider` 与 `UpNextStripWidgetProvider` 发送广播 |
| **iOS** | App Group `group.com.yuanzhe.myAnime` `UserDefaults` | `myapps_widget.envelope.myanime.upNext` | `WidgetCenter.shared.reloadTimelines(ofKind: "MyAnimeUpNextWidget")`（`#available(iOS 14.0, *)`） |

当新外层封装尚未写入时（例如从旧版本刚升级、尚未打开过主应用前），Android 与 iOS 原生读取端均会自动回退读取旧版扁平快照 `myanime_widget_snapshot`。若遇到更高外层协议版本（`tooNew`）或损坏的 JSON，则安全绘制空白占位状态而不会导致启动器或扩展崩溃。

## 验证

修改 `HomeWidgetService` 或升级 `packages/myapps_widget` 后，运行 `flutter analyze` 与 `flutter test test/home_widget_service_test.dart test/widget_text_scale_prefs_test.dart`。Kotlin 与 Swift 原生集成在 `.github/workflows/build.yml` 的 Android 与 iOS 构建任务中自动编译校验；主屏添加与锁屏实际观感需在 Android 与 iOS 真机上确认。
