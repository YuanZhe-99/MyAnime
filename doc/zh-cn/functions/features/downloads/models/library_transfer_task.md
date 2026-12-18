# lib/features/downloads/models/library_transfer_task.dart

后台库间传输任务模型（`LibraryTransferTask`、`LibraryTransferStatus`）及本机原子存储（`LibraryTransferStore`），用于追踪将媒体库剧集（视频及外挂字幕）从一个已挂载媒体库（例如 `Local`）复制或移动到另一个可写媒体库（例如 SMB 共享）的实时进度。未完成与失败任务严格持久化于本机 `library_transfers.json`，不写入 WebDAV 同步模块或备份包。见 [`../../../../features/downloads.md`](../../../../features/downloads.md)。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `LibraryTransferStatus` | 枚举 | B | 后台库间复制/移动任务的生命周期状态（`queued`、`transferring`、`completed`、`failed`、`canceled`）。 |
| `LibraryTransferTask` | 类 | A | 不可变传输任务对象，记录源条目、源/目标媒体库、是否移动、实时字节进度、速率、错误信息及用于残留清理的未入库 `pendingTargetPaths`。 |
| `LibraryTransferTask.progress` / `isActive` / `isTerminal` / `displayLabel` | getter | B | 计算 UI 进度比例（`0.0..1.0` 或 null）、活跃/终态判断及紧凑显示标题。 |
| `LibraryTransferTask.copyWith` | 方法 | B | 在进度更新和状态流转时返回不可变副本。 |
| `LibraryTransferTask.toJson` / `fromJson` | 方法 | B | 按 UTC 时间戳序列化/反序列化传输任务与 `pendingTargetPaths`，省略临时速率与已传字节计数。 |
| `LibraryTransferStore` | 类 | A | 在私有下载状态目录下以带缩进 JSON 原子读写 `library_transfers.json`（仅保留活跃与失败行）；规范错误常量 `interruptedLibraryTransferError` 与 `offlineLibraryTransferError` 标识重启中断与目标离线失败。 |
