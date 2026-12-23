# 三方合并引擎

本文档剖析通用逐记录三方合并引擎（`mergeRecords<T>`，实现位于 `packages/myapps_data`，由 `lib/shared/services/sync_merge.dart` 重导出）以及 MyAnime!!!!! 的番剧合并封装函数 `mergeAnimeData()`。它是 [`../sync.md`](../sync.md) 第 4 步的核心算法。（[`../features/duplicate-detection.md`](../features/duplicate-detection.md) 中的本地重复项合并则是将两条不同 UUID 记录合二为一的单次本地操作，与本引擎相互独立。）

## 核心类型

```dart
class RecordConflict<T> {
  final String id;
  final T localRecord;
  final T remoteRecord;
  final String displayName;
}

class RecordMergeResult<T> {
  final List<T> merged;
  final List<RecordConflict<T>> conflicts;
}
```

`RecordConflict<T>` 表示某个记录 ID 在基线快照之后被本地与远端同时做了不兼容修改；`RecordMergeResult<T>` 汇总已无冲突合并的记录列表与待用户裁决的冲突列表。

## `mergeRecords<T>()`

```dart
RecordMergeResult<T> mergeRecords<T>({
  required List<T> local,
  required List<T> remote,
  required List<T>? base,
  required String Function(T) getId,
  required DateTime Function(T) getModifiedAt,
  required String Function(T) getDisplayName,
  bool autoResolve = false,
  String Function(T)? serialize,
})
```

该引擎与具体领域模型解耦，通过访问器函数 `getId`、UTC `getModifiedAt`、`getDisplayName` 以及可选的规范化序列化回调 `serialize`（仅用于同内容冲突抑制）驱动。

### 算法步骤

1. 将 `local`、`remote` 与 `base`（首次同步时可为 `null`）分别建立 `id -> record` 哈希表。
2. 取三张表中全部 ID 的并集 `allIds`。
3. 对每个 ID 取出 `l`（本地）、`r`（远端）与 `b`（基线）并按分支判定：
   - **双端均存在（`l != null && r != null`）**：
     - **存在基线记录（`b != null`）**：
       - 计算 `localChanged = getModifiedAt(l).isAfter(getModifiedAt(b))` 与 `remoteChanged = getModifiedAt(r).isAfter(getModifiedAt(b))`。
       - **双端均变更**：
         - *同内容冲突抑制*：若提供了 `serialize` 且 `serialize(l) == serialize(r)`，即便两侧各自推进了 `modifiedAt` 也直接保留 `l` 而不报错（消除因先前上传中断遗留旧基线但实际数据完全一致时的假冲突）。
         - 否则若 `autoResolve == true`，取 `modifiedAt` 较晚的一侧（注：MyAnime!!!!! 在所有调用点均固定传入 `autoResolve: false`）。
         - 否则生成一条 `RecordConflict<T>` 交由调用方解决。
       - **仅本地变更**：保留 `l`。
       - **仅远端变更**：保留 `r`。
       - **双端均未变更**：保留 `l`。
     - **不存在基线记录（`b == null`）**：首次同步或双端独立创建了同 ID 记录，取 `modifiedAt` 较晚的一侧。
   - **仅本地存在（`l != null && r == null`）**：
     - **基线中存在**：说明远端已删除。若 `l` 自基线之后发生过修改，则保留本地编辑（编辑优先于并发删除）；否则尊重远端删除，丢弃该记录。
     - **基线中不存在**：说明是本地新增记录，无条件保留 `l`。
   - **仅远端存在（`l == null && r != null`）**：
     - **基线中存在**：说明本地已删除。仅当 `r` 自基线之后发生过修改时才保留 `r`，否则尊重本地删除将其丢弃。
     - **基线中不存在**：说明是远端新增记录，无条件保留 `r`。
   - **双端均不存在（`l == null && r == null`）**：双端均已删除，不进入结果集。
4. 返回 `RecordMergeResult(merged: merged, conflicts: conflicts)`。

### 删除语义

`mergeRecords<T>` 不依赖显式墓碑记录，而是完全通过**相对于 `.sync_base/` 基线快照的缺席**推断删除：
- 基线中存在、某一侧消失 = 该侧执行了删除。
- 若存活一侧在基线之后还有新编辑，编辑始终优先于删除，确保用户修改不会在删除竞态中静默丢失。
- 基线中从未出现过的记录一律视为新增并做并集保留。

## `mergeAnimeData()` —— 番剧领域包装层

```dart
AnimeMergeResult mergeAnimeData(
  String localJson,
  String remoteJson,
  String? baseJson, {
  bool autoResolve = false,
})
```

1. 调用 `AnimeData.fromJson` 解析 `localJson`、`remoteJson` 与可选的 `baseJson`。
2. 以 `id`、`modifiedAt`、`displayTitle` 及 `serialize: (a) => jsonEncode(a.toJson())` 调用 `mergeRecords<Anime>()`。
3. 对每条已合并记录执行 `withPreservedUnknownJson([localCopy, remoteCopy])`，使高版本客户端写入的未知 `extraJson` 字段在合并后无损保留（见 [`../data-formats.md`](../data-formats.md)）。
4. 对顶层 `AnimeData.extraJson` 同样合并本地与远端未知字段。
5. 返回 `AnimeMergeResult { merged, conflicts, extraJson }`；待用户逐条裁决完冲突后，通过其 `buildResolved(Map<String, Anime> resolutions)` 方法将裁决结果（同样保留冲突双方的 `extraJson`）与 `merged` 拼成完整 `AnimeData`，在 `.lock` 保护下上传。

结合具体 JSON 的完整流程推演见 [`../examples/sync-walkthrough.md`](../examples/sync-walkthrough.md)。
