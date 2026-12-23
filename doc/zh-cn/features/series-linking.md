# 系列关联

MyAnime!!!!! 将同一部作品的多季正片、分割放送（split cour）、剧场版与 OVA 自动或手动归入有序的**系列**，统一驱动详情页**系列**卡片、上一季／下一季跳转按钮、缺失续作提示、片库推荐先后顺序以及管理页**按系列查看**视图。核心实现位于 `lib/features/anime/services/series_service.dart`、`manage_grouping.dart`、`lib/shared/utils/season_label.dart` 与 `lib/features/anime/views/series_widgets.dart`（模块索引见 [`../functions/INDEX.md`](../functions/INDEX.md)），持久化字段为 `Anime.seriesLink`（[`../data-formats.md`](../data-formats.md)）。

## 核心概念

| 术语 | 含义 |
|---|---|
| **系列（Series）** | 属于同一部作品的有序番剧记录集合。 |
| **手动关联的系列（Curated series）** | 共享用户操作生成的 `seriesLink.seriesId` UUID 的记录组；自动归组绝不拆分或合并两个手动关联系列。 |
| **自动归入的系列（Derived series）** | 在内存中根据资料库关联关系与归一化基础标题确定性算出的分组（`auto:<最小成员 id>`），不向磁盘写入任何字段。 |
| **自动记录（Auto record）** | 未携带 `seriesLink` 的记录，可被自动归入系列或无歧义地附着到单一手动系列。 |
| **独立记录（Standalone record）** | `seriesLink.standalone == true` 的记录；不加入任何系列，也不吸引其他记录。 |

## 自动归组与默认季标签修正

`SeriesIndex.build` 在不修改存储的前提下以近似线性时间构建全库系列分组：

- **基础标题键与季序号**：汇总 `title`、`titleJa`、`externalMeta.titleRomaji`、`externalMeta.titleEn` 与全部 `synonyms`，转半角后剥离季数／分割／完结标记（`stripSeasonMarkers`：`第N季`/`第N期`、`Season N`、`2nd Season`、`S2`、`Part N`、`Cour N`、`The Final Season`、`最终季`/`完結編`、末尾罗马数字 `II`–`IV`），经 `AnimeSearchService.foldTitle` 归一化并过滤过短词根（少于 2 个汉字／假名或 4 个拉丁字符）。季序号优先读取标题中的显式季标（无编号最终季记为 `99`），其次读 `Anime.season`，否则为 `1`。
- **默认季标签自动修正**：当记录的 `season` 仍为默认季标签（`Season 1` 或空）时，`loadFixingSeasonLabels` 与 `AnimeEditPage` 会从标题中的显式季数（先剔除 `Part 2`、`第2クール` 等分割放送标记）自动导出 `Season N`，并经 `patchSeasonLabels` 写回且**保留 `modifiedAt` 不变**；用户自定义过的季标签（如 `S2`、`第二季`、`游郭篇`）绝不会被覆盖。
- **三级连接边（由强到弱）**：
  1. **E1 —— 资料库关联边（强度 3）**：任一方 `externalMeta.relations` 以 `prequel`、`sequel`、`parent`、`sideStory` 或 `summary` 指向另一方（见[资料库关联关系](#资料库关联关系)）。
  2. **E2 —— 同标题异季边（强度 2）**：`displayTitle` 完全相同且去空白后的 `season` 不同。
  3. **E3 —— 基础标题键边（强度 1）**：共享基础标题键，且不构成疑似重复项（季序号相同且 `firstAirDate` 同一天或一侧缺失者交由 [`duplicate-detection.md`](duplicate-detection.md) 处理）。
- **确定性并查集合并**：先在自动记录间求连通分量；某自动分量仅在存在唯一一个持最高强度边的手动系列时才并入该手动系列（平局不并入任何一方，避免误融合两个手动系列）。系列内成员优先按显式 `order` 升序排列，其次按 `firstAirDate`（空值排末）、季序号、`createdAt` 与 `id` 排序。

## 资料库关联关系

按 URL 刷新（`fetchByUrl`／后台刷新，以及在 `AnimeMatchPage` 保存后后台静默执行的 `refreshRelationsInBackground`）会填充 `externalMeta.relations`：

- **规范键（`canonicalDatabaseKey`）**：将 `anilist.co/anime/<id>` → `anilist:<id>`、`myanimelist.net/anime/<id>` → `mal:<id>` 以及 `bgm.tv` / `bangumi.tv` / `chii.in` `/subject/<id>` → `bgm:<id>` 跨 `infoUrl` 与 `externalMeta.ratings[].sourceUrl` 统一规约，即使第一季用日文名、第二季用中文名录入也能精准相连。
- **关联类型作用**：`prequel`、`sequel`、`parent`、`sideStory` 与 `summary` 生成 E1 归组边；`spinOff`（衍生作品）与 `alternative`（不同版本）仅在管理系列面板中作为带标注的**关联建议**展示（得分 `1.0`，排在基础标题相似度 `>= 0.6` / 有序相似度 `>= 0.5` 的候选之前）；`other` 仅保存不连边。
- **缺失续作提示**：当某系列最后一部作品列出了片库中尚不存在的 `sequel` 时，详情页系列卡上方会直接显示**下一部：\<标题\>（\<来源\>）**提示卡（`full` 构建自动拉取并同步封面缩略图与简介；见 [`categories-and-recommendations.md`](categories-and-recommendations.md#缺失续作卡片)），点击即以 `NextSeasonPrefill.fromRelation` 预填打开新增／匹配页。

## 手动系列整理与跨模块协同

`SeriesEditor` 的所有编辑操作均通过 `AnimeStorage.addOrUpdateAll` 一次性原子落盘，并写入全新的 UTC `modifiedAt`：

- **首次编辑自动固化（materialise）**：对自动归入的系列执行关联或重排时，先为当前全部成员写入同一个新 `seriesId` UUID。
- **关联到系列／移出系列／拖动重排／交由应用自动归组／添加下一季**：通过详情页**系列**卡片菜单（未成系列时为顶栏关联图标）操作，在分栏宽屏上弹出居中 `Dialog`（`560 × 640`），窄屏上弹出底部面板。点击系列成员或上一季／下一季均以独立键值推入路由栈，支持多级返回。
- **同步、分享与重复合并联动**：`seriesLink` 随常规整记录 WebDAV 三方合并同步（冲突弹窗在两侧 `seriesLink` 不同时单独列出系列状态行），`.myanimeitem` 导出时剥离且导入时强制丢弃（[`share-and-import.md`](share-and-import.md)），本地重复项合并时整块继承主记录或首条备选记录的 `seriesLink`。
