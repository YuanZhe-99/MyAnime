# lib/features/downloads/views/download_settings_page.dart

下载与整理设置子页，用于配置保存目录（桌面文件夹选择器、macOS 书签、Android SAF）、可配置目录整理模板（`年份/季度/番剧/集数` 及实时路径预览）、本机/远程 `aria2` RPC 连接、并发数与暂存清理。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadSettingsPage` | 组件 | A | 可嵌入双栏或独立推入的下载与整理设置页（store 构建与 iOS 隐藏）。 |
| `_DownloadSettingsPageState._pickFolder` | 方法 | B | 调用平台目录选择器并持久化所选根目录。 |
| `_DownloadSettingsPageState._testAndSaveRemoteRpc` | 方法 | B | 测试远程 aria2 JSON-RPC 连通性后再保存本机配置。 |
| `_DownloadSettingsPageState._runMaintenance` | 方法 | B | 清理残留暂存目录并移除失效的本地库索引。 |
