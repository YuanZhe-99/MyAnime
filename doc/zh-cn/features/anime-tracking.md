# 番剧模型与追踪逻辑

核心领域模型为 `lib/features/anime/models/anime.dart` 中的 `Anime`（模块索引见 [`../functions/INDEX.md`](../functions/INDEX.md)）。各字段的 JSON 序列化细节与 `extraJson` 规范见 [`../data-formats.md`](../data-formats.md)；本文档说明季度（cour）排期定位、JST 播出日期计算、状态与评分规则、本地存档元数据以及详情／编辑页双栏布局。

## 季度定位（Quarter placement）

季度划分遵循日本动画放送档期（一季 cour 约三个月）：

- `startQuarter` 由 `firstAirDate.month` 推导 `(year, quarter)`：1–3 月 → Q1，4–6 月 → Q2，7–9 月 → Q3，10–12 月 → Q4。
- `airsInQuarter(year, quarter)` 判断一部番剧是否应出现在指定季度列表中：
  - **设置了 `manualType`**（且非 `longRunning`）时，从 `startQuarter` 起跨越固定季度数：`allAtOnce` / `singleCour` 为 1 季，`halfYear` 为 2 季，`fullYear` 为 4 季（**`manualType` 始终优先于集数估算**）。
  - **未设置 `manualType`** 且已知 `endEpisode` 时，结合集数与周偏移计算实际放送周数 `actualWeeks = (episodeCount - 1) + weekOffsetFor(lastEpisode)`，按每季约 2 周容差映射跨越季度数（`<= 15` → 1，`<= 28` → 2，`<= 41` → 3，`<= 54` → 4，超出按 `ceil(weeks / 13)`）。
  - **长篇连载**（`endEpisode == null` 且无 `manualType`）按从 `firstAirDate` 起 51 周估算区间重叠。
  - 未填写 `firstAirDate` 的记录归入管理页的**其他**分页。

## 剧集播出日期与深夜跨日规则

`getEpisodeAirDate(episodeNumber)` 与 `getEpisodeCalendarDate(episodeNumber)` 均从 `firstAirDate` 加上 `(episodeOffset + weekOffsetFor(episodeNumber))` 个日历周，并在星期不一致时向后对齐到下一个 `airDayOfWeek`，确保第 1 集绝不落在 `firstAirDate` 之前：

- `getEpisodeAirDate()` 叠加上 JST `airTime`（未填默认按 `23:59` JST 计），将 `>= 24:00` 的日本深夜放送时刻（如 `"25:00"` = 次日凌晨 `01:00`）换算为真实的 UTC/JST 播出瞬时时刻。
- `getEpisodeCalendarDate()` 刻意不做时间跨日滚动，即使 `airTime` 为 `24:00`/`25:00` 也保留在放送编排当日的日历格上。

## 观看状态、个人评分与外部资料库信息

- **派生观看状态**：`completed`、`watching`、`dropped` 与 `notStarted` 由 `episodeStatuses` 动态算出（见 [`../data-formats.md`](../data-formats.md)）。
- **个人评分与外部评分严格分离**：
  - `AnimeRating` 保存用户自己的 `0–10` 分制总分与五项子评分（`visual`、`story`、`character`、`music`、`enjoyment`），展示在详情页独立的**评分**卡片中，驱动个人统计与排行榜。
  - `externalMeta.ratings` 保存各外部资料库归一化至 `0–10` 分的公开评分及来源 URL，展示在下方的**资料库信息**卡片中。应用在线搜索结果或执行后台刷新（[`multi-source-search.md`](multi-source-search.md)、[`metadata-auto-update.md`](metadata-auto-update.md)）绝不会改写 `AnimeRating`、`episodeStatuses` 或其他用户字段；涉及核心字段的差异一律生成更新建议等待确认。

## 本地存档元数据

每部番剧可附带可选的 `AnimeLocalArchive` 记录（`localArchive`；见 [`../data-formats.md`](../data-formats.md#animelocalarchive)），登记实体或 NAS 收藏情况（是否存档 `archived`、片源 `BD`/`DVD`/`WEB`/`TV`、分辨率 `2160p`–`480p`、存档份数 `copies` 及自由文本的资料仓库代码或位置 `location`）：

- 在编辑页可折叠的**本地存档**分区编辑，在详情页以只读卡片展示，并可在管理页视图与筛选面板中按**全部／已存档／未存档**过滤。
- 通过 WebDAV 在用户自己的多台设备间同步并纳入本地备份，但在导出 `.myanimeitem` 分享文件时自动剥离，且从不绘制到 PNG 分享卡上（[`share-and-import.md`](share-and-import.md)）。

## 观看入口、详情页布局与编辑／匹配页布局

- **统一观看入口（`openAnimeWatch`）**：首页与详情页在根导航器上共用 `openAnimeWatch`。`full` 构建将已存自定义 HTTP(S) 观看链接与已绑定剧集资源（`ResourcePicker`、本地／SMB 就绪媒体卡及内置 `media_kit` 播放器）整合展示，优先续播最近暂停的未看集，其次定位最早未看集（播放超过 95% 自动将带编号集标为已看；见 [`watch-url-lookup.md`](watch-url-lookup.md#播放进度)）。`store` 构建直接调用外部浏览器打开有效的自定义链接，并自动忽略已停服的 `anime1.me` 域名。
- **详情页自适应双栏布局**：在满足 `useDetailTwoPane`（[`../adaptive-layout.md`](../adaptive-layout.md) 中的 `canSplitLayout`）的窗口上，左栏固定展示封面、标题、排期信息行、分类标签、观看行与观看进度条；右栏独立滚动展示评分卡、资料库信息卡、本地存档卡、备注、缺失续作提示与系列卡、相关推荐卡及分集网格。
- **编辑页与统一匹配页自适应布局**：`full` 构建的新增与编辑进入全屏 `AnimeMatchPage`（第 1 步跨源合并候选搜索＋直接手填；第 2 步窄屏双页签／宽屏双栏完成一致与差异字段点选、封面画廊挑选、多资源源绑定及 `Get / Real` 集数偏移滑块校准）。`store` 构建（及纯手填模式）使用 `AnimeEditPage`，双栏模式下左栏固定封面选择器与主副标题，右栏在同一 `Form` 内滚动其余字段。
