# Worked Example: Backup, Corruption, and Restore

This walkthrough traces content-addressed v2 backup deduplication, corrupt-bundle GC protection, and the WebDAV auto-sync safety contract specified in [`../backup-restore.md`](../backup-restore.md).

## 1. Creating deduplicated backups

With automatic daily backups enabled and retention set to 7 days, the app directory holds:

```text
backups/backup_2026-07-16.json
backups/backup_2026-07-17.json
backups/backup_2026-07-18.json
backups/backup_2026-07-19.json
backups/backup_2026-07-20.json
backups/backup_2026-07-21.json
backups/backup_2026-07-22.json
backups/blobs/
  3f2a9c...e1.jpg   <- referenced by every bundle using this cover
  7b8d10...c4.png
```

Each bundle stores module JSON strings plus SHA-256 blob references:

```json
{
  "anime_data.json": "{\"animes\": [ ... ]}",
  "_imageRefs": {
    "images/cover_a1b2c3.jpg": "3f2a9c...e1.jpg"
  }
}
```

Unchanged cover and avatar images are stored once under `backups/blobs/` and shared across all seven daily snapshots.

## 2. Handling a corrupted bundle

Suppose `backup_2026-07-21.json` is damaged externally (for example by storage media corruption or a manual edit):

- **UI guard**: Backup history marks `backup_2026-07-21.json` as **`corrupt`** and disables its **Restore** button.
- **Automatic daily retry**: `runAutoBackupIfNeeded()` excludes `corrupt` bundles when checking whether today's backup exists (`if (b.corrupt) return false;`), creating a fresh valid backup on the next launch, resume, or 15-minute timer tick.
- **Blob GC abort**: Reference-counted blob garbage collection aborts whenever any remaining bundle fails to parse, guaranteeing that blobs potentially referenced by the damaged file are never prematurely deleted.

## 3. Restoring an older backup while WebDAV auto-sync is active

Suppose WebDAV auto-sync is enabled and the user restores `backup_2026-07-18.json` to recover accidentally deleted records:

1. The user selects `backup_2026-07-18.json`, picks the modules to restore, and confirms the dialog.
2. **Disable auto-sync before writing**: Before touching any data file, `backup_page.dart` persists `config.copyWith(autoSync: false)` to `webdav_config.json` (with no `mounted` guard).
3. **Validate and restore atomically**: `BackupService.restoreBackup()` parses and validates every selected module payload before writing. Once validated, it writes `anime_data.json` and referenced `images/` atomically from `backups/blobs/` and returns `RestoreResult(ok: true, wroteAnything: true, missingImages: 0)`.
4. **Keep auto-sync paused**: Because `wroteAnything` is `true`, auto-sync stays **off** — preventing a background sync from comparing the restored older snapshot against `.sync_base/` and propagating missing recent edits as deletions to other devices.
5. **Refresh local state**: Open tabs reload (`AutoSyncService.notifyLocalDataChangedNow()`) and reminders reschedule (`ReminderService.notifyDataChanged()`).
6. **Optional Force Upload**: Because WebDAV is configured, the app offers to **Force upload** the restored library right away:
   - Choosing **Force upload** acquires `SyncWakeLock`, calls `WebDAVService.forceUpload(config)` under remote `.lock` to make the restored snapshot authoritative on the server and update `.sync_base/`, and releases the wake lock in `finally`.
   - Choosing **Skip** leaves the remote untouched and keeps auto-sync disabled until the user explicitly re-enables sync or force-uploads later.

### Failure before first write

If `backup_2026-07-18.json` had failed payload validation in step 3 before writing any byte, `restoreBackup()` would return `RestoreResult(ok: false, wroteAnything: false, missingImages: 0)`. Because `wroteAnything == false` proves local files were untouched, `backup_page.dart` safely restores `autoSync: true`.
