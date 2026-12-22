# lib/features/downloads/services/android_smb_filesystem.dart

基于 Android Kotlin `SmbManager.kt`（`smbj` SMB2/SMB3）与 `SmbStreamServer.kt`（供 `media_kit` 使用的 `127.0.0.1` 回环 HTTP Range 流）的 `DownloadFilesystem` 实现。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `AndroidSmbFilesystem.tryLockIndex` | 方法 | A | 发布媒体库快照前通过 `DownloadsChannel` 和 `SmbManager` 独占创建 SMB 锁文件并写入可选 JSON 租约元数据。 |
| `AndroidSmbFilesystem.indexLockModifiedAt` | 方法 | A | 通过 `smbSidecarModifiedAt` 查询 SMB 上 `.myanime_index.lock` 的 UTC 修改时间，用于安全过期回收旧版空锁。 |
| `AndroidSmbFilesystem` | class | A | 基于 Android `smbj` 实现 `DownloadFilesystem`（`listFilesRecursive`、供 `.myanime_index.db` 与旧版迁移使用的二进制/文本侧车读写删、支持 256 KB 分块流式进度与取消的 `importLocalFile`——上传前清理残留 `.importing` 临时文件、写入隐藏 `.<name>.<ts>.importing` 临时文件后重命名并校验远端 `endOfFile` 才删除 `localSourcePath`——与 `copyOut`、`moveFile`、`deleteFile`）。 |
| `AndroidSmbFilesystem.testConnection` | 方法 | B | 验证 SMB 共享认证与子目录连通性。 |
| `AndroidSmbFilesystem.registerStream` | 方法 | A | 获取流式播放 SMB 视频的临时回环 HTTP Range 地址。 |
