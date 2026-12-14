# lib/features/downloads/views/media_library_page.dart

归属于「管理」大模块的独立多媒体库与扫描整理子页面（`/media-library`，受 `DownloadCapability.isSupported` 门控）。包含「媒体库」（按库筛选、一键同步随库 `.myanime_index.json`、离线/SMB 播放与导出/定位/删除）与「扫描整理」（按库增量扫描、行内手动修正番剧/集数、整理移动或就地关联），顶栏可直跳 `DownloadTasksPage` 与 `DownloadSettingsPage`。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `MediaLibraryPage` | 组件 | A | 媒体库 / 扫描整理双页签子页（store 构建与 iOS 不可用）。 |
| `_MediaLibraryPageState._refreshPortableIndexes` | 方法 | B | 不重扫文件夹，一键刷新各在线本地/SMB 库的 `.myanime_index.json`。 |
| `_MediaLibraryPageState._runScan` / `_applySelected` | 方法 | A | 执行跳过未变更文件的增量扫描，并执行整理移动或就地关联。 |
| `_MediaLibraryPageState._editProposal` | 方法 | B | 打开自包含的 `_EditProposalDialog` 手动修正番剧、集数或特别篇标记。 |
