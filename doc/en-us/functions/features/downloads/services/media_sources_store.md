# lib/features/downloads/services/media_sources_store.dart

Atomic local persistence for `media_sources.json` under `AnimeStorage.getAppDir()`, created only when the user configures an SMB media library and notifying `AutoSyncService.instance.notifySaved()`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MediaSourcesStore.load` | static method | B | Load synced SMB profiles (empty when absent). |
| `MediaSourcesStore.save` | static method | A | Serialized atomic write via `atomicWriteString` triggering auto-sync. |
| `MediaSourcesStore.upsert` / `remove` | static methods | B | Add/update or delete one SMB profile by id. |
