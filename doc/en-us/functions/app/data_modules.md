# lib/app/data_modules.dart

**The seam between this app and the shared `myapps_data` package**, and the single source of truth
for MyAnime's data files. Every hardcoded `anime_data.json` list and backup-module map the app used
to carry now reads from the registry declared here. Since 2.1.0 the registry holds five modules:
`anime_data.json`, then `recommendations.json` (the recommendation trash bins and related lists;
see [`../features/recommendations/services/recommendation_store.md`](../features/recommendations/services/recommendation_store.md)),
then `playback_progress.json` (resume points of in-app playback, 1.6.5; see
[`../features/anime/services/playback_progress_store.md`](../features/anime/services/playback_progress_store.md)),
then `profile.json` (the synced display name and avatar, 1.7.0; see
[`../features/profile/services/profile_store.md`](../features/profile/services/profile_store.md)),
and finally the optional `media_sources.json` (password-free SMB server profiles, 2.1.0; see
[`../features/downloads/services/media_sources_store.md`](../features/downloads/services/media_sources_store.md)).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| [`AnimeStorageAdapter`](#animestorageadapter) | class | A | Implements the package's `StorageAdapter` over `AnimeStorage`. |
| [`animeDataFileName`](#constants) | constant | A | `'anime_data.json'` — the local and remote file name. |
| [`animeModuleId`](#constants) | constant | A | `'anime'` — the backup bundle module key. |
| [`animeDefaultRemotePath`](#constants) | constant | A | `'/MyAnime'`. |
| [`animeArchiveNamePrefix`](#constants) | constant | A | `'myanime_export_'`. |
| [`validateAnimeJson(json)`](#validateanimejson) | function | A | Throw unless the payload parses as anime data. |
| [`encodeAnimeData(data)`](#encodeanimedata) | function | A | Pretty-print merged data the way the hub writes it. |
| [`animeReferencedImages(json)`](#animereferencedimages) | function | A | Cover-image basenames referenced by records. |
| [`mergeAnimeModule({...})`](#mergeanimemodule) | function | A | Adapt `mergeAnimeData` to the engine's merge contract. |
| [`buildAnimeModule()`](#buildanimemodule) | function | A | Build the anime `DataModule`. |
| [`validateRecommendationsJson(json)`](#validaterecommendationsjson) | function | A | Throw unless the payload is a JSON object (1.6.2). |
| [`mergeRecommendationsModule({...})`](#mergerecommendationsmodule) | function | A | Adapt the conflict-free recommendations merge to the engine (1.6.2). |
| [`buildRecommendationsModule()`](#buildrecommendationsmodule) | function | A | Build the recommendations `DataModule` (1.6.2). |
| `validatePlaybackProgressJson(json)` | function | B | Throw unless the payload is a JSON object (1.6.5). |
| `mergePlaybackProgressModule({...})` | function | B | Adapt the conflict-free playback progress merge to the engine (1.6.5). |
| `buildPlaybackProgressModule()` | function | B | Build the playback progress `DataModule`; no images, no transforms (1.6.5). |
| [`validateProfileJson(json)`](#validateprofilejson) | function | A | Throw unless the payload is a JSON object (1.7.0). |
| [`profileReferencedImages(json)`](#profilereferencedimages) | function | A | The avatar basename the profile references, so the avatar travels with the images (1.7.0). |
| [`buildProfileModule()`](#buildprofilemodule) | function | A | Build the profile `DataModule`; conflict-free merge, avatar as its only image (1.7.0). |
| [`validateMediaSourcesJson(json)`](#validatemediasourcesjson) | function | A | Throw unless the payload parses as `SyncedMediaSourcesData` (2.1.0). |
| [`buildMediaSourcesModule()`](#buildmediasourcesmodule) | function | A | Build the optional SMB media-sources `DataModule`; conflict-free per-id LWW merge, no passwords or images (2.1.0). |
| [`animeModuleRegistry`](#animemoduleregistry) | field | A | The app's `ModuleRegistry`. |

## Documentation

### `class AnimeStorageAdapter` <a id="animestorageadapter"></a>
- **Purpose:** Give the shared engines a storage root and `storage_config.json` access without the
  package knowing anything about `AnimeStorage`.
- **Constructor:** `const AnimeStorageAdapter({Future<Directory> Function()? appDir})`.
- **Methods:** `getAppDir()`, `readConfig()`, `writeConfig(config)` — all delegating to the hub.
- **Notes:** The optional `appDir` resolver exists so `BackupService` can keep honoring its
  `@visibleForTesting appDirProvider`. It is consulted on every call, so swapping the provider
  between tests still works. `AnimeStorage.getAppDir()` re-reads its config each call, so a custom
  storage-path change is picked up immediately by every engine.

### Constants <a id="constants"></a>
- **Notes:** File name and module id are persisted compatibility contracts — an older build and a
  newer one must interoperate against the same WebDAV server and the same backup bundles. Never
  change them. 1.6.2 added `recommendationsFileName` (`'recommendations.json'`) and
  `recommendationsModuleId` (`'recommendations'`), under the same rule; they are named in the
  Constants section rather than as rows. 1.6.5 added `playbackProgressFileName`
  (`'playback_progress.json'`) and `playbackModuleId` (`'playback'`) under the same rule. 1.7.0 added
  `profileFileName` (`'profile.json'`) and `profileModuleId` (`'profile'`), again frozen. 2.1.0 added
  `mediaSourcesFileName` (`'media_sources.json'`) and `mediaSourcesModuleId` (`'mediaSources'`) for
  optional password-free SMB server profiles.

### `validateAnimeJson(json)` <a id="validateanimejson"></a>
- **Throws:** Whatever `jsonDecode` or `AnimeData.fromJson` throws.
- **Notes:** Deliberately the same bare call the backup and import paths made before the extraction,
  so the exception types and messages callers surface are unchanged.

### `encodeAnimeData(data)` <a id="encodeanimedata"></a>
- **Returns:** JSON with `JsonEncoder.withIndent('  ')`.
- **Notes:** Must match `AnimeStorage`'s local save format. If it did not, an otherwise-unchanged
  file would miss the raw-equality fast path on the next sync and re-upload forever.

### `animeReferencedImages(json)` <a id="animereferencedimages"></a>
- **Returns:** Cover-image basenames; an empty set for malformed input.
- **Notes:** The engine unions the local and remote results, reproducing the previous rule: sync
  images referenced by either side, never orphans.

### `mergeAnimeModule({localJson, remoteJson, baseJson, autoResolve})` <a id="mergeanimemodule"></a>
- **Returns:** `ModuleMergeOutcome` — complete when there are no conflicts, otherwise pending with a
  resolution builder.
- **Notes:** Wraps the unchanged `mergeAnimeData`. The typed `AnimeMergeResult` is carried through as
  opaque `state` so `WebDAVService` can still hand a real `PendingSync` to the conflict dialog.

### `buildAnimeModule()` <a id="buildanimemodule"></a>
- **Notes:** No `postMergeTransform` (MyAnime has no migration) and no `preUploadTransform` —
  unknown-field preservation is baked into the models, so merge output is already self-preserving.

### `validateRecommendationsJson(json)` <a id="validaterecommendationsjson"></a>
- **Throws:** `FormatException` when the payload is not a JSON object, or whatever `jsonDecode`
  throws.
- **Notes:** Inside the object the model is tolerant, so only a file that is not ours at all is
  rejected — by backup restore and by the sync engine before writing.

### `mergeRecommendationsModule({localJson, remoteJson, baseJson})` <a id="mergerecommendationsmodule"></a>
- **Returns:** Always a complete `ModuleMergeOutcome` from `mergeRecommendationJson`
  ([`../features/recommendations/services/recommendation_merge.md`](../features/recommendations/services/recommendation_merge.md)).
- **Notes:** Conflict-free by design, so this module never reaches the conflict dialog and
  `WebDAVService` keeps reading conflicts from the anime module only; its facade is unchanged.

### `buildRecommendationsModule()` <a id="buildrecommendationsmodule"></a>
- **Notes:** No images, no transforms. The engine's `autoResolve` argument is accepted and
  ignored: there is nothing to resolve.

### `validateProfileJson(json)` <a id="validateprofilejson"></a>
- **Throws:** `FormatException` when the payload is not a JSON object, or whatever `jsonDecode`
  throws (it calls `ProfileData.fromJson(jsonDecode(json))`).
- **Notes:** The model is tolerant inside the object, so only a file that is not ours at all is
  rejected.

### `profileReferencedImages(json)` <a id="profilereferencedimages"></a>
- **Returns:** A set holding `basename(avatar)` when the profile has an avatar, otherwise empty;
  malformed input also yields an empty set.
- **Notes:** This is what makes the avatar file (`images/avatar_<uuid>.jpg`) travel through the
  engine's image phase alongside the covers, with no avatar-specific sync code.

### `buildProfileModule()` <a id="buildprofilemodule"></a>
- **Returns:** The profile `DataModule` (`profileFileName`, `profileModuleId`, `validateProfileJson`,
  `profileReferencedImages`) whose merge returns a complete outcome from `mergeProfileJson`
  ([`../features/profile/services/profile_merge.md`](../features/profile/services/profile_merge.md)).
- **Notes:** Conflict-free (each field is last-writer-wins by its own timestamp), so `baseJson` and
  `autoResolve` are unused and it never reaches the conflict dialog. Builds older than 1.7.0 never
  request this file, so adding it leaves them unaffected. Costs one extra `GET profile.json` per
  sync.

### `validateMediaSourcesJson(json)` <a id="validatemediasourcesjson"></a>
- **Throws:** `FormatException` or cast error when the payload is not a valid JSON object for
  `SyncedMediaSourcesData`.
- **Notes:** Carries only password-free SMB server profiles; local paths, passwords, and portable
  media indexes never enter this module.

### `buildMediaSourcesModule()` <a id="buildmediasourcesmodule"></a>
- **Returns:** The optional media-sources `DataModule` (`mediaSourcesFileName`,
  `mediaSourcesModuleId`, `validateMediaSourcesJson`) whose merge returns a complete outcome from
  `mergeMediaSourcesJson`
  ([`../features/downloads/services/media_sources_merge.md`](../features/downloads/services/media_sources_merge.md)).
- **Notes:** Conflict-free per-id LWW merge (`baseJson` preserves removals); created only when the
  user configures an SMB share. Builds older than 2.1.0 never request this file.

### `animeModuleRegistry` <a id="animemoduleregistry"></a>
- **Notes:** Built once. Registry order is behaviorally significant for sync order, progress
  reporting, and backup key order. `anime_data.json` stays first, so its progress index and
  its conflicts come before anything else; `recommendations.json` follows, then
  `playback_progress.json` (1.6.5), then `profile.json` (1.7.0), and then `media_sources.json`
  (2.1.0, appended last so existing indices do not shift). None of the later modules ever reports a
  conflict.

## Where the contract documentation lives

`packages/myapps_data/doc/en-us/functions/src/modules/data_module.md` and
`packages/myapps_data/doc/en-us/functions/src/storage/storage_adapter.md`.
