# WebDAV Sync

P3 shared profile ownership and adapters: [shared-ui.md](shared-ui.md). Existing formats and module order are retained.

Sync lives in `lib/shared/services/webdav_service.dart` (client id, locking, upload/download,
retries, heartbeat, force operations) and `lib/shared/services/sync_merge.dart` (the generic
per-record three-way merge engine, detailed separately in
[`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)). Sync progress state lives in
`sync_progress.dart`, and the wake lock used during foreground sync operations lives in
`sync_wake_lock.dart`. Background triggering lives in `auto_sync_service.dart`. See
[`data-formats.md`](data-formats.md) for the files sync touches on disk, and
[`examples/sync-walkthrough.md`](examples/sync-walkthrough.md) for a concrete worked scenario.

WebDAV sync is **per-record three-way merge, not whole-file replacement.**

## The 10-step flow

1. **Acquire the remote `.lock`** before any data download, using the stable local client id, one
   upload token, a UTC timestamp, and a **60-second TTL**. An active lock from another client
   blocks uploads; an expired lock is treated as a failed upload and may be replaced. A local
   `.sync_base/upload_lock.json` file lets the *next* app launch detect an upload that was
   interrupted mid-flight, so it can re-download/re-merge before uploading again instead of
   silently retrying blind.
2. **Download remote `anime_data.json`** with a discriminated result: **only HTTP 404** counts as
   "missing on remote." Any other failure (auth, server error, network error) aborts the sync with
   a visible error, so local data is never uploaded over a remote file the client simply failed to
   read.
3. **Load local `anime_data.json` and `.sync_base/anime_data.json`** (the base snapshot from the
   last successful sync).
4. **Merge per anime using `modifiedAt`**, via the generic engine in
   [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md). Records whose serialized
   content is identical on both sides merge without raising a conflict, even if both sides bumped
   `modifiedAt` independently (this can happen after a stale base caused by an earlier failed
   upload).
5. **Auto-resolve when only one side changed** since the base snapshot — the changed side's
   version is taken, no user input needed.
6. **Detect conflict when the same anime changed on both sides** after the last sync (i.e. both
   `modifiedAt` are newer than the base, and the serialized content differs).
7. **Re-read the local file** to catch concurrent saves made *during* the network I/O of steps
   1–6, and re-merge if it changed in the meantime.
8. **If there are no record conflicts**, force-upload the complete merged JSON while the `.lock`
   is still valid. Data JSON PUTs do **not** use `If-Match`/`If-None-Match` — `.lock` is the sole
   concurrency guard for data uploads.
9. **If there are record conflicts**, return them to the user instead of resolving automatically.
   After the user resolves them, `finalizePendingSync` reacquires `.lock` and force-uploads the
   complete resolved JSON.
10. **Save the new base snapshot only after the upload succeeds**, then clear the matching
    remote/local upload lock.

## Manual vs. auto-sync conflict handling

Both manual sync and background auto-sync call the merge engine with **`autoResolve: false`.**
Neither one silently applies last-writer-wins to a true two-sided conflict.

- **Manual sync** (triggered from the WebDAV settings page) shows conflict dialogs directly.
- **Auto-sync** also leaves `autoResolve` disabled: it records failures and true two-sided
  conflicts as visible status in Settings/WebDAV instead of silently resolving them. The user must
  open the WebDAV page and resolve conflicts manually.
- **Dismissing any conflict dialog** (e.g. system back) aborts the whole resolution: nothing is
  uploaded, the conflict stays pending in the visible sync status, and no record is silently
  resolved to the local version.
- `finalizePendingSync` returns `false` when applying or force-uploading the resolution under
  `.lock` fails, so the UI can report the failure; the base snapshot stays untouched and the next
  sync re-merges from scratch.

## Wake lock

Foreground sync operations on the WebDAV page — manual sync, conflict finalize upload, force
upload, force download — hold a screen wake lock through `shared/services/sync_wake_lock.dart`
(built on `wakelock_plus`). Rules:

- Reference-counted (multiple concurrent holders don't release the lock until all release it).
- Only enabled if no other feature already holds one.
- Acquired only after force-action confirmation (i.e. after the user confirms the destructive
  dialog, not before).
- Released in a `finally` block on completion, failure, cancellation, or exception.
- **Never used by background auto-sync** — only foreground, user-initiated operations hold it.

## Retry policy

Transient network failures — socket/timeout/client errors and HTTP 5xx — on data GET/PUT, byte
(image) GET/PUT, and PROPFIND listings are retried up to **2 extra attempts**, with **1-second**
then **2-second** backoff between attempts (`Future.delayed(Duration(seconds: attemptIndex))` for
`attemptIndex` 1 then 2).

- `.lock` writes are **never retried**, so a retried create-only PUT can't misreport lock
  contention as if a second client held it.
- HTTP 4xx responses are **never retried.**

## Heartbeat

While a data or image PUT is in flight, the held `.lock` is heartbeat-refreshed every
**20 seconds** (`_withLockHeartbeat`, `_lockHeartbeatInterval`). This keeps a transfer slower than
the 60-second lock TTL from ever letting another client treat the lock as expired and upload
concurrently. Heartbeat failures are swallowed and never abort the in-flight transfer.

## Image sync

- Images sync **additively** and only for cover images actually **referenced** by a local or
  remote anime record.
- The referenced set is the **union** of `coverImage` basenames from local and remote anime data.
  Since 1.7.0 it also includes the profile avatar's basename, which the profile module reports
  through its `referencedImages` hook (see [The profile file](#the-profile-file)).
- Orphaned images (no longer referenced by either side) are **not** uploaded or downloaded, but
  they are also **not automatically deleted.**
- Remote image directory listings return `null` on any failure; `_syncImages` then skips the image
  phase with a visible warning instead of treating an unknown remote state as "empty" — this
  previously caused every referenced image to be re-uploaded after a transient PROPFIND failure.
- Downloaded images set the local-data-changed flag so UI pages reload even when the data JSON
  itself didn't change.

## `SyncProgress` phases

`WebDAVService.progress` is a `ValueNotifier<SyncProgress>` (`sync_progress.dart`) publishing
`connecting` / `downloading` / `merging` / `uploading` phases with per-file and per-image counts.
The service only emits raw phases and file names — the WebDAV settings page is responsible for
mapping phases to localized text and rendering a `LinearProgressIndicator`.

## Force operations

- `WebDAVService.forceUpload()` overwrites remote data files and uploads referenced images
  **without any merge or conflict check**, under the remote `.lock`, then saves base snapshots.
- `WebDAVService.forceDownload()` replaces local data files (JSON-validated first, atomic writes)
  and downloads referenced images without merging, saves base snapshots, and sets the
  local-data-changed flag. It is download-only and takes **no** remote lock.
- Both share the `_syncing` guard and require a destructive-action confirmation dialog in the
  WebDAV page.
- See [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md) for a
  concrete scenario where `forceUpload()` is offered after a backup restore.

## Auto-sync triggers

- App launch.
- App resume.
- A **30-second debounce** after storage saves.
- Immediate sync right after enabling/saving auto-sync configuration.
- A **15-minute timer** while the app process is alive (the same timer also runs the daily
  auto-backup check — see [`backup-restore.md`](backup-restore.md)).

Home, Manage, and Stats pages register `AutoSyncService.addOnLocalDataChanged` reload callbacks in
`initState`/`dispose`, so background sync merges, downloaded images, and backup restores refresh
open pages without needing renavigation. Mobile OS suspension may delay timers until resume.
Storage-layer `save()` methods should notify auto-sync so non-UI writes are covered. Auto-sync
records latest success, failure, and pending-conflict state in memory so Settings and the WebDAV
page can surface sync health.

After manual sync or force operations, the WebDAV page calls
`AutoSyncService.notifyLocalDataChangedIfNeeded()` so open pages reload without waiting for the
next background sync cycle.

## Other important constraints

- `anime_data.json` merges `Anime` records by `id` and `modifiedAt`; `recommendations.json` (1.6.2)
  merges without conflicts — see [The recommendations file](#the-recommendations-file), and
  `playback_progress.json` (1.6.5) likewise — see [The playback progress file](#the-playback-progress-file),
  and so does `profile.json` (1.7.0) — see [The profile file](#the-profile-file).
- Unknown top-level and per-anime JSON fields must survive parsing, editing, importing, exporting,
  and sync merging (see the `extraJson` pattern in [`data-formats.md`](data-formats.md)).
- `_syncing` prevents concurrent sync runs.
- `_atomicWrite()` uses tmp-then-rename so a crash mid-write can never corrupt local files. The temporary file has a unique name, so two overlapping writers never share one (the app's own `anime_data.json`, `storage_config.json`, `metadata_updates.json` and `playback_progress.json` writes use the same helper since 1.6.7).
- Local files are re-read after network I/O specifically to detect concurrent user edits made
  during sync (step 7 above).
- Sync errors and image transfer warnings are shown in dialogs, not only snackbars, since they
  need to stay visible.

## Series links

`seriesLink` (1.6.0) needs no sync-layer change: it rides the ordinary whole-record merge like any
other field. Series curation, however, can write **several records at once** — materialising a
derived series gives every member the same `seriesId`, and reordering writes an `order` to every
member — and each of those writes is an ordinary user edit with a fresh UTC `modifiedAt`. A
concurrent edit of one of those records on another device therefore becomes an ordinary conflict,
resolved like any other; nothing is auto-resolved. Because the conflict dialog otherwise shows only
`modifiedAt`, the episode range and the watched count, it adds one series line per side (linked by
you / not in any series / automatic) whenever the two sides' `seriesLink` differ, so a conflict
about the series alone does not look like two identical versions. See
[`features/series-linking.md`](features/series-linking.md).

`categories` (1.6.0) likewise rides the whole-record merge. Editing a record's categories, or
resetting them to automatic, is an ordinary user edit with a fresh UTC `modifiedAt`, so a concurrent
edit elsewhere is an ordinary conflict. AI classifications never touch the record: they live in the
per-device `ai_insights.json`, which is not synced, so a device without a model still shows mapped
categories and the user's own, but not another device's AI suggestions. See
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md).

## Cached metadata and `modifiedAt`

The background metadata updater writes `externalMeta` without touching `modifiedAt`, and that is
deliberate — it is the difference between a cache refresh and a user edit.

Because the merge reads "changed" **only** from `modifiedAt` versus the base, a background write
that bumped it would be indistinguishable from a real edit, and would therefore:

- resurrect records deleted on another device (local looks modified, so the merge keeps it), and
- raise conflicts for edits the user never made.

Leaving it alone keeps `localChanged` false, so neither can happen. The refreshed data still reaches
other devices — when the remote did not touch the record, the merge keeps the local copy, and the
upload decision is made by raw file comparison, so changed content still uploads. When the remote
*did* change the record, the remote wins and the cache update is discarded, which is correct for a
cache: the updater will fetch it again.

Applying an update *proposal* is the opposite case and does bump `modifiedAt` — it is a user edit.

See [`features/metadata-auto-update.md`](features/metadata-auto-update.md), and note the
`Anime.copyWith` trap documented there: omitting `modifiedAt` stamps the current time rather than
preserving it.

## The recommendations file

Since 1.6.2 the registry in `lib/app/data_modules.dart` holds a second module,
`recommendations.json` — the recommendation trash bins and each record's persisted Related list (see
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#the-trash)).
Nothing in the shared engine changed: every module goes through the same steps above, in registry
order, **anime first**, under the same `.lock`, with its own `.sync_base/recommendations.json`.

- **Missing on either side** is handled by the engine as for any module: a remote-only file is
  downloaded, a local-only file is uploaded, and when neither exists nothing is written — so a
  library that never used the trash only adds one `GET` that returns 404 to each sync.
- **The merge never produces a conflict.** The trash bins are sets merged against the base: an entry
  on one side only is kept when the base lacks it (it was trashed there) and dropped when the base
  has it (it was restored on the other side). A record's Related list is a regenerable cache: the
  side with the newer `generatedAt` wins, while its trash still merges as a set. Unknown keys are
  unioned. The module therefore always returns a complete outcome, never reaches the conflict
  dialog, and `autoResolve` stays irrelevant — it is still passed as `false`.
- **Pins and sequel info (1.6.3)** keep that property. Pins — global, per missing sequel and per
  Related list — are sets merged exactly like the trash. A missing sequel's fetched synopsis and
  thumbnail is a cache keyed by the sequel: on both sides the later `fetchedAt` wins, and one
  removed on one side (by a trash or a prune) stays removed. After the merge two rules are restored:
  a card that ended up both pinned and trashed — one device pinned it while the other refreshed it
  away — stays **pinned**, and a trashed sequel loses its info. A 1.6.2 build carries the new keys
  through unchanged.
- **Older builds** (1.6.1 and earlier) do not list the module, so they never download, upload or
  delete it; their trash stays in their own `ai_insights.json` until they update.
- A save through `RecommendationStore` calls `AutoSyncService.notifySaved`, so trashing and restoring
  schedule the usual debounced sync.

## The playback progress file

Since 1.6.5 the registry holds a third module, `playback_progress.json` — the resume point of every
episode played in the in-app player (schema in [`data-formats.md`](data-formats.md)). It goes through
the same engine steps, after the other two, under the same `.lock`, with its own
`.sync_base/playback_progress.json`.

- **The merge never produces a conflict.** Entries are keyed by record id and local episode (or
  extra page). On both sides the later `updatedAt` wins. An entry on one side only is kept when the
  base lacks it and dropped when the base had it: the other device finished that episode (or it was
  cleared), so a completion beats a later partial position. Unknown keys are unioned.
- **Finishing an episode is two writes.** Past 95% the player deletes the entry here and marks the
  episode watched in `anime_data.json` with a fresh `modifiedAt`, exactly like the watched toggle,
  so that part follows the ordinary record merge and conflict rules.
- **Missing on either side** is handled like any module; a library that never played anything in
  the app adds one `GET` that returns 404 to each sync. Older builds do not list the module and
  never touch it.
- The player writes about every five seconds of media while playing, and each write calls
  `AutoSyncService.notifySaved`, so the debounced sync runs shortly after playback stops.

## The profile file

Since 1.7.0 the registry holds a fourth module, `profile.json` — the user's display name and avatar
(schema in [`data-formats.md`](data-formats.md#profilejson), feature in
[`features/profile.md`](features/profile.md)). It goes through the same engine steps, after the other
three, under the same `.lock`, with its own `.sync_base/profile.json`.

- **The merge never produces a conflict, and needs no base.** Each field merges independently by last
  writer wins on its own timestamp: the name by `displayNameUpdatedAt`, the avatar by
  `avatarUpdatedAt`. A strictly later remote timestamp wins, a tie keeps local, and a side that never
  set the field always loses to one that did. A name changed on one device and an avatar changed on
  another therefore both survive. Unknown keys are unioned with local winning, and the higher
  `version` is kept.
- **Removal is explicit.** Clearing the avatar writes `"avatar": null` with a new timestamp (and
  clearing the name writes `"displayName": null`), so the removal wins the merge like any other edit
  instead of being mistaken for a field that was never set.
- **Avatar names are unique.** The avatar is an ordinary file in `images/` and travels through the
  additive image phase (the module's `referencedImages` returns its basename). Image sync never
  overwrites a file that already exists on the other side and never deletes, so every new avatar gets
  a fresh `images/avatar_<uuid>.jpg` name; re-using one name would leave other devices showing the old
  picture. The replaced avatar is deleted on the device that changed it only: **old avatars remain on
  the WebDAV server and on other devices** (a known limitation).
- **Older builds ignore it.** The engine only requests the file names it has registered and never
  lists the remote root, so a build older than 1.7.0 never fetches `profile.json`; the avatar file
  sits harmlessly in `images/`.
- **Cost.** One extra `GET profile.json` per sync (a 404 for a library that never set a profile); the
  recorded WebDAV transcripts `sync_first` and `sync_conflict_finalize` were re-recorded and gained
  only that request.
- Every profile save calls `AutoSyncService.notifySaved`, so the debounced sync runs shortly after an
  edit; after a sync or restore rewrites local data the profile provider reloads.

## The media sources file

Phase 2 registers an optional fifth module, `media_sources.json` (`mediaSources`), created only when the user configures an SMB/NAS media library (see [`features/downloads.md`](features/downloads.md)). It runs under the same `.lock` with its own `.sync_base/media_sources.json`.

- **Conflict-free merge.** Entries are keyed by SMB library `id` and merged with `mergeKeyedSet` (later UTC `updatedAt` wins; a removal against `.sync_base/media_sources.json` stays removed; unknown keys survive).
- **Non-secret only.** Only SMB share coordinates, display names, usernames, read-only flags, and organization layouts sync. SMB passwords stay strictly device-local in `downloads_config.json`; local folders, download tasks, sessions, media files, and per-library portable index DBs (`.myanime_index.json`) never enter `media_sources.json`.
- **Cost and compatibility.** Adds one `GET media_sources.json` per sync (a 404 when no SMB share is configured); older builds ignore it. `sync_first` and `sync_conflict_finalize` goldens were re-recorded with only that single request added.

## Episode corrections (1.6.4)

`Anime.episodeMapping` is source-bound user data and follows the existing anime-record sync and conflict flow. Saving a correction updates `modifiedAt`; refreshing `externalMeta.episodeCatalog` does not. Neither operation changes the WebDAV layout or enables automatic conflict resolution. Unknown nested directory, page and correction fields survive record preservation. Derived episode links are recomputed after sync from the current source, season information and corrections; temporary playback credentials and WebView profiles never enter the synced record.

## AI sources and WebDAV privacy

MyApps-AI v0.6.4 is explicitly split into runtime, platform, models, local UI and llama.cpp packages. Settings uses the unified section skeleton. Global source selection is device-local (`aiSourceSelection`), defaults to system AI, and never chooses online as fallback. Qwen3.5 0.8B/2B Q4_K_M and Gemma 4 E2B Q4_0 run on CPU by default; the GPU is used only when turned on in the source section and only where verified, and GPU failures are recorded on the device. Custom GGUF models can be added from a Hugging Face repository after a mandatory warning, and models can be renamed. The device-local keys `aiComputePreference`, `aiGpuFailures`, `aiCustomModels` and `aiModelAliases` never sync and never enter backups. Downloads require explicit actions, use pinned URLs and SHA-256, and live under `ai_models/` outside data modules, sync, backup and ZIP. Model leases prevent removal during use. Source switches cancel old work and release model resources. System proofreading remains independent in MyNihongo.

WebDAV notice version 1 must be acknowledged on each device before connection testing, manual/force sync or background sync. The record is in device-local storage_config.json. Existing configurations stay intact while sync is paused; the WebDAV page displays a review banner. Declining saves no configuration and makes no request. JSON/images have no application-level encryption; HTTPS protects transit, HTTP does not. Wire format, locks and conflict policy remain unchanged.

Online sources use shared online UI/backend and MyApps-UI inputs. Provider records and plaintext API keys are device-local; keys use SecretStore and never enter sync/backup/ZIP. Explicit selection and host-specific privacy acknowledgement are required. Prompts contain category/recommendation inputs; no online fallback. An online source holds several models; selections are `online:model:<source>:<model>`, and earlier `provider:<id>` selections keep working. An online source holds several models; selections are `online:model:<source>:<model>`, and earlier `provider:<id>` selections keep working.

## Anime Garden · 2.0.0

Source bindings, corrections, preferences and first-page cache merge with their anime. Concurrent edits retain existing conflict prompts. The WebDAV directory layout and locking are unchanged. See [data formats](data-formats.md).

## 2.0.1 · Auto Fetch

MyApps-Resources owns five metadata adapters, title matching and automatic task ranking. MyAnime owns connectivity, conversion, review and persistence. Foreground tasks prioritize missing fields and time waiting. Each anime has a 30-minute cooldown. Rolling limits are 12 tasks per 15 minutes and 48 per 24 hours. One task can contact multiple sources. Refresh, discovery and resource attempts have independent clocks. Force scan bypasses automatic budgets, freshness and backoff while preserving pacing and review. Resource updates are opt-in and inherit network policy. Cache-only writes preserve anime timestamps.
