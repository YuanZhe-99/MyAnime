# lib/features/downloads/views/downloads_page.dart

薄兼容转发入口：`initialTab == 0` 委托至 `DownloadTasksPage`，`initialTab >= 1` 委托至 `MediaLibraryPage`。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadsPage` | 组件 | B | 将旧调用方转发到拆分后的 `DownloadTasksPage` 或 `MediaLibraryPage`。 |
