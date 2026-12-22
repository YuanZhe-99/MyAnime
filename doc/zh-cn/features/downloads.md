# 下载、本地媒体与自动整理

## 2.1.5–2.1.8 可靠性

HTTP 续传校验 Content-Range 和长度，继续请求剩余分段，并在有验证标识时使用 If-Range。主库缓存按所选目录隔离。本地与 SMB 写入方通过独占创建 `.myanime_index.lock` 并写入 JSON 租约元数据（`token` 与 UTC `createdAt`，60 秒 TTL）协调写入，合入最新索引后在发布前再次确认锁归属，回读验证成功后才删除移动源文件，并在释放锁时校验 `token` 且对瞬断删除失败最多重试 3 次。超过 60 秒 TTL 的残留锁（含 2.1.8 之前旧版留下的 0 字节空锁——通过 `indexLockModifiedAt` 判定，且存在 JSON `createdAt` 时自动忽略偏快过多的 NAS 时钟）会在短暂抖动复核后自动安全回收。`MediaLibraryHub.deleteEntry()` 在可写在线库上先持久化 `.myanime_index.db` 成功后再删除实体视频与字幕文件，若写入失败则回滚内存删除并向调用方与界面透出 `LibraryIndexDb.lastSaveError`。SAF 在应用内串行写入。恢复访问后可重试失败的传输。所有写入端均建议升级以获得完整协同。

第二阶段引入了本机剧集下载、可配置目录整理、带自动外挂字幕发现的离线播放，以及手动复制文件的自动配对整理。纯 Dart 核心引擎位于共享子模块 `MyApps-Downloads`（`packages/myapps_downloads`）；MyAnime 负责平台桥接、观看页接入与管理界面。

## 平台与构建风味范围

| 平台 / 构建风味 | 支持状态 | 说明 |
|---|---|---|
| Windows（`full`） | 支持 | 通过原生选择器指定整理目录；x64 使用 `media_kit` 播放，ARM64 直接调用系统播放器打开本地视频，不进入 WebView。自动检测 `aria2c`（程序内部 `myapps_downloads/bin`、`PATH`、WinGet、Scoop、Chocolatey 或自定义路径），下载设置支持一键程序内部安装（不改变系统环境）或直接运行 `winget` 安装。 |
| macOS（`full`） | 支持 | 通过安全作用域书签持久化用户选定目录（`com.apple.security.files.user-selected.read-write` 与 `bookmarks.app-scope`）。自动检测程序内部 `myapps_downloads/bin`、Homebrew/`PATH` 或自定义 `aria2c`，支持一键在应用沙盒容器内安装（不改变系统环境）以及 `brew install aria2` 指引。 |
| Android（`full`） | 支持 | 通过 `tool/build_android_aria2.sh` 将静态链接且 16 KB 页对齐的 `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`）直接内嵌进 APK；使用系统 SAF 目录选择器（`ACTION_OPEN_DOCUMENT_TREE`，默认提示 `Movies/`）持久化授权、本机回环 Range 流供 `media_kit` 播放，并由 `DownloadForegroundService`（`dataSync`）维持后台下载。 |
| iOS（`full` 与 `store`） | 暂不支持 | 由 `DownloadCapability.isSupported` 关闭；不提供 iOS 下载界面或原生二进制。 |
| 所有 `store` 构建 | 排除 | 运行时通过 `AppFlavor.isFull` 屏蔽，构建期由 `android/app/build.gradle.kts` 排除 `**/libaria2c.so`，并由 `tool/check_full_has_aria2.sh` 校验 `full` APK、`tool/check_store_no_aria2.sh` 校验 `store` AAB。 |

## 两阶段暂存与整理

下载始终采用两阶段流程，避免未完成的 `.aria2`/`.part` 半成品污染整理好的番剧目录：

1. **私有暂存区：** 进行中的下载写入 `<ApplicationSupportDirectory>/myapps_downloads/staging/<taskId>/`。
2. **完成整理（SMB 目标默认本地优先）：** 下载完成后，`DownloadManager` 扫描暂存目录，过滤控制/宣传文件（`.aria2`、`.part`、`.importing`、`.torrent`、`PV`、`NCOP`、`NCED`），配对外挂字幕（`.ass`、`.ssa`、`.srt`、`.vtt`、`.sub`），以 `moveSource: false` 复制视频与字幕，校验目标字节长度并等待 `onEntryOrganized` 写入索引成功后，才删除该条目对应的暂存文件。额外本地/SAF 目标库直接落盘；当默认目标为 **SMB** 共享（无论在线或离线）时，`MyAnimeDownloadService` 始终先将已下完的文件整理进 `local_default` 本机媒体库（确保立即可见并可离线播放），随后自动入队一条持久化的后台移动任务（`LibraryTransferTask`，`deleteSourceAfterCopy: true`）传往 SMB（若 SMB 当前离线则直接记录一条可重试的 `failed` 传输任务）。挂载 `MediaLibraryHub` 时，`DownloadManager` 以 `manageInternalLibrary: false` 运行并标记实际目标库 ID/名称，确保下载到 SMB 不会残留虚假的 `Local` 条目。

### 可配置目录整理规则

可在 **设置 › 下载与本地整理** 中自由组合年份/季度格式与集数布局，并实时查看路径预览：

| 设置项 | 可选项 | 示例 |
|---|---|---|
| `quarterFormat` | `yearSlashQ`、`yearQ`、`yearSlashMonth`、`none` | `2026/Q1`、`2026Q1`、`2026/01` 或省略 |
| `episodeLayout` | `episodeFolder`、`flatPrefixed`、`flatOriginal` | `E03/[Sub] Ep03.mkv`、`E03 - [Sub] Ep03.mkv` 或 `[Sub] Ep03.mkv` |
| `includeSeasonSubfolder` | `true` / `false` | 多季作品自动建立 `Season 2` 子目录 |

缺少首播日期的番剧落入 `Unsorted`。路径清洗会移除跨平台非法字符，并规避 Windows 保留设备名（`CON`、`NUL` 等）。

## 下载引擎与崩溃恢复

- **托管本机 `aria2c`：** Android `full` 构建直接内嵌 PIE 且 16 KB 页对齐的 `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`，由官方 `aria2` 1.37.0 + OpenSSL 3.5 LTS `no-shared no-module` 静态内建 legacy 提供器 + zlib 1.3.1 编译），启动时自动导出 Android 系统 CA 证书到 `<stateDir>/android_cacerts.pem`（`--ca-certificate`）并将 `dht.dat` 存于应用可写状态目录。Windows 与 macOS `full` 构建支持优先查找程序内部 `<ApplicationSupportDirectory>/myapps_downloads/bin/` 独立安装的二进制（通过 `DesktopAria2Installer` 一键从 `motrixapp/aria2` 下载并校验 SHA-256，不修改系统 `PATH`/注册表/Homebrew 且可随时移除），同时查找随包路径（`bin/aria2c.exe`、`Contents/Helpers/aria2c`）、WinGet/Scoop/Chocolatey/Homebrew 安装路径、用户自定义路径或系统 `PATH`，并在 Windows 上提供一键 `winget` 安装、在 macOS 上提供 `brew install aria2` 终端指引。按需惰性启动，严格绑定 `127.0.0.1` 随机端口与每次会话随机 RPC 密钥，并持久化 `aria2.session`。支持本机下载/上传限速（`maxOverallDownloadLimitKbps` / `maxOverallUploadLimitKbps`）、BT 共享做种策略（`seedTimeMinutes` / `seedRatio`）、单任务节点上限（`btMaxPeers`），以及默认订阅 GitHub 开源 `ngosang/trackerslist`（`trackers_best.txt` 并支持自定义追加）的一键 Tracker 更新，运行时通过 `aria2.changeGlobalOption` 实时生效。
- **远程 `aria2` RPC：** 支持连接用户 PC/NAS 上的 aria2 JSON-RPC 服务（地址与可选密钥仅保存在本机 `downloads_config.json`）。
- **HTTP(S) 直链：** 未配置 aria2 时，由纯 Dart `HttpDownloadBackend` 基于 `.part` 与 HTTP `Range` 断点续传直链下载。
- **磁力 `followedBy` 与重启恢复：** `DownloadManager` 会追踪 aria2 磁力元数据阶段向实际载荷 GID 的 `followedBy` 跳转。应用重启或移动端回到前台（`AppLifecycleListener`）时自动与 aria2 核对状态，对丢失 GID 的未完成任务在原暂存目录续传，并完成中断的整理任务。`resume()`（重试）与 HTTP `reconcile()` 在暂存目录已有已完成成品时会直接重新整理，不再重下覆盖；`cleanupOrphanStaging()` 会保留 `failed` 任务的暂存目录及正在运行的传输临时目录。

## 手动复制文件的自动配对与整理

自行下载番剧并复制到下载根目录（或桌面端外部目录）后，可前往 **管理 › 媒体库与整理 › 扫描整理**（`/media-library`）点击 **增量扫描**：

- **下载任务**（`/downloads`，`DownloadTasksPage`）与 **媒体库与整理**（`/media-library`，`MediaLibraryPage`）拆分为归属 **管理** 大模块的独立子页面；**设置 › 下载与本地整理**（`DownloadSettingsPage`）仅保留纯配置项。两个子页面顶栏均可互相跳转并直达 `DownloadSettingsPage`。下载任务页提供一键「清除已完成」操作栏（仅清理已完成列表项、绝不删文件）；媒体库页默认收起全部番剧分组，并支持按名称、最新添加与拖动**自定义顺序**排序（本机持久化于 `downloads_config.json`）；媒体库、下载任务及观看页本地/SMB 卡片均以「第几季 第几集」为主标题并在下方小字展示原始文件名，避免超长发布名遮挡集数。

- `matchLocalMediaFiles` 解析集数与季度标记，去除封装噪音（`1080p`、`HEVC`、CRC32、字幕组标签），结合文件名与上级目录名对番剧标题、日文标题、`externalMeta` 别名、季序与已保存资源偏移打分，并自动配对同目录或 `Subs/` 下的外挂字幕。
- 每条结果在移动任何文件前均展示置信度（`高置信`、`待确认`、`未匹配`）及目标路径预览，支持单行手动修正番剧与集数。
- 可选择 **整理并移动**（移动视频与字幕并保持前缀对齐）或 **仅关联不移动**（就地索引，不改动原文件位置）。

## 离线播放、字幕与同步隔离

- 拥有本地或 SMB 副本的集数在观看页（`ResourcePicker`）集数网格中显示标识圆点，并在集数面板顶部展示 **本地就绪 / SMB** 播放卡片（附带已保存的续播进度条与上次观看时间），跨全部已启用媒体库即时播放。
- 播放前 `MyAnimeDownloadService.buildPlayableMediaSource` 会重新扫描同目录外挂字幕（容忍瞬时列举失败）并填入 `AnimeMediaSource.externalSubtitles`。Android SAF 与 Android SMB 模式下，`SafStreamServer` 和 `SmbStreamServer` 通过仅限回环的 `127.0.0.1` HTTP Range 地址流式输出视频，同时将小型字幕复制到临时会话缓存；Windows 与 macOS 则分别通过 UNC 认证路径与 NetFS 挂载直接播放 SMB。
- **续播进度记录：** 同步播放进度使用不含任何本地路径的逻辑标识（`local://episode/<animeId>/<episode>` 或 `local://entry/<entryId>`），保证本地路径、SAF URI 与会话令牌绝不进入 `playback_progress.json`、WebDAV 同步、备份或 ZIP 导出。同时，各媒体库根目录的便携 SQLite 数据库 `.myanime_index.db` 也会记录可选的单条目续播元数据（`lastPositionMs`、`durationMs`、`lastPlayedAt`，超过 95% 自动清除），按最新 `updatedAt` 与 `playback_progress.json` 自动合并，使续播进度既随 WebDAV 同步也随共享 SMB/USB 媒体库流转，并在 `MediaLibraryPage` 与 `ResourcePicker` 中直接展示。
- **后台库间复制/移动、持久化、残留清理与分享/导出进度反馈：** 可在 `MediaLibraryPage` 或 `ResourcePicker` 中将单集或整部番剧从任一已挂载库复制到其他可写库（如 `Local` → SMB），并可选复制校验完成后删除原库文件（移动）；默认目标为 SMB 的下载在落盘 `local_default` 后会自动入队 `Local` → SMB 移动任务。传输在 `MyAnimeDownloadService` 后台串行队列执行（Android 同步保持 `DownloadForegroundService` 运行），复制前会刷新最新本地续播进度，并通过共享的可折叠 `LibraryTransferTray` 同时展示在 `MediaLibraryPage` 与 `DownloadTasksPage` 顶部。未完成与失败的传输任务严格持久化在本机 `library_transfers.json`（不参与同步、备份或 ZIP 导出）；重启后原 `queued`/`transferring` 任务会标记为 `failed`（已中断）等待手动重试，点重试时若目标 SMB 离线会自动尝试重连。`LocalDirectoryFilesystem` 与 Android `SmbManager` 均通过隐藏临时文件 `.<name>.<ts>.importing` 上传，写入前先清理同目标残留的 `.importing` 临时文件，重命名后二次校验远端/目标长度才删除源文件。`_executeLibraryTransfer` 还会记录尚未入库的目标路径（`pendingTargetPaths`），在索引发布前失败/取消或后续重试/移除时（先通过只读远端索引探测确认未被其他设备入库）自动删除未入库残留，并在计划路径存在长度不匹配的未入库半成品时自动清理覆盖以避免产生重名副本——同时保留同会话内仅 `.myanime_index.db` 写入失败时的 `_pendingIndexes` 免重传复用。对 SMB 或 Android SAF 文件执行分享或导出时，会先展示可取消的实时缓存进度弹窗并说明原因，缓存完成后自动弹出系统分享面板。

## 多媒体库随库 SQLite DB 与 SMB 配置同步

- **多媒体库支持（`MediaLibraryHub`）：** 支持同时挂载主本地目录、额外本地硬盘/SAF 目录以及多个 SMB/NAS 共享。可任选一个可写库（本地或 SMB）作为新下载的默认落盘目标，所有已启用媒体库共同汇总到观看页与媒体库页（本地离线副本排在 SMB 之前）。
- **随媒体库存储的便携 SQLite 索引 DB（`.myanime_index.db`）：** 每个媒体库都在自身根目录保存规范化的 SQLite 3 数据库（含 `library_meta`、`media_entries`、带 `ON DELETE CASCADE` 外键的 `media_subtitles`、`file_fingerprints` 表以及 `(anime_id, is_extra, episode)`、`release_key`、`task_id` 索引）。实时 SQLite 事务始终在本机工作镜像（`<ApplicationSupportDirectory>/myapps_downloads/index_cache/index_<id>.db`，`PRAGMA journal_mode = DELETE`，提交后立即关闭连接）上执行，再通过 `DownloadFilesystem.writeSidecarBytes` 原子同步单文件快照到 `<LibraryRoot>/.myanime_index.db`，确保 SMB 共享与 Android SAF 绝不会遭遇 SQLite 锁或 WAL/SHM 损坏。
  - **旧版 JSON 自动迁移为 SQLite：** 挂载或刷新任一含旧版 `<LibraryRoot>/.myanime_index.json`（或本机 `index_<id>.json`）的媒体库时，自动将全部条目、字幕、增量指纹与续播元数据导入 SQLite、写入 `.myanime_index.db`，并仅在 `.db` 确认写盘成功后清理旧版 `.json`。多设备滚动升级期间若旧版设备写入了更新的 `.myanime_index.json`，也会自动合并进 `.myanime_index.db`。
  - 另一台设备挂载同一 SMB 共享时，只需读取一次 `.myanime_index.db` 即可秒级识别全部已整理剧集，无需重扫文件夹。
  - 增量扫描对比 `(relativePath, sizeBytes, modifiedAtMs)` 指纹，直接跳过未变更文件，仅对新增或变更视频执行配对。
  - 只读 NAS 共享将旧版 `.myanime_index.json` 自动迁移到本机 SQLite 镜像缓存，绝不尝试向只读根目录写入或删除。
- **SMB 配置同步（`media_sources.json`）：** 在 `lib/app/data_modules.dart` 中注册为可选的第 5 个无冲突 LWW 同步模块（仅在添加 SMB 媒体库时创建）。只同步非敏感共享定义（`host`、`port`、`share`、`basePath`、`username`、`domain`、`layout`、`readOnly`）；SMB 密码仅保存在本机 `downloads_config.json`，任务、本地路径、会话、随库 DB 与媒体文件均不参与同步、备份或 ZIP 导出。
