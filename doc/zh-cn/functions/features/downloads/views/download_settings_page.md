# lib/features/downloads/views/download_settings_page.dart

下载与整理设置子页，用于配置保存目录（桌面文件夹选择器、macOS 书签、Android SAF）、可配置目录整理模板（`年份/季度/番剧/集数` 及实时路径预览）、本机/远程 `aria2` RPC 连接、并发数与暂存清理。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadSettingsPage` | 组件 | A | 可嵌入双栏或独立推入的下载与整理设置页（store 构建与 iOS 隐藏）。 |
| `_DownloadSettingsPageState._pickFolder` | 方法 | B | 调用平台目录选择器并持久化所选根目录。 |
| `_DownloadSettingsPageState._testAndSaveRemoteRpc` | 方法 | B | 测试远程 aria2 JSON-RPC 连通性后再保存本机配置。 |
| `_DownloadSettingsPageState._runMaintenance` | 方法 | B | 清理残留暂存目录并移除失效的本地库索引。 |
| `_DownloadSettingsPageState._buildDesktopAria2Guide` | 方法 | B | 在 Windows/macOS 未检测到本机 `aria2c` 时渲染安装引导卡片，同时提供程序内部独立安装（`myapps_downloads/bin`）与 `winget` / `brew`、GitHub 下载入口。 |
| `_DownloadSettingsPageState._installAppPrivateAria2` / `_removeAppPrivateAria2` / `_installAria2ViaWinget` | 方法 | B | 触发程序内部独立 `aria2c` 的下载/移除或 Windows `winget` 直接安装并提示结果。 |
| `_DownloadSettingsPageState._copyAria2Command` | 方法 | B | 将当前系统对应的 `winget` 或 `brew` 安装命令复制到剪贴板。 |
| `_DownloadSettingsPageState._openAria2DownloadPage` | 方法 | B | 在外部浏览器中打开 `motrixapp/aria2` GitHub Releases 下载页。 |
