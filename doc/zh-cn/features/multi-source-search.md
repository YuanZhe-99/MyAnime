# 多源番剧检索

`lib/features/anime/services/anime_search_service.dart`（底层依托 `packages/myapps_resources` 中的五个元数据适配器与 `MetadataClient.mergeResults`）提供跨语言多源番剧检索、同番候选合并及按 URL 刷新资料库信息，**仅在 `full` 构建风味中向界面开放**（见 [`../architecture.md`](../architecture.md)）。

## 数据源与提供字段

每次查询并行向五个公开数据源各请求最多 10 条结果（单个数据源超时或报错按空结果处理，确保任一外部站点故障不会阻断整体搜索）：

| 字段 | `bangumi.tv`（v0 API） | MyAnimeList（Jikan v4） | AniList（GraphQL） | `acgsecrets.hk`（JSON-LD） | `filmarks.com`（HTML） |
|---|---|---|---|---|---|
| `title` / `titleJa` | ✅ | ✅ | ✅ | ✅ | 仅主标题 |
| `titleRomaji` / `titleEn` | — | ✅ | ✅ | — | — |
| `synonyms` | ✅（`infobox`） | ✅ | ✅ | ✅ | — |
| `episodes` | ✅ | ✅ | ✅ | 有则提取 | — |
| `firstAirDate` | ✅ | ✅ | ✅ | ✅ | — |
| `endDate` | ✅（`infobox`） | ✅ | ✅ | — | — |
| `airDayOfWeek` | ✅（`infobox`） | ✅ | ✅ | — | — |
| `airTime` | — | ✅（仅限 JST） | ✅ | — | — |
| `format` / `status` | — | ✅ | ✅ | — | — |
| `durationMinutes` | — | ✅ | ✅ | — | — |
| `genres` / `studios` | ✅（标签＋`infobox`） | ✅ | ✅ | — | — |
| `score` / `votes` / `rank` | ✅ | ✅ | ✅（无排名） | — | — |
| `coverImageUrl` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `summary` | ✅ | ✅ | ✅ | — | — |
| `relations`（按 URL 刷新） | ✅（`/subjects`） | ✅（`/full`） | ✅（`Media(id:)`） | — | — |

### 放送排期规范化细节

- **AniList 真实排期提取**：优先读取 `nextAiringEpisode.airingAt`（已完结作品回退读取首条 `airingSchedule` 节点，均无时才回退 `startDate.weekday`），将 Unix 时间戳换算为日本标准时间（`UTC+9`）。
- **`25:00` 深夜放送日对齐**：日本电视编排将凌晨 **04:00 JST** 前的时段归入前一晚深夜档（例如周四凌晨 `01:00` 存为周三 `"25:00"`），同步平移 `airDayOfWeek` 与自然日 `firstAirDate`，确保 `getEpisodeCalendarDate()` 精准落在官方放送日而不会因星期不符向后跳一周。
- **时区与自由文本星期校验**：Jikan 的 `broadcast.time` 仅在 `broadcast.timezone == "Asia/Tokyo"` 时采信；`parseBangumiWeekday` 兼容简繁中文与日文星期写法，遇到 `不定期` 等非固定排期安全返回 `null`。

## 两阶段跨语言检索与流式返回

`searchAll(query, {preferredLanguage, onResults, onProgress})` 最多并行执行两轮查询：

1. **第一轮——按源定向文字变体**：向 `bangumi.tv` 发送简体变体，向 `acgsecrets.hk` 发送繁体变体，向 `filmarks.com` 附带 `Accept-Language: ja`，向 MyAnimeList 与 AniList 发送原始查询词。
2. **第二轮——跨语言补搜（backfill）**：从第一轮相关度达到 `0.45` 的命中结果中提取最多三个跨语言标题（含假名的日文名、罗马音／英文名、纯汉字中文名），**仅针对第一轮零结果的来源**用其最擅长的语言补查一次（使中文输入也能搜到仅索引日文名的 `filmarks.com`）。最多补搜一轮，绝不递归。

- **流式部分结果与进度标签**：任一来源在任一轮返回后立即通过 `onResults` 推送重新按相关度排序的合并列表，同时通过 `onProgress` 更新各来源状态芯片（加载中、命中条数对勾或失败图标，两轮各自使用独立进度分母）。
- **相关度打分**：`relevance(result, queryVariants)` 在原始文本与 `foldTitle` 归一化形式（半角、小写、去标点、OpenCC 转简体）上对全部已知标题与别名综合计算 LCS-Dice、字符集 Dice 与包含度得分。

## acgsecrets.hk 季度页面

由于 `acgsecrets.hk` 没有搜索接口，`_searchAcgsecrets` 并行拉取四个季度页面（`https://acgsecrets.hk/bangumi/<YYYYMM>/`：当前季、下一季及前两季，单页 15 秒超时），将解析后的 JSON-LD 条目（含在途请求）在内存中缓存 **30 分钟**，逐条容错解析数值或字符串形式的 `numberOfEpisodes` 与单值或数组形式的 `alternateName`，在本地筛选出模糊匹配得分 `>= 0.3` 的条目。

## 跨源候选合并（`AnimeMatchPage`）与 `AnimeSearchDialog`

- **统一匹配页（`AnimeMatchPage`）**：调用 `MetadataClient.mergeResults` 将各数据源指向同一部作品的高置信结果合并为一张候选卡，支持集中核对一致字段、按来源点选差异字段、从跨源封面画廊选图，并一站式完成剧集资源源绑定。
- **独立搜索对话框（`AnimeSearchDialog`）**：支持按相关度、首播日期、集数或来源排序（缺值一律沉底）、按来源与是否有封面／首播日过滤、按来源折叠分组，以及长按（桌面悬停）查看完整多语言标题。

## 按已存 URL 刷新资料库信息

`fetchByUrl(url)` 与 `refreshAll(urls)` 按 ID 重新抓取 `anilist.co/anime/<id>`、`myanimelist.net/anime/<id>` 及 `bgm.tv` / `bangumi.tv` / `chii.in` `/subject/<id>`（顺序拉取 `/v0/subjects/<id>` 与关联条目 `/v0/subjects/<id>/subjects`），经 `AnimeExternalMeta.mergedWith` 增量折叠进 `externalMeta`，绝不触碰个人评分、观看进度或 `modifiedAt`（见 [`metadata-auto-update.md`](metadata-auto-update.md) 与 [`series-linking.md`](series-linking.md)）。

## 构建风味门控

`AnimeSearchService` 自身不做风味拦截，以便桌面端 `LocalApiServer`（[`../platform-notes.md`](../platform-notes.md)）直接调用。所有移动端与商店构建可达的界面入口——`router.dart`（`AnimeMatchPage` 与 `AnimeEditPage` 分流）、`anime_edit_page.dart`、`anime_detail_page.dart`（*刷新资料库信息*与 `SequelInfoService`）、`recommendations_page.dart`、`management_page.dart`、`settings_page.dart` 以及 `main.dart`（`MetadataUpdateService`）——均显式以 `AppFlavor.isFull` 门控。数据源如有变动须同步更新 `PRIVACY_POLICY.md`。
