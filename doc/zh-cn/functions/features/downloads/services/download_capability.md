# lib/features/downloads/services/download_capability.dart

第二阶段下载与本地媒体整理的平台及构建风味门控。见 [`../../../../features/downloads.md`](../../../../features/downloads.md)。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadCapability.isSupported` | 静态 getter | A | 仅在 Windows、macOS 与 Android 的 `full` 构建返回 `true`；在 `store` 构建、Web 与 iOS 返回 `false`。 |
| `DownloadCapability.supportsLocalAria2Process` | 静态 getter | B | 报告是否允许启动本机 `aria2c` 子进程。 |
| `DownloadCapability.usesAndroidSaf` | 静态 getter | B | 报告目录选择是否使用 Android SAF（`ACTION_OPEN_DOCUMENT_TREE`）。 |
| `DownloadCapability.usesMacOsBookmarks` | 静态 getter | B | 报告目录持久化是否使用 macOS 安全作用域书签。 |
