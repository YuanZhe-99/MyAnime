# 版本历史

MyAnime!!!!! 的逐版本摘要。在改动一个行为之前理解它*为什么*存在很有用——多条记录记录的是刻意的安全修复，否则看起来像怪癖。

## 2.1.13 — 统一备份历史与 WebDAV 设置（2026-12-30）

手动和每日自动[备份](backup-restore.md)共用一条时间线，只保存变更并复用封面。删除备份或清理过期记录时，后续仍需的观看记录和图片会并入下一份备份。已有备份仍可还原。[WebDAV](sync.md) 提供统一的设置流程，还原后暂停同步，直到你核对数据并确认。

## 2.1.12 — 改进 WebDAV 预览和确认失败后的恢复（2026-12-30）

完整版会在[审阅 WebDAV v2 数据](sync.md)前完成现有后台元数据更新，并在审阅期间暂停定时更新。数据变化后可刷新预览并重新确认。向导会区分本机校验、云端发布和本机存储切换，并说明中断后如何继续。增量备份失败时，备份页会提示如何保存全量副本。

## 2.1.11 — 修复 Nextcloud WebDAV v2 同步（2026-12-30）

[检查服务器](sync.md) 时可处理 Nextcloud 临时锁，并补建自定义路径中缺少的父目录。设置和同步会在替换文件前留出时间，避免 Nextcloud 沿用同一秒内的旧 ETag。失败时显示步骤、可用的 HTTP 状态码和处理建议。请使用原目录重试，已有资料库和本机文件均保留。

## 2.1.10 — 可选 WebDAV v2 增量同步（2026-12-30）

在[WebDAV 同步设置](sync.md)中检查服务器，选择首次建库来源或审阅差异并加入已有资料库。启用后以 SQLite 保存业务记录，重启可继续处理待发修改。备份、恢复和 ZIP 传输跟随活动资料库。原有安装不会自动切换。

## 2.1.9 · 本机恢复点与同步状态（2026-12-29）

开启**增量备份**后，变更和引用的图片保存在本机时间线中。备份按日期分组，可按格式筛选并识别恢复前保护点。迁移时请完整保留 `backups/timeline-v3/` 文件夹。旧备份仍可恢复。WebDAV 页面会显示待同步修改、尚未确认的上传和重试时间，沿用原有目录和文件同步协议。首页日历的翻页与视图切换使用新的 Material 控件。

## 2.1.8 · 媒体库过期索引锁自动回收与安全删除落盘（2026-12-22）

升级 `MyApps-Downloads`（`packages/myapps_downloads`）至 `v1.2.3`，修复因异常中断或瞬断残留 `.myanime_index.lock` 导致 SMB 与本地媒体库索引永久无法更新并触发 `Bad state: Library index was not saved. Check access and retry.` 的问题。`IndexLockFilesystem.tryLockIndex` 现于独占建锁时写入 JSON 租约元数据（`token` + UTC `createdAt`，60 秒 TTL），并新增 `indexLockModifiedAt()`（桌面端基于 `File.stat()`，Android SMB 经由 `smbSidecarModifiedAt` / `SmbManager.sidecarModifiedAt`），可自动识别并回收超时残留锁（完整兼容 2.1.8 之前旧版留下的 0 字节空锁，且存在 JSON `createdAt` 时规避偏快过多的 NAS 时钟偏差）。`_locked()` 在短暂抖动复核确认无变化后安全清除过期锁，`save()` 在发布 `.myanime_index.db` 前再次校对锁归属，`_releaseLock()` 仅释放归属自身的锁并对瞬断删除失败最多重试 3 次。新增 `LibraryIndexDb.lastSaveError` 记录具体失败原因并透出至 `MediaLibraryHub.recordEntry` 与 `MediaLibraryPage`。`MediaLibraryHub.deleteEntry()` 在可写在线库上改为先持久化 `.myanime_index.db` 成功后再删除实体视频与字幕文件，若写入失败则回滚内存删除并提示具体原因，避免“视频已删但数据库未更新”。同时补齐了 `LocalDirectoryFilesystem.writeSidecarBytes` 与 Android `SmbManager.writeSidecarBytes` 异常时的 `.tmp` 临时文件清理。

## 2.1.7 · 管理页顶栏精简、媒体库专属图标与自适应视图筛选控件（2026-12-20）

精简 `ManagementPage` 应用栏，仅保留页面级入口操作——可用更新（改为 `Icons.cloud_sync_outlined`，与设置页统一且不再与下载任务双向下箭头混淆）、下载任务（`Icons.download_outlined`）、媒体库与整理（由与底部「管理」标签撞车的 `Icons.video_library_outlined` 更换为 `Icons.perm_media_outlined`，并同步更新 `DownloadTasksPage` 顶栏按钮与 `MediaLibraryPage` 空状态图标），以及宽屏列数按钮（手机最多 3 个图标，分栏宽屏最多 4 个）。为管理页搜索框新增行内一键清除按钮（`Icons.close`），并沿用现有 `canSplitLayout` 规则（不新增断点）将视图模式、系列排序、本地存档与分类筛选统一整合至搜索行旁：紧凑窗口显示单个柔和色调筛选按钮并打开使用根导航器的 `ModalBottomSheet`；分栏窗口（折叠屏展开横持、平板与桌面）在搜索框旁直接内联展示季度／系列 `SegmentedButton` 与带文字的「筛选」按钮，后者打开居中 `Dialog`（上限 560 dp）。激活的筛选条件与系列排序在列表上方以可一键清除的紧凑标签动态展示，默认季度视图无筛选时不增加额外纵向高度。补齐四语言 ARB 文案（`en`、`zh`、`zh_TW`、`ja`），扩展 `test/management_series_view_ui_test.dart` 并同步更新双语文档。

## 2.1.6 · SMB 本地优先传输、残留清理与续播竞态修复（2026-12-18）

升级 `MyApps-Downloads`（`packages/myapps_downloads`）至 `v1.2.2`：整理完成任务时改为先校验目标字节长度并等待 `onEntryOrganized` 写入索引成功后才删除对应暂存文件，`resume()` 与 HTTP `reconcile()` 在暂存区已有成品时直接重新整理而不重下覆盖，空暂存目录标为 `failed` 而非静默 `completed`，`cleanupOrphanStaging()` 保留 `failed` 任务的暂存目录与活跃传输临时目录。默认目标为 SMB 的下载现始终先落盘 `local_default` 本机媒体库（确保立即可见并可离线播放），随后自动入队校验后删除本机副本的后台移动任务（`deleteSourceAfterCopy: true`），未完成与失败任务严格持久化于本机 `library_transfers.json`（不参与同步、备份或 ZIP 导出）。重启后中断任务标为 `failed` 等待手动重试；重试时自动尝试重连离线 SMB 并携带最新本地续播进度；共享可折叠 `LibraryTransferTray` 同时展示在 `MediaLibraryPage` 与 `DownloadTasksPage` 顶部（下载列表为空时亦保留）。`LocalDirectoryFilesystem` 与 Android `SmbManager` 均先清理同目标残留 `.importing` 临时文件、写入隐藏 `.<name>.<ts>.importing` 临时文件后重命名并二次校验目标/远端 `endOfFile`；`_executeLibraryTransfer` 追踪 `pendingTargetPaths`，在失败/取消/重试/移除时通过只读远端索引探测清理未入库残留并覆盖长度不匹配的未入库半成品（绝不删除已入库文件，且保留同会话 `_pendingIndexes` 免重传复用）。修复继续播放恢复进度竞态：`MediaKitAnimePlayer` 通过 `Media.start`（`supportsNativeStart`）直接向 `libmpv` 传入起始偏移，`_applyResume` 延后至 `open()` 完成且得知时长后执行，若早期 `seek()` 被丢弃或回到开头则进行非重叠、带冷却的有界重试（最多 5 次 / 12 秒），未落位前禁止用 `0:00`–`0:05` 覆盖已保存进度，并在手动拖动（`onUserSeek`）或点击「从头播放」时立即取消待定重试。

## 2.1.5 · 下载完整性与共享媒体库（2026-12-16）

MyApps-Downloads 1.2.1 校验 HTTP 分段响应、隔离媒体库镜像、协调 SQLite 写入，并在移动后清理前验证目标索引。传输失败会保留源文件并支持重试。

## 2.1.4 · 观看页多页来源缓存持久化、SQLite 媒体库数据库与默认收起/自定义排序（2026-12-14）

升级 `MyApps-Downloads`（`packages/myapps_downloads`）至 `v1.2.0` 并接入 `sqlite3`（基于 Dart Build Hooks 原生支持 Windows x64/ARM64、macOS x64/ARM64、16 KB 页对齐 Android 与 iOS）。将随库索引由 `.myanime_index.json` 升级为规范化的 SQLite 3 数据库（`.myanime_index.db`，含 `library_meta`、`media_entries`、级联删除 `media_subtitles`、`file_fingerprints` 表及 `(anime_id, is_extra, episode)`、`release_key`、`task_id` 索引），实时事务始终在本机 `index_cache/index_<id>.db` 上执行并通过新增二进制侧车接口（`readSidecarBytes` / `writeSidecarBytes` / `deleteSidecarFile`）在 POSIX、Android SAF 与桌面/Android SMB 间原子同步单文件 `.db`；挂载或刷新时自动将既有 `<LibraryRoot>/.myanime_index.json` 与本机 `index_*.json` 完整迁移为 `.db`（仅在确认 `.db` 落盘后清理旧 JSON，只读共享自动降级至本机镜像，多设备滚动升级期间自动吸收更新的旧版 JSON）。修复观看页（`ResourcePicker`）点击「加载更多」后退出重进只剩首页缓存的问题：「加载更多」现实时去重并持久化累计分页（上限提升至 1,000 条 / 512 KiB，超限时仅裁剪尾部而非丢弃整份缓存），移除 `ResourcePicker`、`ResourceRefresh.job` 与 `AnimeMatchPage` 的 100 条截断，交互与后台首页刷新均在既有分页缓存之上合并去重，`openAnimeWatch` 在进入前刷新排队写入（`AnimeStorage.flushPendingWrites()`）并重读最新记录，`AnimeMatchPage` 保存时亦保留原有分页游标。将 `MediaLibraryPage` 番剧分组改为默认全部收起，并新增本机持久化的排序方式切换（按名称 / 最新添加 / 拖动自定义顺序，基于 `ReorderableListView.builder` `onReorderItem`，按单库筛选拖动时自动保留被筛掉媒体库番剧的顺序位置）。

## 2.1.3 · 季集醒目标题、中文括号字幕组识别、跨集保留来源筛选与一键清除已完成任务（2026-12-14）

升级 `MyApps-Resources`（`packages/myapps_resources`）与 `MyApps-Downloads`（`packages/myapps_downloads`）至 `v1.1.1`。新增 `media_display_label.dart`，将 `MediaLibraryPage`、`DownloadTasksPage` 与观看页（`ResourcePicker`）本地/SMB 卡片统一优化为「第几季 第几集」醒目标题 + 下方小字原始文件名，彻底解决长文件名截断后看不出第几集的问题。在 `myapps_resources` 中新增 `extractFansubTeam`，全面支持 `【...】`、`［...］`、`〖...〗`、`〔...〕` 等中文/全角括号字幕组识别（自动跳过 `【10月新番】` 等季番前缀与纯数字集数标签，并对旧缓存中 `team: '-'` 条目即时生效）。在 `DownloadTasksPage` 新增一键「清除已完成」操作栏（`clearCompletedTasks`），仅清理已完成任务列表记录而不删除任何媒体文件或媒体库条目，同时保证观看页资源卡片的播放按钮通过媒体库 `releaseKey` 持续可用。优化 `ResourcePicker` 切集筛选体验：选好来源筛选后切换集数不再清空筛选，仅在新集数无匹配项时按优先级自动清除对应无匹配维度，离开页面或切换来源时才重置。

## 2.1.2 · SMB 传输进度、后台库间复制与媒体库续播进度（2026-12-14）

升级 `MyApps-Downloads` 至 `v1.1.0`（`packages/myapps_downloads`），彻底修复下载到 SMB 媒体库后残留虚假 `Local` 条目及点击播放失败的问题：挂载 `MediaLibraryHub` 后以多库中心作为唯一索引源（`manageInternalLibrary: false`，整理条目直接标记真实目标库），并在启动时自动清理老版本遗留的无实体 `Local` 幽灵条目。为下载完成后的暂存至 SMB/目标库传输阶段补齐实时字节进度条、目标库标记、传输速率与 Android 前台服务通知进度（桌面与 Android SMB/SAF 统一采用 256 KB 分块流式传输并支持取消清理）。在 `MediaLibraryPage` 与 `ResourcePicker` 中新增后台库间复制/移动功能（支持单集与整番批量复制，如 `Local` → SMB，含外挂字幕，可选目标校验落盘后删除源副本），并在媒体库顶部展示可折叠的后台复制进度收纳栏。优化 SMB/SAF 条目的「分享 / 发送副本」与「导出副本」体验，弹出带说明、实时速率与取消按钮的缓存进度框后再调起系统分享。新增随各媒体库 `.myanime_index.json` 流转的便携续播元数据，按最新 `updatedAt` 与同步的 `playback_progress.json` 自动合并，在 `MediaLibraryPage` 与 `ResourcePicker` 实时展示续播进度条与上次观看时间，并在 `AnimePlayerPage` 中为 `libmpv` HTTP/SMB 流补齐首帧单次校验补跳。

## 2.1.1 · Android 内嵌 aria2c 与桌面程序内部独立安装（2026-12-14）

通过 `tool/build_android_aria2.sh` 为 Android `full` 构建直接内嵌静态链接、PIE 且 16 KB 页对齐的 `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`，API 26；基于官方 `aria2` 1.37.0 + OpenSSL 3.5.10 `no-shared no-module` 静态内建 legacy 提供器 + zlib 1.3.1 交叉编译，CI 缓存并通过 `tool/check_full_has_aria2.sh` 校验，`store` AAB 仍由 Gradle 与 `tool/check_store_no_aria2.sh` 严格排除）。`Aria2ProcessManager` 在 Android 运行时自动从系统 CA 存储聚合生成 `<stateDir>/android_cacerts.pem`（传入 `--ca-certificate` 完成 HTTPS 证书校验）并配置可写的 `dht.dat` 与 `HOME`。为 Windows 与 macOS `full` 构建新增 `DesktopAria2Installer`，在下载设置中同时提供一键程序内部独立安装（经 SHA-256 校验、存放于 `<ApplicationSupportDirectory>/myapps_downloads/bin/`，原生支持 `win32-x64`、`win32-arm64`、`darwin-arm64`、`darwin-x64`，不修改系统 `PATH`、注册表或 Homebrew 且可随时移除）与 `winget` / `brew` 安装选项，同时扩展 Windows 包管理器自动发现（WinGet、Scoop、Chocolatey）并更新开源许可署名与双语文档。

## 2.1.0 · 第二阶段下载、多媒体库随库索引 DB 与 SMB 支持（2026-12-14）

基于 `MyApps-Downloads` v1.0.0（`packages/myapps_downloads`）在 Windows、macOS 与 Android 的 `full` 构建中推出第二阶段（iOS 暂不支持；`store` 构建完全排除下载功能并通过 Gradle 与 CI `tool/check_store_no_aria2.sh` 校验排除原生 `aria2c`）。新增私有暂存与可配置 `年份/季度/番剧/集数` 目录整理（含实时路径预览）、`aria2` JSON-RPC 2.0 管理（磁力 `followedBy` GID 追踪、崩溃/重启恢复、下载/上传限速、BT 共享做种策略、节点上限与默认 GitHub `ngosang/trackerslist` Tracker 一键更新）以及纯 Dart HTTP(S) 断点续传、自动外挂字幕发现对接 `AnimeMediaSource.externalSubtitles` 与手动复制文件增量自动配对整理。新增多媒体库支持（主本地目录 + 额外本地目录 + 多个 SMB/NAS 共享）与随媒体库根目录存储的便携索引 DB（`.myanime_index.json`，配本机镜像缓存，支持跨设备零扫描秒级识别与增量跳过未变更文件）、通过可选第 5 模块 `media_sources.json` 同步无密码 SMB 共享配置（SMB 密码仅存本机；任务、路径、会话、随库 DB 与媒体文件均排除在同步、备份与 ZIP 导出之外；同步播放进度仅使用无路径 `local://` 标识），补齐平台桥接（Android SAF + `smbj` SMB2/3 `BCSecurityProvider` + 回环 Range 流 + `DownloadForegroundService`、macOS 安全作用域书签 + `NetFS` 挂载、Windows UNC SMB + ARM64 系统播放器回退），并将 **下载任务**（`/downloads`）与 **媒体库与整理**（`/media-library`）拆分为 **管理** 大模块的独立子页面（顶栏直达纯配置 **下载与本地整理设置**）。

## 2.0.2 · 可用更新与系列归入衔接（2026-12-13）

将后台元数据可用更新与多季度系列自动归入直接接入全屏统一的 `AnimeMatchPage` 工作流：`MetadataUpdateService._discoverOne` 改为通过 `AnimeSearchService.mergeResults` 聚合多源同番候选（保存 `MetadataUpdateEntry.candidates` / `mergedCandidate`），`MetadataUpdatesPage` 支持点击任意可用更新直接带着缓存候选进入 `AnimeMatchPage` Step 2（免二次搜索），保存编辑后自动清除待处理的 `proposed` / `needsManualPick` 提案（`markResolved`），并在保存后静默非阻塞补拉 `externalMeta.relations`（不修改 `modifiedAt`，`refreshRelationsInBackground`）以加速多季度番剧自动归入系列。

## 2.0.1 · 统一检索、匹配、观看与自动补全（2026-12-13）

MyApps-Resources 统一管理五个番剧资料适配器、高置信度跨源同番合并（`MergedAnimeCandidate` / `MetadataClient.mergeResults`）、资源站原生检索（`ResourceAdapter.search`）、连续编号与显式 `SxxExx` 混合集数解析（`Release.parseEpisode` / `mapEpisodes`）、第二阶段磁力/媒体目标契约（`Release.magnetUri` / `ResourceAdapter.downloadTarget`）以及自动任务排序（`FetchPlanner`）。MyAnime 负责联网策略、繁简转换、确认界面与持久化。前台自动任务按缺失字段和等待时间排序，单番冷却 30 分钟，滚动限额 15 分钟 12 项 / 24 小时 48 项；资源自动更新默认关闭，仅写缓存时保留 `modifiedAt`。

full 版将编辑、多源搜索与多资源站绑定统一至全屏 `AnimeMatchPage`（Step 1 合并候选 + 直接手填；Step 2 手机双页签 / 折叠屏双栏：资料一致快选、差异点选、封面画廊、自定义手填，以及多资源源多选绑定、上一季完结集数自动偏移与 `Get / Real` 交互对齐滑块）。首页和详情页共用 `openAnimeWatch` 进入极简观看页，提供紧凑自定义 HTTP(S) 链接标签、全宽等宽列集数网格（超 24 集支持折叠展开）、较窄折叠屏左栏与磁力链接复制。自动忽略停服的 `anime1.me` 链接，清空 `watchUrl` 会同步清理旧映射并保留独立资源绑定。原生播放器补齐内嵌字幕轨切换与 `.ass`/`.ssa`/`.srt`/`.vtt` 外挂字幕加载，为第二阶段做好准备。store 版保留数据并禁用所有在线检索与资源适配器。

## 2.0.0 · Anime Garden (2026-12-13)

full 版从番剧详情打开 Anime Garden，按 Bangumi ID、别名及季度查找。多来源选择页独立于原单链接播放器。确认绑定、编号偏移、来源偏好及限量缓存存入每条番剧可选的 `resource:animeGarden` 扩展字段，沿用番剧记录级冲突提示、WebDAV、备份与 ZIP。缓存仅保留第一页的资源元数据，一小时后标记过期并按需刷新。store 版保留数据，禁用入口与请求。

每个来源实现 `ResourceAdapter` 并在 `resourceSources` 注册工厂。来源自行负责传输、认证、候选匹配、分页和链接校验。绑定与缓存按 `resource:<来源键>` 分开保存。

## 1.9.10 — 自动同步稳定性与崩溃恢复增强（2026-12-13）

将 `packages/myapps_data` 升级至 v1.2.0，在不改变远端 WebDAV 布局、`.lock` 结构或本地数据格式的前提下全面加固自动同步稳定性：为 `/remote.php/dav/files/` 端点自动启用 Nextcloud Chunking NG v2 安全替换上传，在 `.sync_base/` 下新增持久化同步事务日志与未知写入结果核对，强化 `(clientId, token)` 锁所有权、心跳失锁中止与服务器时钟偏差校正，冲突提交时验证选择完整性并在两端新增变更时安全重合并，按端点隔离基线命名空间，增加异常大规模删除与损坏基线防护，统一协调同步/冲突提交/强制操作/备份恢复/ZIP 导入互斥，并为自动同步调度器引入脏代数追踪、最大防抖等待上限与任务级退避重试。

## 1.9.9 — 移除 Anime1.me 集成（2026-12-08）

由于 Anime1.me 停服，移除了所有与 Anime1.me 相关的集成代码：观看链接查找（`Anime1Service`、编辑页观看链接搜索对话框与别名补采）、Anime1 站点更新进度标签与后台进度轮询（`AnimeWatchProgress`、详情页站点进度行、管理页后缀）、Anime1 WordPress 分集目录抓取以及 `v.anime1.me` 媒体解析，同时清理了隐私政策中的 `anime1.me` 条目与废弃本地化键。通用的分集目录与分季映射层（`anime_episode.dart`、`AnimeEpisodeService.resolve`、`AnimeEpisodeLinksPage`）、原生 `media_kit` + WebView 播放器（`AnimePlayerPage`、`AnimeNativePlayer`、`AnimePlayerControls`、`AnimeMediaSource`）以及同步的 `playback_progress.json` 数据模块均保留供后续来源复用。现有观看链接改为直接用外部浏览器打开，已保存的旧 `externalMeta.watchProgress` 字段通过 `extraJson` 保持原样，本地 HTTP API 的 `watchLatestEpisode` / `watchProgressCheckedAt` 键保留为 `null`。

## 1.9.8 — 设置详情栏中的线上来源页（2026-11-02）

宽窗口下，**设置 › 使用 AI 功能 › 线上 AI 来源**在设置的详情栏中打开，但共享来源页却按整个窗口决定自己是否
分栏。它把编辑器放在列表旁一条几十像素宽的窄带里，文字一个字母一行往下排。MyApps-AI v0.6.4 让该页面量自己的
宽度，因此在详情栏中它只是一个列表，打开来源时在栏内推入编辑器。对 `lib/` 和内嵌包中所有可从设置详情栏到达的
页面检查后，没有发现其他读取窗口尺寸的页面；这条规则现已写入
[`adaptive-layout.md`](adaptive-layout.md#门控量屏幕容量量内容)。

## 1.9.7 — 小组件与 AI 设置页（2026-11-02）

设置的第一级越来越长，因此有两组设置移到了各自的页面。**设置 › 桌面小组件**现在只有一行，点开后的页面为每个
小组件各设一个分区，横条也有了独立的字号（`widgetStripTextScale`，以 `stripTextScale` 写入快照 payload；
在单独设置之前横条跟随大号小组件，因此 1.9.6 的设置会延续下来）。每个预览只显示一个小组件，按 75% 绘制，
不再显得比桌面上的小组件大；未放置时默认按 3×2 和 3×1 绘制，而不是 2×2 和 2×1。端侧 AI 的各行移到
「分类与推荐」中的一个入口行之后，使用 MyApps-AI v0.6.3 新增的 `MyAppsAiSettingsEntry` 和
`MyAppsAiSettingsPage`，其他应用在下次更新时即可采用相同布局。两个页面在双栏设置布局中同样可用。
见 [`features/home-screen-widgets.md`](features/home-screen-widgets.md#字号)。

## 1.9.6 — 小组件预览按放置尺寸绘制（2026-11-02）

**设置 › 桌面小组件 › 小组件字号**下方的预览以前总是固定的 2×2 正方形，因此在较宽的放置（例如 2×3）下，会截断实际小组件能完整显示的文字，
队列行数也不同。现在在 Android 上，每张预览卡片按启动器给该小组件第一个已放置实例的尺寸排版，再缩小以适应页面，使用的是
MyApps-Widget v0.1.1 新增的 `placedSizes` 查询；未放置时以及在 iOS 上仍使用固定尺寸。有些启动器还会把整个小组件缩小绘制，应用无法得知。
见 [`features/home-screen-widgets.md`](features/home-screen-widgets.md#字号)。

## 1.9.5 — 小组件改用 MyApps-Widget（2026-10-28）

桌面小组件改为基于新的共享包 MyApps-Widget（v0.1.0，子模块 `packages/myapps_widget`）运行，MyDay 及之后的应用可以用同样的方式
发布自己的小组件。`HomeWidgetService` 保持公开形态不变，成为 `MyAppsWidgetBridge` 之上的门面；快照现为 kind 为
`myanime.upNext` 的外层封装，MyAnime 的字段位于 `payload` 下；应用专用的 `com.yuanzhe.my_anime/home_widget` 通道、
`WidgetStore` 和 `AppDelegate` 中的处理代码均已移除。更新后应用运行一次之前，两个原生读取端都会回退读取 1.9.4 的快照。
设置中的滑块和预览卡片来自 `myapps_widget_ui`。用户可见的内容没有变化。见 [`shared-widget.md`](shared-widget.md)。

## 1.9.4 — 小组件字号（2026-10-24）

桌面小组件的文字现在可以调大：**设置 › 桌面小组件 › 小组件字号**把两个小组件按 90% 到 150% 缩放，滑块下方实时预览
2×2 小组件和 2×1 横条。倍数以 `textScale` 写入小组件快照，由 Android RemoteViews 和 iOS WidgetKit 视图应用；字号较大时
2×2 小组件只显示一行队列。按设备存为 `widgetTextScale`。见
[`features/home-screen-widgets.md`](features/home-screen-widgets.md#字号)。

## 1.9.3 — 修复 Android 2×2 小组件（2026-10-24）

Android 的 2×2 小组件无法添加（"Couldn't add widget"）：布局里用了一个普通 `<View>` 作占位，RemoteViews
拒绝加载它。占位已改为 `FrameLayout`；2×1 横条和 iOS 小组件不受影响。见
[`platform-notes.md`](platform-notes.md#android)。

## 1.9.2 — 桌面小组件（2026-10-24）

Android 与 iOS 新增两个"待看"小组件：2×2 小组件显示今日更新数、已播出未看的集数以及待看队列中的前两部；
2×1 横条显示待看数和下一部（iOS 主屏没有 2×1 尺寸，对应锁屏 / 待机显示（StandBy）的矩形小组件）。计数与首页
"未看"列表一致，"今日"跟随首页日历的时间基准。Android 用 RemoteViews 绘制，采用 Material You 配色；iOS
新增 `UpNextWidget` WidgetKit 扩展，与 App 共享 App Group `group.com.yuanzhe.myAnime`，Runner 仍为
iOS 13，WidgetKit 弱链接。`HomeWidgetService` 在每次保存、同步、恢复、回到前台以及更改语言或时间基准后，
经新的 `home_widget` 方法通道写入仅存于本机的快照（不同步、不备份、不分享）；快照包含未来 8 天的剧集，
App 关闭时小组件也能保持最新。没有新增依赖。见 [`features/home-screen-widgets.md`](features/home-screen-widgets.md)。

## 1.9.1 — 统计页洞察卡片与更具体的推荐理由（2026-10-19）

固定 MyApps-AI v0.6.2，其 `stripThinking` 会在读取回复前删除模型的推理块。统计页面的每个视图都有了一张 AI 卡片
（移植自 MyDevice!!!!! 的洞察卡片）：总览卡片把该时间段的完结率和弃番率与上一季度或上一年对比，指出占主导的分类和制作
公司，并建议一部积压作品；排行卡片描述你评分的严格程度、哪个分项推动了你的高分，以及你与数据库评分差距最大的作品。数字在
Dart 侧算好；结果缓存在本设备的 `ai_insight_cards.json` 中。推荐理由和相关作品理由（提示词版本 2）现在要求给出具体的
推荐语，每个候选项都带上篇幅、外部均分和题材。理由解析器不再丢弃以 `1. ` 编号的回复，并在文字系统检查中忽略引用的标题、
制作公司和题材。搜索的 User-Agent 重新跟随版本号（此前仍为 1.8.11）。隐私政策和 AI 设置说明提到了统计页摘要。

## 1.9.0 — 模型名称、GPU 选项、自定义模型与在线来源库（2026-10-08）

本地模型现在有友好名称（`Qwen: Qwen3.5 0.8B (Q4_K_M)`），并可重命名。本地模型在经验证的设备上可使用 GPU，仅当在来源分区中开启时才使用。AI 设置中的技术详情完整且可复制：包含每个后端（系统 AI、llama.cpp 库与设备、每个本地模型、在线来源）。可在强制警告后从 Hugging Face 仓库添加自定义 GGUF 模型；列出、读取和下载都会向 Hugging Face 暴露 IP 地址。新增设备本地键 `aiComputePreference`、`aiGpuFailures`、`aiCustomModels`、`aiModelAliases`，不同步，也不进入备份。

`OnlineSources` 被共享的 `OnlineSourceManager`（`createOnlineSources()`）取代，沿用相同的键（`aiOnlineProviders`、`aiOnlineAcknowledgements`）与密钥文件（`anime_ai_secrets.json`），已有来源会保留。一个在线来源现在可包含多个模型并支持别名；在线来源页面即共享的来源库：31 个带图标的服务商模板放在可搜索的网格中，端点使用服务商自己的说法，“获取模型”仅在隐私提醒之后按需执行（来源无法列出模型时使用内置目录），宽窗口下为双栏。此前的 `provider:<id>` 选择仍然有效，新选择为 `online:model:<来源>:<模型>`。“由在线来源 <来源> 生成”对两种 id 都会查找来源（`onlineProviderOf` 改名为 `onlineSourceOf`），来源选择器为在线模型显示服务商图标。隐私政策（App 内与 `PRIVACY_POLICY.md`）涵盖自定义模型与 GPU。固定 MyApps-AI v0.6.0。

## 1.8.12 — 按来源标注 AI 内容，Android 本地模型可用（2026-10-07）

AI 分类与推荐理由现在写明生成位置：「在本设备上生成」，或在线来源的「由在线来源 <服务商> 生成」，
依据每条结果保存的模型标识（`aiGeneratedLabelFor`）。相关列表理由把该标识保存为 `aiReasonModel`；
此前保存的理由视为端侧生成。总开关改名为「使用 AI 功能」，说明与“无法访问”状态不再假定端侧模型。
隐私政策（App 内与 `PRIVACY_POLICY.md`）的 AI 部分重写，涵盖系统 AI、本地模型、在线来源及各类结果的保存位置。
固定 MyApps-AI v0.5.3，使本地模型能在 Android 上加载。

## 1.8.11 — AI 来源与 WebDAV 确认（2026-10-07）

完成 P0/P1（+0.0.2）：显式依赖平台后端、统一设置、本地 CPU 模型（Qwen3.5 0.8B/2B、Gemma 4 E2B，4bit）、主动下载与设备本地来源持久化。D1 要求所有 WebDAV 请求前确认隐私提醒，已有配置未确认时可见地暂停同步。固定 AI v0.5.2、UI v0.1.8、DATA v1.1.0。

在线提供方管理由用户主动启用；提示词仅发送到明确选择并已确认的主机。密钥保留在本设备。

## 1.8.9 — 紧凑横向设置选项

固定 MyApps-UI v0.1.7，使用居中换行标签及折叠屏设置栏横向选项。

## 1.8.8 — 共享 WebDAV 配置控件

接入 DATA v1.0.5 连接和操作控件及 AI v0.4.3 通用偏好。控制器、凭据、确认和
冲突回调留在应用。

## 1.8.7 — 统一设置呈现

使用 MyApps-UI v0.1.6 全宽外观和导航设置行、MyApps-DATA v1.0.4 数据操作和
备份控件及 MyApps-AI v0.4.2，保留应用独立设置、路由和领域流程。

## 1.8.6 — 共享 AI 设置呈现

使用 MyApps-AI v0.4.1 公共 Prompt 设置，保留应用功能开关门控、本地化、分类和
推荐流程，补充界面包授权。

## 1.8.5 — 共享系统 AI

使用 MyApps-AI v0.2.0 请求执行、输出工具及 Android/Apple 原生插件，保留分类、
推荐排序、提示词和缓存策略。补充包授权。发布前分析及 657 项测试通过（3 项跳过）。

## 1.8.4 — P5 分区与共享授权署名

自动或用户选择列数决策及显示特征感知的设置设计分栏使用 MyApps-UI v0.1.5。
补充明确的 MyApps-UI 源码和 GPL v3 授权署名。

## 1.8.3 — 公共设置与目录

- 接入 MyApps-UI v0.1.4 设置组件和公共 ARB 检查。
- 完成抽取，移除库中已完成的路线图。
- 将动漫搜索 user agent 与应用版本对齐。

## 1.8.2 — P3 公共资料与头像

- 通过应用存储、同步和本地化适配接入 MyApps-UI v0.1.2。
- 共享资料模型、合并、存储协调、头像处理、显示和编辑器。

## 1.8.1 — P2 导航

P2 接入 MyApps-UI `v0.1.1`，先发布共享库到两个远程再更新应用指针。公共导航保留应用路由、可选目的地、角标和回调。页面读取实际内容约束，壳外全窗口路由不扣侧栏。固定内容位置在缩放、风格和左右侧栏切换时保留页面状态。分屏阈值和数据格式不变。版本 `1.8.1+74`。

本地验证：静态分析通过；完整 Flutter 测试 656 项通过，3 项跳过。

## 1.8.0 — 共享界面基础

2026-10-04。先将共享库发布到两个远程，再接入 MyApps-UI `v0.1.0`。
公共主题和布局规则替代重复实现，保留紫色品牌、包装接口、导航、设置和
数据格式。在 try/catch 内等待预取封面复制，让异步失败走预期回退。
完整 Flutter 测试：656 项通过，3 项跳过。版本 `1.8.0+73`；MSIX `1.8.0.0`；
安装器 `1.8.0`；搜索 User-Agent `MyAnime/1.8.0`。

## 1.7.3 — 外壳页面与面板不再被悬浮导航栏遮挡

- **对 1.7.2 `navBarAwarePadding` 排查的补充，那次排查并不完整。** 1.7.2 的条目只覆盖了五个标签页的列表，但外壳导航器中的每个页面同样会绘制到 Expressive 底栏之后。设置页双栏布局的详情页（许可、隐私政策、WebDAV、重复检查）会把最后的内容滚到底栏下面；它们现在用 `navBarAwarePadding` 包住内边距，而 `SingleChildScrollView` 会把 `EdgeInsets.zero` 传入其中，因为只有内边距为 null 的 `ListView` 才会自己加上这份内边距。`ShellRoute` 之外的路由与 `rootNavigator: true` 的推入本来就位于底栏之上。
- **动漫操作面板覆盖底栏。** 它现在以 `useRootNavigator: true` 打开，不再在底栏下方打开。`navBarAwarePadding` 的文档也已更正：它适用于外壳导航器中的每个页面，而不只是各标签页。
- 测试从 655 个增至 656 个通过（3 个跳过）；`pushed_page_nav_inset_test` 是新的回归测试。`flutter analyze` 无任何问题。版本 1.7.3+72；安装包/MSIX 版本 1.7.3.0。

## 1.7.2 — 紧凑的 Expressive 导航、导航位置与头像编辑器

- **紧凑的 Expressive 导航栏。** `shell_scaffold.dart` 中的 `_FloatingNavBar` 被 `_ExpressiveNavBar`（以及 `_ExpressiveNavItem`）取代：宽度就是各项的宽度、居中、elevation 为 3、与屏幕边缘留有边距的胶囊，而不再是宽度上限 480 dp 的 `NavigationBar` 岛。选中的目的地在一个 48 dp 高的 `secondaryContainer` 胶囊里并排显示图标与标签；其余只显示轮廓图标，带提示与语义标签；选中切换带 250 ms 动画。`floatingNavBarIsland` 这个 key 不变。该栏现在**悬浮在页面之上**：Expressive 底栏下外壳使用 `Scaffold(extendBody: true)`，页面因此绘制到它之后，外壳还把传给其子级的 `viewPadding.bottom` 抬到底栏的高度。Material 3 保持经典栏，内容仍停在其上方。
- **页面用 `navBarAwarePadding` 留出空间。** `adaptive_layout.dart`（该文件现在导入 `flutter/widgets`）中新增的 `navBarAwarePadding(context, padding)` 把 `MediaQuery.paddingOf(context).bottom` 加到列表的内边距上。它包住每一处 `shellListBottomInset` 内边距：管理页的四个列表、统计页的主列表与假名页的主列表；首页与设置的列表没有显式内边距，会自动获得这份内边距。`shellListBottomInset` 的 80 现在被明确记录为仅是 FAB 的避让空间。
- **FAB 修复。** 页面自己的 `Scaffold` 按 `viewPadding` 而不是 `padding` 摆放 FAB，因此内容绘制到底栏之后时，FAB 起初落在底栏后面。外壳的 `MediaQuery` 包装把 `viewPadding.bottom` 抬到 `padding.bottom`，FAB 因此高于底栏。
- **导航位置。** 一项设备本地设置 `AppSettings.navPlacement`（`NavPlacement { bottom, sideOnWide, side }`，声明于 `theme.dart`；**设置 › 通用 › 导航栏位置**，两种界面风格通用）决定导航放在哪里：**全部底部**（默认：每个窗口都用底栏）、**宽屏侧边**（按 `useNavigationRail` 使用侧边导航栏，与 1.7.2 之前相同）或**全部侧边**（每个窗口都用侧边导航栏，包括手机；不推荐）。**这改变了默认值：**1.7.2 之前宽窗口总是使用侧边导航栏，现在除非更改位置，Material 3 在宽窗口上也显示标准的 `NavigationBar`。`navRailOnRight`（**侧边导航栏位置**，位置不是全部底部时显示）在两种风格下都把侧边导航栏放到右侧。`showRail = switch (placement) { bottom => false, sideOnWide => wide, side => true }`。它们存储在 `storage_config.json` 中，键为 `navPlacement: "sideOnWide" | "side"`（缺省表示底部；未知的值按底部读取）与 `navRailRight: true`；两者都不同步。**已知的近似：**`shellContentWidth` 与其他宽度辅助函数仍按 `useNavigationRail(width)` 计算，因此宽窗口上使用底栏时它们会低估内容宽度约 81 dp（安全一侧），手机上使用侧边导航栏时则会高估侧边导航栏那么宽的内容宽度。
- **头像编辑器。** 所选图片不再被自动居中裁剪：它会在全屏编辑器（`showAvatarEditor` / `AvatarEditorPage`）中打开，在圆形遮罩内拖动与缩放（1 倍到 8 倍）、按四分之一圈旋转与重置，*保存*会把恰好取景的正方形存为 512 px 的 JPEG。个人资料对话框新增了*调整头像*按钮，并让头像可点按，二者都会在已存储的头像上重新打开编辑器。图像操作移到新的 `avatar_image.dart`（`prepareAvatarSource`、`cropAvatarJpeg`、`squareAvatarJpeg` 与各个 `...InBackground` 包装函数）；`ProfileStore.pickAvatar()` 被 `pickAvatarSource()`、`readAvatarBytes()` 与 `setAvatarJpeg(jpeg)` 取代，`ProfileNotifier.pickAvatar()` 被 `setAvatarJpeg(Uint8List)` 取代。
- **GUI 测试中发现并修复的 isolate 缺陷。** 第一版把图像处理写成在 `State` 方法里创建的闭包，而它会同时捕获该 `State` 及其控制器，无法发送到另一个 isolate。`prepareAvatarSourceInBackground` 与 `cropAvatarJpegInBackground` 现在是顶层函数，其闭包只捕获各自的参数。
- **一处既有的不稳定测试修复。** 十四个 UI 测试文件用 150–300 ms 的真实时间循环（3–6 × 50 ms）等待界面稳定，在并行负载下会失败；全部加宽为 20 × 50 ms。
- 测试从 639 个增至 655 个通过（3 个跳过）；`shell_nav_ui_test` 覆盖紧凑栏的标签与提示、内容滚动到底栏之后且最后一行与 FAB 高于底栏、Material 3 保持内容在其底栏之上、两种风格下的每种导航位置，以及右侧的侧边导航栏；`profile_test` 覆盖 `prepareAvatarSource`、`cropAvatarJpeg`（区域与限制）、在 isolate 中运行的后台辅助函数，以及 `setAvatarJpeg` / `readAvatarBytes`。`flutter analyze` 无任何问题。已在 Windows 调试版上验证，包括编辑器的完整流程（选择、旋转、保存）。版本 1.7.2+71；安装包/MSIX 版本 1.7.2.0。

## 1.7.1 — Material 3 或 Expressive

- **界面风格设置取代悬浮栏开关。** **设置 › 通用 › 界面风格**是一个 `SegmentedButton<AppUiStyle>`，有 *Material 3* 与 *Expressive*（默认）两项，布局与主题选择器一致；它取代了 1.7.0 的*悬浮导航栏*开关。悬浮岛现在属于 Expressive，Material 3 使用经典的通栏底栏（`ShellScaffold` 只在 Expressive 时显示 `_FloatingNavBar`；宽窗口的侧边导航栏在两者下相同）。`AppSettings.uiStyle` / `setUiStyle` 取代 `floatingNavBar` / `setFloatingNavBar`，`AnimeStorage.getUiStyle` / `setUiStyle` 取代 `getFloatingNavBar` / `setFloatingNavBar`；l10n 键 `settingsFloatingNavBar` 与 `settingsFloatingNavBarDesc` 换成了 `settingsUiStyle`、`settingsUiStyleDesc`、`settingsUiStyleMaterial3` 与 `settingsUiStyleExpressive`。
- **Expressive 在主题层面改变了什么。** `AppTheme.build` / `light` / `dark` 增加 `style` 参数（默认 `AppUiStyle.expressive`），`_expressive` 在与 1.7.0 完全相同的主题之上叠加：更大的圆角（卡片 20、对话框 32、底部面板上缘 32、菜单 16、Chip 12、FAB 20、描边文本框 12）；按下时从胶囊形变为圆角方形的按钮（200 ms）；加重的 display、headline 与 title 字重（字号与行高不变）；2024 版的进度指示器与滑块设计；Android、Fuchsia、Linux 与 Windows 上的淡入前进式页面转场（iOS 与 macOS 仍用 Cupertino）；以及圆角 16 的悬浮 snack bar。**它不做的事：**弹簧动效、波浪形指示器、按钮组、分体按钮、FAB 菜单和悬浮工具栏都不模仿，因为 Flutter 没有 Expressive 组件——这是一种近似，而不是 Material 3 Expressive 本身。两种风格的配色完全相同，布局从不改变。
- **设置会被沿用。** 设备本地的 `storage_config.json` 键 `uiStyle` 只存储 `"material3"`；缺省表示 Expressive。关闭过悬浮栏的 1.7.0 安装（`classicNavBar: true`）保持经典外观：`getUiStyle` 把该键读取一次并视为 Material 3，下一次 `setUiStyle` 写入时将其移除。
- 测试从 631 增至 639 个通过（3 个跳过）；新的 `theme_style_test` 覆盖共用配色、默认风格、原版 Material 3、Expressive 的形状、字重、悬浮 snack bar、文本框圆角与按下变形，以及存储的默认值、`classicNavBar` 沿用和写入语义，`shell_nav_ui_test` 现在使用 `uiStyle`。`flutter analyze` 无任何问题。版本 1.7.1+70；安装器/MSIX 版本 1.7.1.0。

## 1.7.0 — Material 3、悬浮导航栏与同步的个人资料

- **原版 Google Material 3 取代 `flex_color_scheme`。** `AppTheme` 现在由 `seedColor`（深紫色）、`scheme`、`build` 以及 `light([dynamicScheme])` / `dark([dynamicScheme])` 组成——后两者由 getter 改成了方法。颜色来自 `ColorScheme.fromSeed`；唯一的组件覆盖是描边文本框，因此表单外观如前。其余全部是 Flutter 默认值：没有着染表面，使用 Material 3 分隔线，底栏始终显示所有标签（旧的 `onlyShowSelected` 已不复存在）。`MyAnimeApp.build` 把应用包在 `DynamicColorBuilder` 中；**壁纸（Material You）取色仅在 Android 上生效**，因为在 Windows 和 macOS 上该插件返回的是系统强调色，会取代应用的种子色。Android 11 及更早版本和其他所有平台使用种子色。Android 动态取色尚未在真机上验证。
- **状态颜色和分享图配色由主题派生。** 新的 `StatusColors` 给「已完成」一个向主色协调的绿色，给「已弃番」配色方案的 error 色，用于统计页的摘要卡片、趋势图例和柱形。分享图保持由种子色生成的固定**浅色**配色（从不动态），因此卡片在每台设备上看起来都一样。
- **悬浮导航栏，默认开启。**在窄窗口上，底栏是一个悬浮的胶囊形岛（`_FloatingNavBar`，宽度上限 480 dp，位于 `Scaffold` 的底栏槽位，因此不改变任何页面布局或 FAB 位置）。**设置 › 通用 › 悬浮导航栏**可恢复经典的通栏。该选择仅限设备本地：`storage_config.json` 只为经典栏存储 `classicNavBar: true`，因此已有安装得到的是悬浮栏。宽窗口的侧边导航栏不变。
- **同步的个人资料。**名称和头像，显示在首页标题左侧和新的设置页头部，在对话框中编辑（头像经选择、EXIF 校正、裁剪为 512 px 的正方形 JPEG；名称最多 40 个字符）。它是**第四个数据模块** `profile.json`：每个字段有自己的时间戳，按后写者胜合并，移除用显式 `null`，因此永远不会冲突。头像是 `images/avatar_<uuid>.jpg`，每次都用全新的名称，因为图像同步从不覆盖也从不删除——旧头像会留在服务器和其他设备上（已知限制）。旧构建从不请求该文件；每次同步多**一次 `GET profile.json`**，因此 WebDAV 黄金文件 `sync_first` 和 `sync_conflict_finalize` 已重新录制（只多了这一个请求）。它会被备份并包含在 ZIP 导出中，恢复对话框中有*个人资料*一项。见 [`features/profile.md`](features/profile.md) 和 [`sync.md`](sync.md#个人资料文件)。
- **修复的既有问题。**`list_columns_ui_test` 在当前季度不是 2026 年 7–9 月时就会失败（它的夹具日期是固定的）；现在它在当前季度第二周的某个周一播出。`related_card_ui_test` 和 `series_navigation_ui_test` 在并行负载下不稳定，原因是固定的 200–300 ms 真实时间等待；现在它们以 50 ms 为步长等待约 1 秒。`flutter analyze` 从 25 条 info 降到零（`tool/` 下两个命令行脚本加上 `// ignore_for_file: avoid_print`，`duplicate_service_test` 使用 null-aware 的 map 元素）。
- 测试从 611 增至 631 个通过（3 个跳过）；新的 `profile_test` 覆盖模型、合并、模块、存储和裁剪，`shell_nav_ui_test` 新增了*底栏样式*分组。版本 1.7.0+69；安装器/MSIX 版本 1.7.0.0。

## 1.6.7 — 串行化写入、更安全的导入与仅限本地的 API

- **写入不再竞争。** `anime_data.json` 与 `storage_config.json` 的写入经 `AnimeStorage` 中两个静态写入队列，并新增在队列内重新读取的 `updateRecord`、`updateLibrary` 和 `updateConfig`；临时文件名唯一（`atomicWriteString`，`metadata_updates.json` 与 `playback_progress.json` 也使用）。详情页切换、编辑表单、`markWatched`、导入以及所有设置 setter 都基于已存数据而不是过期快照计算，详情页在同步改变本地数据时会重新加载。
- **数据损坏修复：未知的结束集数保持未知。** 编辑结束集数为 `null` 的记录过去会存成 12。
- **导入安全。** 校验 `coverImageExt` 与记录自带的 `coverImage`，分享文件无法写到或指向 `images/` 之外；导入保留资料库未知的顶层字段；用户跳过的记录的封面会被删除。
- **2026-09-28 批准的行为变更：本地 API 拒绝来自非本地来源的浏览器请求**（`403 origin not allowed`），通配 CORS 头已移除。不带 `Origin` 头的客户端不受影响。
- 无法读取的 `playback_progress.json` 不再被覆盖；元数据刷新失败会保留其批次；每周播出日期和提醒时间跨夏令时使用日历日运算；首页日历使用预先计算的播出索引；分享图片释放原生资源；列表缩略图按显示高度解码；设置页与 WebDAV 页增加卸载保护。
- 测试：占位的 `widget_test.dart` 与九个重复的 WebDAV 黄金测试（连同七个黄金文件）被移除，因为该矩阵由 `myapps_data` 负责；`detail_layout_test` 中重复的分栏判定组和部分标签测试已合并；新测试覆盖队列、导入安全、来源策略、播出索引、夏令时和结束集数。完整测试套件 611 个通过（3 个跳过）。共享包 `myapps_data` 升至 v1.0.3（指针在发布时更新）。版本 1.6.7+68；安装器／MSIX 版本 1.6.7.0。

## 1.6.6 — 更整齐的详情页头部、真正生效的重新检查，以及按 Anime1 自己的名称对应

- **详情页头部按角色分组。** 1.6.3 的操作行是一个 `Wrap`，混着色块按钮、图标、承载长度不定的 Anime1 进度的文字按钮和两个描边图标，所以每部番断行都不一样。现在分类标签位于信息行下方，*观看*独占一行且从不换行（集数对应图标在其末端，最宽 400），Anime1 进度成为已看集数下方的一行。*信息*和*刷新资料库信息*移到资料库信息卡片的标题行，紧挨它们所刷新的日期；日期位于标题下方，使标题行能放进最窄的双栏。只存有观看进度、分集目录或关联关系的记录不再显示空卡片。商店构建在没有已存进度时不显示这一行，而不是显示一个禁用的「查看 Anime1 更新」。
- **进度重新检查会刷新它显示的内容。** 点按这一行现在还会强制刷新分集目录（`本地第 12 集／Anime1 第 24 集` 这类对应文案来自目录，所以过去点按后看不到任何变化），并且只修补进度，而不是保存页面快照——后者可能把较旧的目录写回去。仍限完整版，仍不修改 `modifiedAt`。
- **集数对应也匹配合集在 Anime1 上自己的名称**（索引标题与页面标题），因此台湾译名和前缀能自动对应：碧蓝之海 第三季 ↔ `GRAND BLUE 碧藍之海 第三季`，还要与你相恋到生命尽头 ↔ `與妳相戀到生命盡頭`（已对照线上合集验证）。季序号、未标季不能当续作、唯一候选这几道防护不变；同一合集上另一条不同季的记录会让未标季的分组保持待确认。
- **「Anime1」只有一种写法。** 四条较早的文案（进度文案、检查提示、未找到与失败消息）在四种语言中都写作「anime1」，而 1.6.4 的对应文案写作「Anime1」，管理页因此两种混用；域名仍写作 `anime1.me`。由 `test/l10n_site_name_test.dart` 守护。
- 测试从 566 个增加到 582 个。版本 1.6.6+67；安装器／MSIX 版本 1.6.6.0。

## 1.6.5 — 折叠屏分集页、播放器控件与同步的播放进度

- **分集页采用共享的分栏规则。**在 `canSplitLayout` 允许的窗口上，季数对应表单位于左栏，正片与特典在右栏按至少 360 dp 的列宽分列；手机和竖屏折叠屏保持一列。此前因内边距直接设在列表本身而丢失的底部安全区内边距已恢复。
- **所有平台使用应用自己的播放器控件**，取代 media_kit 自带的控件：单击显示或隐藏，双击播放或暂停，水平滑动预览目标、松手时跳转（滑过整个宽度至多 90 秒），长按期间加快一档播放（当前速度 + 1.0，至多 3.0）、松手恢复，−5 秒 / +5 秒按钮，播放速度菜单（0.25、0.5、1.0、1.5、2.0、3.0）在本次会话的各集之间沿用，进度条，全屏，以及桌面快捷键（Space、← / →、F、Esc）。media_kit 的唤醒锁和后台暂停行为不变。
- **同步的播放进度。**新的第三个数据模块 `playback_progress.json` 保存每一集的续播位置；它会同步、会备份、包含在 ZIP 导出中，并有自己的 `.sync_base`。低于 5% 时不写入；超过 95% 时删除该位置。合并从不冲突：每个键以较新的位置为准，看完的集保持删除。每次同步多一个 `GET`；重新录制了 WebDAV 请求的 golden 文件。
- **行为变更，已于 2026-09-26 与用户确定：播放超过带编号一集的 95% 即把它标记为已看**（写入新的 `modifiedAt`，与已看开关相同）。1.6.4 及之前，播放从不改变观看状态。它仍然从不自动播放下一集。分集页的自动首次播放现在会续播最近停止的未看集。
- 网页播放器不暴露播放位置，不记录任何内容。本地 Windows 构建需要 CI 已设置的同一个 MSVC 协程宏；见 [`platform-notes.md`](platform-notes.md)。
- 测试从 523 个增加到 566 个。版本 1.6.5+66；安装器／MSIX 版本 1.6.5.0。

## 1.6.4 — Anime1 分集对应与播放

- 确认季边界后建立分集链接，保留缺集、特别篇及手动校正。
- 优先原生播放，失败回退内嵌网站；Windows ARM64 使用网页播放器。
- 版本 1.6.4+65；安装器／MSIX 版本 1.6.4.0。
- 发布构建修复：将 macOS WebView 实现锁定到上游 PR #2870 的 Xcode 26.6 兼容补丁。保持同一版本重建；应所有者要求，失败的 `v1.6.4` 标签已移至修复后的提交。

## 仓库注意事项

添加文档指南之前的最近发布标签是 `v0.6.7`，`origin/master` 和 `github/master` 在那里对齐。早期历史有一个褶皱：一次早期的 `git commit --amend` 之后，两个根提交共享相同内容，标签 `v0.1.0` 指向较晚的根。**避免对根提交使用 `git commit --amend`。**

## 版本

- `v0.1.0`：最初的动画跟踪器。
- `v0.1.1`：store/full 风味、每日提醒、JST 日历备注、macOS 支持、CI/CD、平台命名和图标。
- `v0.1.2`：逐记录三方 WebDAV 合并、冲突解决 UI、同步基线跟踪。
- `v0.1.3`：UTC `modifiedAt` 修复和日程校验修复。
- `v0.2.0`：以带封面、信息、二维码和水印的图像卡片分享动画。
- `v0.2.1`：分享卡片播出进度改进和应用 logo。
- `v0.2.2`：更高分辨率的分享卡片、截断指示器、新增动画校验、桌面预览对话框。
- `v0.3.0`：AniList 来源、`infoUrl`、分享 URL 选项。
- `v0.3.1`：Android 分享目标在自己的任务中打开。
- `v0.4.1`：统计页、管理全局搜索、季度跳转选择器。
- `v0.4.1`：创建后导航到详情并返回动画季度。
- `v0.4.2`：重新设计的季度选择器和可滚动统计趋势图。
- `v0.4.3`：按季度的年网格选择器、更宽的季度范围、粘性 Y 轴、默认滚动到最新统计。
- `v0.4.4`：季度跳转修复、可选的 `firstAirDate`、日文标题回退、其他页。
- `v0.5.0`：对星期名、季名、通知、同步冲突和搜索标签的全面 i18n 清理。
- `v0.5.2`：分享为 `.myanimeitem` 数据文件，并支持所有平台的文件打开。
- `v0.5.2`：从新增菜单导入 `.myanimeitem`、导出剥离个人观看数据、更好的文件名、手动类型覆盖修复、安装包元数据。
- `v0.5.3`：`airsInQuarter()` 尊重 `manualType` 和剧集周偏移。
- `v0.5.4`：面向 LLM 个性化的 Markdown 导出选项。
- `v0.6.0`：本地 HTTP API 服务器、系统托盘服务、桌面设置 UI。
- `v0.6.1`：API 服务器启用/禁用开关和可配置监听地址。
- `v0.6.2`：开机自启、修正的未观看端点、list/history 的季过滤器。
- `v0.6.3`：API `nextEpisodeAirDate` 和改进的弃看/未播出分类。
- `v0.6.4`：API list/history 返回 `total`、`counts` 和 `data`；弃看分类修复。
- `v0.6.5`：仅引用图像同步和详细的同步错误/警告报告。
- `v0.6.6`：周期自动同步和向前兼容的 JSON 字段保留。
- `v0.6.7`：假名速查模块、l10n 更新、同步到 `origin` 和 `github` 两个远程。
- `v0.7.0`：可选的动画评分系统和带评分过滤器与排序的统计排名视图。
- `v0.7.1`：排名过滤器 UX 改进，带可复用的季度/年选择器、季度范围自定义过滤器、修正的顶部选择状态和封面缩略图。
- `v0.7.2`：排名按钮选中态对比度、排名图像导出/分享，以及发布版本元数据更新。
- `v0.7.3`：统计快速季度/年选择器、更安静的仅跳过日历标记、更丰富的未观看剧集计数，以及提醒措辞/计数更新。
- `v0.7.4`：可配置的主页日历本地化、周起始、日式日历布局、JST/本地日期网格模式，以及发布版本元数据更新。
- `v0.7.5`：带聚焦季度/年选择的全范围统计趋势滚动、全范围季度/年趋势粒度、折叠的全范围状态列表、当前格式的主页日历按钮文本，以及发布版本元数据更新。
- `v0.8.0`：本地 API 状态/评分/进度字段刷新、`/anime/ranking` 端点、共享观看状态派生，以及发布版本元数据更新。
- `v1.0.0`：发布前审计加固——WebDAV 下载区分 404 与错误，使瞬态失败永远不可能覆盖远程或级联成跨设备删除；数据上传上的 ETag `If-Match`/`If-None-Match` 前置条件，带可见的 412 错误；写合并数据前新鲜的本地重读；相同内容的并发编辑不再产生冲突；冲突解决上传失败被报告；内容感知的按天移动提醒调度（空天跳过、无重复应用内通知）；通过 `flutter_timezone` 解析 IANA 时区；配置了 API 凭据时在回环上强制 Basic Auth；基于允许列表的 ZIP 导入；移除未使用的 `SCHEDULE_EXACT_ALARM` 权限；前向吸附的剧集播出日期；版本统一为 `1.0.0+37` / MSIX `1.0.0.0` / 安装包 `1.0.0`。
- `v1.0.1`：统计页分享按钮（图像或数据文件）、带水平条形图（已看/已完成/弃看）的摘要图像、多动画 `.myanimeitem` 捆绑导出/导入（v2 格式）、带保留本地/使用导入/合并选项的导入冲突解决、设置重复检查页（传递性分组和合并）、CI Flutter 更新到 `3.44.2`，版本统一为 `1.0.1+38` / MSIX `1.0.1.0` / 安装包 `1.0.1`。
- `v1.0.2`：统计图像分享支持带过滤条形图计数的摘要状态选择、大图像警告、可选行数限制、摘要首播日期优先、按当前排名顺序的排名前 N 限制、封面图加载时的生成进度对话框，版本统一为 `1.0.2+39` / MSIX `1.0.2.0` / 安装包 `1.0.2`。
- `v1.1.0`：WebDAV 自动同步失败和真正的同步冲突在设置/WebDAV 中浮出，后台同步不再用 LWW 静默解决冲突，手动冲突解决成功后清除可见状态，版本统一为 `1.1.0+40` / MSIX `1.1.0.0` / 安装包 `1.1.0`。
- `v1.1.1`：统计分享支持按字典序排序的动画显示名 TXT 导出，统计/排名图像导出在单页像素高度会超过平台纹理上限（`_maxImageDimension = 16000`）时拆分为多个 PNG 页，使高列表不再被截断，多页分享使用 Android `ACTION_SEND_MULTIPLE` 外加带全部保存的桌面多页预览，版本统一为 `1.1.1+41` / MSIX `1.1.1.0` / 安装包 `1.1.1`。
- `v1.1.2`：WebDAV 上传改用带稳定本地客户端 id 和 150 秒 TTL 的远程 `.lock`，中断的本地上传在下一次同步被检测，HTTP 412 上传竞争重新下载远程数据并重新运行逐记录合并，然后才浮出真正的记录冲突；版本统一为 `1.1.2+42` / MSIX `1.1.2.0` / 安装包 `1.1.2`。
- `v1.1.3`：WebDAV 在下载和合并远程数据之前获取 `.lock`，把锁 TTL 降低到 60 秒，并在有效锁下强制上传完整的合并/已解决 JSON，不再有数据文件 `If-Match`/`If-None-Match` 重试循环；版本统一为 `1.1.3+43` / MSIX `1.1.3.0` / 安装包 `1.1.3`。
- `v1.2.0`：WebDAV 同步加固和强制传输——远程图像列目录失败不再伪装成空目录（修复已上传图像的重复重新上传），瞬态网络错误和 HTTP 5xx 带退避重试，同步进度通过 `WebDAVService.progress` 发布并显示为带本地化阶段文本的进度条，WebDAV 页面新增带确认对话框的强制上传/强制下载操作，同步写入的 JSON 美化打印以匹配本地保存，`AnimeStorage` 数据/配置写入和同步基线/锁写入原子化，`notifySaved` 在自动同步开始前被忽略，下载的图像触发 UI 重载，手动同步通知重载监听器，WebDAV 术语在 MyAnime/MyDay/MyDevice 间标准化（`settingsWebDAVTest` 改名为 `settingsWebDAVTestConnection`），搜索封面获取错误本地化，安装包文件名从 `AppVersion` 派生，版本统一为 `1.2.0+44` / MSIX `1.2.0.0` / 安装包 `1.2.0`。
- `v1.2.1`：前台同步操作（手动同步、冲突最终化、强制上传/下载）通过 `sync_wake_lock.dart` 和 `wakelock_plus` 持有屏幕唤醒锁，在完成/失败/取消/异常时的 `finally` 中释放；关闭同步冲突对话框现在中止解决过程，而不是静默上传保留本地；备份保留新增 3 天选项；日文 `statsTracked`/`statsWatching` 值被换回；备份/恢复术语在 MyAnime/MyDay/MyDevice 间标准化（`backupRestoreModules` 说"模块"，ja `backupCreate` 统一）；本地化字符串中剩余的 ASCII `...` 转换为 `…`；版本统一为 `1.2.1+45` / MSIX `1.2.1.0` / 安装包 `1.2.1`。
- `v1.2.2`：备份大改——备份格式 v2 把图像只存一次在内容寻址的 `backups/blobs/` 存储中，所有备份共享，带引用计数 GC（blob 只在没有剩余备份引用它时删除；旧内联图像捆绑仍可恢复），捆绑写入原子化且损坏捆绑在历史中标记（禁用恢复），且不抑制每日自动备份重试；恢复备份现在重载打开的页面和提醒，在同步已配置时禁用 WebDAV 自动同步，并提供对恢复数据的显式强制上传（防止恢复出的旧数据把删除传播到其他设备）；恢复在写入前校验模块 JSON 并净化图像名；主页/管理/统计页注册同步重载回调（修复已记录但未接线的后台同步后 UI 重载）；自动备份也从 15 分钟周期计时器运行，带可重入守卫；备份失败显示 snackbar；恢复模块标签本地化；备份 UI 文本/CJK 术语在 MyAnime/MyDay/MyDevice 间标准化（zh 用"还原"）；移除未使用的测试导入；版本统一为 `1.2.2+46` / MSIX `1.2.2.0` / 安装包 `1.2.2`。
- `v1.2.3`：同步/备份安全加固和 Android 构建现代化——恢复备份现在在第一个文件被写入*之前*禁用 WebDAV 自动同步，并且只在恢复失败且未写入任何内容时重新启用（带 `ok`/`wroteAnything`/`missingImages` 的 `RestoreResult`）；缺失的 v2 备份图像 blob 浮出本地化的 `backupRestoreMissingImages` 警告，而不是被静默丢弃；WebDAV 数据/图像 PUT 每 20 秒心跳刷新远程 `.lock`，使比 60 秒 TTL 更慢的传输不再可能把第二个客户端竞态成一次丢失更新；GitHub Actions 升级到 checkout v7 / setup-java v5 / upload-artifact v7 / download-artifact v8 / cache v6 / gh-release v3（移除 Node 20 弃用警告）；Android 迁移到 Gradle 9.3.1 + AGP 9.1.1，应用侧 Built-in Kotlin 迁移在 `builtInKotlin=false` 兼容标志下完成；`file_picker` 精确固定为 `10.3.7`；版本统一为 `1.2.3+47` / MSIX `1.2.3.0` / 安装包 `1.2.3`。
- `v1.3.0`：共享 `myapps_data` 包抽取——WebDAV 同步、备份/恢复、ZIP 传输和自动同步调度现在来自嵌入在 `packages/myapps_data` 的 git 子模块共享包，MyAnime、MyDay 和 MyDevice 都构建在它之上；2,038 行引擎代码离开本仓库，服务变成薄门面，因此所有既有测试无需修改全部通过。两个刻意的行为变更，都采纳了另外两个应用已有的做法：`finalizePendingSync` 在上传解决方案前重新下载数据文件（也防止上传覆盖一个变得不可读的远程），以及含路径穿越条目的 ZIP 被整体拒绝，而不是跳过该条目并导入其余部分。版本统一为 `1.3.0+48` / MSIX `1.3.0.0` / 安装包 `1.3.0`。
- `v1.3.1`：修复自定义存储路径迁移。更改存储文件夹以前只移动 `anime_data.json`，把 `images/`、`.sync_base/`、`backups/`（捆绑和 blob）和 `webdav_config.json` 遗留在旧位置。最坏的后果是静默的：没有 `.sync_base/`，下一次同步就没有基线快照，于是其他设备已删除的记录被读成"本地新增"并重新上传，在每台设备上复活删除；丢失 `webdav_config.json` 也使同步完全停止，从而禁用了本可修复缺失封面的图像同步。迁移现在移动**整个**存储文件夹，唯独不动 `storage_config.json`（它必须留在原地——它保存路径本身），因此未来版本新增的数据文件无需代码变更即可迁移。既有的目标文件仍然优先，它们的源副本现在留在原地而不是被丢弃。共享逻辑位于 `myapps_data` `v1.0.1` 的 `migrateStorageContents`，由八个测试覆盖。版本统一为 `1.3.1+49` / MSIX `1.3.1.0` / 安装包 `1.3.1`。
- `v1.3.2`：主页日历布局与记住视图。星期表头行在所有平台上都被裁切——`home_page.dart` 从未设置 `TableCalendar.daysOfWeekHeight`，于是套用了包的 `16.0` 默认值，而 Material `bodySmall` 标签常规下约排版到 16 px、在较大的系统字体设置下超过 20 px；`table_calendar` 把每个星期格包进正好那么高的 `SizedBox`，`RenderParagraph` 裁掉了溢出部分，切掉了 日月火水木金土 的上下笔画（在正方形和横向窗口上最明显，那里超大的日期格让被压扁的表头格外扎眼）。表头高度现在由标签样式和 `MediaQuery.textScaler` 推算，星期标签改用主题颜色而非 `DaysOfWeekStyle` 硬编码的灰色（那些灰色在深色模式下几乎不可见），网格宽度上限为 `homeCalendarMaxWidth`（560）并居中，使宽窗口不再拉伸日期格，短视口则按比例缩短行高（52 降到 34），并配合更紧的格边距和更小的播出标记，使六周的整月仍放得下。尺寸计算作为纯函数（`homeCalendarDaysOfWeekHeight`、`homeCalendarRowHeight`）落在 `calendar_preferences.dart`，配有单元测试，外加一个断言星期标签框绝不矮于其所容文本的控件回归测试。另外，所选日历视图（整月/两周/单周）从 `_HomePageState` 移入 `AppSettings` 的 `homeCalendarFormat`，并持久化到 `storage_config.json`——此前它在每次应用启动时*以及*每次底部导航标签切换时都会重置为整月，因为 `go_router` 外壳会重建 `HomePage`。版本统一为 `1.3.2+50` / MSIX `1.3.2.0` / 安装包 `1.3.2`。
- `v1.3.3`：本地存档记录。每部动画新增一条可选的 `localArchive` 记录——是否保管了本地下载资源、其片源介质（`BD`/`DVD`/`WEB`/`TV`/其他）与分辨率（`2160p`/`1080p`/`720p`/`480p`/其他）作为两个独立维度，使 `BD 1080p` 与 `WEB 1080p` 保持可区分、存了几份，以及一个自由文本的资料仓库代码或位置（多个代码可共用这一个字段）。它在编辑页一个仿照评分小节的可折叠小节中编辑，在详情页作为只读卡片展示，并可在管理页通过三态 AppBar 筛选器筛选（全部 / 已存档 / 未存档，其中"未存档"把"从未记录"和"明确未保留"合为一类，因为要问的问题是还有什么需要下载）。**WebDAV 同步完全无需代码改动**：`anime_data.json` 由 `mergeRecords<Anime>` 按 `id` + `modifiedAt` 整记录合并，因此只要让 `toJson`/`fromJson` 认识该字段就够了，`data_modules.dart`、`sync_merge.dart` 和 `webdav_service.dart` 均未改动。`AnimeLocalArchive.hasAnyData` 把控序列化，使从未使用过该功能的动画不产生 `localArchive` 键、序列化结果与之前逐字节一致——WebDAV 请求金样本未经修改仍然通过，这正是线格式未变的证明。因为这些值指明的是用户自己的存储基础设施而非观看习惯，该字段同步但从不分享：它与 `episodeStatuses`/`episodeWeekOffsets` 一起从 `.myanimeitem` 导出中剥离，也从不绘制进图片卡片（三个画布渲染器读取具名属性，因此排除是默认行为）。它**确实**作为追加键暴露在绑定回环地址、受 Basic Auth 保护的本地 HTTP API 上。重复项合并整体取用第一条拥有该记录的来源而非逐字段合并，因为把一条记录的 `source` 与另一条的 `location` 混在一起会描述出一份并不存在的拷贝。枚举标签放在新的共享文件 `lib/features/anime/views/archive_labels.dart` 中而不是逐页重复，其中 `BD`/`1080p` 之类技术术语硬编码，仅"其他"本地化。版本统一为 `1.3.3+51` / MSIX `1.3.3.0` / installer `1.3.3`。
- `v1.4.0`：搜索大改——更丰富的元数据、可用的结果列表，以及跨语言查询。**拉取更多：** 各来源本就返回了远多于应用所读取的内容。AniList 的 GraphQL 文档自 v0.3.0 起就请求了 `airingSchedule`，但解析代码从未读过它，于是放送星期是从 `startDate.weekday`*猜*出来的——凡首播不在常规时段的作品都会错；现在它来自 `nextAiringEpisode.airingAt`（回退到第一条排期节点，且查询不带 `notYetAired`，使已完结作品也能解析出结果），并转换为日本时间。bangumi.tv 的 `air_weekday` 与评分块同样一直静静躺在每个响应里没被读取。Jikan 现在贡献 `titles[]`、制作公司、类型标签、时长、作品形式、播出状态与评分——并且只在 `broadcast.timezone` 为 `Asia/Tokyo` 时才采信 `broadcast.time`，而不是把非东京时间当作日本时间标注。每源上限从 5 提高到 10。深夜时段按日本 04:00 编成日分界（本应用本就假定这一惯例）归入前一天，写成 `25:00` 形式：周四 01:00 放送即为周三 `25:00`。这一点是承重的，因为 `getEpisodeCalendarDate()` 完全不读 `airTime`，只用 `firstAirDate` + `airDayOfWeek` 定位某一集，所以星期与首播日期必须**一起**平移——只挪星期会让两者互相矛盾，向前对齐反而把第 1 集整整推迟一周。**保存下来：** 新增的 `externalMeta` 记录（`AnimeExternalMeta` + `AnimeExternalRating`）保存别名、罗马音/英文标题、作品形式、播出状态、时长、类型标签、制作公司、完结日期，以及每个来源一条的评分记录。外部评分与用户自己的 `AnimeRating` 严格分离——两者之间不存在任何写入路径——且每条评分都记住它的来源 `sourceUrl`，这正是刷新得以实现的前提：详情页的一个动作会按 id 重新抓取每个已记住的页面（AniList `Media(id:)`、Jikan `/full`、bangumi `/subject/<id>`，全部走**与搜索路径相同**的映射函数）并把结果折叠进来，每个字段只在新抓取确实提供时才采用，因此对某个来源刷新绝不会抹掉另一个来源的贡献。与 `localArchive` 不同，这是关于作品本身的公开信息，因此会随 `.myanimeitem` 分享文件一同流转。WebDAV 再次无需改动——整记录合并加上受 `hasAnyData` 把控的序列化。**两个失效的来源，靠实际调用真实 API 发现。** bangumi.tv 自首个版本起一直使用旧版 `GET /search/subject/` 端点；它现在对每个请求都返回 Cloudflare 的 `502 Bad gateway`，而由于每个来源方法都把失败当作空结果，bangumi.tv 实际上已完全从搜索中消失，且任何地方都不报错。它已迁移到 v0 API（`POST /v0/search/subjects`、`GET /v0/subjects/{id}` —— 复数路径），后者仍然可用且返回内容严格更多：`infobox` 携带放送星期、别名、制作公司与完结日期，这些旧版搜索响应一个都没有。另外，filmarks.com 把详情 URL 从 `/anime/<id>` 改成了 `/animes/<series>/<season>` 并改为客户端渲染，因此自 v0.1.0 未变的 `/anime/` 模式什么都匹配不到；抓取逻辑已针对当前标记重写，标题改取自海报的 `alt`。这一教训已写进来源文档：来源可以在无人察觉时消失，因此忽然返回零结果时应先怀疑来源而非查询。**跨语言检索：** `searchAll` 现在分两轮执行。第一轮把各来源索引得最好的变体发给它（简体给 bangumi.tv，繁体给 acgsecrets.hk，`Accept-Language: ja` 给 filmarks.com），取代了旧的仅针对 bangumi 的简体特判。第二轮从第一轮中收集最多三个高置信标题（日文、罗马音/英文、中文），并**只**对零结果的来源重新查询——这终于让中文查询能够触达只索引日文标题的 filmarks.com。额外轮次仅一轮，绝不递归。结果随后去重，并按公开的 `relevance()` 排序——它会对一条结果的每个已知标题打分，因此排序是语言中立的。**结果界面：** 排序（相关度 / 首播日期 / 集数 / 来源，缺值一律沉底而非按 0 参与排序）、过滤（来源 chip、有封面、有播出日期）、按来源分组，以及长按——列表行的标题被截断为一行，长按会打开一个面板，其中每个名称都是可选中、可复制的文本，并附上全部已抓取的元数据；桌面端另有悬停提示。本地 API 以纯增量方式新增了这些字段，外加可选的 `language` 与默认为 10 的 `limit`。六个来源格式解析函数以 `@visibleForTesting` 公开，并由 18 个新测试覆盖，因为 HTTP 调用是静态的、不提供可注入的接缝。`functions/INDEX.md` 的总计已对照真实源码树重算：它声称 682/685，而逐文件行合计仅 615、源码树实际有 622 个 `Purpose:` 注释；修正后的数字附有关于剩余覆盖缺口的说明。版本统一为 `1.4.0+52` / MSIX `1.4.0.0` / 安装包 `1.4.0`。
- `v1.5.0`：后台资料更新。此前保持资料库信息最新完全是手动的——打开一条记录、点「刷新资料库信息」，一次一部。新增的 `MetadataUpdateService` 在应用打开期间运行两条队列，划分依据是**字段属于谁**：`externalMeta` 是别人公开数据的本地副本，因此已经知道来源的记录会被静默刷新；`title`、`endEpisode`、`firstAirDate` 等属于用户，因此任何会改动它们的内容都变成一条**建议**，从管理页的角标进入审阅——可逐字段、逐记录、逐管理页，或经两道确认对全库应用。**承重的决定是后台写入绝不碰 `modifiedAt`。** `mergeRecords` 判断一条记录是否变化，只比较 `modifiedAt` 与同步基线，从不比较内容，因此在后台更新它会让在另一台设备上删除的记录复活（「远端删除后本地又改过 → 保留」），并为无人做出的编辑弹出冲突对话框；不动它会让 `localChanged` 恒为 false，使两者都不可能发生，而刷新到的数据仍然会传播、仍然会上传。详情页原有的手动刷新 chip 带有同样的隐患，已一并移到 `AnimeStorage.patchExternalMeta` 这条路径上。新测试揪出的一个陷阱：`Anime.copyWith` 在省略该参数时会把 `modifiedAt` 填成当前时间而不是保留原值，因此两个调用点都必须显式把旧值传回去——`patchExternalMeta` 的第一版没有这样做，那会让整个设计彻底失效；现已有回归测试锁定它。集数不一致只在 `startEpisode == 1` 时才报告，因为把后半季记成第 13–24 集的分割档记录，其 `totalEpisodes` 为 12 而来源报 24，这本身是合理的；少了这条守卫，本功能会专挑用户最用心整理的那些记录刷假警报。`diffCandidate` 绝不建议覆盖非空的用户值，唯一的例外是集数确实对不上时的 `endEpisode`，这正是「全部更新」得以成立的依据；置信度规则无法分辨的一律归档为 `needsManualPick` 并排除在所有批量操作之外。限流远低于各来源公布的限制（刷新间隔 5 秒、搜索间隔 15 秒），退避为 1 时 → 6 时 → 24 时 → 7 天，而且**离线被刻意不计为失败**，使一趟地铁不会把整个资料库推进七天退避。新增 `connectivity_plus` 依赖按链路类型门禁：桌面默认开启，Android 与 iOS 默认为「不使用蜂窝数据」——文案如此措辞，并在文档中被记为启发式而非保证，因为该插件报告的是传输方式而不是是否计费（手机热点同样报告 Wi-Fi）。已下载的候选与尝试/退避状态存放在新的设备本地文件 `metadata_updates.json` 中，既不同步也不备份——这不需要任何特殊处理，因为两个引擎都只碰 `ModuleRegistry` 中注册的文件。封面预下载是一个独立的、默认关闭的开关，它是这份缓存唯一可能容纳的大体积数据。同时删除了外部评分分区下「来自外部资料库，与你自己的评分相互独立」这句说明：卡片标题、分区标题与每个来源的 chip 标签本就承担了这个区分，这句话只是用文字重述了版面已经展示的内容。另外顺手修复了一个既有 bug：`addOrUpdate` 与 `deleteAnime` 会丢弃 `AnimeData.extraJson`，因此由更新版本写入的未知顶层字段会被任何旧版本的编辑丢掉，这与本仓库自己的向前兼容规则相悖。另有三个缺陷是靠驱动真实应用而非测试套件发现的：每条记录都被抓取了**两次**，因为已完成的刷新停留在尚未落盘的写入缓冲里，于是从磁盘看它仍然像是从未抓取过（缓冲是用来批量写盘的，不能让队列忘记自己刚做过什么）；英文批量对话框显示为「Apply all 1 updates?」与「This changes 1 records at once」——计数是 int，因此这种不合语法的写法能正常编译，且只在恰好一条记录时暴露，而那正是最常见的批量规模，现已用 ICU 复数修正并由本地化测试锁定；以及 `needsManualPick` 卡片在「No match was clear enough」正上方显示「100% match」，自相矛盾——标题确实得了 100 分，但另一部**作品**的分数几乎相同，因此现在只有在真正提议候选时才显示匹配度。测试数 105 → 143。版本统一为 `1.5.0+53` / MSIX `1.5.0.0` / 安装包 `1.5.0`。
- `v1.5.1`：更新页的入口、用户可以主动要求的检查，以及两处进度。1.5.0 交付的后台流水线只有被动的那一半：管理页的角标按钮以 `_pendingUpdateCount > 0` 为条件，因此没有待确认项时按钮根本不存在——而它背后的审阅页又是唯一能发起检查的地方。这让「还什么都没有」的那批用户（包括所有把网络策略设为 `off` 的人）完全无从进入。现在完整版中这个入口始终存在，来去的只有角标；审阅页则在 AppBar 上、以及作为空状态的主按钮，各带一个**检查更新**操作。这次检查走的是 `buildScanQueue` 构造的快照队列，在开始时即固定，因此进度条的分母永不变动、循环也一定会终止。它无视什么、尊重什么就是整个设计：失败退避与 30 天重新探索窗口被**无视**，因为「立刻重试」正是这个按钮的含义，而那两者只是「别太快重试」的启发式；用户的忽略被**尊重**，因为重新提议一次拒绝会让*忽略*失去意义；缓存新鲜度被**尊重**，因为对 200 条的库重新抓取仍新鲜的资料要花上几分钟、上千次请求却什么都不会改变；而 `metadataAutoUpdate` 策略被**无视**，因为该设置管的是*无人值守*的流量，这里则是用户可以看着、可以随时停止的一次明确点击——并且当策略为 `off` 时，这个按钮是唯一的检查途径。离线仍然拒绝执行，因为那样每一项都会失败、白白把整个库推进退避；为此需要把 `_isOffline` 从 `_networkGate` 中拆出来，后者一旦策略为 `off` 就会短路返回 `blocked`，而那恰恰是手动按钮必须能工作的场景。手动间隔比后台更紧，因为用户正在看着（刷新 2 秒、搜索 6 秒），并且仍受同一套算术约束：一次刷新对单一站点最多 1 次请求、一次 `searchAll` 最多 2 次，因此分别为每分钟每站点 ≤30 与 ≤20 次，而 Jikan 是 60、AniList 是 90。执行期间后台定时器会被取消——两个 worker 打同一批 API 会让速率变成这些间隔所设定值的两倍。队列为空时报告的是*所有资料都已是最新*而不是*未发现可用更新*：这是两个不同的结论，而当「没有检查任何东西」的原因是「没有东西需要检查」时，只有前者是真的。取消会让已发出的那次请求跑完，并保留已找到的结果。其次，**搜索对话框不再只显示一个光秃秃的转圈**。一次检索确实可能耗时约半分钟——每个来源各有 10–15 秒超时，且空手而归的来源会用首轮采集到的标题再查一次——在这段时间里，孤零零一个转圈与真正的卡死无法区分。`searchAll` 现在接受一个可选的 `onProgress` 回调，在每轮开始与每个来源作出回应时上报 `AnimeSearchProgress`，渲染为一条确定进度条外加每个来源一个 chip。每一轮保持**各自的分母**，因为第二轮只重查空手的来源，若用单一总计，分母会在检索途中变大、把进度条往回推。失败的来源计入「已回应」，但仍与「没找到」的来源保持可区分，因为对于正在决定要不要重搜的人来说这是两个不同的答案——`_runRound` 本就会吞掉各来源的异常以免一个失效来源拖垮整次检索，所以上报正是从同一个处理分支发出的。第三，`needsManualPick` 的建议新增了**手动搜索**操作，它会打开该记录的编辑页，搜索对话框已经展开且标题已填好，复用该页现有的搜索并应用路径，而不是新增第二条「用搜索结果写入记录」的通路。这要求先把审阅页正确地路由化：它此前是以命令式 `MaterialPageRoute` 推入的，而 Flutter 的 `Navigator` 会把基于 `pages` 的路由排在命令式推入的路由**下面**，因此从它内部发起的 `context.push` 会把编辑页打开在启动它的那个页面底下。现在它是一条 `/metadata-updates` 的 `GoRoute`，页面作用域通过 `extra` 传递。测试数 143 → 158。版本统一为 `1.5.1+54` / MSIX `1.5.1.0` / 安装包 `1.5.1`。
- `v1.5.2`：能用上宽屏的详情页，以及能用上别人分数的排行。**详情页的分栏是宽高比规则而非宽度断点，原因正是 Galaxy Z Fold 8。** 最显而易见的实现——在某个 `sw600dp` 式阈值之上分栏——恰恰在促成这项工作的那台设备上是错的：Fold 8 展开后是 4:3 的**横向**面板（2448 × 1848 px），因此竖屏时为 3:4，**比它所取代的近方形 Fold 7 更窄**（1848 px 对 1968 px），而 Fold 8 Ultra 却反向做到了 2256 px。如今一代产品展开后横跨约 672 到 954 逻辑像素，且同一台设备在同一宽度下需要两个不同答案：横屏双栏，竖屏保持原本的单栏。于是 `useDetailTwoPane` 检查三件事——宽度 ≥ 600、高度 ≥ 480、宽高比 ≥ 0.82——其中宽高比检查是承重的那一项，位于 Fold 8 竖屏 0.755 与 Fold 7 / Fold 8 Ultra 竖屏 0.90 之间空隙的中段。`kana_page.dart` 中已在使用的 720 阈值会直接让 Fold 8、Fold 5 和 Fold 6 落选；840 则只剩 Ultra。高度下限并非与宽度下限重复：仅凭宽高比检查会放行**又宽又矮**的视口，没有它，折叠状态的 Fold 8 封面屏旋转到横向（约 657 × 416 dp）和普通手机横屏（约 915 × 412 dp）都会被拆成两个逼仄的栏。由于该规则针对形状而非设备类别，4:3 和 16:10 的平板与 Fold 8 完全一致——横屏双栏，竖屏单栏。该判断读取 `MediaQuery.sizeOf` 而非用于给两栏定尺寸的 `LayoutBuilder` 约束，因为以 `Scaffold` body 度量会扣掉应用栏并抬高比值，使 Fold 8 竖屏读作 0.80，几乎不留阈值余量。页面被重构为四个构建函数——封面、头部、详情卡片、剧集列表——使两种布局共享每个区块的唯一一份代码，而头部与详情卡片之间的那道缝**就是**分栏边界。有两项封面定尺寸的限制是在看过渲染结果之后才加上的，而非事先推导：**半栏封顶**，因为在高 704 dp 时固定的头部预算会给封面 420 dp，两行标题加三排标签随即越过栏底；以及**宽度检查**，因为 3:4 面板相对宽度的纵向空间过于充裕，只按高度定尺寸会得到又高又窄的封面。其次，**排行视图现在可以按资料库评分而非你自己的评分排名。** 外部分数自 1.4.0 起就按来源存放在 `externalMeta.ratings` 中，而统计页从未读取过它们。承重的细节在于 `scoreMax` 是**逐条记录**存储的，因此任何跨来源比较都必须除回去——直接读 `score` 会把 bangumi.tv 的 7/10 排在 MyAnimeList 的 85/100 之上——于是有了评分上的 `normalizedScore`、元数据上的 `normalizedScoreFor` 与 `averageNormalizedScore`，并带 `scoreMax <= 0` 守卫，使格式错误的记录无法算出排到榜首的无穷大。跨来源平均是默认值，也可锁定单一来源；平均之所以是更稳健的默认，是因为一条记录恰好带有哪些来源因番而异，而锁定单一来源会静默剔除所有缺少该来源的动画。切换来源真正改变的是**哪些**动画出现，而不只是顺序——按自己的评分会剔除全部未评分的，按资料库会剔除全部从未抓取过的——因此过滤器与比较器被收拢到唯一的 `_rankingScoreOf` 缝合点，而不再是四处调用点，其中三处还带着默默依赖过滤器先跑过的 `!`。在资料库来源下，子分下拉被替换而非禁用，因为外部资料库只报告一个标量，"按画面排序"对它毫无意义。`ShareService` 无需改动签名：`sortLabel` 本就是普通 `String`。`/anime/ranking` 以增量且带默认值的 `scoreSource` 与 `externalSource` 参数获得了同一维度，并在 `sort` 中回显，因为 `buildRankingSnapshotForQuery` 的存在本就是为了让 API 与界面无法对排名的含义各执一词；带 `externalSource` 却不带 `scoreSource=external` 返回 400，而不是被静默忽略。测试数 158 → 186，其中包括一套渲染测试，以上文所列每台设备的真实逻辑像素几何驱动真正的详情页——Fold 8 的两种方向被断言为同一台设备给出两个答案——以及一套排行测试，其种子数据含一部仅由用户评分的动画和一部仅有资料库评分的动画，使得"切换却什么都没变"的实现无法通过。版本统一为 `1.5.2+55` / MSIX `1.5.2.0` / installer `1.5.2`。
- `v1.5.3`：终于能读全的长名称、会利用宽屏的列表，以及被从详情页提拔出来的拆分规则。**"何时拆分"这条规则本身是对的；错的是它待的地方。** 1.5.2 从 Galaxy Z Fold 8 推导出了它——宽 ≥ 600、高 ≥ 480、宽高比 ≥ 0.82，其中宽高比测试承重，因为 Fold 8 展开后是 4:3 的**横向**面板，因而必须横屏拆分、竖屏保持单栏——但它待在 `detail_layout.dart` 里、用着详情页的名字，也被当作详情页的规则来记录。现在它是 `shared/utils/adaptive_layout.dart` 中的 `canSplitLayout`，`useDetailTwoPane` 成了一个单行委托，测试断言两者仍然一致；它还拥有了自己的跨领域文档页 `doc/zh-cn/adaptive-layout.md`，以及 AGENTS.md 阅读索引表中的一行。一旦窗口可以拆分，三个数据浏览列表就会把它填满：在容得下的范围内容纳尽可能多的、不低于 320 dp 的列，上限四列，按从左到右、然后从上到下排布。列数遵循 Google 的 feed 规范——自适应最小条目宽度，而非为每个断点写死一个列数——而门控保留了宽高比测试，这是对 Google"用宽度而非宽高比"建议的**刻意分歧**，并被如实记录：单靠宽度无法让 Fold 8 在同一个宽度下给出两个不同的答案。三个模块各自把自己的列数记在 `storage_config.json` 中，默认自动；窗口变窄时该值是被钳制而非改写的，因此在桌面端设定的列数能挺过一次折叠并在展开时回来；清单文件本就已经声明了 `screenLayout|screenSize|smallestScreenSize|density`，所以这个转换完全不需要任何生命周期处理。管理页的滑动编辑与滑动删除在单列时原样保留，在多列时被去掉，因为在一个窄单元格内水平拖动的含义是含糊的——何况新的长按面板本来就承载了这两项操作。那个面板是本次发布的另一半：三个标签页的每一行都把标题截断为单行，因此长按（或者右键，毕竟在 Windows 上按住鼠标键不放并不是谁会做的手势）现在会完整展示每一个已存储的标题，可选中、可换行，下方是**编辑**与**删除**，其中删除复用共享的 `confirmDelete` 并继承其五分钟"不再询问"窗口。`kana_page.dart` 自己写死的 720 被**刻意保持原样**并记录为已知例外，因为让它走宽高比规则会改变它在平板竖屏下的行为，而没有人要求过这一点。测试从 186 项增加到 216 项。版本统一为 1.5.3+56 / MSIX 1.5.3.0 / installer 1.5.3。
- `v1.5.4`：假名页与设置页接入共享布局规则，导航在宽窗口上移到侧边。**侧边导航栏是牵动其余一切的那处改动。** 600 逻辑像素以上，外壳的底部 `NavigationBar` 变成侧边 `NavigationRail`——这既是 Google 自己的建议，也正是拆分规则刻意拒绝的那个情形：手机横持于 915 x 412 远不够高来承载两栏，却要把五分之一的高度花在底栏上，而 915 像素的宽度闲置着。因此 `useNavigationRail` 是**第二条、只看宽度的规则**，刻意与 `canSplitLayout` 分开，并如实记入文档。它把五个目的地居中（`groupAlignment: 0`）而非顶部对齐，因为它下面没有前导菜单按钮或 FAB 可以依托。有两个后果贯穿应用其余部分：所有容量现在都对 `shellContentWidth` 测量，它会减去导航栏的 81 像素；而滚动页面为底栏预留的 80 dp 在没有底栏时降为 16。这项修正是真实且可见的——**平板横持现在得到两列动画列表，而 1.5.3 给的是三列**，因为剩下的 943 若分三列则每列 306 宽，低于 320 这个最小值。变的是空间，不是规则。假名页在拆分规则允许**且**两张不低于 330 dp 的表放得下时变成两列——高的五十音表与拗音表在左，矮的浊音表与规则卡在右，假名切换移到搜索字段旁边而非其上方。第二道门控正是让较窄的展开态折叠屏保持单列而无需自己的断点的原因，而 Fold 8 Ultra 与 Pixel 10 Pro Fold 则放得下，每格约 58 像素，与手机持平。这同时**解除了 1.5.3 记录的那条已知例外**：假名页写死的 `constraints.maxWidth >= 720` 已经消失，接入了泛化后的 `columnCapacity`，而这样做**保住**了平板竖持的行为而非改变它——侧边导航栏使规则宽度只剩 655 dp，那个 720 字面量如今会在此落空，而共用的算式则通过。`lib/` 中不再有任何一个内联的宽度断点。设置页在拆分规则允许的任何窗口上变成列表-详情布局：一级列表留在左边，它所通向的二级页面——WebDAV 同步、备份、查重、隐私政策、许可证——填满右边而不是全屏推入，当前所在的行被高亮，未选中时显示占位提示。**这五个页面没有一个需要改动才能被嵌入**，因为详情栏把它们寄宿在一个只持有单条路由的嵌套 `Navigator` 中，它报告 `canPop == false`，于是它们的应用栏不会长出返回箭头。开源许可证页刻意保持全屏：它本身已包含自己的主从结构，嵌套它会让屏幕上出现三栏。合上设备会保留选择而非清除，与列数偏好被钳制而非改写是同一个道理。设置页的门控严格沿用 `canSplitLayout`，不加额外的宽度阈值——这是一个被接受的取舍，因为 Z Fold 5 展开后只剩 578 dp，那里的设置行确实很挤，换来的是一条规则而不是两条。设置页的下拉框现在齐右对齐，按钮面与菜单项两者皆然，因此菜单打开时标签不会横向跳动。顺带修复：在任何未初始化 `launchAtStartup` 的环境——也就是除真实应用入口之外的任何环境——打开设置页会抛出未处理的异步错误。测试从 216 增至 244。版本统一为 1.5.4+57 / MSIX 1.5.4.0 / installer 1.5.4。
- `v1.5.5`：番剧编辑页、统计摘要与排行筛选面板接入共享布局规则。**编辑页在 `canSplitLayout` 允许的任何窗口上拆成双栏**——封面选择器与两个标题字段固定在左侧，从季度往下的一切在右侧滚动——经由详情页所用的同一个 `useDetailTwoPane` 委托；左栏靠构造不滚动，新增的 `editCoverSize` 取用 `editLeftPaneFieldBudget` 之后剩下的高度，使那一列在每一个可拆分高度上都放得下，并以一个 `SingleChildScrollView` 守住软键盘把 body 压到该范围之外的情形。**统计摘要以 2 × 2 网格移到趋势图旁边**，由三个条件门控——`canSplitLayout`、新增的 `useStatsSideBySide`（260 dp 卡片栏加 380 dp 图表再加间距），以及趋势数据非空，因为空图表什么也不渲染、会让卡片孤零零地留在那里；那道宽度底线使 Z Fold 5、Z Fold 6 与 Z Fold 7 竖持保持堆叠布局，而 `statsSummaryPaneWidth` 不需要右侧上限，因为在门控之上栏宽按宽度的 0.34 增长而图表按 0.66 增长。**排行筛选面板**把控件两两配对：时间与类型从 572 dp 起经由在新增 `rankingFilterMinWidth` 上的 `columnCapacity` 共处一行，评分来源、排序依据与升降序从 674 起经由 `useRankingSortRow` 共处一行，把约 244 dp 的筛选外壳降到 124——两处都只看宽度，因此手机横持尽管从不拆分也能得到它们，而那正是这份节省最要紧的地方。**对 1.5.4 那句"`lib/` 中不再有第二条布局规则"的更正**：`statistics_page.dart` 仍为自定义区间按钮带着内联的 `constraints.maxWidth < 560`，之所以被漏掉，是因为得出那句结论的检索只覆盖了 1.5.4 改动过的页面；它现在走与筛选行相同的 `columnCapacity` 调用，把阈值移到 572，此外别无改变，把它并入之后那句结论便成立了。`_buildSummaryCard` 返回裸 `Card`，由两种卡片布局各自提供 `Expanded`；`_buildTrendChart` 新增 `padded` 开关供嵌入副本使用；`_buildRankingFilters` 把布局判定与装配拆开。测试从 244 增至 265，新增 `anime_edit_two_pane_ui_test.dart` 与 `statistics_layout_ui_test.dart`（两者都以简体中文驱动，因为 `flutter_test` 的默认字体把每个字形都渲染成一个全角方块，会让拉丁文标签在生产环境本来宽裕的宽度下溢出）；`local_archive_ui_test.dart` 现在经由 `find.byType` 指认表单的 `ListView`，而不再当作页面上的第一个 `Scrollable`。没有新增本地化键。版本统一为 1.5.5+58 / MSIX 1.5.5.0 / 安装包 1.5.5。
- `v1.5.6`：四处布局微调，外加一个完全没有布局规则的页面。**统计摘要现在相对趋势图上下居中**，而不再吊在那一行的顶端：2 × 2 网格高约 160 逻辑像素，图表块约 268，而由于网格是较矮的那个子控件、且是普通的 `SizedBox` 而非 `Expanded`，这一行的高度本来就是图表的高度，因此 `CrossAxisAlignment.center` 就是全部的修复——不需要 `IntrinsicHeight`，也不需要任何测量。**排行的排序行改由排序依据领头**，因此它的描边左缘与上一行的时间下拉框对齐，两个分段按钮成组靠右；1.5.5 由评分来源领头，把一个胶囊按钮放在了一条描边之下。`useRankingSortRow` 是一个和，对顺序视而不见，因此阈值仍是 674；这个顺序也刻意**不**带进堆叠形态——674 以下没有东西可以对齐，而把评分来源放到它所控制的下拉框之下，会让人先读到「按 X 排序」，才知道 X 取自哪里。**`metadata_updates_page.dart` 获得了列规则**，此前它一条也没有：没有 `LayoutBuilder`，没有 `MediaQuery`，也没有任何断点，因此仅有的一列提案卡被拉伸到窗口有多宽就多宽。它现在先走 `canSplitLayout`，再走在新常量 `metaUpdateCardMinWidth` 上的 `columnCapacity`（360——一张卡自身花 24 的内边距，每一行变更再花 24 + 8 + 84 给复选框、间距与字段标签，给旧值、箭头与新值留下约 220），于是折叠屏横持两列、桌面四列。有两点使它不同于其他多列页面：它被推到外壳**之外**，因此量的是原始窗口，绝不能使用 `shellContentWidth` 或 `shellListBottomInset`；以及它保留了 `ListView.builder`，因此用 `adaptiveTileRow` 而非 `adaptiveTileRows` 组行——后者会把每个 tile 都实例化，从而丢掉虚拟化。它没有列数偏好——为此新增第四个存储设置并不值得，因此与假名页一样只走自动。**后台更新策略下拉框从其设置 tile 的 `trailing` 位移到了标题行上**，并抽出为 `_buildMetaPolicyDropdown`：`trailing` 与标题**和**副标题共享同一条水平带，这把该行很长的说明困在一条又窄又参差的列里——在设置的双栏布局下折成六行——现在它整宽延伸到下拉框下方。标题外的 `Expanded` 使它在最窄的栏里换行而不是溢出；下拉框的 `style` 被钉在 `bodyMedium`，因为 `ListTile` 给 `title` 的字号大于 `trailing`。测试从 265 增至 274，新增 `metadata_updates_layout_ui_test.dart` 以及 `adaptive_layout_test.dart`、`statistics_layout_ui_test.dart` 与 `settings_two_pane_ui_test.dart` 中的用例；摘要行通过新增的 `ValueKey('statsSummaryPane')` 钉住。两处文档更正：`functions/INDEX.md` 仍把 `adaptive_layout.dart` 记为 `4 | 4`——那是它在 1.5.3、该模块尚未长成全应用策略时的计数，仅此一项就占了 10 个声明「已知缺口」中的 8 个；以及 `AGENTS.md` 的发布清单从未列出 `anime_search_service.dart` 的 `_userAgent` 字面量，那是一处靠运气一直保持正确的手工维护版本位置。没有新增本地化键。版本统一为 1.5.6+59 / MSIX 1.5.6.0 / 安装包 1.5.6。
- `v1.5.7`：anime1.me 观看链接查找围绕站点自己的系列索引重建，中文转换表改为生成，观看进度得以存储、在后台刷新并在三处显示。**搜索端点是用错了工具。** anime1.me 的 `?s=` 搜索只匹配繁体的精确子串，因此简体标题、日文标题或大陆译名一无所获，而 1.4.0 时代的代码用最多六次串行、每次十秒超时的请求与两字子串猜测来弥补。站点同时提供 `animelist.json`——首页表格所渲染的约 1,900 行数组（分类 id、标题、集数文本、年份、季节、字幕组）。新的 `Anime1Service` 每三十分钟下载它一次（并发调用共享请求；刷新失败时保留旧副本），把每一行对记录的标题、日文标题、英文与罗马音标题及已存别名打分，只在索引不可达或一无所获时才回退到旧的抓取。打分跑在**归一化的简体键**上——全角变半角、小写、去掉标点与符号、两侧都转成简体，即多对一的方向——因为 `toTraditional('弄干净')` 是 `弄幹淨`，永远等不上站点的 `弄乾淨`；同一归一化现在也支撑 `relevance`，只会抬高分数。行需要 0.5 的相似度**并且** 0.4 的顺序敏感分数，后者是因为基于集合的 Dice 项把 `bocchitherock` 对 `tomjerry` 恰好打到 0.5。记录的首播季度给对应季节的行加 0.10（9 月 29 日首播向前贴靠到秋季，与站点归档一致），从标题或季度标签读出的 第N季 / Season N 序数加 0.10 或减 0.05，因此标记为「第二季」的记录不再与标题精确相同的第一季打平。没有行达到 0.9 且没有已存中文别名时，一次 bangumi.tv 查询补采别名——其别名字段通常把台译列在大陆译名旁边——索引据此重新排序；对话框以一行说明告知。**`ChineseConvert` 曾是约 1,200 对的手打列表**，缺 干/乾/幹、髮、裏、臺、徵、迴 以及数百个其他字；`tool/gen_chinese_convert.dart` 现在从 OpenCC 的字符字典（Apache-2.0，在许可证页署名，输入钉在 `tool/data/` 中）与旧表合并生成，使任何繁体查询变体都不倒退，并以 O(1) 查找取代线性扫描。**进度现在是数据。** 选择一条结果会把站点的集数单元格存为 `externalMeta.watchProgress`（`AnimeWatchProgress`：读取时所用的 URL、分类 id、最新一集、原文、连载中标志、`checkedAt`）；详情页标签读作 `anime1：更新至第 9 集` 并可点按重新检查，首页在站点已列出该集时把该行的观看按钮变成主色，管理页在行末追加 `更新至 9`，本地 API 也会报告它。它住在 `externalMeta` 里，因为它就是那一类数据——经 `patchExternalMeta` 写入，绝不修改 `modifiedAt`——而 `validWatchProgress` 在链接一被改动时就把它隐藏。`MetadataUpdateService` 在刷新与探索之间多了第三步：一次索引下载覆盖库中每个 anime1 链接，因此整个到期集合在每个 tick 内处理——连载中每 6 小时、完结后每 7 天、已看完的完结作品永不——1.5.7 之前的 `/category/…` 链接以每个 tick 三次页面抓取节奏处理，失败走一小时的内存中重试，刻意与条目退避分开。四套目录各新增十个本地化键；隐私政策注明后台更新现在也会访问 anime1.me。测试从 274 增至 312，新增 `anime1_service_test.dart`、`chinese_convert_test.dart` 与 `watch_progress_test.dart`。版本统一为 1.5.7+60 / MSIX 1.5.7.0 / 安装包 1.5.7。
- `v1.6.0`：系列、分类与推荐，外加可选的端侧模型，五十音标签退为一个设置项。**五十音标签现已默认隐藏，已有安装同样如此**，因为假名练习已由独立的 MyNihongo!!!!! 应用承担；可在设置 › 通用 › 五十音速查中重新开启（`kanaTabEnabled`，设备本地），关闭时 `/kana` 重定向到主页。**系列关联取代了旧的上一季/下一季规则**——旧规则只匹配完全相同的 `displayTitle`，并把季度标签当字符串比较（因此 `Season 10` 排在 `Season 2` 之前）：确定性的 `SeriesIndex` 现在根据去掉季度标记后的标题、旧的同名规则以及资料库关联关系（AniList 按 id 查询的关联、Jikan `/full` 的关联，以及 bangumi.tv 的关联条目接口，每次刷新多一个请求）来归组各季；详情页显示*系列*卡片，支持手动整理——关联、移出（独立）、重新排序、交给应用判断、添加下一季——并对番剧库里缺少的续作显示「下一部：<标题>」提示。**新增的同步字段**在未使用时都会省略，因此旧记录的序列化结果不变：`seriesLink`（分享文件导出时去除、导入时丢弃）、`categories`（用户自己的分类；存在但为空是有意义的，会被写入）以及 `externalMeta.relations`；分享导入现在还会保留公开的 `externalMeta`，早先版本会丢弃它。**自动分类与推荐**均默认关闭，且不依赖任何模型即可工作：23 个 id 的分类体系（没有成人类分类）、来自三个资料库的类型标签映射、管理页的分类筛选，以及只从自己番剧库中推荐的「接下来看什么」页面——确定性排序，每个系列只有最早未看完的一部可以成为候选。**端侧 AI 为可选项，默认关闭，尚未在真机上验证**：Android 上通过 AICore 使用 Gemini Nano（`genai-prompt` 1.0.0-beta4、四种变体探测、R8 保留规则），iOS 与 macOS 26 上使用 Apple 的 Foundation Models（本地插件、弱链接并在 CI 中检查），用于填补分类空缺并撰写带标注的简短推荐理由；它产生的任何内容都不同步也不备份，只在应用位于前台时运行，从不使用云端模型，开关关闭时方法通道一次都不会被调用。**Android 现在需要 8.0（API 26）**，不再支持 7.0 与 7.1，因为 ML Kit GenAI 库如此要求。隐私政策新增端侧 AI 一节。2026-09-24 与用户确定的决定：把 `minSdk` 提高到 26，而不是在运行时对 API 24–25 做防护（有类校验崩溃的风险）；分类、推荐与端侧 AI 同样随商店版发布（它们自身不发起网络请求）；已有用户同样隐藏五十音标签；按提议采用分类体系（id 一经发布即固定）；分享文件保留 `categories`（不属于个人数据），而 `seriesLink` 始终去除；五十音开关的说明提到 MyNihongo!!!!!，但不附商店链接。测试从 312 项增加到 427 项。版本统一为 1.6.0+61 / MSIX 1.6.0.0 / 安装包 1.6.0。
- `v1.6.1`：修复系列跳转、季标签和在线搜索。**各季之间可以正常跳转了。**系列卡片的条目和上一季/下一季按钮原先使用 `context.go`，在 go_router 中它会把整个导航栈替换为一个以路由模式为 key 的页面：第一次跳转后无处可返（返回箭头消失，Android 返回键也无页可退），第二次跳转复用同一个页面 State，屏幕上什么都不变，只能重启应用。现在改为 `push`，详情路由按记录 id 给每个页面设 key，页面万一被复用时 `didUpdateWidget` 会重新加载；从应用外打开分享文件也改为 push。**季标签随标题更新。**`season` 字段此前从不自动写入，标题为「第二季」的记录仍显示默认的 `Season 1`。现在默认季标签（`Season 1` 或空）会在标题写明第 N 季时改为 `Season N`——分割放送（`Part 2`、`Cour 2`、`第2クール`）、未编号的最终季和篇章名不计，用户自己填写的内容保持不变。首页、管理页和详情页在加载时修正已存记录，并保留 `modifiedAt`（与 `patchExternalMeta` 相同），因此两台设备不会因此产生冲突；编辑页的季字段会跟随标题字段和已应用元数据中的标题，直到用户手动输入其他内容。**acgsecrets.hk 并未被屏蔽，但实际上已经失效。**该网站开始在部分条目中以字符串形式发送 `numberOfEpisodes`，而整个条目列表外只包了一层 `try`，导致该季度此后的所有条目都被丢弃，数据源看起来为空，于是触发第二轮，又把两个约 2.6 MB、生成需 6–9 秒的页面重新下载一遍——最长约一分钟却一无所获。现在逐条解析条目，并行获取四个季度页面（当季、下一季和之前两季，因此能找到两季之前的作品，例如葬送のフリーレン 第2期），每个页面各有 15 秒超时，解析后的页面在内存中缓存 30 分钟。**搜索结果随各数据源返回即时显示**：`searchAll` 新增 `onResults`，对话框在一条精简的进度条下方显示结果列表（仍可排序和筛选），不再等待最慢的数据源。已在真实的 Windows 构建上检验：首批结果约 0.3–0.5 秒出现。测试从 427 项增加到 438 项。版本统一为 1.6.1+62 / MSIX 1.6.1.0 / 安装包 1.6.1。
- `v1.6.2`：管理页按系列查看、可同步的推荐垃圾箱，以及每个详情页上的相关推荐。**管理页新增系列视图**：应用栏上的切换按钮在按季度分页与每个系列一行、可展开的视图之间切换（分组与详情页的系列卡片相同，基于整个片库计算，因此筛选永远不会重新分组），其余记录显示为普通条目行，并提供排序菜单——最新首播在前（默认）、标题、最近编辑；视图和排序只在本设备上记住（`manageViewMode`、`manageSeriesSort`）。**略过的推荐进入可同步的垃圾箱。**「不感兴趣」原先写入按设备保存的 `ai_insights.json`，且无法撤回；现在写入一个新的同步数据文件 `recommendations.json`，它作为 `anime_data.json` 之后的第二个模块注册（参与备份、包含在 ZIP 导出中、有自己的 `.sync_base`），垃圾箱页面列出被略过的内容并提供**恢复**，使其可以再次被推荐。已有的按设备列表在首次打开时迁移。「接下来看什么」每批显示 10 项（原为 30 项），缺失续作卡片也可以移入垃圾箱（以规范化的数据库键为 key，这也避免了同一部续作因两个 bangumi 主机而出现两次），**换一批**会把屏幕上的整批移入垃圾箱并显示下一批，可撤销。**推荐开启时，每个详情页都有一张相关推荐卡片**：最多 5 条在数据库关联、分类、制作公司和基础标题上相似的片库记录——绝不包括该记录自己所在的系列，其他每个系列最多一个成员——可选附带端侧 AI 理由。该列表持久保存在 `recommendations.json` 中，因此在刷新之前各处都相同，刷新会把显示的条目移入**该记录自己的垃圾箱**，与全局垃圾箱分开。新模块的合并从不产生冲突——垃圾箱相对于基线按集合合并，列表以较新者为准——因此冲突对话框和 `WebDAVService` 都没有改动；WebDAV 请求序列唯一的变化是每次同步多一个 `GET recommendations.json`（文件存在之前返回 404）。旧版本会忽略该文件。2026-09-24 与用户确定的决定：使用新的同步文件，而不是每条记录上的字段；相关推荐列表只来自片库，模型从不说出作品名；两个界面上的刷新都意为「把这一批移入垃圾箱」；每批 10 项和 5 项；系列排序可选；缺失续作卡片可移入垃圾箱。测试从 438 项增加到 474 项，WebDAV 请求 golden 因多出的请求而重新录制。版本统一为 1.6.2+63 / MSIX 1.6.2.0 / 安装包 1.6.2。
- `v1.6.3`：钉选推荐、缺失续作卡片上的封面与简介，以及更整洁的详情页头部。**钉选：**「接下来看什么」上的每张卡片和详情页相关推荐卡片的每一行都有一个钉选开关；换一批只把未钉选的卡片移入垃圾箱，钉选的卡片留在最前（在全局页面上计入 10 张一批的数量），屏幕上的全部卡片都已钉选时换一批按钮禁用。钉选与垃圾箱互斥——钉选会恢复已移入垃圾箱的卡片，*不感兴趣*会取消钉选。钉选在 `recommendations.json` 中同步（`pinned`、`pinnedSequels`，以及每条记录相关推荐快照中的 `pinned`），并像垃圾箱一样按集合合并；当一台设备在两次同步之间钉选了另一台设备换一批移走的卡片时，钉选胜出。**缺失续作卡片**（「番剧库里还没有」）现在看起来与片库卡片一样：完整版经现有的按 URL 刷新，按 id 从 AniList、MyAnimeList 或 bangumi.tv 抓取续作页面，一次一张卡片、每张卡片一次，并把简介（经清理，至多 600 个字符）和一张 112 px 的 JPEG 封面缩略图（至多 24 KB，base64）存入 `recommendations.json` 的 `sequelInfo` 下，因此商店版也能显示它们。详情页的缺失续作提示显示同样的内容。把续作卡片移入垃圾箱——无论经*不感兴趣*还是换一批——会删除其资料，只保留标题、资料库和来源记录；不再缺失的续作的资料会被修剪。缩略图放在 JSON 中而不是 `images/` 中，因为图片同步是增量的、从不删除，文件会在每台设备上比它已移入垃圾箱的卡片存留更久。为生成缩略图，`package:image` 从开发依赖移到运行时依赖。**详情页头部：**原先至多八个外观相似的标签（季、长度、星期、时间、信息、刷新资料库信息、观看、anime1 进度）变为一行灰色信息行（`Season 2 · Single Cour · Sun · 21:00`）和一行按钮——*观看*是唯一带文字的色调按钮，anime1 进度是它旁边的文字按钮，*信息*和*刷新资料库信息*是带提示的描边图标按钮——分类标签变得紧凑，末尾是一个编辑图标，取代了*编辑分类*标签；构建风味门禁不变。`recommendations.json` 中的所有新键只在非空时写出，因此未使用的文件保持 1.6.2 的字节，1.6.2 构建通过 `extraJson` 携带它们；合并仍然从不冲突，WebDAV 请求序列不变。新增两个本地化键（`recommendationsPin`、`recommendationsUnpin`）；隐私政策注明了续作封面与简介的抓取。已在 Windows ARM64 发布构建上用预置片库检查：头部、经相关推荐换一批和全局换一批的钉选、从 AniList 实时抓取续作的封面与简介，以及把卡片移入垃圾箱后其资料从文件中移除。测试从 474 项增加到 495 项。版本统一为 1.6.3+64 / MSIX 1.6.3.0 / 安装包 1.6.3。
