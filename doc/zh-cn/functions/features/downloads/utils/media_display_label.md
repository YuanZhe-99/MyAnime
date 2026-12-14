# lib/features/downloads/utils/media_display_label.dart

由 `MediaLibraryPage`、`DownloadTasksPage` 与 `ResourcePicker` 共用的纯展示格式化辅助函数，避免超长字幕组发布文件名遮挡第几季第几集信息。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `formatSeasonTag` | 函数 | B | 格式化简洁的本地化季数标签（如 `第1季` / `Season 1`，保留自定义非数字标签与 `Part N`）。 |
| `formatEpisodeHeadline` | 函数 | A | 组合季数与集数/特别篇信息为醒目标题（如 `第1季 第2集` / `Season 1 · Ep 2`）。 |
| `formatLibraryEntryDisplay` | 函数 | A | 为 `LocalLibraryEntry` 生成醒目的第几季第几集主标题以及下方小字原始文件名。 |
| `formatDownloadTaskDisplay` | 函数 | A | 为 `DownloadTask` 生成番剧+季集主标题以及下方小字原始发布文件名。 |
| `formatLibraryGroupTitle` | 函数 | B | 当媒体库分组标题尚未包含非默认季数标记时自动补充季数后缀。 |
