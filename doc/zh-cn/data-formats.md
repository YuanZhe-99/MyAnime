# 数据格式

启用 [v2](sync.md) 后，`.replica-v2/active/` 保存 `replica.sqlite`、设备身份、同步配置及已验证的图片对象。`view/` 是可重建的显示缓存。原模块文件停止更新。ZIP 和备份按注册表导出，不包含数据库、身份、凭据或待发队列。

`storage_config.json` 的 `incrementalBackupEnabled` 默认为 false，决定新本机备份的格式。`backups/timeline-v3/` 下的清单、数据段和图片仅保存在本机。

本文档定义 `Anime` 领域模型（`lib/features/anime/models/anime.dart`）、向前兼容的未知 JSON 字段保留机制（`extraJson`），以及 **MyAnime!!!!!** 落盘的全部同步与设备本地文件清单。逐记录 WebDAV 合并规则见 [`sync.md`](sync.md) 与 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)；季度定位计算见 [`features/anime-tracking.md`](features/anime-tracking.md)。

## `Anime` 模型

### 标识与链接

- `id` —— 在编辑、同步与重复项合并中始终稳定的小写 UUID v4。
- `title` —— 主显示标题（中文／英文）；缺省时回退展示 `titleJa`。
- `titleJa` —— 可选日文标题（`title` 与 `titleJa` 至少须填写一项）。
- `season` —— 自由文本季标签（默认 `"Season 1"`）。当 `season` 仍为默认季标签（`Season 1` 或空）且作品标题显式带有季数 `N`（自动忽略 `Part 2` 等分割放送标记）时，加载过程会自动将其规范化为 `Season N`，且不推进 `modifiedAt`（见 [`features/series-linking.md`](features/series-linking.md)）。
- `infoUrl` —— 外部番剧资料库参考页 URL。
- `watchUrl` —— 自定义 HTTP(S) 观看链接或分集页面地址。

### 排期、剧集与派生观看状态

- `airDayOfWeek` —— 日本标准时间（JST）下的放送星期（`1` = 周一 … `7` = 周日；当 `effectiveType == AnimeType.allAtOnce` 时为 `null`）。
- `airTime` —— JST 播出时间字符串（`"HH:mm"`），原生支持日本电视编排中跨午夜的深夜时刻记法，如 `"25:00"`（表示次日凌晨 `01:00`）。
- `firstAirDate` —— 可选首播日期。当 `airDayOfWeek` 与 `firstAirDate` 的实际星期不一致时，`getEpisodeAirDate()`（含深夜跨日滚动的 JST 时刻；`airTime` 为空时按 `23:59` JST 计）与 `getEpisodeCalendarDate()`（不做午夜跨日滚动的 JST 节目编排日期）均会向后对齐到下一个匹配的放送星期，确保第 1 集绝不早于 `firstAirDate`。
- `startEpisode` / `endEpisode` —— 起止集数闭区间（`startEpisode` 默认为 `1`；`endEpisode == null` 表示长篇连载或完结集未知；`totalEpisodes = endEpisode! - startEpisode + 1`）。
- `episodeStatuses` —— 集号到 `EpisodeStatus`（`unwatched`、`watched`、`skippedThisWeek`）的映射表。
- `episodeWeekOffsets` —— 集号到整数周偏移量的映射表；`weekOffsetFor(ep)` 累加所有键 `<= ep` 的周偏移，用于记录停播顺延或首播连播。
- **派生观看状态**：`AnimeViewingStatus`（`completed`、`watching`、`dropped`、`notStarted`）完全由 `episodeStatuses` 实时派生，从不作为独立可变字段落盘。

### `AnimeType` 与 `AnimeRating`

```dart
enum AnimeType {
  singleCour,   // <= 13 episodes
  halfYear,     // 14-26 episodes
  fullYear,     // 27-52 episodes
  longRunning,  // no end episode set, ongoing
  allAtOnce,    // all episodes released at once
}
```

- `effectiveType` 在设置了 `manualType` 时优先返回 `manualType`，否则返回按 `totalEpisodes` 自动推断的 `autoType`。
- `AnimeRating` 保存 `0–10` 分制的个人评分：可选手动总分 `overall` 外加五项子评分（`visual`、`story`、`character`、`music`、`enjoyment`）。`effectiveOverall` 优先返回手动 `overall`，未设总分时取已填子评分的算术均值。

### `AnimeExternalMeta` 与 `AnimeExternalRating`

从外部番剧资料库拉取的可选公开元数据（`externalMeta`），与用户自填的 `AnimeRating` 严格隔离：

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
  "relations": [
    {
      "source": "AniList",
      "type": "sequel",
      "targetUrl": "https://anilist.co/anime/182255",
      "title": "葬送のフリーレン 第2期",
      "format": "TV"
    }
  ],
  "refreshedAt": "2026-08-26T12:00:00.000Z"
}
```

- `ratings`（`AnimeExternalRating`）与 `relations`（`AnimeExternalRelation`：`prequel`、`sequel`、`parent`、`sideStory`、`summary`、`spinOff`、`alternative`、`other`，未映射的原始类型保留于 `rawType`）均按 `source` 键控；`AnimeExternalMeta.mergedWith(other)` 仅用新结果实际提供的字段与来源更新对应项，绝不抹除其他资料库已贡献的信息。
- 可选字段 `episodeCatalog`（`AnimeEpisodeCatalog`）保存公开分集目录快照（`sourceUrl`、`categoryUrl`、`title`、`checkedAt`、`complete`、`pages`）。
- 当内容全空（`hasAnyData == false`）时在 JSON 中整块省略。后台刷新统一经 `AnimeStorage.patchExternalMeta` 写入，不改动 `modifiedAt`。
- **流转范围**：包含在 `anime_data.json`、WebDAV 同步、本地备份、ZIP 导出、本地 HTTP API 以及 `.myanimeitem` 分享导入文件中；不绘制到 PNG 分享图片卡上。

### `AnimeLocalArchive`

记录用户本地或 NAS 实体收藏情况的可选子对象（`localArchive`），全空时省略：

```json
"localArchive": {
  "archived": true,
  "source": "bd",
  "resolution": "fhd1080p",
  "copies": 2,
  "location": "NAS-01, HDD-C3"
}
```

- `source`（`ArchiveSource`：`bd`、`dvd`、`web`、`tv`、`other`）与 `resolution`（`ArchiveResolution`：`uhd2160p`、`fhd1080p`、`hd720p`、`sd480p`、`other`）是两个正交维度。
- **流转范围**：包含在 `anime_data.json`、WebDAV 同步、本地备份、ZIP 导出及受回环／Basic Auth 保护的本地 HTTP API 中；因存储位置涉及个人基础设施，导出 `.myanimeitem` 时会**自动剥离**，且绝不绘制在 PNG 分享卡上。

### `AnimeSeriesLink`

记录手动系列归属的可选子对象（`seriesLink`），全空时省略（见 [`features/series-linking.md`](features/series-linking.md)）：

```json
"seriesLink": { "seriesId": "0b5d0c1e-7f59-4f3e-9d5e-2a1c1b9e8f00", "order": 2 }
```

```json
"seriesLink": { "standalone": true }
```

- 采用共享分组 UUID（`seriesId`）而非前后指针，删除或合并记录不会留下悬空引用；`standalone: true` 将记录排除在所有自动系列归入之外。
- **流转范围**：包含在 `anime_data.json`、WebDAV 同步、本地备份与 ZIP 导出中；**`.myanimeitem` 导出时剥离且导入时强制丢弃**，防止外部片库的 `seriesId` 阻碍本机自动归入系列。

### `categories`、`episodeMapping` 与 `resource:<key>` 扩展

- **`categories`**：可选分类 ID 字符串列表（如 `["romance", "school"]`）。**空值省略规则的唯一例外**：显式空列表 `[]`（表示用户指定「无任何分类」）会原样落盘并同步，避免退回自动分类；仅 `null` 时省略该键。随同步、备份、ZIP 与 `.myanimeitem` 一并流转。
- **`episodeMapping`**：绑定来源的手动集数对应配置（`sourceUrl`、`group`、`first`、`last` 及单集 `overrides`），手动修改时推进 `modifiedAt`，清空或更换 `watchUrl` 时自动失效。
- **`resource:<sourceKey>`**（如 `resource:animeGarden`）：保存在每条 `Anime` 记录上，随 WebDAV 同步、本地备份与 ZIP 导出保留。存放已确认的 `binding`、`season`、集数 `offset`、单条 `corrections`、排序 `preferences` 以及有界分页 `cache`（单番单来源最多 1,000 条且不超过 512 KiB，超限时仅安全裁剪尾部而不丢弃整份快照；纯缓存刷新保留 `modifiedAt`，修改绑定、偏移或偏好时推进 `modifiedAt`）。绝不保存媒体鉴权凭据或私有 Tracker 令牌。

### 向前兼容（`extraJson`）、UTC 时间戳与 JSON 排版

- **未知键保留（`extraJson`）**：`AnimeData`、`Anime` 及各嵌套模型在反序列化时捕获所有未知键（以及类型不匹配的值）存入 `extraJson`，序列化时优先铺底输出，并在三方合并时经 `withPreservedUnknownJson` 取并集保留。
- **UTC 时间戳**：`modifiedAt` 与所有同步模块时间戳一律采用 UTC（`DateTime.now().toUtc()`）。
- **双空格缩进**：所有落盘 JSON 文件统一使用 `JsonEncoder.withIndent('  ')`。

## 持久化数据清单

默认数据目录：桌面端为 `Documents/MyAnime`（可通过 `storage_config.json` 自定义迁移），移动端为系统应用文档目录。

| 数据项 | 存储位置 | 是否同步 | 说明 |
| --- | --- | --- | --- |
| 番剧片库记录 | `anime_data.json` | 是（模块 1） | 按 `id` 与 UTC `modifiedAt` 逐记录三方合并 |
| 推荐垃圾箱、钉选、相关推荐与缺失续作资料 | `recommendations.json` | 是（模块 2） | 无冲突集合／时间戳合并；首次使用时创建 |
| 应用内播放续播进度 | `playback_progress.json` | 是（模块 3） | 无冲突按集后写者胜合并（本地／SMB 使用无路径 `local://` 键）；首次播放时创建 |
| 个人资料（名称与头像引用） | `profile.json` | 是（模块 4） | 无冲突逐字段后写者胜合并；首次设置时创建 |
| SMB 媒体源配置（不含密码） | `media_sources.json` | 是（模块 5） | 无冲突按 ID 后写者胜合并；添加 SMB 媒体库时创建 |
| 封面图片与个人资料头像 | `images/` | 是 | 仅对被 `anime_data.json` 或 `profile.json` 引用的文件做增量同步 |
| 设备界面、布局、提醒、API 与 AI 偏好 | `storage_config.json` | 否 | 设备本地偏好、自定义存储路径，以及 WebDAV／在线 AI 隐私提醒确认记录 |
| WebDAV 连接凭据与自动同步开关 | `webdav_config.json` | 否 | 设备本地 WebDAV 地址与认证信息 |
| 三方合并基线快照与锁事务日志 | `.sync_base/` | 否 | 各模块基线快照、`upload_lock.json` 与持久化同步事务日志 |
| 本地 v2 备份包与去重图片库 | `backups/backup_*.json`、`backups/blobs/` | 否 | 基于 SHA-256（`<sha256><ext>`）的内容寻址 blob 存储与引用计数 GC |
| 后台元数据队列与预下载封面 | `metadata_updates.json`、`metadata_covers/` | 否 | 设备本地更新建议、`autoFetch` 调度状态、失败退避与可选候选封面缓存 |
| AI 分类与统计页洞察缓存 | `ai_insights.json`、`ai_insight_cards.json` | 否 | 设备本地可重建 AI 缓存 |
| 在线 AI 密钥与本地 GGUF 模型权重 | `anime_ai_secrets.json`、`ai_models/` | 否 | 设备本地明文 `SecretStore` 与已下载 GGUF 模型；绝不同步或备份 |
| 桌面小组件外层封装快照 | 系统 SharedPreferences / iOS App Group | 否 | `envelope.myanime.upNext` / `myapps_widget.envelope.myanime.upNext` |
| 下载队列、SMB 密码与随库数据库 | `<AppSupport>/myapps_downloads/`、`<LibraryRoot>/.myanime_index.db` | 否 | `downloads_config.json`、`downloads_state.json`、`library_transfers.json`、`aria2.session`、`index_cache/`、暂存区与随库 SQLite 数据库 |

### 辅助同步模块

#### `recommendations.json`
保存全局与单番推荐垃圾箱（`hidden`、`hiddenSequels`）、钉选集合（`pinned`、`pinnedSequels`）、详情页持久化的 `related` 列表（含可选 `aiReason` 与 `aiReasonModel`）以及 `sequelInfo`（最长 600 字的简介与 <= 24 KB 的 112 px base64 JPEG `coverThumb`，移入垃圾箱时自动清除）。详见 [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#文件recommendationsjson) 与 [`sync.md`](sync.md#推荐文件)。

#### `playback_progress.json`
按 `<animeId>/<localEpisode>`、`<animeId>/extra/<pageUrl>` 或无路径 `local://` 标识保存未看完剧集的续播位置。低于总时长 5% 不写入；超过 95% 自动删除续播点并将带编号剧集标为已看（见 [`features/watch-url-lookup.md`](features/watch-url-lookup.md#播放进度)）。

### `profile.json`

第四个注册数据模块，保存可选名称与圆形头像路径（见 [`features/profile.md`](features/profile.md) 与 [`sync.md`](sync.md#个人资料文件)）：

```json
{
  "version": 1,
  "displayName": "Yuan",
  "displayNameUpdatedAt": "2026-10-01T14:06:42.530801Z",
  "avatar": "images/avatar_2953ac52-337e-4271-a8e1-bcd97ee416ba.jpg",
  "avatarUpdatedAt": "2026-10-01T14:08:59.163627Z"
}
```

两个字段各自携带独立 UTC 时间戳，按逐字段后写者胜无冲突合并；清除字段时写入显式 `null` 及新时间戳。每次保存的 512 × 512 JPEG 头像均生成唯一文件名 `images/avatar_<uuid>.jpg`，使增量图片同步无需覆盖远端已有文件。

### `media_sources.json` 与随库 `.myanime_index.db`

- **`media_sources.json`**：可选第五个注册模块，同步不含密码的 SMB 服务器配置（`id`、`name`、`smb.{host,port,share,basePath,username,domain}`、`layout`、`readOnly`、`enabled`、UTC `updatedAt`）。SMB 密码严格仅存于本机 `downloads_config.json`。
- **随库 `.myanime_index.db` 与 `.myanime_index.lock`**：每个已挂载媒体库在根目录保存单文件 SQLite 3 数据库（含带 `uuid` 与 `revision` 的 `library_meta`、`media_entries`、级联删除 `media_subtitles` 及 `file_fingerprints`）。实时事务在按根目录隔离的本机镜像（`index_cache/`，`PRAGMA journal_mode = DELETE`）上运行，并以单文件快照原子写回目标库，写入期间由 `.myanime_index.lock`（含归属 `token` 与 UTC `createdAt` 的 JSON 租约，60 秒 TTL，支持过期锁自动回收）协调并发。旧版 `.myanime_index.json` 在挂载时自动无损迁移为 `.db`。HTTP 分段校验器保存在暂存区 `*.validator.part`。详见 [`features/downloads.md`](features/downloads.md)。

### `.myanimeitem`（分享与文件导入格式）

- **版本 1（单部番剧）**：`{"version": 1, "anime": {...}, "coverImage": "<base64>", "coverImageExt": ".jpg"}`
- **版本 2（多番合集）**：`{"version": 2, "items": [{"anime": {...}, "coverImage": "...", "coverImageExt": ".jpg"}, ...]}`

导出时自动剥离 `episodeStatuses`、`episodeWeekOffsets`、`localArchive` 与 `seriesLink`，保留 `externalMeta`、`categories` 与公开分集映射；导入时始终分配全新 UUID、强制丢弃外部 `seriesLink`、校验 `coverImageExt`（`\.[A-Za-z0-9]{1,5}`，不合法回退 `.jpg`）与 `images/<纯文件名>` 路径，并对 v2 合集执行重复冲突检测（见 [`features/share-and-import.md`](features/share-and-import.md)）。
