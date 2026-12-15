# lib/features/downloads/services/download_config.dart

严格本机化的下载配置模型（`DownloadSettings`）与原子 JSON 存储（`DownloadConfigStore`），存放于应用私有支持目录（`downloads_config.json`），完全排除在 WebDAV 同步、备份与 ZIP 导出之外。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadEngineMode` | enum | B | 在本机托管 `managedLocal` 与远程 `remoteRpc` 之间切换。 |
| `MediaLibrarySortMode` | enum | B | 控制 `MediaLibraryPage` 番剧分组排序方式：`title`（按名称）、`recent`（最新添加）或 `custom`（自定义顺序）。 |
| `DownloadSettings` | class | A | 保存目录路径 / SAF URI、macOS 书签、`LibraryLayoutConfig`、自动整理开关、引擎配置、并发上限、`librarySortMode` 与 `libraryCustomOrder`。 |
| `DownloadSettings.copyWith` | 方法 | B | 返回带显式清除标志的更新副本。 |
| `DownloadSettings.toJson` / `fromJson` | 方法 | B | 序列化与反序列化本机 JSON，未知字段安全回退默认值。 |
| `DownloadConfigStore` | class | B | 在私有状态目录内原子读写 `downloads_config.json`。 |
