# lib/features/downloads/services/media_sources_merge.dart

Conflict-free three-way merge for `media_sources.json` reusing `mergeKeyedSet` (LWW by UTC `updatedAt` per SMB source id, keeping deletions against base deleted).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `encodeMediaSources` | function | B | Pretty-print `SyncedMediaSourcesData` identically to `MediaSourcesStore`. |
| `mergeMediaSources` | function | A | Conflict-free per-id LWW merge preserving unknown JSON fields. |
| `mergeMediaSourcesJson` | function | A | Raw-JSON entry point registered in `lib/app/data_modules.dart`. |
