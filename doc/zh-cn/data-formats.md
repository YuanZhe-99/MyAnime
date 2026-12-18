# 数据格式

自 2.1.5 起，版本 1 的 `library_meta` 写入时新增 `uuid` 和 `revision`。主库镜像文件名包含实际目录或目录树 URI 的 SHA-256 摘要。`.myanime_index.lock` 协调媒体库写入，与 WebDAV 独立。HTTP 验证标识存放在暂存目录的 `*.validator.part` 文件中。

P3 公共资料实现与适配见 [shared-ui.md](shared-ui.md)，格式和模块顺序保持不变。

本页描述 `Anime` 数据模型（`lib/features/anime/models/anime.dart`）、所有遇到未知 JSON 处使用的向前兼容模式，以及应用持久化到磁盘的完整文件清单。这些记录如何跨设备合并见 [`sync.md`](sync.md) 和 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)。构建在这些字段之上的季度归属逻辑见 [`features/anime-tracking.md`](features/anime-tracking.md)。

## `Anime` 模型

### 身份

- `id` — UUID，在编辑、同步和合并中保持稳定。
- `title` — 主显示标题（中文/英文）。为 null 时改用 `titleJa`。
- `titleJa` — 可选的日文标题。`title`/`titleJa` 至少设置一个。
- `season` — 季标识字符串，如 `"Season 1"`。自 1.6.1 起，当某个标题指明第 N 季时，默认标签
  （`Season 1` 或空）会被替换为 `Season N`，且不改动 `modifiedAt`——见 [`features/series-linking.md`](features/series-linking.md)。

### URL

- `infoUrl` — 来源/参考页面（也是搜索结果保存其来源 URL 的地方）。
- `watchUrl` — 流媒体/观看页面。

### 播出日程

- `airDayOfWeek` — 动画播出的星期几，日本时间，编码为 **周一 = 1 .. 周日 = 7**。当 `effectiveType` 为 `allAtOnce` 时为 null。
- `airTime` — 日本时间的播出时刻字符串，如 `"21:00"`。深夜档使用超过午夜的值，如 `"25:00"`（指下一个日历日的 01:00）——这是日本电视排播的真实惯例，模型的 `getEpisodeAirDate()` 显式支持通过把小时值 ≥ 24 的时长加到计划播出日期的午夜上来解析。
- `firstAirDate` — 可选的首集日期。

当 `airDayOfWeek` 与 `firstAirDate` 的星期几不一致时，剧集日期向前吸附到播出日的下一次出现，因此第 1 集绝不会早于 `firstAirDate`。`getEpisodeAirDate()`（JST 时间戳，应用深夜回卷）和 `getEpisodeCalendarDate()`（JST 日历日期，不回卷——即使对 `24:00`/`25:00` 时刻也留在计划播出日期上）都实现同样的前向吸附。

### 剧集

- `startEpisode` — 首集编号，默认 1。
- `endEpisode` — 末集编号；`null` 表示长期连载/未知终点。`totalEpisodes` 在 `endEpisode` 已设置时派生为 `endEpisode! - startEpisode + 1`，否则为 `null`。
- `episodeStatuses` — 逐剧集状态映射（键 = 剧集编号），值为 `EpisodeStatus`（`unwatched`、`watched`、`skippedThisWeek`）。
- `episodeWeekOffsets` — 为一次性放送、延期和日程修正做的累计周调整。`weekOffsetFor(episodeNumber)` 对每个键 `<=` 请求剧集编号的偏移条目求和，该累计偏移直接进入两个剧集日期 getter 和季度归属（见 [`features/anime-tracking.md`](features/anime-tracking.md)）。

### 状态派生

观看状态（`AnimeViewingStatus`：`completed`、`watching`、`dropped`、`notStarted`）**由 `episodeStatuses` 派生**，不作为单独字段存储。没有持久化的"状态"值会与剧集数据失同步。

### `AnimeType`

```dart
enum AnimeType {
  singleCour,   // ≤13 episodes
  halfYear,     // 14–26 episodes
  fullYear,     // 27–52 episodes
  longRunning,  // no end episode set, ongoing
  allAtOnce,    // all episodes released at once (Netflix style)
}
```

- `autoType` 纯粹按上面阈值从集数推断类型。
- `manualType` 是可选的覆盖，设置后**总是优先**：`effectiveType` 在 `manualType` 存在时返回它，否则回退到 `autoType`。

### `AnimeRating`

可选的逐动画评分，带一个手动总分和五个子分，全部在 0–10 量表上：

- `overall` — 手动总分。
- `visual`、`story`、`character`、`music`、`enjoyment` — 子分（画面/导演、剧情、角色、音乐/音效、观感/推荐）。

`effectiveOverall` 在 `overall` 已设置时返回它；否则对非 null 的子分求平均（`scores.fold(...) / scores.length`），只在每个子分也都是 null 时返回 `null`。简言之：**手动总分优先；为空时，有效总分为已填子分的平均。**

### `AnimeExternalMeta` 与 `AnimeExternalRating`

可选的每部番剧记录，保存**由在线搜索从外部番剧资料库拉取的公开元数据**（见
[`features/multi-source-search.md`](features/multi-source-search.md)）。存放在 `externalMeta` 键下：

```json
"externalMeta": {
  "synonyms": ["Frieren at the Funeral"],
  "titleRomaji": "Sousou no Frieren",
  "titleEn": "Frieren: Beyond Journey's End",
  "format": "TV",
  "status": "FINISHED",
  "durationMinutes": 24,
  "genres": ["Adventure", "Drama"],
  "studios": ["Madhouse"],
  "endDate": "2024-03-22T00:00:00.000Z",
  "ratings": [
    {
      "source": "AniList",
      "sourceUrl": "https://anilist.co/anime/154587",
      "score": 9.2,
      "scoreMax": 10.0,
      "votes": 300000,
      "rank": 1,
      "fetchedAt": "2026-08-26T12:00:00.000Z"
    }
  ],
  "refreshedAt": "2026-08-26T12:00:00.000Z"
}
```

- `synonyms` — 各语言的别名，按各来源的报告原样保存。
- `titleRomaji` / `titleEn` — 罗马音标题与英文标题。它们**不会**替换 `title` / `titleJa`，只是额外的
  名称，用于展示、搜索对话框的「全部名称」面板，以及两阶段搜索的跨语言补搜查询。
- `format` — 作品形式（`TV`、`MOVIE`、`OVA`、`ONA`、`SPECIAL`），按来源报告原样保存。它**不是**
  `AnimeType`：`AnimeType` 描述的是季度长度并驱动排期，而 `format` 只是描述性元数据。
- `status` — 各来源报告的播出状态（`FINISHED`、`RELEASING`、`Finished Airing` 等）。刻意不做归一化：
  观看状态仍由 `episodeStatuses` 推导，此字段绝不参与其中。
- `durationMinutes` — 单集时长。
- `genres`、`studios` — 类型标签与制作公司。
- `endDate` — 已知时的完结日期。
- `refreshedAt` — 上次刷新的 UTC 时间戳。
- `watchProgress` — **已于 1.9.9 移除**（Anime1.me 停服；此前为 1.5.7–1.9.8）。已保存 JSON 中
  `externalMeta` 内残留的 `watchProgress` 对象会经 `extraJson` 原样保留，确保新旧记录往返不丢数据。
- `relations` —— 自 1.6.0 起，各资料库列出的关联作品，以 `AnimeExternalRelation` 条目保存：

  ```json
  "relations": [
    {
      "source": "AniList",
      "type": "sequel",
      "targetUrl": "https://anilist.co/anime/12345",
      "title": "葬送のフリーレン 第2期",
      "format": "TV"
    },
    {
      "source": "AniList",
      "type": "other",
      "targetUrl": "https://anilist.co/anime/67890",
      "title": "Crossover Short",
      "format": "ONA",
      "rawType": "CHARACTER"
    }
  ]
  ```

  `source` 是资料库的显示名，`targetUrl` 是关联作品在该资料库上的页面。`type` 归一化为 `prequel`、
  `sequel`、`parent`、`sideStory`、`summary`、`spinOff`、`alternative` 或 `other`；来源自己的关联名映射为
  `other` 时，原样保留为 `rawType`。`title` 与 `format` 取来源报告的值（Jikan 与 bangumi.tv 不提供
  format）。只保留动画目标。本版本不认识的 `type` 在写回时原样保留，而不会降级为 `other`；每个条目内的未知键
  与其他地方一样被保留。只由刷新经 `AnimeStorage.patchExternalMeta` 写入，绝不修改 `modifiedAt`；搜索结果从不
  携带关联关系。列表为空时省略该键。系列关联会读取它——见
  [`features/series-linking.md`](features/series-linking.md)。

**`ratings` 与 `AnimeRating` 刻意分离。** `AnimeRating` 保存的是*用户自己*的评分，任何抓取都不会写入它；
`externalMeta.ratings` 保存的是各外部资料库的评分，统一归一化到 10 分制（`scoreMax`，默认 `10`）。每条
记录都保留它的来源 `sourceUrl`，这正是后续刷新时重新查询的对象——刷新流程见
[`features/multi-source-search.md`](features/multi-source-search.md)。记录以 `source` 为键：刷新某个
来源只会替换该来源的记录，其余保持不变。

`AnimeExternalMeta.mergedWith(other)` 实现这一合并。标量与列表字段只在 `other` 确实提供时才取用，因此
对 AniList 刷新（部分作品它不报告制作公司）绝不会抹掉 bangumi.tv 贡献的制作公司。`relations` 与 `ratings`
一样按来源替换：提供了关联关系的来源替换它自己先前的列表，其他来源的列表保留。

**整个对象为空时会被省略**，规则与 `AnimeLocalArchive` 相同：全空记录的 `hasAnyData` 为 false，此时
`Anime.toJson()` 不写 `externalMeta` 键，`Anime.fromJson()` 也会丢弃解析出的全空记录。从未应用过搜索
结果的番剧，其序列化结果与该字段存在之前完全一致。

**它会与不会去到哪里。** 与 `AnimeLocalArchive` 不同，这是关于作品本身的公开信息而非个人基础设施信息，
因此**不会**从分享文件中剥离。它的每个部分——包括 `ratings`、`watchProgress` 和 `relations`——都以同样方式流转：

| 场景 | 是否包含？ |
|---|---|
| 磁盘上的 `anime_data.json` | **是** |
| WebDAV 同步 | **是** —— 走普通的整记录合并，无需改动同步层 |
| 备份包 | **是** |
| 本地 HTTP API | **是** |
| 分享图片卡片 | **否** —— 从不绘制 |
| `.myanimeitem` 分享文件 | **是** —— 公开元数据，不是个人数据；自 1.6.0 起导入会带过它（更早的版本导入时会丢弃） |

### `AnimeLocalArchive`

可选的逐动画**本地下载存档**记录——是否保留了本地资源、什么画质、几份、放在哪里。存放在 `localArchive` 键下：

```json
"localArchive": {
  "archived": true,
  "source": "bd",
  "resolution": "fhd1080p",
  "copies": 2,
  "location": "NAS-01, HDD-C3"
}
```

- `archived` — 是否保留了本地资源。这是"总开关"；其余都是明细。
- `source` — `ArchiveSource`：`bd`、`dvd`、`web`、`tv`、`other`。显示为 `BD`/`DVD`/`WEB`/`TV`。
- `resolution` — `ArchiveResolution`：`uhd2160p`、`fhd1080p`、`hd720p`、`sd480p`、`other`。显示为
  `2160p`/`1080p`/`720p`/`480p`。片源与分辨率是两个独立维度，因此 `BD` `1080p` 和 `WEB` `1080p` 可以区分。
- `copies` — 保留了几份存档（正整数）。
- `location` — 自由文本的资料仓库代码或物理位置。刻意用自由文本，这样多份拷贝分散在不同地方时可以在一个字段里列出多个代码。

两个枚举都按 Dart 的 `.name` 序列化，与 `AnimeType` 和 `EpisodeStatus` 一致。枚举成员名是存储标识符而非
展示字符串——落到磁盘上的是 `fhd1080p`，用户看到的是 `1080p`。

**整个对象为空时会被省略。** `AnimeLocalArchive.hasAnyData` 为
`archived || <任一明细已设置> || extraJson.isNotEmpty`；仅当其为真时 `Anime.toJson()` 才写出
`localArchive` 键，而 `Anime.fromJson()` 会丢弃全空的解析结果。因此从未使用过该功能的动画，其序列化结果
与该功能存在之前逐字节一致——这正是新增它无需改动 WebDAV 请求金样本的原因。

**它去哪里、不去哪里。** 这是个人基础设施信息，因此：

| 界面 | 是否包含？ |
|---|---|
| 磁盘上的 `anime_data.json` | **是** |
| WebDAV 同步（用户自己的设备） | **是**——无需任何同步层改动；该字段随普通的整记录合并一起传输 |
| 备份包 | **是**——备份原样携带 `anime_data.json` |
| 本地 HTTP API（`/anime/list` 等） | **是**——绑定回环地址且受 Basic Auth 保护 |
| 分享图片卡片 | **否**——永不绘制 |
| `.myanimeitem` 分享文件 | **否**——与 `episodeStatuses`/`episodeWeekOffsets` 一起被剥离 |

该表的分享一侧见 [`features/share-and-import.md`](features/share-and-import.md)。

### `AnimeSeriesLink`

可选（1.6.0）的记录，说明用户把动画放进了哪个**系列**——见 [`features/series-linking.md`](features/series-linking.md)。存放在 `seriesLink` 键下，有两种形状：

```json
"seriesLink": {
  "seriesId": "0b5d0c1e-7f59-4f3e-9d5e-2a1c1b9e8f00",
  "order": 2
}
```

```json
"seriesLink": { "standalone": true }
```

- `seriesId` — 同一手动关联的系列所有成员共享的小写 UUID v4。
- `order` — 可选正整数：用户重排系列后该成员的位置。
- `standalone` — 仅为 `true` 时写入：用户把记录移出了所有系列。手工编辑的文件同时带 `standalone` 与 `seriesId` 时，`standalone` 胜出，`seriesId` 原样保留。

归属是共享的组 id，而不是前/后指针，因此任何记录都不会引用另一条记录的 `id`：删除、合并或导入记录不会留下悬空链接。没有该键的记录是由应用自行分组的**自动**记录；自动归入的系列不存储任何内容。

**整个对象为空时省略**（`hasAnyData`），与 `AnimeLocalArchive` 相同，因此用户从未整理过的片库序列化结果与 1.5.7 逐字节相同，无需迁移。该对象有自己的 `extraJson`，由 `withPreservedUnknownJson` 深度合并；无法解析的值——数字 `seriesId`、字符串 `order`——原样保留并视为缺失。

**它会去哪里、不会去哪里。**

| 场景 | 是否包含？ |
|---|---|
| 磁盘上的 `anime_data.json` | **是** |
| WebDAV 同步 | **是**，原样——走普通的整记录合并，无需改动同步层 |
| 备份包 | **是**，原样 |
| ZIP 导出与导入 | **是**，原样 |
| 本地 HTTP API | **否**——未改动；API 自己的记录投影不包含它 |
| 分享图片卡片 | **否** |
| `.myanimeitem` 分享文件 | **否**——导出时剥离，**导入时也丢弃**。外来的 `seriesId` 在另一个片库中毫无意义，还会把导入的记录钉在自动分组之外。这与导入会带过的 `localArchive` 有意不同。 |

### `categories`

自 1.6.0 起，用户自己的分类（见
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)）：一个由应用分类表中的分类 id 组成的 JSON 列表。

```json
"categories": ["romance", "school"]
```

| 存储值 | 含义 |
|---|---|
| 没有该键 | 自动：分类来自类型标签映射，否则来自端侧模型 |
| 非空列表 | 用户的选择；它胜出 |
| `[]` | 用户认定没有分类；同样胜出 |

**这是「为空即省略」的唯一例外。** `[]` 会被写出、同步和备份，因为丢掉它会把「无」变回自动。只有字段不存在（Dart 中为 `null`）
时才省略该键。本构建不认识的 id 会被保留并写回，但不显示；不是字符串列表的值原样保留在 `extraJson` 中并视为不存在。该字段不是个人数据：
它经普通的整条记录合并同步，包含在备份和 ZIP 导出中，保留在 `.myanimeitem` 分享文件中，导入后仍然存在。模型产生的分类**不**存放在这里——
它们在 `ai_insights.json` 中（见下文）。

### 兼容性：未知 JSON 字段保留（`extraJson`）

`Anime`、`AnimeRating`、`AnimeLocalArchive`、`AnimeExternalMeta`、`AnimeExternalRating` 和 `AnimeData`（顶层 `{animes: [...]}` 容器）各携带一个 `extraJson` 映射，保存当前应用版本不认识的任何 JSON 键。模式：

- `fromJson()` 把 `extraJson` 计算为"原始 JSON 中每个键减去该类型的已知键"（经由内部 `_unknownJson` 辅助），并且把任何无法按预期类型解析的值（如不是 `num` 的评分子分）也路由回 `extraJson`，而不是丢弃。
- `toJson()` 从 `extraJson` 的副本开始，再把已知字段覆盖在上层，因此未知键原样随行。
- `withPreservedUnknownJson(sources)` 合并来自多个候选来源的 `extraJson`（如同步合并中同一条记录的本地和远程副本），使*本*版本应用不认识的、但任一侧存在的字段在合并中存活。

这正让旧版应用在常规保存、导入或同步合并中不会静默删除新版引入的字段——`extraJson` 如何具体参与逐记录同步合并见 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md) 中的合并引擎。

### 时间戳

`modifiedAt` 是 `DateTime`，总是以 **UTC** 存储和比较（`DateTime.now().toUtc()`）。本地时间的 `modifiedAt` 值会破坏同步冲突检测，因为三方合并算法要比较可能处于不同时区的设备的时间戳——见 [`sync.md`](sync.md)。

### JSON 美化打印

所有写入磁盘的 JSON——数据文件、同步上传、备份——都使用 `JsonEncoder.withIndent('  ')`。这不只是外观问题：同步以与本地 `AnimeStorage` 保存相同的格式写入合并 JSON，因此未变化的文件在下一次同步时命中原始字符串相等快速路径，而不是触发虚假的重新上传。

## 持久化数据清单

桌面端默认应用数据目录是 `Documents/MyAnime`，移动端是平台应用文档目录。自定义存储路径存储在 `storage_config.json` 中；更改路径会迁移数据文件、备份和图像。

| 数据 | 文件 | 同步 | 备注 |
| --- | --- | --- | --- |
| 动画记录 | `anime_data.json` | 是 | 按 `id` 和 `modifiedAt` 逐记录；未知字段保留 |
| 推荐垃圾箱与相关推荐列表 | `recommendations.json` | 是 | 自 1.6.2 起：全局垃圾箱、移入垃圾箱的缺失续作卡片，以及每条记录持久保存的相关推荐列表及其自己的垃圾箱；自 1.6.3 起还有钉选，以及每部缺失续作的简介和封面缩略图；自 1.8.12 起每条相关 AI 理由记录写出它的模型标识（`aiReasonModel`）；无冲突的集合合并；首次需要时才创建 |
| 播放进度 | `playback_progress.json` | 是 | 自 1.6.5 起：应用内播放过的每一集的续播位置；每个键以较新的位置为准，看完的集保持删除；无冲突；首次需要时才创建 |
| 个人资料（名称和头像） | `profile.json` | 是 | 自 1.7.0 起：用户的名称和头像路径，各带自己的时间戳；每个字段后写者胜；无冲突；首次设置时才创建 |
| 同步的 SMB 媒体库配置 | `media_sources.json` | 是 | 自 2.1.0 起：可选第五个模块，仅保存无密码的 SMB 服务器配置（`host`、`port`、`share`、`basePath`、`username`、`domain`、`layout`、`readOnly`）；按 id 无冲突 LWW 合并；仅在保存 SMB 媒体库时创建 |
| 封面图像和头像 | `images/` | 是 | 按文件名仅引用添加式同步；自 1.7.0 起也包含个人资料头像（`images/avatar_<uuid>.jpg`） |
| 主题模式 | `storage_config.json` | 否 | 设备特有偏好 |
| 语言区域 | `storage_config.json` | 否 | 设备特有偏好 |
| 日历周起始日 | `storage_config.json` | 否 | 设备特有偏好，默认周日，日式主页日历布局激活时忽略 |
| 主页日历布局 | `storage_config.json` | 否 | 设备特有的本地 vs 日式日历标签偏好 |
| 主页日历时间基准 | `storage_config.json` | 否 | 设备特有的 JST vs 本地日期网格偏好；动画日程时间戳仍基于 JST |
| 主页日历视图格式 | `storage_config.json` | 否 | 设备特有的上次使用的日历视图（`homeCalendarFormat`：`twoWeeks` 或 `week`；缺省表示默认的整月） |
| 列表列数（分模块） | `storage_config.json` | 否 | 设备特有的首页、管理与统计列表列数偏好（`homeListColumns` / `manageListColumns` / `statsListColumns`：1–4；缺省表示自动，即填满宽度所允许的列数） |
| 管理页视图模式与系列排序 | `storage_config.json` | 否 | 设备特有（1.6.2）：`manageViewMode`（`series`；缺省表示季度视图）与 `manageSeriesSort`（`title` 或 `modified`；缺省表示最新首播在前） |
| 存储路径覆盖 | `storage_config.json` | 否 | 设备特有路径 |
| 自动备份启用 | `storage_config.json` | 否 | 设备特有配置 |
| 备份保留天数 | `storage_config.json` | 否 | 设备特有配置 |
| 提醒启用/时间/上次提醒日期 | `storage_config.json` | 否 | 设备特有的本地时间提醒配置和内部状态 |
| 桌面小组件快照 | Android `myapps_widget` shared preferences / iOS App Group `UserDefaults`，键为 `envelope.myanime.upNext` / `myapps_widget.envelope.myanime.upNext`（1.9.5；MyApps-Widget 外层封装）。1.9.4 及之前：`MyAnimeWidget` / `myanime_widget_snapshot`，仍作为回退读取 | 否 | 位于应用数据目录之外；由 `anime_data.json` 派生，每次变更都会重写；绝不备份或分享。见 [`features/home-screen-widgets.md`](features/home-screen-widgets.md) 与 [`shared-widget.md`](shared-widget.md) |
| API 服务器启用/监听地址/端口/凭据 | `storage_config.json` | 否 | 本地桌面配置；凭据不得被提交 |
| 托盘和开机自启偏好 | `storage_config.json` | 否 | 本地桌面配置 |
| 是否显示假名标签 | `storage_config.json` | 否 | 设备特有的 `kanaTabEnabled`；缺省表示隐藏（1.6.0） |
| 界面风格 | `storage_config.json` | 否 | 设备特有的 `uiStyle`（1.7.1）；仅在选择 Material 3 时写入 `"material3"`；缺省表示 Expressive（默认值，同时显示紧凑悬浮导航栏） |
| 导航位置 | `storage_config.json` | 否 | 设备特有的 `navPlacement`（1.7.2）；仅写入 `"sideOnWide"` 或 `"side"`；缺省表示 `bottom`，即每个窗口都用底栏（默认值，两种界面风格通用）；未知的值按 `bottom` 读取 |
| 侧边导航栏所在一侧 | `storage_config.json` | 否 | 设备特有的 `navRailRight`（1.7.2）；仅在侧边导航栏位于右侧时写入 `true`；缺省表示左侧（两种界面风格通用） |
| 底部导航栏样式（已被取代） | `storage_config.json` | 否 | 设备特有的 `classicNavBar`（1.7.0），1.7.1 起被 `uiStyle` 取代：为 `true` 时仍会被读取一次并视为 Material 3，并在下一次写入界面风格时移除 |
| 端侧 AI 开关与模型尺寸偏好 | `storage_config.json` | 否 | 设备特有的 `onDeviceAiEnabled` 与 `onDeviceAiPreferFast`（Android）；缺省表示关闭（1.6.0） |
| 自动分类 | `storage_config.json` | 否 | 设备特有的 `autoCategoriesEnabled`；缺省表示关闭（1.6.0） |
| 推荐 | `storage_config.json` | 否 | 设备特有的 `recommendationsEnabled`；缺省表示关闭（1.6.0） |
| 桌面小组件字号 | `storage_config.json` | 否 | 设备特有的 `widgetTextScale`（1.9.4）：0.9 到 1.5 之间的数值；缺省表示 1.0。自 1.9.7 起只作用于大号（2×2）小组件。会以 `textScale` 写入小组件快照 |
| 横条小组件字号 | `storage_config.json` | 否 | 设备特有的 `widgetStripTextScale`（1.9.7）：2×1 横条的 0.9 到 1.5 之间的数值；缺省表示「与 `widgetTextScale` 相同」，因此一旦设置便始终写入，包括 1.0。会以 `stripTextScale` 写入小组件 payload |
| WebDAV 配置 | `webdav_config.json` | 否 | 仅本地秘密/配置 |
| 同步基线快照 | `.sync_base/anime_data.json`, `.sync_base/recommendations.json`, `.sync_base/playback_progress.json`, `.sync_base/profile.json`, `.sync_base/media_sources.json` | 否 | 本地合并跟踪，每个模块一份 |
| 本地备份 | `backups/backup_*.json` | 否 | 本地恢复；v2 捆绑引用去重后的图像 blob |
| 备份图像 blob | `backups/blobs/` | 否 | 内容寻址（`sha256`）、跨备份共享、引用计数 GC |
| 后台更新队列 | `metadata_updates.json` | 否 | 设备本地的尝试/退避状态，以及已下载的更新候选；可重建的缓存 |
| 预取的候选封面 | `metadata_covers/` | 否 | 仅在启用封面预下载时存在；对应建议被处理后即清理 |
| 后台更新策略 | `storage_config.json` | 否 | 设备特有的 `metadataAutoUpdate`（`off`/`noCellular`/`always`；缺省表示移动端 `noCellular`、桌面 `always`）与 `metadataPrefetchCovers` |
| 端侧 AI 结果 | `ai_insights.json` | 否 | 本设备的 AI 分类结果缓存（1.6.0）；不备份；可重建；加载时修剪已删除记录的条目。其中的 `hiddenRecommendations` 列表在 1.6.0–1.6.1 中是本设备的*不感兴趣*列表，自 1.6.2 起迁移到 `recommendations.json`，之后保持为空 |
| AI 洞察卡片 | `ai_insight_cards.json` | 否 | 统计页洞察卡片的本设备缓存（1.9.1），键为 `statsSummary` 和 `statsRanking`：`{"version": 1, "insights": {<视图>: <AiInsightEntry>}}`；不备份；可重建；指纹变化时重新生成 |
| 下载状态、凭据与随库便携索引 | `downloads_config.json`、`downloads_state.json`、`downloads_library.json`、`library_transfers.json`、`aria2.session`、`index_cache/`、`<LibraryRoot>/.myanime_index.db` | 否 | 自 2.1.0 起（并由旧版 `.myanime_index.json` 自动迁移至 SQLite `.myanime_index.db`）：位于 `AnimeStorage.getAppDir()` 之外（`<ApplicationSupportDirectory>/myapps_downloads/` 与各媒体库根目录）；SMB 密码、本地路径、媒体库排序与自定义顺序、暂存文件与便携 SQLite 索引绝不同步，也不进入备份或 ZIP 导出 |

`metadata_updates.json` 与 `metadata_covers/` 既不同步也不备份，而这不需要任何特殊处理：同步与备份引擎
只会碰 `ModuleRegistry` 中注册的文件名外加 `images/`，而两者都没有注册进 `lib/app/data_modules.dart`。
它们确实位于 `AnimeStorage.getAppDir()` 之下，所以更换存储路径时会跟着一起迁移。见
[`features/metadata-auto-update.md`](features/metadata-auto-update.md)。

`ai_insights.json`（1.6.0）和 `ai_insight_cards.json`（1.9.1）遵循同样的机制：它也没有注册，因此既不同步也不备份，并随存储路径迁移。其 schema 见
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)。

`recommendations.json`（1.6.2）正好相反：它**已**注册，作为 `anime_data.json` 之后的第二个模块，因此它会同步、
会备份、包含在 ZIP 导出中，并有自己的 `.sync_base/recommendations.json`。其 schema 以及其合并为何从不产生冲突，见
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#文件recommendationsjson)
和 [`sync.md`](sync.md#推荐文件)。它只按 id 引用片库记录；它存储的标题只有移入垃圾箱的续作的数据库
标题，以及生成的理由。自 1.6.3 起它还保存钉选，并为每部仍在显示的缺失续作保存资料库的简介（至多 600 个字符）
和一张 base64 JPEG 封面缩略图（112 px 宽，至多 24 KB）——这些是关于作品的公开数据，卡片移入垃圾箱时删除。缩略图有意
**不**作为 `images/` 中的文件，因为该目录的同步从不删除。它不属于 `.myanimeitem` 分享文件。

`playback_progress.json`（1.6.5）是第三个已注册的模块，因此它同样会同步、会备份、包含在 ZIP 导出中，
并有自己的 `.sync_base/playback_progress.json`。它为应用内原生播放器播放过的每一集保存一个续播位置：

```json
{
  "version": 1,
  "entries": {
    "3f2b…/7": {
      "animeId": "3f2b…",
      "episode": 7,
      "pageUrl": "https://example.com/episodes/19159",
      "positionMs": 754000,
      "durationMs": 1420000,
      "updatedAt": "2026-09-26T12:34:56.000Z"
    },
    "3f2b…/extra/https://example.com/episodes/20001": {
      "animeId": "3f2b…",
      "pageUrl": "https://example.com/episodes/20001",
      "positionMs": 120000,
      "durationMs": 600000,
      "updatedAt": "2026-09-25T08:00:00.000Z"
    }
  }
}
```

键为 `<animeId>/<localEpisode>`——与 `episodeStatuses` 使用同一套本地编号——没有本地编号的特典页面则为
`<animeId>/extra/<pageUrl>`。条目按键排序，两层的未知键都会保留。低于一集 5% 的位置从不写入，超过 95% 的位置会删除该条目（见
[`features/watch-url-lookup.md`](features/watch-url-lookup.md#播放进度165)）。它不存储任何媒体地址或凭据；`pageUrl` 是公开的分集页面。
它不属于 `.myanimeitem` 分享文件。

`profile.json`（1.7.0）是第四个已注册的模块，因此它同样会同步、会备份、包含在 ZIP 导出中，并有自己的
`.sync_base/profile.json`。它保存用户的名称和头像（见 [`features/profile.md`](features/profile.md)）：

```json
{
  "version": 1,
  "displayName": "Yuan",
  "displayNameUpdatedAt": "2026-10-01T14:06:42.530801Z",
  "avatar": "images/avatar_2953ac52-337e-4271-a8e1-bcd97ee416ba.jpg",
  "avatarUpdatedAt": "2026-10-01T14:08:59.163627Z"
}
```

- `displayName` / `displayNameUpdatedAt`——名称及其最近一次更改的时间（UTC）。保存时会去除首尾空白；清除它会写入 `"displayName": null` 和新的时间戳。
- `avatar` / `avatarUpdatedAt`——头像相对于数据目录的路径（`images/avatar_<uuid>.jpg`，512 x 512 的 JPEG）及其最近一次更改的时间（UTC）。已移除的头像写成带时间戳的显式 `"avatar": null`，使移除操作得以同步。
- 字段只有在有时间戳后才会写出；没有时间戳的字段表示“从未设置”，在合并中总是输给已设置的一方。每个字段按后写者胜独立合并，互不影响——见 [`sync.md`](sync.md#个人资料文件)。未知键会保留。`version` 为 `1`。
- 头像图片是 `images/` 中的普通文件，因此它通过引擎的仅引用添加式图像阶段同步（该模块通过 `profileReferencedImages` 报告它），并与其他图片一起备份和导出。每个新头像都使用全新的文件名，因为图像同步从不覆盖已存在的文件；被替换的头像只在本地删除，所以旧头像会留在 WebDAV 服务器和其他设备上。
- 1.7.0 之前的构建从不请求 `profile.json`，因此它不会影响它们。
- 它不属于 `.myanimeitem` 分享文件。

### `storage_config.json`

保存上表中除 WebDAV 配置外的每个设备本地偏好：主题模式、语言区域、日历周起始/布局/时间基准/视图格式偏好、存储路径覆盖、自动备份启用 + 保留天数（`backupRetentionDays`）、提醒设置、API 服务器启用/监听地址/端口/凭据、托盘/开机自启偏好，以及后台资料更新设置（`metadataAutoUpdate`、`metadataPrefetchCovers`）、分模块的列表列数（`homeListColumns`、`manageListColumns`、`statsListColumns`），是否显示假名标签（`kanaTabEnabled`，仅在开启时写入），以及端侧 AI 开关与「使用更快的模型」偏好（`onDeviceAiEnabled`、`onDeviceAiPreferFast`，都仅在开启时写入；见 [`on-device-ai.md`](on-device-ai.md)），以及是否开启自动分类（`autoCategoriesEnabled`，仅在开启时写入），以及是否开启推荐（`recommendationsEnabled`，仅在开启时写入），以及自 1.6.2 起管理标签的视图与系列排序（`manageViewMode`、`manageSeriesSort`，都仅在不是默认值时写入），以及自 1.7.1 起的界面风格（`uiStyle`，仅写入 `"material3"`；缺省表示 Expressive，包括其紧凑悬浮导航栏）。1.7.0 的键 `classicNavBar` 已被取代：仍会被读取一次并视为 Material 3，并在下一次写入时移除。自 1.7.2 起它还保存导航位置（`navPlacement`，仅写入 `"sideOnWide"` 或 `"side"`；缺省表示每个窗口都用底栏）与侧边导航栏所在一侧（`navRailRight`，仅写入 `true`）。此文件的任何内容都不被同步——它刻意设备特有，而这正是网络策略应有的归宿：接有线网的桌面与走流量套餐的手机本就该不同。

### `webdav_config.json`

WebDAV 连接详情和同步偏好（服务器 URL、凭据、自动同步开关）。它本身绝不参与同步——它是驱动同步的配置，不是同步会触碰的数据。见 [`sync.md`](sync.md)。

### `.sync_base/`

保存 `.sync_base/anime_data.json`（用作下一次同步三方合并基线的最近已知合并快照）——以及自 1.6.2 起的 `.sync_base/recommendations.json`、自 1.6.5 起的 `.sync_base/playback_progress.json`、自 1.7.0 起的 `.sync_base/profile.json` 和自 2.1.0 起的 `.sync_base/media_sources.json`（这些模块的同类快照）——和 `.sync_base/upload_lock.json`（让下一次启动检测到中途被中断的上传）。两者如何被使用见 [`sync.md`](sync.md)。

### `backups/`

- `backups/backup_*.json` — 备份捆绑（v2 格式见 [`backup-restore.md`](backup-restore.md)）。
- `backups/blobs/<sha256><ext>` — 被捆绑经由 `_imageRefs` 映射引用的内容寻址图像 blob。

### `.myanimeitem`（分享/文件导入格式）

用于导出/导入单个或多个动画的 JSON 文件（周边 UI 流程见 [`features/share-and-import.md`](features/share-and-import.md)）。

- **版本 1**（单个动画）：`{"version": 1, "anime": {...}, "coverImage": "<base64>", "coverImageExt": ".jpg"}` — `coverImage`/`coverImageExt` 可选。
- **版本 2**（多动画捆绑）：`{"version": 2, "items": [{"anime": {...}, "coverImage": "<base64>", "coverImageExt": ".jpg"}, ...]}` — 每个条目与 v1 有相同的可选封面字段。
- 导入时，`coverImageExt` 只有在是一个点加一到五个 ASCII 字母或数字时才会使用（否则用 `.jpg`），记录自带的 `coverImage` 只有是 `images/<普通名称>` 时才保留（1.6.7）；封面总是以新的 UUID 名写入 `images/` 内。

导出在写入前从每个 `anime` 负载中剥离个人数据（`episodeStatuses`、`episodeWeekOffsets`、`localArchive`，以及自 1.6.0 起的 `seriesLink`）。导入总是分配新 UUID，绝不覆盖既有的本地记录；它会丢弃文件携带的任何 `seriesLink`，并自 1.6.0 起带过 `externalMeta`（更早的版本导入时会丢弃它，尽管导出保留了它）；`categories` 导出时不剥离、导入时也不丢弃（1.6.0）；多动画捆绑导入运行与 [`features/duplicate-detection.md`](features/duplicate-detection.md) 相同的冲突检测来判断传入记录是否与本地记录冲突，并为每个冲突提供保留本地/使用导入/合并选项。


## 分集目录与校正（1.6.4）

可选 externalMeta.episodeCatalog 保存 sourceUrl、categoryUrl、title、catId、indexTitle、indexEpisodes、UTC checkedAt、complete 与 pages（url/title/label/group）。可选 Anime.episodeMapping 保存 sourceUrl、group、first、last 及按本地集数索引的 overrides。范围使用包含两端的站点编号；空覆盖值表示不对应此集。对应结果依据当前记录及这些输入重新计算。JSON 往返保留未知字段，已有记录无需迁移。目录刷新保留 modifiedAt，手动校正更新它。两字段沿现有同步、备份和条目导入路径传递，不序列化媒体地址、令牌或 Cookie。

## AI 来源与 WebDAV 隐私

MyApps-AI v0.6.4 显式拆分运行时、平台、模型、本地 UI 和 llama.cpp 包。设置使用统一分区骨架。全局来源选择保存在设备本地（`aiSourceSelection`），默认系统 AI，不会自动回退到在线来源。Qwen3.5 0.8B/2B Q4_K_M 与 Gemma 4 E2B Q4_0 默认在 CPU 上运行；仅当在来源分区中开启且设备经验证时才使用 GPU，GPU 失败会记录在本设备。可在强制警告后从 Hugging Face 仓库添加自定义 GGUF 模型，也可重命名模型。设备本地键 `aiComputePreference`、`aiGpuFailures`、`aiCustomModels` 与 `aiModelAliases` 不同步，也不进入备份。下载仅由明确操作触发，使用固定地址与 SHA-256，保存在 `ai_models/`，不进入数据模块、同步、备份或 ZIP。模型租约避免使用中移除文件。切换来源取消旧任务并释放模型资源。MyNihongo 的系统校对保持独立。

WebDAV 第 1 版提醒必须在每个设备上确认后，才能测试连接、手动/强制同步或后台同步。记录保存在设备本地 storage_config.json。已有配置保持不变，同步暂停时 WebDAV 页面显示查看提醒横幅。拒绝不保存配置、不发出请求。JSON/图片没有应用层加密；HTTPS 加密传输，HTTP 不加密。线格式、锁和冲突策略保持不变。

在线来源使用共享在线 UI/后端及 MyApps-UI 输入组件。来源记录和明文 API 密钥仅保存在本设备；密钥使用 SecretStore，不进入同步/备份/ZIP。必须明确选择并确认对应接收主机的隐私提醒。提示词包含分类/推荐输入，不自动回退到在线来源。单个在线来源可配置多个模型，选择键为 `online:model:<source>:<model>`，旧的 `provider:<id>` 选择继续有效。

## Anime Garden · 2.0.0

full 版从番剧详情打开 Anime Garden，按 Bangumi ID、别名及季度查找。多来源选择页独立于原单链接播放器。确认绑定、编号偏移、来源偏好及限量缓存存入每条番剧可选的 `resource:animeGarden` 扩展字段，沿用番剧记录级冲突提示、WebDAV、备份与 ZIP。缓存仅保留第一页的资源元数据，一小时后标记过期并按需刷新。store 版保留数据，禁用入口与请求。

每个来源实现 `ResourceAdapter` 并在 `resourceSources` 注册工厂。来源自行负责传输、认证、候选匹配、分页和链接校验。绑定与缓存按 `resource:<来源键>` 分开保存。

`binding` 为来源定义的字符串。`season` 与 `offset` 作用于集数解析，`corrections` 按哈希或来源、发布 ID 和标题保存手动修正。`preferences` 只参与排序。`cache` 包含查询、匹配依据、UTC 时间、下一页公开游标以及累计分页加载的资源（单条番剧每个来源最多保留 1,000 条且受限于 512 KiB 预算；超出预算时按尾部裁剪而不会丢弃整份缓存）。手动绑定优先。缓存写入保留 `modifiedAt`。用户修改绑定、修正或偏好时更新修改时间。

## 2.0.1 · Auto Fetch

`storage_config.json` 的 `autoFetchResources` 默认为 false。`metadata_updates.json` 的 `autoFetch.jobs` 保存每个任务的等待起点、尝试时间、预留状态和失败次数，`autoFetch.recent` 保存最近 24 小时的自动任务。两者仅保留在本机。

## 第二阶段 · 本机下载、随库索引 DB 与同步 SMB 配置

下载任务、本机配置与密码及媒体库排序、暂存目录以及随媒体库存储的便携 SQLite 索引（`downloads_config.json`、`downloads_state.json`、`downloads_library.json`、`library_transfers.json`、`aria2.session`、`index_cache/*.db` 与 `<LibraryRoot>/.myanime_index.db`，自动迁移旧版 `.myanime_index.json` / `index_*.json`）均位于 `AnimeStorage.getAppDir()` 之外，绝不进入 WebDAV 同步、备份或 ZIP 导出。同步的 `playback_progress.json` 对本地/SMB 播放仅记录不含路径的 `local://` 逻辑标识。

`media_sources.json` 是在 `lib/app/data_modules.dart` 注册的可选第 5 个同步模块（`mediaSources`），仅在配置 SMB 媒体库时创建。它仅同步无密码的 SMB 共享定义（`id`、`name`、`smb.{host,port,share,basePath,username,domain}`、`layout`、`readOnly`、`enabled`、`updatedAt`），采用按 ID 无冲突 LWW 合并（`mergeMediaSourcesJson`）。SMB 密码严格保存在本机 `downloads_config.json`。见 [`features/downloads.md`](features/downloads.md)。
