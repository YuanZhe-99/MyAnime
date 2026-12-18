# lib/features/downloads/widgets/library_transfer_tray.dart

共享的可折叠后台传输收纳栏组件（`LibraryTransferTray`），同时在 `MediaLibraryPage` 与 `DownloadTasksPage` 顶部展示进行中、已完成、失败及已取消的库间复制/移动任务。见 [`../../../../features/downloads.md`](../../../../features/downloads.md)。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `LibraryTransferTray` | 组件 | A | 渲染可折叠传输进度卡片，展示实时进度、速率、本地化错误文案以及取消/重试/移除/清除已完成操作，并保留稳定的组件 key。 |
| `LibraryTransferTray.localizeError` | 静态方法 | B | 将规范化的持久化传输错误文案（已中断、目标离线、不可用）按当前语言本地化，同时保留附加诊断信息。 |
