# Three-Way Merge Engine

This document details the generic per-record three-way merge algorithm (`mergeRecords<T>`, implemented in `packages/myapps_data` and re-exported by `lib/shared/services/sync_merge.dart`) and MyAnime!!!!!'s domain wrapper `mergeAnimeData()`. It powers step 4 of the WebDAV synchronization flow in [`../sync.md`](../sync.md). (Local duplicate merging in [`../features/duplicate-detection.md`](../features/duplicate-detection.md) is a separate one-time operation combining distinct record UUIDs.)

## Types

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

`RecordConflict<T>` captures a single record ID modified incompatibly on both sides since the base snapshot. `RecordMergeResult<T>` holds the cleanly merged records alongside any unresolved conflicts.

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

The engine is type-agnostic, parameterized by `getId`, UTC `getModifiedAt`, `getDisplayName`, and an optional canonical `serialize` callback for identical-content conflict suppression.

### Algorithm

1. Index `local`, `remote`, and `base` (nullable on first sync) into `id -> record` maps.
2. Take the union `allIds` of all keys across the three maps.
3. For each ID, inspect `l` (`local`), `r` (`remote`), and `b` (`base`):
   - **Present on both sides (`l != null && r != null`)**:
     - **With a base record (`b != null`)**:
       - `localChanged = getModifiedAt(l).isAfter(getModifiedAt(b))` and `remoteChanged = getModifiedAt(r).isAfter(getModifiedAt(b))`.
       - **Both changed**:
         - *Identical-content conflict suppression*: If `serialize != null && serialize(l) == serialize(r)`, keep `l` without raising a conflict (handles stale bases from interrupted uploads where both copies hold identical data).
         - Else if `autoResolve == true`, pick the record with the later `modifiedAt` (Note: MyAnime!!!!! always passes `autoResolve: false` at every call site).
         - Else emit a `RecordConflict<T>`.
       - **Only local changed**: Keep `l`.
       - **Only remote changed**: Keep `r`.
       - **Neither changed**: Keep `l`.
     - **Without a base record (`b == null`)**: First sync or independent creation with matching ID; keep whichever side has the later `modifiedAt`.
   - **Present locally only (`l != null && r == null`)**:
     - **In `base`**: Deleted remotely. If `l` changed since `b`, the local edit wins over deletion and `l` is kept; otherwise the remote deletion is honored and the record is dropped.
     - **Not in `base`**: Newly added locally; keep `l`.
   - **Present remotely only (`l == null && r != null`)**:
     - **In `base`**: Deleted locally. Kept only if `r` changed since `b`; otherwise dropped.
     - **Not in `base`**: Newly added remotely; keep `r`.
   - **Absent on both sides (`l == null && r == null`)**: Deleted on both sides; omit.
4. Return `RecordMergeResult(merged: merged, conflicts: conflicts)`.

### Deletion semantics

`mergeRecords<T>` uses **absence relative to `.sync_base/`** rather than persistent tombstones:
- Presence in `base` + absence on one side = deletion by that side.
- A concurrent edit on the surviving side always takes precedence over deletion so user work is never lost silently in a delete/edit race.
- Absence from `base` means the record is newly created and is always merged additively.

## `mergeAnimeData()` — the anime-specific wrapper

```dart
AnimeMergeResult mergeAnimeData(
  String localJson,
  String remoteJson,
  String? baseJson, {
  bool autoResolve = false,
})
```

1. Parses `localJson`, `remoteJson`, and optional `baseJson` via `AnimeData.fromJson`.
2. Invokes `mergeRecords<Anime>()` with `id`, `modifiedAt`, `displayTitle`, and `serialize: (a) => jsonEncode(a.toJson())`.
3. Passes every merged record through `withPreservedUnknownJson([localCopy, remoteCopy])` so `extraJson` fields written by newer app versions survive on both sides (see [`../data-formats.md`](../data-formats.md)).
4. Unions top-level `AnimeData.extraJson` across local and remote documents.
5. Returns `AnimeMergeResult { merged, conflicts, extraJson }`, whose `buildResolved(Map<String, Anime> resolutions)` helper combines user-chosen conflict resolutions (also preserving `extraJson` from both conflicting copies) with `merged` for final upload under `.lock`.

See [`../examples/sync-walkthrough.md`](../examples/sync-walkthrough.md) for a step-by-step JSON walkthrough.
