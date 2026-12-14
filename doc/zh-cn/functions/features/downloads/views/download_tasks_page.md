# lib/features/downloads/views/download_tasks_page.dart

归属于「管理」大模块的独立下载任务子页面（`/downloads`，受 `DownloadCapability.isSupported` 门控）。展示实时汇总速率、任务暂停/继续/重试/取消/播放/移除操作、手动添加磁力/直链弹窗，以及顶栏直跳 `MediaLibraryPage` 与 `DownloadSettingsPage` 的入口。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadTasksPage` | 组件 | A | 独立的下载任务队列子页（store 构建与 iOS 不可用）。 |
| `_DownloadTasksPageState._showAddManualDialog` | 方法 | B | 打开自包含的 `_AddManualDownloadDialog` 手动添加磁力或 HTTP(S) 任务。 |
| `_DownloadTasksPageState._buildTaskCard` | 方法 | B | 渲染单条任务下载进度或实时暂存至 SMB/目标库的上传进度条、目标库标记、速率/节点及暂停/继续/重试/取消/播放/移除按钮。 |
