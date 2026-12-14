# lib/features/downloads/models/synced_media_sources.dart

Synced non-secret SMB media library profiles persisted in `media_sources.json`. Carries only share locations, usernames, read-only flags, and layout rules; passwords, local folder paths, and portable index DBs are strictly excluded.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `SyncedSmbSource` | class | A | Immutable synced SMB profile with `toLibraryProfile`, `fromLibraryProfile`, `newerOf`, and password-stripping `toJson`/`fromJson`. |
| `SyncedMediaSourcesData` | class | A | Top-level `media_sources.json` document with deterministic sorted keys and `extraJson` preservation. |
