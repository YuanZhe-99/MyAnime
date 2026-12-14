# lib/features/downloads/models/library_transfer_task.dart

驻留内存的后台库间传输任务模型（`LibraryTransferTask` 与 `LibraryTransferStatus`），用于追踪将媒体库剧集（视频及外挂字幕）从一个已挂载媒体库（例如 `Local`）复制或移动到另一个可写媒体库（例如 SMB 共享）的实时进度。不写入 WebDAV 同步模块或备份包。见 [`../../../../features/downloads.md`](../../../../features/downloads.md)。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `LibraryTransferStatus` | 枚举 | B | 后台库间复制/移动任务的生命周期状态（`queued`、`transferring`、`completed`、`failed`、`canceled`）。 |
| `LibraryTransferTask` | 类 | A | 不可变传输任务对象，记录源条目、源/目标媒体库、是否移动、实时字节进度、速率与错误信息。 |
| `LibraryTransferTask.progress` / `isActive` / `isTerminal` / `displayLabel` | getter | B | 计算 UI 进度比例（`0.0..1.0` 或 null）、活跃/终态判断及紧凑显示标题。 |
| `LibraryTransferTask.copyWith` | 方法 | B | 在进度更新和状态流转时返回不可变副本。 |
