# lib/features/downloads/views/media_library_page.dart

归属于「管理」大模块的独立多媒体库与扫描整理子页面（`/media-library`，受 `DownloadCapability.isSupported` 门控）。包含「媒体库」（按库筛选、支持按名称 / 最新添加 / 拖动自定义顺序的排序菜单、一键同步随库便携 SQLite `.myanime_index.db`、默认收起的番剧分组卡片、可折叠后台复制/移动进度收纳栏、醒目的第几季第几集主标题配小字原始文件名、续播进度条显示、单集/整组复制到其他媒体库、离线/SMB 播放、可取消的分享/导出进度与删除）与「扫描整理」（按库增量扫描、行内手动修正番剧/集数、整理移动或就地关联），顶栏可直跳 `DownloadTasksPage` 与 `DownloadSettingsPage`。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `MediaLibraryPage` | 组件 | A | 媒体库 / 扫描整理双页签子页（store 构建与 iOS 不可用），番剧分组默认收起并支持自定义排序。 |
| `reorderCustomLibraryKeys` | 函数 | B | 在完整自定义顺序列表中调整当前可见番剧分组的位置，同时保留被筛掉媒体库中番剧的相对顺序。 |
| `showCopyToLibraryPickerDialog` | 函数 | A | 打开非阻塞目标媒体库选择弹窗（支持复制或校验后移动），由 `MediaLibraryPage` 与 `ResourcePicker` 复用。 |
| `_MediaLibraryPageState._buildTransferProgressTray` | 方法 | A | 在媒体库页签顶部渲染可折叠的后台复制进度收纳栏，展示实时进度、速率与取消/重试/清除操作。 |
| `_MediaLibraryPageState._showCopyToLibraryDialog` | 方法 | B | 将单集或整组剧集加入后台库间复制/移动队列并自动展开进度收纳栏。 |
| `_MediaLibraryPageState._refreshPortableIndexes` | 方法 | B | 不重扫文件夹，一键刷新各在线本地/SMB 库的 `.myanime_index.db`（自动迁移旧版 `.myanime_index.json`）。 |
| `_MediaLibraryPageState._runScan` / `_applySelected` | 方法 | A | 执行跳过未变更文件的增量扫描，并执行整理移动或就地关联。 |
| `_MediaLibraryPageState._editProposal` | 方法 | B | 打开自包含的 `_EditProposalDialog` 手动修正番剧、集数或特别篇标记。 |
