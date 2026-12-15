# lib/features/downloads/services/android_saf_filesystem.dart

Android MethodChannel 桥接（`AndroidDownloadsBridge`）及基于持久化 SAF `content://` 目录树的 `DownloadFilesystem` 实现（`AndroidSafFilesystem`，通道 `com.yuanzhe.my_anime/downloads`）。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `AndroidDownloadsBridge.pickDirectory` | 静态方法 | A | 启动 `ACTION_OPEN_DOCUMENT_TREE`（默认提示 `Movies/`）并持久化读写权限。 |
| `AndroidDownloadsBridge.hasPersistedPermission` | 静态方法 | B | 检查持久化的 SAF 读写授权是否仍有效。 |
| `AndroidDownloadsBridge.getNativeAria2Path` | 静态方法 | B | 查询 full 构建的 `nativeLibraryDir/libaria2c.so`（store 构建恒为 null）。 |
| `AndroidDownloadsBridge.registerTransferProgress` / `unregisterTransferProgress` / `cancelTransfer` | 静态方法 | A | 将 Kotlin 端 `onTransferProgress` 字节进度路由至 Dart 回调，并支持即时取消进行中的 SAF/SMB 传输。 |
| `AndroidDownloadsBridge.updateForegroundService` | 静态方法 | B | 按活动下载/库间传输任务启停或更新 `DownloadForegroundService`（`dataSync`），支持自定义通知标题。 |
| `AndroidDownloadsBridge.registerStream` | 静态方法 | A | 向 Kotlin `SafStreamServer` 注册 SAF 视频，获取本机回环 HTTP Range 播放地址。 |
| `AndroidSafFilesystem` | class | A | 基于 SAF 实现 `DownloadFilesystem`（`listFilesRecursive`、供 `.myanime_index.db` 与旧版迁移使用的二进制/文本侧车读写删、支持进度与取消的 `importLocalFile` 与 `copyOut`、`moveFile`、`deleteFile`）。 |
