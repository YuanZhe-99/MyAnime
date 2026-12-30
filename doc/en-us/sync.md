# WebDAV Sync

## Set up WebDAV sync

The full app finishes any background metadata update and pauses scheduled updates during a preview. It resumes the previous schedule when the review ends. If you edit your library during review, refresh the preview and check the changes before confirming.

1. Back up the device with the most complete data. Pause edits on other devices. Choose any custom local storage location before setup.
2. Save the server, account and original folder under **Settings → WebDAV Sync**. Choose **Set up sync → Check server** and review the privacy notice. The app checks concurrent writes with temporary files in a dedicated subfolder. Keep the configured path unchanged.
3. For a new library, choose **Use data on this device** to skip importing cloud files, or **Preview files in the cloud folder** to read them without changing them. Check the records and images, then select **Confirm and start sync**.
4. On other devices, use the same account and folder to join the existing library. Compare the differences and choose the local changes you want to keep. Confirm after reviewing the selection. The original local files remain available.
5. Use **Sync now** or enable **Auto-sync**. Automatic sync starts off. Saving a connection alone never starts a transfer of your records.

If a previous upload needs verification or a conflict remains, select **Finish previous sync** using the original account and folder. After a preview error you can retry the same step. If the data changes, refresh and confirm again. After an interruption, check the original folder and join any existing library.

For Nextcloud, copy the WebDAV address from Files settings. If HTTP 423 persists, wait for other uploads to finish and retry. For HTTP 401 or 403 check the app password and folder permissions. Share only the failed step, method and status when reporting errors.

## Synchronization and recovery

`animeWorkspace` stores registered modules in `.replica-v2/active/replica.sqlite`. Each commit updates records, history and pending state together. Scheduled and manual sync check `CURRENT.json` and transfer missing packs and images. After a lost response the next session checks the publication receipt. **Review differences** lets you choose each conflicting value. Unresolved conflicts block publication. Packs are limited to 64 MiB both compressed and expanded. Budget space for local history and remote objects.

Keep the same account and folder. Password rotation is supported. Disconnect leaves the local database in place and reconnecting requires the same destination. The file mover cannot relocate a live database. After restoring a backup, verify the records, choose **Allow sync after restore** on the WebDAV page, then sync when ready. If verification fails, retain the current data and `ROOT.json`. Keep the active database off network shares and cloud-synced folders.

## Legacy file protocol

The following file protocol is documented for compatibility and recovery of unfinished operations. Settings no longer offer file sync or forced overwrites.

WebDAV synchronization is implemented by the shared `myapps_data` engine (`packages/myapps_data`) and exposed through the application facades `lib/shared/services/webdav_service.dart`, `auto_sync_service.dart`, `sync_merge.dart`, `sync_progress.dart`, and `sync_wake_lock.dart`. For on-disk schemas see [`data-formats.md`](data-formats.md), for the generic merge algorithm see [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md), and for a concrete two-device trace see [`examples/sync-walkthrough.md`](examples/sync-walkthrough.md).

WebDAV sync performs **per-record three-way merge** across registered modules — never blind whole-file replacement.

## Per-device privacy acknowledgement

Before any WebDAV network request (connection test, manual sync, force upload/download, or background auto-sync) can run on a device, the user must acknowledge the WebDAV data-transfer notice on that device (recorded in device-local `storage_config.json`; see [`shared-ai.md`](shared-ai.md)). Existing configurations remain intact while sync pauses with a visible review banner on `WebDAVConfigPage`. Declining makes zero network requests. JSON modules and images have no application-layer encryption; HTTPS protects data in transit, and non-HTTPS endpoints require an explicit trusted-host override.

## The 10-step flow

1. **Acquire the remote `.lock`** before downloading data, writing the client's stable ID, a unique upload token, a UTC timestamp, and a **60-second TTL** (paired with a local `.sync_base/` transaction journal and `upload_lock.json` so interrupted uploads reconcile safely on the next run). Active locks held by another client block uploads; expired locks are reclaimed safely with server clock-skew compensation.
2. **Download remote module JSON** with discriminated status handling: **only HTTP 404** means "absent on remote." Any other error (authentication, 5xx, network timeout) aborts sync with a visible error so local data never overwrites an unreadable remote.
3. **Load local JSON and `.sync_base/<module>.json`** (the baseline snapshot from the last completed sync for the active endpoint).
4. **Merge `anime_data.json` per record by `id` and UTC `modifiedAt`** via `mergeAnimeData()` ([`algorithms/three-way-merge.md`](algorithms/three-way-merge.md)). Concurrent edits that serialize to identical JSON suppress false conflicts even when `modifiedAt` differs.
5. **Auto-resolve one-sided edits** when only local or only remote changed relative to `.sync_base/`.
6. **Detect true conflicts** when both sides modified the same `Anime` record since `.sync_base/` and their serialized JSON differs.
7. **Re-read local files** after network I/O to detect concurrent local edits saved mid-sync, re-merging automatically if needed.
8. **Upload merged modules** when conflict-free while holding the valid `(clientId, token)` `.lock` (using Nextcloud Chunking NG v2 safe replacement automatically on `/remote.php/dav/files/` servers).
9. **Surface conflicts to the user** when present (`autoResolve: false` everywhere). Once the user chooses or merges each conflicting record, `finalizePendingSync` re-acquires `.lock`, verifies completeness and remote state, and uploads the resolved dataset.
10. **Commit new `.sync_base/` snapshots only after upload succeeds**, then release the remote and local locks.

## Manual vs. auto-sync conflict handling

Both manual sync and background auto-sync run with **`autoResolve: false`**:

- **Manual sync** presents per-record conflict resolution dialogs immediately on `WebDAVConfigPage`. When two conflicting versions differ in `seriesLink`, the dialog displays each side's series membership state so series-only conflicts are clear.
- **Auto-sync** never applies last-writer-wins to two-sided `Anime` conflicts; it records pending conflicts and errors in visible sync status on Settings and `WebDAVConfigPage`.
- **Dismissing a conflict dialog** aborts finalization completely — nothing is uploaded, `.sync_base/` stays untouched, and the conflict remains pending.

## Wake lock, retries, and lock heartbeat

- **Foreground wake lock**: User-initiated operations on `WebDAVConfigPage` (manual sync, conflict finalize, force upload, force download — acquired only after destructive confirmation) hold a reference-counted screen wake lock (`sync_wake_lock.dart` / `wakelock_plus`) and release it in `finally`. Background auto-sync never acquires a wake lock.
- **Retry policy**: Transient socket/timeout errors and HTTP 5xx responses on data GET/PUT, image GET/PUT, and PROPFIND retry up to **2 additional attempts** (1 s then 2 s backoff). `.lock` writes and HTTP 4xx responses are never retried.
- **Heartbeat**: Active data and image uploads refresh the held `.lock` every **20 seconds**; if lock ownership is lost mid-upload, the transfer aborts safely rather than overwriting another client's work.

## Image sync, progress phases, and force operations

- **Referenced-only additive image sync**: Transfers only files under `images/` referenced by local or remote `anime_data.json` (`coverImage`) or `profile.json` (`avatar`). Unreferenced files are neither transferred nor deleted automatically. A failed remote `PROPFIND` skips the image phase with a visible warning rather than assuming the remote directory is empty. Newly downloaded images trigger UI reload listeners.
- **`SyncProgress` phases**: `WebDAVService.progress` publishes `connecting`, `downloading`, `merging`, and `uploading` phases with file and image counters rendered by `WebDAVConfigPage`.
- **Force Upload / Force Download**: Guarded by explicit confirmation dialogs and unified mutual exclusion with sync/backup/ZIP operations. `forceUpload()` overwrites remote modules and uploads referenced images under `.lock`; `forceDownload()` validates remote JSON, atomically replaces local modules and `.sync_base/` without taking a remote lock, downloads referenced images, and notifies UI listeners.

## Auto-sync triggers

Auto-sync runs (when enabled and acknowledged) on app launch, app resume, a bounded **30-second dirty-generation debounce** after storage writes, immediately when enabling auto-sync, and on a **15-minute periodic timer** while the app is open (which also runs the daily auto-backup check). Home, Manage, Stats, Detail, Recommendations, and Profile providers subscribe to `AutoSyncService` reload notifications so incoming changes appear without restarting.

## Cached metadata, resource caches, and `modifiedAt`

Background metadata refreshes (`AnimeStorage.patchExternalMeta`), automatic default season-label normalizations (`patchSeasonLabels`), and episode resource cache updates **preserve the record's existing `modifiedAt`**:

- Because `mergeRecords` detects edits by comparing `modifiedAt` against `.sync_base/`, advancing `modifiedAt` during an unattended cache refresh would resurrect records deleted on other devices and trigger false conflict dialogs.
- Leaving `modifiedAt` unchanged keeps `localChanged == false` while raw-file inequality still uploads refreshed cache content whenever no remote user edit occurred.
- Explicit user edits — saving forms, applying metadata update proposals, curating `seriesLink` or `categories`, editing `episodeMapping`, or confirming resource bindings/offsets — stamp a fresh UTC `modifiedAt`.

## The recommendations file

`recommendations.json` is the second registered module (`lib/app/data_modules.dart`), synced under the same `.lock` with its own `.sync_base/recommendations.json` (see [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#the-trash)):

- **Conflict-free merge**: Global and per-record trash bins and pin sets merge as three-way sets against `.sync_base/recommendations.json` (additions without base presence are kept; items present in base and removed on one side stay restored/unpinned). If one device pins a card while another refreshes it into the trash, **the pin wins** and trashed missing sequels have their cached `sequelInfo` pruned. Per-record `related` snapshots and `sequelInfo` entries pick the newer `generatedAt` / `fetchedAt`.
- **Zero cost when unused**: Absent locally and remotely until first needed (a single `GET` returning 404).

## The playback progress file

`playback_progress.json` is the third registered module, synced with its own `.sync_base/playback_progress.json` (schema in [`data-formats.md`](data-formats.md)):

- **Conflict-free merge**: Keyed per anime and episode (including path-free `local://` keys for local/SMB media). When present on both sides, the later UTC `updatedAt` wins; an entry present in `.sync_base/` and deleted on one side (because playback passed 95% and completed the episode) stays deleted.
- Passing 95% also marks numbered episodes watched in `anime_data.json` with a fresh UTC `modifiedAt`, following standard anime record merge rules.

## The profile file

`profile.json` is the fourth registered module, storing the user's display name and circular avatar path (schema in [`data-formats.md`](data-formats.md#profilejson), feature in [`features/profile.md`](features/profile.md)):

- **Conflict-free per-field merge**: `displayName` merges by `displayNameUpdatedAt` and `avatar` merges independently by `avatarUpdatedAt` (strictly newer UTC timestamp wins; explicit `null` with a fresh timestamp propagates removals; editing name on one device and avatar on another preserves both).
- **Unique avatar filenames**: Each saved avatar writes a fresh `images/avatar_<uuid>.jpg` file reported via `profileReferencedImages` so additive image sync distributes new avatars cleanly without overwriting existing files (replaced avatar files are deleted on the editing device only and remain on the remote server and other devices).

## The media sources file

`media_sources.json` is the optional fifth registered module (`mediaSources`), created only when an SMB/NAS media library is configured (see [`features/downloads.md`](features/downloads.md)):

- **Conflict-free keyed-set merge**: Entries are keyed by SMB library `id` and merged by UTC `updatedAt` against `.sync_base/media_sources.json` (deletions propagate cleanly; unknown fields survive).
- **Strict secret and device isolation**: Carries only non-secret SMB share coordinates, display names, usernames, read-only flags, and folder layout templates. SMB passwords (`downloads_config.json`), download queues, local folder paths, `.myanime_index.db` files, and media binaries never enter WebDAV sync.
