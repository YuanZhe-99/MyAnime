# WebDAV 同步

P3 公共资料实现与适配见 [shared-ui.md](shared-ui.md)，格式和模块顺序保持不变。

同步位于 `lib/shared/services/webdav_service.dart`（客户端 id、加锁、上传/下载、重试、心跳、强制操作）和 `lib/shared/services/sync_merge.dart`（泛型逐记录三方合并引擎，详细说明见 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)）。同步进度状态位于 `sync_progress.dart`，前台同步操作使用的唤醒锁位于 `sync_wake_lock.dart`。后台触发位于 `auto_sync_service.dart`。同步在磁盘上触碰的文件见 [`data-formats.md`](data-formats.md)，具体实例演练见 [`examples/sync-walkthrough.md`](examples/sync-walkthrough.md)。

WebDAV 同步是**逐记录三方合并，不是整文件替换。**

## 10 步流程

1. **在任何数据下载前获取远程 `.lock`**，使用稳定的本地客户端 id、一个上传令牌、UTC 时间戳和 **60 秒 TTL**。来自另一客户端的活动锁会阻止上传；过期锁被当作失败的上传处理，可以被替换。本地 `.sync_base/upload_lock.json` 文件让*下一次*应用启动能检测到中途被中断的上传，从而在再次上传前重新下载/重新合并，而不是盲目地静默重试。
2. **下载远程 `anime_data.json`**，使用判别式结果：**只有 HTTP 404** 算作"远程缺失"。任何其他失败（认证、服务器错误、网络错误）都会以可见错误中止同步，因此本地数据绝不会被上传覆盖一个客户端只是读取失败了的远程文件。
3. **加载本地 `anime_data.json` 和 `.sync_base/anime_data.json`**（上一次成功同步留下的基线快照）。
4. **使用 `modifiedAt` 逐动画合并**，经由 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md) 中的泛型引擎。两侧序列化内容相同的记录合并时不会产生冲突，即使两侧各自独立地提升了 `modifiedAt`（这可能在早前一次失败上传留下过期基线后发生）。
5. **只有一侧自基线快照以来变化时自动解决**——取变化侧的版本，无需用户输入。
6. **同一条动画两侧都变化时检测冲突**（即两侧 `modifiedAt` 都比基线新，且序列化内容不同）。
7. **重新读取本地文件**，捕获步骤 1–6 的网络 I/O *期间*发生的并发保存，如果它在这期间变化了就重新合并。
8. **如果没有记录冲突**，在 `.lock` 仍有效时强制上传完整的合并 JSON。数据 JSON 的 PUT **不使用** `If-Match`/`If-None-Match`——`.lock` 是数据上传唯一的并发守卫。
9. **如果有记录冲突**，把它们返回给用户而不是自动解决。用户解决后，`finalizePendingSync` 重新获取 `.lock` 并强制上传完整已解决 JSON。
10. **只在上传成功后保存新的基线快照**，然后清除匹配的远程/本地上传锁。

## 手动与自动同步的冲突处理

手动同步和后台自动同步都以 **`autoResolve: false`** 调用合并引擎。两者都不会对真正的双向冲突静默应用最后写入者胜出。

- **手动同步**（从 WebDAV 设置页触发）直接显示冲突对话框。
- **自动同步**同样保持 `autoResolve` 禁用：它把失败和真正的双向冲突记录为设置/WebDAV 中可见的状态，而不是静默解决。用户必须打开 WebDAV 页面手动解决冲突。
- **关闭任何冲突对话框**（如系统返回）会中止整个解决过程：不上传任何内容、冲突保持待定并可见于同步状态，也没有任何记录被静默解决为本地版本。
- `finalizePendingSync` 在 `.lock` 下应用或强制上传解决方案失败时返回 `false`，使 UI 能报告失败；基线快照保持不变，下一次同步从头重新合并。

## 唤醒锁

WebDAV 页面上的前台同步操作——手动同步、冲突最终化上传、强制上传、强制下载——通过 `shared/services/sync_wake_lock.dart`（基于 `wakelock_plus`）持有屏幕唤醒锁。规则：

- 引用计数（多个并发持有者不会在全部释放前释放锁）。
- 只在没有其他功能已持有时启用。
- 只在强制操作确认之后获取（即用户确认破坏性对话框之后，而不是之前）。
- 在 `finally` 块中于完成、失败、取消或异常时释放。
- **后台自动同步绝不用它**——只有前台、用户发起的操作持有它。

## 重试策略

数据 GET/PUT、字节（图像）GET/PUT 和 PROPFIND 列目录上的瞬态网络失败——socket/超时/客户端错误和 HTTP 5xx——最多重试 **2 次额外尝试**，尝试之间分别有 **1 秒**和 **2 秒**退避（`attemptIndex` 为 1 和 2 时 `Future.delayed(Duration(seconds: attemptIndex))`）。

- `.lock` 写入**绝不重试**，因此重试的 create-only PUT 不可能把锁争用误报成另一个客户端持有锁。
- HTTP 4xx 响应**绝不重试。**

## 心跳

当数据或图像 PUT 在途时，持有的 `.lock` 每 **20 秒**心跳刷新一次（`_withLockHeartbeat`、`_lockHeartbeatInterval`）。这让比 60 秒锁 TTL 更慢的传输绝不会让另一个客户端把锁当作过期并并发上传。心跳失败被吞掉，绝不中止在途传输。

## 图像同步

- 图像**添加式**同步，并且只针对本地或远程动画记录实际**引用**的封面图。
- 引用集是本地与远程动画数据中 `coverImage` 基名的**并集**。自 1.7.0 起它还包括个人资料头像的基名，由个人资料模块通过其 `referencedImages` 钩子报告（见[个人资料文件](#个人资料文件)）。
- 孤儿图像（任一侧都不再引用）**不**上传或下载，但也**不会自动删除。**
- 远程图像目录列表在任何失败时返回 `null`；`_syncImages` 随后跳过图像阶段并给出可见警告，而不是把未知的远程状态当作"空"——这以前曾在瞬态 PROPFIND 失败后导致每个被引用图像都被重新上传。
- 下载的图像设置本地数据变更标志，使 UI 页面即使数据 JSON 本身没变也会重载。

## `SyncProgress` 阶段

`WebDAVService.progress` 是一个发布 `connecting` / `downloading` / `merging` / `uploading` 阶段（带逐文件、逐图像计数）的 `ValueNotifier<SyncProgress>`（`sync_progress.dart`）。服务只发出原始阶段和文件名——WebDAV 设置页负责把阶段映射为本地化文本并渲染 `LinearProgressIndicator`。

## 强制操作

- `WebDAVService.forceUpload()` 在远程 `.lock` 之下、**不做任何合并或冲突检查**地覆盖远程数据文件并上传被引用图像，然后保存基线快照。
- `WebDAVService.forceDownload()` 替换本地数据文件（先 JSON 校验、原子写入）并下载被引用图像，不合并，保存基线快照，并设置本地数据变更标志。它只下载、**不取**远程锁。
- 两者共享 `_syncing` 守卫，并需要在 WebDAV 页面确认破坏性操作对话框。
- 备份恢复后提议 `forceUpload()` 的具体场景见 [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md)。

## 自动同步触发

- 应用启动。
- 应用恢复。
- 存储保存后的 **30 秒防抖**。
- 启用/保存自动同步配置后立即同步。
- 应用进程存活期间的 **15 分钟计时器**（同一计时器也运行每日自动备份检查——见 [`backup-restore.md`](backup-restore.md)）。

主页、管理和统计页在 `initState`/`dispose` 中注册 `AutoSyncService.addOnLocalDataChanged` 重载回调，因此后台同步合并、下载的图像和备份恢复能刷新打开的页面，无需重新导航。移动端系统挂起可能把计时器推迟到恢复时。存储层的 `save()` 方法应通知自动同步，使非 UI 写入被覆盖。自动同步在内存中记录最近的成功、失败和待定冲突状态，使设置页和 WebDAV 页面能浮出同步健康度。

手动同步或强制操作后，WebDAV 页面调用 `AutoSyncService.notifyLocalDataChangedIfNeeded()`，使打开的页面无需等待下一个后台同步周期就能重载。

## 其他重要约束

- `anime_data.json` 按 `id` 和 `modifiedAt` 合并 `Anime` 记录；`recommendations.json`（1.6.2）
  的合并不会产生冲突——见[推荐文件](#推荐文件)；`playback_progress.json`（1.6.5）同样如此——见[播放进度文件](#播放进度文件)；`profile.json`（1.7.0）同样如此——见[个人资料文件](#个人资料文件)；`media_sources.json`（2.1.0）同样如此——见[媒体来源文件](#媒体来源文件)。
- 未知的顶层和逐动画 JSON 字段必须在解析、编辑、导入、导出和同步合并中存活（见 [`data-formats.md`](data-formats.md) 中的 `extraJson` 模式）。
- `_syncing` 防止并发同步运行。
- `_atomicWrite()` 使用 tmp-重命名，使写入中途崩溃绝不会损坏本地文件。临时文件名唯一，两个重叠的写入者不会共用一个（自 1.6.7 起，应用自己对 `anime_data.json`、`storage_config.json`、`metadata_updates.json` 和 `playback_progress.json` 的写入也使用同一个辅助函数）。
- 网络 I/O 后重新读取本地文件，专门用于检测同步期间发生的并发用户编辑（上面第 7 步）。
- 同步错误和图像传输警告显示在对话框中，而不只是 snackbar，因为它们需要保持可见。

## 系列链接

`seriesLink`（1.6.0）无需改动同步层：它像其他字段一样随普通的整记录合并传输。不过，系列整理可能**一次写入多条记录**——固化自动归入的系列会给每个成员写入同一个 `seriesId`，重排会给每个成员写入 `order`——而每一次写入都是带新 UTC `modifiedAt` 的普通用户编辑。因此另一台设备上对其中某条记录的并发编辑会成为普通的冲突，像其他冲突一样解决；不会自动解决任何冲突。由于冲突对话框原本只显示 `modifiedAt`、集数范围和已看集数，当两侧 `seriesLink` 不同时，它会每侧加一行系列说明（手动关联 / 独立（不归入系列） / 自动），使仅关于系列的冲突不会看起来像两个完全相同的版本。见 [`features/series-linking.md`](features/series-linking.md)。

`categories`（1.6.0）同样随整记录合并传输。编辑记录的分类或把它恢复为自动，都是带新 UTC `modifiedAt` 的普通用户编辑，因此别处的并发编辑是普通的冲突。AI 分类结果从不触碰记录：它们存放在不同步的本设备 `ai_insights.json` 中，因此没有模型的设备仍会显示映射得出的分类和用户自己的分类，但不会显示另一台设备的 AI 建议。见 [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)。

## 缓存元数据与 `modifiedAt`

后台资料更新器写入 `externalMeta` 时不碰 `modifiedAt`，这是刻意的 —— 它正是「缓存刷新」与「用户编辑」
之间的分界。

由于合并判断「是否变化」**只**看 `modifiedAt` 与基线的先后，一次动了它的后台写入将与真实编辑无法区分，
从而会：

- 让在另一台设备上删除的记录复活（本地看起来被修改过，于是合并保留它），以及
- 为用户从未做过的编辑引发冲突。

不动它则 `localChanged` 恒为 false，两者都不会发生。刷新到的数据仍然会到达其他设备 —— 远端没有碰过这条
记录时，合并保留本地副本，而上传与否是按文件原文比较决定的，内容变了照样上传。当远端**确实**改动了这条
记录时，远端获胜、缓存更新被丢弃，这对缓存而言是正确的：更新器之后会重新抓取。

应用一条更新**建议**则是相反的情况，它确实会更新 `modifiedAt` —— 那是用户的编辑。

见 [`features/metadata-auto-update.md`](features/metadata-auto-update.md)，并注意其中记录的
`Anime.copyWith` 陷阱：省略 `modifiedAt` 会填入当前时间，而不是保留原值。

## 推荐文件

自 1.6.2 起，`lib/app/data_modules.dart` 中的注册表包含第二个模块 `recommendations.json`——推荐垃圾箱和每条记录持久保存的
相关推荐列表（见 [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#垃圾箱)）。
共享引擎没有任何改动：每个模块都按注册表顺序走上面的同一套步骤，**动画数据在先**，处在同一个 `.lock` 之下，并有自己的
`.sync_base/recommendations.json`。

- **任一侧缺失**时，引擎按处理任何模块的方式处理：只在远端存在的文件会被下载，只在本地存在的文件会被上传，两边都不存在时
  什么都不写——因此从未用过垃圾箱的片库，每次同步只多一个返回 404 的 `GET`。
- **合并从不产生冲突。**垃圾箱是相对于基线合并的集合：只在一侧存在的条目，若基线中没有则保留（它在那一侧被移入垃圾箱），
  若基线中有则丢弃（它在另一侧被恢复了）。记录的相关推荐列表是可重新生成的缓存：`generatedAt` 较新的一侧胜出，而它的垃圾箱
  仍按集合合并。未知键取并集。因此该模块总是返回完整的结果，永远不会进入冲突对话框，`autoResolve` 与它无关——但仍以 `false`
  传入。
- **钉选与续作资料（1.6.3）**保持这一性质。钉选——全局的、每部缺失续作的以及每个相关推荐列表的——都是集合，合并方式与
  垃圾箱完全相同。缺失续作抓取到的简介和缩略图是以续作为键的缓存：两侧都存在时 `fetchedAt` 较晚的胜出，在一侧被删除
  （因移入垃圾箱或修剪）的则保持删除。合并之后恢复两条规则：一张卡片最终既被钉选又在垃圾箱中——一台设备钉选了它，而另一台
  换一批把它移走——时保持**钉选**；移入垃圾箱的续作失去其资料。1.6.2 构建原样携带这些新键。
- **旧版本**（1.6.1 及更早）不列出该模块，因此从不下载、上传或删除它；它们的垃圾箱留在各自的 `ai_insights.json` 中，直到更新。
- 经 `RecommendationStore` 的保存会调用 `AutoSyncService.notifySaved`，因此移入垃圾箱和恢复都会安排通常的防抖同步。

## 播放进度文件

自 1.6.5 起，注册表包含第三个模块 `playback_progress.json`——应用内播放器播放过的每一集的续播位置（schema 见 [`data-formats.md`](data-formats.md)）。
它在另外两个模块之后走同一套引擎步骤，处在同一个 `.lock` 之下，并有自己的
`.sync_base/playback_progress.json`。

- **合并从不产生冲突。**条目以记录 id 和本地集数（或特典页面）为键。两侧都存在时 `updatedAt` 较晚的胜出。只在一侧存在的条目，
  若基线中没有则保留，若基线中有则丢弃：另一台设备已看完该集（或它被清除了），因此看完优先于较晚的部分位置。未知键取并集。
- **看完一集是两次写入。**超过 95% 时，播放器在这里删除该条目，并在 `anime_data.json` 中把该集标记为已看、写入新的 `modifiedAt`，
  与已看开关完全一样，因此这一部分遵循普通的记录合并和冲突规则。
- **任一侧缺失**时按处理任何模块的方式处理；从未在应用内播放过任何内容的片库，每次同步多一个返回 404 的 `GET`。
  旧版本不列出该模块，也从不触碰它。
- 播放时播放器大约每播放五秒媒体写入一次，每次写入都会调用 `AutoSyncService.notifySaved`，因此防抖同步会在播放停止后不久运行。

## 个人资料文件

自 1.7.0 起，注册表包含第四个模块 `profile.json`——用户的名称和头像（schema 见 [`data-formats.md`](data-formats.md#profilejson)，功能见 [`features/profile.md`](features/profile.md)）。
它在另外三个模块之后走同一套引擎步骤，处在同一个 `.lock` 之下，并有自己的 `.sync_base/profile.json`。

- **合并从不产生冲突，也不需要基线。**每个字段按各自的时间戳独立地后写者胜：名称看 `displayNameUpdatedAt`，头像看 `avatarUpdatedAt`。远程时间戳严格更晚才胜出，相同时保留本地，从未设置该字段的一侧总是输给设置过的一侧。因此一台设备改了名称、另一台设备改了头像，两者都会保留。未知键取并集，本地优先，并保留较高的 `version`。
- **移除是显式的。**清除头像会写入带新时间戳的 `"avatar": null`（清除名称则写入 `"displayName": null`），因此移除与其他编辑一样赢得合并，而不会被误认为从未设置的字段。
- **头像文件名唯一。**头像是 `images/` 中的普通文件，经由添加式图像阶段传输（该模块的 `referencedImages` 返回它的基名）。图像同步从不覆盖另一侧已存在的文件，也从不删除，因此每个新头像都使用全新的 `images/avatar_<uuid>.jpg` 名称；复用同一个名称会让其他设备一直显示旧图。被替换的头像只在做出更改的那台设备上删除：**旧头像会留在 WebDAV 服务器和其他设备上**（已知限制）。
- **旧版本忽略它。**引擎只请求它已注册的文件名，也从不列出远程根目录，因此 1.7.0 之前的构建从不获取 `profile.json`；头像文件无害地躺在 `images/` 中。
- **开销。**每次同步多一次 `GET profile.json`（从未设置个人资料的片库会得到 404）；已录制的 WebDAV 记录 `sync_first` 和 `sync_conflict_finalize` 已重新录制，只多了这一个请求。
- 每次保存个人资料都会调用 `AutoSyncService.notifySaved`，因此防抖同步会在编辑后不久运行；同步或恢复重写本地数据后，个人资料 provider 会重新加载。

## 媒体来源文件

第二阶段注册了可选的第五个模块 `media_sources.json`（`mediaSources`），仅在用户配置 SMB/NAS 媒体库时创建（见 [`features/downloads.md`](features/downloads.md)）。它处在同一个 `.lock` 下，并拥有独立的 `.sync_base/media_sources.json`。

- **无冲突合并。** 条目按 SMB 媒体库 `id` 索引，使用 `mergeKeyedSet` 合并（较新的 UTC `updatedAt` 胜出；相对 `.sync_base/media_sources.json` 的删除保持删除；未知键保留）。
- **仅含非敏感配置。** 仅同步 SMB 共享地址、显示名称、用户名、只读标记与整理规则。SMB 密码严格保存在本机 `downloads_config.json`；本地目录、下载任务、会话、媒体文件及随媒体库存储的便携 SQLite 索引 DB（`.myanime_index.db`）绝不进入 `media_sources.json`。
- **开销与兼容性。** 每次同步增加一次 `GET media_sources.json`（未配置 SMB 时返回 404）；旧版构建自动忽略。已重新录制 `sync_first` 与 `sync_conflict_finalize` 黄金文件，仅增加该单条请求。

## 集数校正（1.6.4）

`Anime.episodeMapping` 是绑定来源的用户数据，沿用现有番剧记录的同步及冲突流程。保存校正会更新 `modifiedAt`，刷新 `externalMeta.episodeCatalog` 不会。两者均不改变 WebDAV 布局，也不启用自动冲突解决。记录保留过程会保留目录、页面和校正中的未知嵌套字段。同步后按当前来源、季信息和校正重新计算分集链接；临时播放凭据和 WebView 配置不进入同步记录。

## AI 来源与 WebDAV 隐私

MyApps-AI v0.6.4 显式拆分运行时、平台、模型、本地 UI 和 llama.cpp 包。设置使用统一分区骨架。全局来源选择保存在设备本地（`aiSourceSelection`），默认系统 AI，不会自动回退到在线来源。Qwen3.5 0.8B/2B Q4_K_M 与 Gemma 4 E2B Q4_0 默认在 CPU 上运行；仅当在来源分区中开启且设备经验证时才使用 GPU，GPU 失败会记录在本设备。可在强制警告后从 Hugging Face 仓库添加自定义 GGUF 模型，也可重命名模型。设备本地键 `aiComputePreference`、`aiGpuFailures`、`aiCustomModels` 与 `aiModelAliases` 不同步，也不进入备份。下载仅由明确操作触发，使用固定地址与 SHA-256，保存在 `ai_models/`，不进入数据模块、同步、备份或 ZIP。模型租约避免使用中移除文件。切换来源取消旧任务并释放模型资源。MyNihongo 的系统校对保持独立。

WebDAV 第 1 版提醒必须在每个设备上确认后，才能测试连接、手动/强制同步或后台同步。记录保存在设备本地 storage_config.json。已有配置保持不变，同步暂停时 WebDAV 页面显示查看提醒横幅。拒绝不保存配置、不发出请求。JSON/图片没有应用层加密；HTTPS 加密传输，HTTP 不加密。线格式、锁和冲突策略保持不变。

在线来源使用共享在线 UI/后端及 MyApps-UI 输入组件。来源记录和明文 API 密钥仅保存在本设备；密钥使用 SecretStore，不进入同步/备份/ZIP。必须明确选择并确认对应接收主机的隐私提醒。提示词包含分类/推荐输入，不自动回退到在线来源。单个在线来源可配置多个模型，选择键为 `online:model:<source>:<model>`，旧的 `provider:<id>` 选择继续有效。

## Anime Garden · 2.0.0

来源绑定、修正、偏好和受限分页资源缓存随番剧一起合并。两端同时修改同一记录时保留现有冲突提示。没有新增 WebDAV 目录或锁。详见[数据格式](data-formats.md)。

## 2.0.1 · Auto Fetch

MyApps-Resources 统一管理五个番剧资料适配器、标题匹配和自动任务排序。MyAnime 负责网络策略、数据转换、确认界面和写入。自动任务在前台按缺失字段和等待时间排序，单部番剧至少间隔 30 分钟，滚动 15 分钟最多 12 项、24 小时最多 48 项。次数按任务计算，每项可能访问多个来源。资料刷新、补缺搜索和资源查询分别计时。强制扫描绕过自动预算、时效和退避，保留请求间隔及用户确认。资源自动更新默认关闭，开启后沿用联网策略。只写缓存时保留番剧修改时间。
