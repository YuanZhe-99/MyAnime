# lib/features/downloads/services/media_sources_store.dart

`AnimeStorage.getAppDir()` 下 `media_sources.json` 的原子持久化存储，仅在用户配置 SMB 媒体库时创建，并在写入后通知 `AutoSyncService.instance.notifySaved()`。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `MediaSourcesStore.load` | 静态方法 | B | 读取同步的 SMB 配置（文件不存在时返回空集合）。 |
| `MediaSourcesStore.save` | 静态方法 | A | 通过 `atomicWriteString` 串行原子写入并触发自动同步。 |
| `MediaSourcesStore.upsert` / `remove` | 静态方法 | B | 按 ID 新增/更新或移除一条 SMB 配置。 |
