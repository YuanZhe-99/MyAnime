# lib/features/downloads/models/synced_media_sources.dart

保存于 `media_sources.json` 的可同步非敏感 SMB 媒体库配置。仅包含共享地址、用户名、只读开关与整理规则；密码、本地目录路径与随库索引 DB 严格排除在外。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `SyncedSmbSource` | class | A | 不可变同步 SMB 配置，含 `toLibraryProfile`、`fromLibraryProfile`、`newerOf` 以及防御性剥离密码的 `toJson`/`fromJson`。 |
| `SyncedMediaSourcesData` | class | A | `media_sources.json` 顶层文档，按键名稳定排序并保留未知 `extraJson`。 |
