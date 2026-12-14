# lib/features/downloads/services/media_sources_merge.dart

`media_sources.json` 的无冲突三方合并，复用 `mergeKeyedSet`（按每个 SMB 来源 ID 比较 UTC `updatedAt` 实行 LWW，相对基线的删除保持删除）。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `encodeMediaSources` | 函数 | B | 按与 `MediaSourcesStore` 字节一致的缩进格式编码 `SyncedMediaSourcesData`。 |
| `mergeMediaSources` | 函数 | A | 按 ID 无冲突 LWW 合并并保留未知 JSON 字段。 |
| `mergeMediaSourcesJson` | 函数 | A | 注册到 `lib/app/data_modules.dart` 的原始 JSON 合并入口。 |
