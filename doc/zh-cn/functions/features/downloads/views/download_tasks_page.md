# lib/features/downloads/views/download_tasks_page.dart

归属于「管理」大模块的独立下载任务子页面（`/downloads`，受 `DownloadCapability.isSupported` 门控）。顶部展示共享的可折叠 `LibraryTransferTray`（即使下载列表为空也会保留进行中/失败的 SMB 传输记录以便重试），顶栏标题合并显示活跃下载与传输数量；同时提供实时汇总速率、一键「清除已完成」操作栏（仅清理已完成列表记录、不删媒体文件）、番剧+季集主标题与下方小字原始文件名、任务暂停/继续/重试/取消/播放/移除操作、手动添加磁力/直链弹窗，以及顶栏直跳 `MediaLibraryPage` 与 `DownloadSettingsPage` 的入口。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DownloadTasksPage` | 组件 | A | 独立的下载任务队列子页（store 构建与 iOS 不可用）。 |
| `_DownloadTasksPageState._clearCompletedTasks` | 方法 | B | 一键清除所有已完成任务记录（保留媒体文件）并显示提示条确认。 |
| `_DownloadTasksPageState._showAddManualDialog` | 方法 | B | 打开自包含的 `_AddManualDownloadDialog` 手动添加磁力或 HTTP(S) 任务。 |
| `_DownloadTasksPageState._buildTaskCard` | 方法 | B | 渲染单条任务的番剧季集主标题、小字原始文件名、下载进度或实时暂存至 SMB/目标库的上传进度条、目标库标记、速率/节点及暂停/继续/重试/取消/播放/移除按钮。 |
