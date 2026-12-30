# WebDAV 同步

## 启用 WebDAV v2

完整版会在预览前完成正在进行的后台元数据更新，并在审阅期间暂停定时更新。审阅结束后恢复原来的调度。如果此时手动编辑了资料库，请刷新预览，核对修改后再确认。

1. 先在数据最完整的设备上创建一份本地备份。旧设备暂停编辑和自动同步。使用本地文件系统，桌面端如需自定义存储位置，请在切换前设置。
2. 在**设置 → WebDAV 同步**中保存服务器、账号及原有目录。选择**设置新版同步 → 检查服务器**并确认隐私提醒。应用会在 `/MyAnime/v2/` 中用临时文件检查并发创建和条件替换。自定义路径会直接附加 `v2/`，请勿手工再加一层。
3. 尚无新版资料库时，选择**使用本机数据，跳过旧版云端**，或者选择**预览旧版云端数据**。前者不读取旧模块、图片或锁。后者只读导入，旧版正在同步或文件在读取中变化时会中止。核对模块和差异，选择**确认切换至新版同步**。
4. 其他设备使用同一账号和目录重复检查。发现已有资料库时，只能加入。云端版本默认入选，可逐项选择需要带入的本机修改。原本机文件保留。若有另一设备先登记或预览期间云端发生变化，请重新检查。
5. 确认云端版本和待同步数量后，按需点击**立即同步**或开启**自动同步**。切换后自动同步默认关闭。旧版客户端不会收到新版修改。请在所有设备完成切换后再继续编辑。

预览失败时，可在来源页重试或改选本机数据。若预览后本机数据改变，请刷新预览并重新确认。若其他操作仍在运行，留在审阅页等待即可。旧版冲突或上传结果未确认时，回到原账号和目录执行「立即同步」。如果上传或切换本机存储时中断，保留目录并重新检查登记状态，已有资料库须通过加入流程核对。

使用 Nextcloud 时，请从“文件”设置复制 WebDAV 地址，保留原账号和目录。检查会处理临时文件锁，并补建配置路径中缺少的父目录。替换文件前，应用会为 Nextcloud 更新 ETag 留出一秒，空闲检查仍只发一次请求。若持续提示 HTTP 423，请等其他上传结束后重试**检查服务器**。出现 HTTP 401 或 403 时请核对应用密码和目录权限。请保留 `v2/` 目录，反馈时只需提供失败步骤、请求方法和状态码。

## 同步与恢复

`animeWorkspace` 将注册模块保存到 `.replica-v2/active/replica.sqlite`。一次提交同时更新业务记录、修订历史和待发状态。后台与手动同步都检查 `CURRENT.json`，只传输缺少的包和图片。服务器回执丢失时，重启后先核对批次。尚未解决的冲突在**审阅差异**中逐项选择，处理完成前不发布本机变更。记录包在压缩前后各限 64 MiB。请为本地历史与云端对象预留空间。

启用后保留原有目录和账号绑定。支持更新同一账号的密码。断开连接保留本机数据库，重新连接需使用原目标。不能用旧版文件搬移工具移动运行中的数据库。恢复备份后复核数据，在 WebDAV 页面选择**允许恢复后同步**，再按需同步。旧版强制上传和下载在 v2 下停用。校验失败时保留当前数据，不要删除 `ROOT.json`，也不要将活动数据库放入云盘共享目录。

## 旧版文件协议

WebDAV 同步底层由共享引擎 `myapps_data`（`packages/myapps_data`）实现，应用层通过 `lib/shared/services/webdav_service.dart`、`auto_sync_service.dart`、`sync_merge.dart`、`sync_progress.dart` 与 `sync_wake_lock.dart` 薄门面（facade）对外提供服务。磁盘文件结构见 [`data-formats.md`](data-formats.md)，通用合并算法见 [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)，双设备端到端推演见 [`examples/sync-walkthrough.md`](examples/sync-walkthrough.md)。

WebDAV 同步对已注册的数据模块执行**逐记录三方合并**，绝不做整文件盲覆盖。

## 设备级隐私提醒确认

在任意设备上发起任何 WebDAV 网络请求（测试连接、手动同步、强制上传／下载或后台自动同步）之前，用户必须先在该设备上确认 WebDAV 数据传输隐私提醒（确认记录保存在设备本地 `storage_config.json` 中；见 [`shared-ai.md`](shared-ai.md)）。未确认前已有配置保持原样，自动同步进入暂停状态并在 `WebDAVConfigPage` 顶部展示提醒横幅；拒绝确认不会发出任何网络请求。JSON 与图片没有应用层加密，应优先使用 HTTPS 安全端点（非 HTTPS 地址需显式放行受信任主机）。

## 10 步同步流程

1. **获取远程 `.lock` 锁**：在下载任何数据文件前，向远端写入包含稳定本地客户端 ID、单次上传令牌、UTC 时间戳与 **60 秒 TTL** 的 `.lock`（同时配合本地 `.sync_base/` 事务日志与 `upload_lock.json`，确保异常中断的上传在下次启动时先重新下载核对再合并）。其他客户端持有的未过期锁会阻止写入；已过期锁在补偿服务器时钟偏差后可被安全接管。
2. **下载远端模块 JSON 并严格区分状态码**：**仅 HTTP 404** 视为「远端尚无该文件」；认证失败、5xx 或网络超时等任何其他错误立即中止同步并报错，绝不把本地文件覆盖到读取失败的远端上。
3. **加载本地 JSON 与 `.sync_base/<module>.json`**（当前端点上一次同步成功后的基线快照）。
4. **按 `id` 与 UTC `modifiedAt` 逐条合并 `anime_data.json`**：调用 `mergeAnimeData()`（[`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)）。若双端各自更新了 `modifiedAt` 但序列化后的 JSON 内容完全相同，则自动抑制虚假冲突。
5. **单侧变更自动解决**：仅本地或仅远端相对基线快照发生变化时，直接采用变更方版本。
6. **检测真正的双侧冲突**：同一条 `Anime` 记录在上次同步后被双端同时修改且序列化内容不同，记为待确认冲突。
7. **重读本地文件**：在网络 I/O 完成后重读本地数据，捕获同步期间发生的并发本地保存并在必要时重新合并。
8. **无冲突时上传合并结果**：在校验 `(clientId, token)` 锁有效的前提下上传完整 JSON（针对 `/remote.php/dav/files/` 端点自动启用 Nextcloud Chunking NG v2 安全替换上传）。
9. **存在冲突时交由用户决定**：全仓所有调用点一律传入 `autoResolve: false`。用户逐条选择或合并冲突记录后，`finalizePendingSync` 重新获取 `.lock`、校验完整性与远端最新状态并上传最终 JSON。
10. **仅在上传成功后更新 `.sync_base/` 基线快照**，随后释放远端与本地上传锁。

## 手动同步与自动同步的冲突处理

手动同步与后台自动同步均固定使用 **`autoResolve: false`**：

- **手动同步**直接在 `WebDAVConfigPage` 弹出冲突对比对话框（当两侧的 `seriesLink` 不同时，额外显示每侧的系列归属状态行）。
- **自动同步**绝不用「后写者胜」静默覆盖双侧 `Anime` 冲突，而是在设置页与 `WebDAVConfigPage` 中展示醒目的待解决冲突状态。
- **取消或返回关闭冲突对话框**会完整中止本次提交：不上传任何数据、不改写 `.sync_base/`，冲突保持待处理状态。

## 唤醒锁、重试策略与锁心跳

- **前台唤醒锁**：`WebDAVConfigPage` 上的用户主动操作（手动同步、冲突提交、以及确认危险弹窗后的强制上传／下载）通过 `sync_wake_lock.dart`（`wakelock_plus`）持有引用计数的屏幕唤醒锁，并在 `finally` 中确保释放；后台自动同步绝不持有唤醒锁。
- **重试策略**：JSON 与图片 GET/PUT 及 PROPFIND 遇到瞬态网络超时或 HTTP 5xx 时最多额外重试 **2 次**（退避间隔 1 秒、2 秒）。`.lock` 写入与 HTTP 4xx 绝不重试。
- **锁心跳**：数据与图片上传期间每 **20 秒**自动刷新远端 `.lock`；若中途检测到锁归属丢失则立即中止上传，杜绝慢速网络下的并发覆盖竞态。

## 图片同步、进度阶段与强制传输

- **仅限引用的增量图片同步**：仅上传和下载被本地或远端 `anime_data.json`（`coverImage`）及 `profile.json`（`avatar`）引用的 `images/` 文件；未引用文件不传输也不自动删除。若远端 `PROPFIND` 列目录失败，直接跳过图片阶段并弹出警告，绝不将未知状态误判为空目录而重传全部图片。新下载的图片会触发页面重载回调。
- **`SyncProgress` 阶段通知**：`WebDAVService.progress` 发布 `connecting`、`downloading`、`merging`、`uploading` 阶段及文件／图片计数，由 `WebDAVConfigPage` 映射为本地化文案与进度条。
- **强制上传与强制下载**：受二次确认弹窗及与同步／备份／ZIP 统一的互斥锁保护。`forceUpload()` 在 `.lock` 保护下用本地数据覆盖远端并更新基线；`forceDownload()` 先校验远端 JSON，再不加远端锁地原子替换本地文件与基线、下载引用图片并刷新界面。

## 自动同步触发时机

启用自动同步且本机已确认隐私提醒后，会在应用启动、回到前台、存储写入后的有界 **30 秒脏代数防抖**、刚保存自动同步设置以及前台运行期间每 **15 分钟周期定时器**（同时检查每日自动备份）触发同步。首页、管理、统计、详情、推荐与个人资料 provider 均订阅了 `AutoSyncService` 变更回调，无需重启即可实时刷新。

## 缓存元数据、资源缓存与 `modifiedAt`

后台元数据刷新（`AnimeStorage.patchExternalMeta`）、默认季标签自动修正（`patchSeasonLabels`）以及剧集资源分页缓存刷新**一律保留原有的 `modifiedAt` 不变**：

- 由于 `mergeRecords` 仅通过比较 `modifiedAt` 与 `.sync_base/` 判断记录是否被编辑，后台静默写入若推进 `modifiedAt`，既会把其他设备已删除的番剧重新复活，也会凭空制造冲突弹窗。
- 保持 `modifiedAt` 不变可确保 `localChanged == false`；而在远端未编辑该记录时，整文件原始字符串差异仍会将新缓存正常上传同步到其他设备。
- 凡属用户主动修改——保存表单、应用更新建议、整理 `seriesLink` 或 `categories`、修改 `episodeMapping`、确认资源绑定或集数偏移——均写入全新的 UTC `modifiedAt`。

## 推荐文件

`recommendations.json` 是 `lib/app/data_modules.dart` 注册的第二个模块，在同一 `.lock` 下搭配独立的 `.sync_base/recommendations.json` 同步（见 [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#垃圾箱)）：

- **无冲突合并**：全局与单番推荐垃圾箱及钉选集合相对基线做三方集合合并（基线中不存在的新增项保留；基线中存在而某一侧移除的项保持恢复／取消钉选）。若一台设备钉选了某张卡片而另一台设备换一批将其移入垃圾箱，**钉选始终优先**，且已入垃圾箱的缺失续作自动清除 `sequelInfo`。单番 `related` 快照与 `sequelInfo` 取较新的 `generatedAt` / `fetchedAt`。
- **按需创建**：未使用时本地与远端均不生成文件，每次同步仅多一次返回 404 的 `GET`。

## 播放进度文件

`playback_progress.json` 是第三个注册模块，拥有独立的 `.sync_base/playback_progress.json`（结构见 [`data-formats.md`](data-formats.md)）：

- **无冲突合并**：按番剧 ID 与集数键控（本地／SMB 媒体使用无路径 `local://` 标识）。双端均存在时以较新的 UTC `updatedAt` 为准；基线中存在而一侧已删除（因播放超过 95% 看完）时保持删除。
- 播放超过 95% 同时会在 `anime_data.json` 中将该集标为已看并更新 UTC `modifiedAt`，遵循常规番剧记录合并规则。

## 个人资料文件

`profile.json` 是第四个注册模块，保存用户的名称与圆形头像路径（结构见 [`data-formats.md`](data-formats.md#profilejson)，功能见 [`features/profile.md`](features/profile.md)）：

- **无冲突逐字段合并**：`displayName` 按 `displayNameUpdatedAt`、`avatar` 按 `avatarUpdatedAt` 各自独立以较新 UTC 时间戳为准合并（清除时写入显式 `null` 加新时间戳；一台设备改名、另一台设备换头像可同时保留）。
- **唯一头像文件名**：每次保存头像都会生成全新的 `images/avatar_<uuid>.jpg` 并经 `profileReferencedImages` 参与增量图片同步，无需覆盖远端已有文件（被替换的旧头像仅在当前修改设备上删除，远端与其他设备保留旧文件）。

## 媒体来源文件

`media_sources.json` 是可选的第五个注册模块（`mediaSources`），仅在配置了 SMB/NAS 媒体库时创建（见 [`features/downloads.md`](features/downloads.md)）：

- **无冲突按键集合合并**：按 SMB 媒体库 `id` 键控，相对 `.sync_base/media_sources.json` 按 UTC `updatedAt` 合并（删除可正常同步，未知字段完整保留）。
- **严格的密钥与本机隔离**：仅同步不含密码的 SMB 共享地址、显示名、用户名、只读标记与目录整理模板。SMB 密码（`downloads_config.json`）、下载任务、本地目录路径、`.myanime_index.db` 数据库与视频文件绝不进入 WebDAV 同步。
