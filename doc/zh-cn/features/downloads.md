# 下载、多媒体库与自动整理

MyAnime!!!!! 提供本机剧集下载、两阶段目录结构自动整理、自动挂载外挂字幕的离线播放、本地／SAF／SMB 多媒体库统一管理，以及手动拷入视频的增量匹配整理。纯 Dart 核心引擎位于 `packages/myapps_downloads`（`MyApps-Downloads`），平台桥接、后台库间传输队列与界面位于 `lib/features/downloads/`（模块索引见 [`../functions/INDEX.md`](../functions/INDEX.md)）。

## 平台与构建风味范围

| 平台／构建风味 | 支持状态 | 实现说明 |
|---|---|---|
| **Windows（`full`）** | 支持 | 原生目录选择器与带认证的 UNC SMB 共享（`SmbConnector`）。自动发现 `aria2c.exe`（应用私有 `myapps_downloads/bin/`、WinGet、Scoop、Chocolatey、`PATH` 或自定义路径），并提供经 SHA-256 校验的一键应用私有安装（`DesktopAria2Installer`）或 `winget install aria2.aria2`。x64 使用内置 `media_kit` 播放；ARM64 调用系统默认媒体播放器打开本地／SMB 视频。 |
| **macOS（`full`）** | 支持 | App Sandbox 安全作用域目录书签（`AppDelegate.swift`）与 `NetFS` SMB 挂载。自动发现沙盒内应用私有 `myapps_downloads/bin/aria2c`、Homebrew／`PATH` 或自定义路径，提供一键沙盒内私有安装与 `brew install aria2` 指引。 |
| **Android（`full`）** | 支持 | 通过 `tool/build_android_aria2.sh` 直接内嵌 PIE、16 KB 页对齐的 `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`）并在运行时导出系统 CA 证书包（`android_cacerts.pem`）；支持持久化 SAF 目录树、`smbj` SMB2/SMB3 共享、本地回环 HTTP Range 流服务（`SafStreamServer` / `SmbStreamServer`）与 `DownloadForegroundService`。 |
| **iOS（`full` 与 `store`）** | 未启用 | `DownloadCapability.isSupported` 返回 `false`，不包含下载界面或二进制文件。 |
| **所有 `store` 构建** | 排除 | 运行期由 `AppFlavor.isFull` 屏蔽，打包期由 `android/app/build.gradle.kts` 剔除 `**/libaria2c.so` 并经 CI `tool/check_store_no_aria2.sh` 强制校验。 |

## 两阶段暂存与可配置目录模板

活跃下载绝不把半成品 `.aria2` 或 `.part` 文件写进正式媒体库：

1. **私有暂存区**：下载期间全部写入 `<ApplicationSupportDirectory>/myapps_downloads/staging/<taskId>/`。
2. **校验落盘与 SMB 本地优先路由**：下载完成后，`DownloadManager` 自动剔除控制与预告文件（`.aria2`、`.part`、`.importing`、`.torrent`、`PV`、`NCOP`、`NCED`），配对同目录外挂字幕（`.ass`、`.ssa`、`.srt`、`.vtt`、`.sub`），通过隐藏临时文件 `.<name>.<ts>.importing` 写入目标库，二次核验目标字节长度并等待索引入库回调（`onEntryOrganized`）成功后才清理对应暂存文件。当默认下载目标设为 **SMB** 共享时，成品始终先落盘本机 `local_default` 媒体库（确保立即可离线播放），随后自动入队校验后删除本机源文件的后台 SMB 移动任务（`deleteSourceAfterCopy: true`）。

在**设置 › 下载与本地整理**中可实时预览并配置目录层级（无首播日期回退至 `Unsorted`，自动过滤系统非法字符与 Windows 保留设备名）：

| 配置项 | 可选值 | 示例 |
|---|---|---|
| `quarterFormat` | `yearSlashQ`、`yearQ`、`yearSlashMonth`、`none` | `2026/Q1`、`2026Q1`、`2026/01` 或省略层级 |
| `episodeLayout` | `episodeFolder`、`flatPrefixed`、`flatOriginal` | `E03/[Sub] Ep03.mkv`、`E03 - [Sub] Ep03.mkv` 或 `[Sub] Ep03.mkv` |
| `includeSeasonSubfolder` | `true` / `false` | 为多季作品增加 `Season 2` 子目录 |

## 下载引擎与崩溃恢复

- **托管本地 `aria2c`**：按需惰性启动，严格绑定 `127.0.0.1` 随机端口、单次会话随机 RPC 密钥与持久化 `aria2.session`。支持全局下载／上传限速、BT 做种时长／分享率预设、单任务节点上限，以及一键更新开源 Tracker 列表（`ngosang/trackerslist`，经 `aria2.changeGlobalOption` 热生效）。
- **远程 `aria2` JSON-RPC**：连接用户自建的电脑或 NAS `aria2` 服务端（凭据仅存本机 `downloads_config.json`）。
- **HTTP(S) 断点续传**：纯 Dart `HttpDownloadBackend` 严格校验 `Content-Range` 与总长度，并在存在校验器（暂存区 `*.validator.part`）时附带 `If-Range` 请求剩余区间。
- **磁力 `followedBy` 追踪与重启对账**：自动将磁力元数据 GID 衔接至真实载荷 GID，并在启动或回到前台时与持久队列对账恢复。若重试（`resume()`）或对账时发现暂存区已有完整媒体文件，直接重新执行整理入库而不重复下载覆盖；`cleanupOrphanStaging()` 保留 `failed` 任务暂存目录及在途传输缓存目录。

## 管理子页面与外部文件增量匹配

**管理**页顶栏提供**下载任务**（`/downloads`，支持仅清理已完成列表项而不删视频文件的一键**清除已完成**）与**媒体库与整理**（`/media-library`，番剧分组默认折叠，支持按**名称**、**最新添加**或本机持久化的拖动**自定义顺序**排列）两个独立子页面，统一以醒目的本地化「第几季 第几集」标题（`media_display_label.dart`）搭配下方小字原始文件名展示：

- **增量扫描与自动匹配（`matchLocalMediaFiles`）**：比对 `(relativePath, sizeBytes, modifiedAtMs)` 指纹跳过未变动文件，剥离文件名噪点（`1080p`、`HEVC`、CRC32、字幕组标签），结合片库标题、日文名、外部别名、季序号与资源集数偏移打分并自动配对外挂字幕，展示置信度（`已匹配`、`待确认`、`未匹配`）与行内手动修正后，由用户选择**整理并移动**或**原地关联入库**。

## 离线播放、外挂字幕与后台库间传输

- **离线与 SMB 播放**：已入库剧集在观看页（`ResourcePicker`）集数网格上显示标记并置顶展示**本地就绪 / SMB** 卡片。播放前由 `buildPlayableMediaSource` 刷新同目录外挂字幕；同步续播点在 `playback_progress.json` 中使用无路径 `local://` 标识，并与各库 `.myanime_index.db` 内的随库续播元数据按最新 `updatedAt` 自动合并。
- **后台库间复制与移动**：支持在任意在线可写媒体库之间单集或整番复制／移动视频及外挂字幕（持久化于本机 `library_transfers.json`，在媒体库与下载任务顶部的可折叠 `LibraryTransferTray` 实时展示进度，并保持 Android 前台服务运行）。异常中断的任务重启后标记为 `failed` 等待一键**重试**（自动重连离线 SMB 并携带最新续播位置）。目标写入前会清理残留 `.importing` 文件以及经只读远端索引探测确认未入库的 `pendingTargetPaths` 半成品（绝不触碰其他设备已入库的文件），并仅在核验目标字节长度与索引落盘全部成功后才删除移动源文件。
- **虚拟文件系统分享／导出进度**：分享或导出 Android SAF／SMB 条目时，先弹出带实时速率与取消按钮的缓存进度框，完成后再拉起系统分享面板。

## 多媒体库随库 SQLite 数据库、索引锁自愈与无密码 SMB 同步

- **随库 `.myanime_index.db`**：`MediaLibraryHub` 在每个媒体库根目录维护单文件规范化 SQLite 3 数据库 `<LibraryRoot>/.myanime_index.db`（`library_meta` 含 `uuid` 与 `revision`、`media_entries`、级联删除 `media_subtitles`、`file_fingerprints`）。实时 SQLite 事务在按根目录哈希隔离的本机工作镜像（`index_cache/`，`PRAGMA journal_mode = DELETE`）上执行，再以单文件字节流原子同步至目标库，彻底规避 NAS 与 SAF 上的 SQLite WAL/SHM 锁损坏，且另一台设备挂载同一 SMB 共享时一次读取即可免扫描识别全库。旧版 `.myanime_index.json` 在挂载或刷新时自动迁移为 `.db`（只读共享自动降级至本机镜像）。
- **索引写入锁（`.myanime_index.lock`）与安全删除**：本地与 SMB 写入端通过带 JSON 租约元数据（`token` + UTC `createdAt`，60 秒 TTL）的 `.myanime_index.lock` 协调并发，写前重读合并最新索引并在发布 `.myanime_index.db` 前再次核对锁归属，释放时校验 `token` 且最多重试删除 3 次。超过 60 秒 TTL 的残留锁（含通过 `indexLockModifiedAt` 识别的旧版 0 字节空锁，并防御时间偏快的 NAS 时钟偏差）经短暂抖动复核后自动回收。`MediaLibraryHub.deleteEntry()` 先持久化 `.myanime_index.db` 成功后再删除实体视频与字幕文件，若索引落盘失败则回滚内存状态并透出 `LibraryIndexDb.lastSaveError`。
- **无密码 SMB 配置同步（`media_sources.json`）**：作为可选第五个模块注册于 `lib/app/data_modules.dart`，按无冲突后写者胜同步不含密码的 SMB 共享定义（`host`、`port`、`share`、`basePath`、`username`、`domain`、`layout`、`readOnly`）；SMB 密码、下载队列、本机路径与 `.myanime_index.db` 严格留在本机。
