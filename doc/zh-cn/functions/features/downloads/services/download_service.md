# lib/features/downloads/services/download_service.dart

应用级单例（`MyAnimeDownloadService`），将 `myapps_downloads` 的 `DownloadManager` 桥接到各平台存储（Windows、macOS 书签、Android SAF）、惰性本机/远程 `aria2` 生命周期、Android 前台服务通知、手动复制扫描整理与离线播放。见 [`../../../../features/downloads.md`](../../../../features/downloads.md)。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `MyAnimeDownloadService._filesystemForEntry` | 方法 | A | 离线库返回空值，仅在没有多库管理器时使用默认文件系统。 |
| `MyAnimeDownloadService._executeLibraryTransfer` | 方法 | A | 清理未入库目标残留（通过只读远端索引探测确认）、刷新最新本地续播进度、追踪未入库 `pendingTargetPaths`、核对目标视频与字幕大小、验证索引写入并在删除源文件前再次检查取消状态和挂载身份；索引发布前失败或取消时立即尽力清理已上传文件。 |
| `MyAnimeDownloadService.handleOrganizedEntry` | 方法 | A | 将新整理条目写入对应媒体库索引；当已下载条目落盘 `local_default` 且默认目标为 SMB 时，自动入队持久化移动任务到 SMB（离线时直接记录可重试的 `failed` 任务）。 |
| `MyAnimeDownloadService.ensureInitialized` | 方法 | A | 初始化本机状态与暂存目录、恢复书签/SAF 权限、恢复持久化 `library_transfers.json`（中断中的任务标为 `failed`）、将 `DownloadManager` 绑定到本地媒体库（SMB 目标先落盘 `local_default`）、恢复中断任务并探测 aria2。 |
| `MyAnimeDownloadService.updateSettings` | 方法 | A | 持久化 `DownloadSettings` 并重新绑定文件系统、目录模板或 aria2 连接。 |
| `MyAnimeDownloadService.pickDownloadDirectory` / `resetDownloadDirectory` | 方法 | A | 通过原生选择器、macOS 书签或 Android SAF 选择或重置下载整理根目录。 |
| `MyAnimeDownloadService.hintFromAnime` / `candidateFromAnime` | 静态方法 | B | 将 `Anime` 记录投影为 `DownloadAnimeHint` 与 `AnimeMatchCandidate`。 |
| `MyAnimeDownloadService.enqueueRelease` / `enqueueManualUri` | 方法 | A | 按需惰性启动 aria2 并加入资源下载或手动磁力/HTTP 任务。 |
| `MyAnimeDownloadService.clearCompletedTasks` | 方法 | A | 一键批量清除下载列表中的全部已完成任务记录，不删除任何媒体文件或媒体库条目。 |
| `MyAnimeDownloadService.scanForLocalMedia` / `applyOrganizeProposals` | 方法 | A | 扫描下载目录或外部文件夹，自动配对手动复制的视频与字幕，执行整理移动或就地关联。 |
| `MyAnimeDownloadService.buildPlayableMediaSource` | 方法 | A | 刷新同目录外挂字幕并构建仅驻留内存的 `AnimeMediaSource`（直连路径或 Android SAF 回环流）。 |
| `MyAnimeDownloadService.logicalUrlFor` | 静态方法 | A | 生成不含路径的 `local://` 逻辑标识，避免本地路径泄露至同步的 `playback_progress.json`。 |
| `MyAnimeDownloadService.openLocalEntryInPlayer` | 方法 | A | 在 `AnimePlayerPage` 启动离线/SMB 播放（播放列表去重、同步与随库续播回调，Windows ARM64 直接调用系统播放器）。 |
| `MyAnimeDownloadService.enqueueLibraryTransfer` / `enqueueLibraryTransferBatch` / `cancelLibraryTransfer` / `retryLibraryTransfer` | 方法 | A | 管理持久化的后台串行库间复制/移动队列（含视频与外挂字幕、实时进度速率、Android 前台服务保活，以及重试时自动尝试重连离线 SMB）。 |
| `MyAnimeDownloadService.writableTargetLibraries` / `dismissLibraryTransfer` / `clearFinishedLibraryTransfers` | 方法 | B | 查询可写在线目标媒体库并清理共享传输收纳栏中的已结束任务（对失败/取消任务尽力删除未入库目标残留）。 |
| `MyAnimeDownloadService.requiresTempCopyToShare` / `prepareEntryForShare` / `revealOrShareEntry` | 方法 | A | 定位本地文件，或对 SMB/SAF 条目展示可取消的实时缓存进度弹窗后再调起系统分享。 |
| `MyAnimeDownloadService.setLibrarySortMode` / `setLibraryCustomOrder` | 方法 | B | 将本机 `MediaLibraryPage` 的排序方式与自定义番剧顺序持久化到 `downloads_config.json`，且无需重新挂载媒体库。 |
| `MyAnimeDownloadService.effectivePlaybackProgress` / `recordEntryPlaybackProgress` | 方法 | A | 按最新 `updatedAt` 合并 `playback_progress.json` 与便携 `.myanime_index.db` 续播点并持久化条目播放进度。 |
| `MyAnimeDownloadService.installAppPrivateAria2` / `removeAppPrivateAria2` / `installAria2ViaPackageManager` | 方法 | A | 在 `<ApplicationSupportDirectory>/myapps_downloads/bin/` 中安装或移除程序内部独立 `aria2c`，或在 Windows 上直接调用 `winget` 安装并重新连接。 |
| `MyAnimeDownloadService.onAppResumed` / `shutdown` | 方法 | B | 移动端回到前台时核对恢复任务，退出时保存会话并关闭本机 aria2。 |
