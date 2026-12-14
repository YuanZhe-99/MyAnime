# lib/features/anime/views/anime_match_page.dart

全屏统一工作流，将多源在线检索、番剧资料合并与手填编辑、自定义观看链接管理、多资源源多选绑定及可视化集数对齐融合为一体。

- **Step 1（`AnimeMatchStep.search`）：** 并行检索全部资料库适配器，通过 `AnimeSearchService.mergeResults` 将高置信度同番合并为一条候选卡（支持切换展开单源），并与「直接手填 / 直接编辑」并列。
- **Step 2（`AnimeMatchStep.configure`）：** 手机端采用双选项卡（`① 番剧资料`、`② 资源与对齐`），折叠屏展开与桌面端遵循 `useDetailTwoPane` 左右双栏并排显示。
  - **番剧资料页签：** 并排封面画廊（当前封面、各源封面、本地相册）；各源一致项仅需单开关「采用 / 忽略」；各源差异项以卡片并列展示并支持原地「✎ 自定义」手填；支持自动合并多源 `externalMeta` 评分与标签。
  - **资源与对齐页签：** 按 `resourceSources` 为每个资源适配器独立建卡，自动发现精准条目 ID 与疑似/关键词匹配（同时显示可读名称、条数与最新资源），支持同源多选、站内换词检索、自定义 HTTP(S) `watchUrl` 一键清空（走 `AnimeEpisodeService.editWatchPage`）、季号选择，以及带 `SeriesIndex` 上一季自动续接建议的 `EpisodeOffsetAligner`。
- **Store 版隔离：** `!AppFlavor.isFull` 时直接退化为 `AnimeEditPage`，不初始化任何在线检索或资源适配器。

## 声明

| 声明 | 种类 | Tier | 用途 |
|---|---|---|---|
| `AnimeMatchStep` | 枚举 | B | 切换 Step 1（`search`）与 Step 2（`configure`）。 |
| `AnimeMatchPage` | 组件 | A | 全屏统一检索、融合编辑与多源资源匹配页；支持接收来自 `MetadataUpdatesPage` 的 `initialCandidate` 直接进入 Step 2，免二次搜索。 |
| `_ProviderDraft` | 类 | B | 维护单个资源适配器的多选绑定、对齐草稿与预览结果。 |
| `_initData` | 方法 | B | 读取现有记录、上一季完结集数偏移建议与已保存绑定。 |
| `_runMetadataSearch` | 方法 | A | 并行检索资料库并实时聚合同番候选。 |
| `_selectMergedCandidate` | 方法 | A | 用选定合并候选填充 Step 2 并启动各资源源自动发现。 |
| `_discoverResources` | 方法 | A | 仅调用各 `ResourceAdapter.search` 并整合可信 ID，不访问外部资料库。 |
| `_toggleProviderMatch` | 方法 | B | 切换单个资源候选的多选状态并刷新实时对齐预览。 |
| `_save` | 方法 | A | 下载选定封面并原子保存资料、`watchUrl` 变更与各源多选绑定。 |
