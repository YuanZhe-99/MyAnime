# 桌面小组件

**Android** 与 **iOS** 提供两款**「待看」**桌面小组件，无需打开应用即可查看今日更新数与待看剧集队列（桌面端操作系统无此表面）。底层外层封装传输与预览组件来自 `packages/myapps_widget`（见 [`../shared-widget.md`](../shared-widget.md)）。

| 尺寸 | Android | iOS |
|---|---|---|
| **2×2（大号）** | `UpNextWidgetProvider`（2 × 2 格，可缩放） | `systemSmall` 主屏小组件（iOS 14+） |
| **2×1（横条）** | `UpNextStripWidgetProvider`（2 × 1 格，可缩放） | `accessoryRectangular` 锁屏／待机显示（StandBy）小组件（iOS 16+） |

## 显示内容

计数口径与首页完全一致（[`home-management-statistics.md`](home-management-statistics.md)）：状态为 `unwatched` 且 JST 播出时刻（未填 = `23:59` JST）已过的剧集计入**待看**，而**「今日」**跟随首页日历的时间基准设置（默认 JST，可选本地时区）。

- **2×2 小组件**：顶部应用标识与今日播出更新数胶囊、醒目的**待看集数**与对应番剧部数，以及至多两行按播出时间最早排列的待看队列（Android 高度低于 `150 dp × scale` 或 iOS 字号高于 `120%` 时自动收为一行）。全部追平后显示*已全部追平*与下一集即将播出的时间。
- **2×1／锁屏横条**：柔和色块展示待看集数（清零时显示对勾），右侧展示队首番剧及今日更新数（或下一集播出时间／*今日无更新*）。
- 点击任一小组件直接打开 MyAnime!!!!!。

### 字号

**设置 › 桌面小组件**（`HomeWidgetSettingsPage`，仅 Android 与 iOS 显示）分别为**大号小组件**（`widgetTextScale`）与**横条小组件**（`widgetStripTextScale`，未单独调整前默认跟随 `widgetTextScale`）提供独立的 **90%–150%**（步长 10%，默认 100%）缩放滑块与基于真实片库渲染的 `HomeWidgetPreview` 实时预览卡片：

- 在 Android 上，`HomeWidgetPreview` 通过 `HomeWidgetService.placedSizes` 读取启动器分配给首个已放置实例的真实网格尺寸，使换行截断与队列行数贴合桌面实况（未放置时以及在 iOS 上使用 3×2 与 3×1 默认尺寸按 75% 比例绘制）。

## 原生设计与数据流

- **Android**：采用 RemoteViews XML 布局，在 Android 12+ 上使用系统圆角 `system_app_widget_background_radius` 与壁纸动态取色（`values-v31` / `values-night-v31`），在 Android 8–11 上回退为 `#673AB7` 种子色派生的 Material 3 色阶。
- **iOS**：在 `UpNextWidget` 应用扩展（`group.com.yuanzhe.myAnime`）内使用 SwiftUI WidgetKit 绘制，配备 SF Symbols、柔和品牌渐变、iOS 17+ `containerBackground` 与适配着色主屏及锁屏的 `widgetAccentable` 标记。

小组件从不直接读取 `anime_data.json`。每当片库保存、同步／恢复重载、应用回到前台，或切换界面语言、日历时间基准与小组件字号时，`HomeWidgetService.notifyDataChanged()` 经 2 秒防抖计算轻量快照，通过 `myapps_widget` 发布 `myanime.upNext` 外层封装：

```json
{
  "v": 1,
  "kind": "myanime.upNext",
  "pv": 1,
  "generatedAt": 1769605200000,
  "textScale": 1.0,
  "privacy": "normal",
  "refreshAt": [],
  "payload": {
    "timeZone": "Asia/Tokyo",
    "airedUnwatched": 2,
    "queueSize": 1,
    "episodes": [
      { "id": "…", "t": "Title", "e": 3, "at": 1768568400000, "w": false }
    ],
    "labels": {
      "appName": "MyAnime", "toWatch": "…", "today": "…", "caughtUp": "…",
      "noUpdates": "…", "next": "…", "episode": "EP {n}", "series": "{n} series"
    },
    "stripTextScale": 1.0
  }
}
```

### 应用关闭期间如何保持准确

`payload.episodes` 不仅携带当前待看队首，还一并写入未来 **8 天**内即将播出的最多 80 条剧集及其 UTC 毫秒时间戳（`at`）与已看／跳过标记（`w`），使原生端无需唤醒 Flutter 即可随时间递进重算：
- **Android** 在每次重绘时实时重算（系统至少每 30 分钟触发一次 `updatePeriodMillis`）。
- **iOS** 为未来 24 小时内的每个播出时刻及次日零点构建 WidgetKit 时间线条目。

## 隐私说明

小组件快照严格仅保存在本机（绝不同步、备份或分享）。需注意，将小组件添加到主屏（或 iOS 锁屏）后，待看番剧标题会直接显示在屏幕上，移除小组件即可停止展示。
