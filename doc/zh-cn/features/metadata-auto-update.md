# 后台资料库更新

`lib/features/anime/services/metadata_update_service.dart`（依托 `packages/myapps_resources` 中的 `FetchPlanner`）在应用打开期间自动保持外部评分、关联关系与缺失字段处于最新状态，并可按需自动刷新已绑定的剧集资源缓存（`ResourceRefresh`）。该功能**仅在 `full` 构建风味中启用**（见 [`../architecture.md`](../architecture.md)）。

## 任务队列、调度配额与数据所有权

三类拥有独立计时器的任务共享后台调度器：

| 任务类型 | 适用对象 | 直接写入字段 | 是否需用户确认 |
|---|---|---|---|
| **刷新（Refresh）** | 已保存受支持资料库 URL（`infoUrl` / `externalMeta.ratings[].sourceUrl`）的记录 | 仅 `externalMeta` | 仅当核心字段发生漂移时生成建议 |
| **探索（Discovery）** | 尚无来源 URL，或缺少 `firstAirDate`、放送星期、`endEpisode`、封面，或总集数与资料库不一致的记录 | 不直接写入 | **是**（生成更新建议） |
| **资源刷新（Resource）** *(默认关闭)* | 开启 `autoFetchResources` 且已有确认 `resource:<key>` 绑定的记录 | 有界 `resource:<key>.cache` | 否 |

- **优先级排序与滚动配额**：`FetchPlanner` 按缺失字段数与等待时长对到期任务排序，对单部番剧实施 **30 分钟冷却**，并执行每 15 分钟最多 **12 项**、每 24 小时最多 **48 项**的自动滚动限额（刷新、探索与资源任务独立计时）。
- **缓存保鲜期**：连载中作品为 **24 小时**，已完结作品为 **14 天**。

## 后台静默写入绝不推进 `modifiedAt`

设置 WebDAV 时，`pauseForPreview` 等当前后台任务结束并保存暂存的元数据，再读取本机快照。释放预览后，仍启用的服务恢复定时更新。用户编辑和手动扫描产生的修改仍须通过最终校验。

由于 WebDAV 三方合并（[`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md)）完全通过比较 `modifiedAt` 与 `.sync_base/` 判定记录是否被用户编辑，后台缓存刷新（`AnimeStorage.patchExternalMeta` 及资源缓存刷新）**必须原样保留既有的 `modifiedAt`**：

1. **绝不复活其他设备已删除的记录**：另一台设备删除某记录后，本机因 `localChanged == false` 会正常遵从远端删除，而不会误判为本地新编辑将其救回。
2. **绝不制造虚假冲突弹窗**：其他设备的真实用户编辑始终无冲突胜出；而在远端未改动该记录时，整文件原始字符串差异仍会将刷新后的缓存上传同步。

> **实现要点**：`Anime.copyWith` 在省略 `modifiedAt` 参数时会默认写入当前时间，因此所有缓存写入路径都必须显式传入旧的 `modifiedAt`（由 `test/metadata_update_test.dart` 固定断言）。用户确认并应用更新建议属于主动编辑，**会**写入新的 UTC `modifiedAt`。

## 准入防护、置信度阈值与 `AnimeMatchPage` 联动

- **分割放送集数防护（`startEpisode == 1`）**：仅当 `startEpisode == 1` 时才报告总集数不一致，确保将 24 集作品后半季单独记为 `startEpisode: 13, endEpisode: 24`（`totalEpisodes == 12` 对比资料库 `24`）的用户记录绝不会触发误报。
- **高置信跨源合并**：探索阶段调用 `AnimeSearchService.mergeResults` 聚合多源同番命中。仅当最高分候选在 `AnimeSearchService.relevance` 上达到 **`0.75`** 且 **`0.08`** 分差内不存在另一部不同作品时，才标记为高置信建议（允许纳入**更新本页**与**全部更新**批量操作）；模糊匹配标为**需要手动选择**（`needsManualPick`，排除在批量操作外），点击可直接携带缓存候选进入 `AnimeMatchPage` 第 2 步完成核对而无需重新搜索。
- **保守差异计算（`diffCandidate`）**：除确认有误的 `endEpisode` 外，绝不提议覆盖任何非空的用户已有字段。在 `AnimeMatchPage` / `AnimeEditPage` 保存记录后会自动清除待处理提案（`markResolved`），并在后台静默补拉 `externalMeta.relations`（`refreshRelationsInBackground`）。

## 速率限制、失败退避与网络策略

| 操作 | 后台间隔 | 手动扫描间隔 | 说明 |
|---|---|---|---|
| **刷新** | `5 秒` | `2 秒` | 每条记录最多并发请求 3 个已存 URL（`bangumi.tv` 顺序请求条目与关联关系；关联请求失败不影响主刷新） |
| **探索** | `15 秒` | `6 秒` | 跨 5 个来源最多执行两轮检索 |
| **空闲轮询／无命中冷却** | `3 分钟` / `30 天` | — | 连续网络失败按 `1 小时 → 6 小时 → 24 小时 → 7 天` 退避；设备离线时直接跳过且不计入失败次数 |

- **网络策略（`storage_config.json` 中的 `metadataAutoUpdate`）**：支持 `off`、`noCellular`（Android 与 iOS 默认值，「不使用移动数据」）与 `always`（Windows 与 macOS 默认值）。由于 `connectivity_plus` 只能检测链路类型而无法获知是否按流量计费，连接手机热点 Wi-Fi 或移动 VPN 时仍会被识别为非蜂窝网络。候选封面预下载（`metadataPrefetchCovers`）默认关闭。
- **审核页面与手动检查（`/metadata-updates`）**：由管理页顶栏云同步图标进入（宽屏下按 `360 dp` 最小列宽以 `adaptiveTileRow` 多列虚拟化展示）。支持逐字段勾选 `当前值 → 新值`、单条**应用／忽略**、**更新本页**、二次确认的**全部更新**，以及**检查更新**（`buildScanQueue` 固定分母快照与 `scanProgress` 实时进度条，无视失败退避、30 天冷却与后台网络策略，同时尊重用户已忽略项与离线检测；强制扫描还会一并刷新未过期 URL 与已开启的资源任务）。

## 本地存储与构建风味门控

更新建议、尝试时间戳、`autoFetch` 队列及预下载封面存放在 `AnimeStorage.getAppDir()` 下的 `metadata_updates.json` 与 `metadata_covers/` 中（未在 `data_modules.dart` 注册，不同步也不备份；删除番剧时自动联动清理）。`main.dart`、`management_page.dart` 与 `settings_page.dart` 统一通过 `AppFlavor.isFull` 门控所有入口。
