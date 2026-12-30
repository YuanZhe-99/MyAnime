# Backup, Restore, Export, and Import

Local backups, ZIP archives, and Markdown exports are exposed through `lib/shared/services/backup_service.dart` and `import_export_service.dart` (facades over `myapps_data`), while the safety-critical restore and WebDAV auto-sync workflow is coordinated by `lib/features/settings/views/backup_page.dart`. See [`data-formats.md`](data-formats.md) for the persisted-data inventory and [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md) for a step-by-step scenario.

## Incremental recovery points

If an incremental backup fails, turn off **Incremental backup** and choose **Create backup** to save a full copy. Check your data and referenced images before enabling incremental backups again.

After [WebDAV v2 activation](sync.md), full backups and ZIP exports use a consistent SQLite snapshot. Incremental backups read revision history. Restore first protects the current state and commits selected records and images together. Review the data before allowing publication in WebDAV settings. Auto-sync remains a separate choice. File scanning and force-upload instructions below apply to legacy sync only.

The page shows the most recent available backup above a timeline grouped by local date. When both formats exist, filter by full or incremental backups. Use the menu beside an entry to restore or delete it. The confirmation displays the selected time and explains that automatic sync pauses. A shield identifies a new point saved before restoration.

Enable **Incremental backup** on the backup page to use format 3 for new manual and daily backups. The first point captures the registered modules and referenced images. Subsequent points reuse existing images and store changed records. Unchanged data reuses the latest point. The history size counts the new segment and manifest. Keep the entire `backups/timeline-v3/` folder together. Points are local and stay out of WebDAV and ZIP transfers.

Both formats remain selectable after changing the switch. Opening a point validates its dependencies. Restoring over existing modules first saves their current state and keeps automatic sync off after replacement. The existing file store still reads each module at capture time. An older installation can only restore legacy bundles.

## Backup format v2

Each `backups/backup_*.json` bundle stores serialized JSON payloads for every existing registered data module plus an `_imageRefs` map pointing to content-addressed blobs under `backups/blobs/<sha256><ext>`:

- **Content-addressed deduplication**: Identical cover and avatar images are stored once by SHA-256 hash and shared across all backup bundles.
- **Reference-counted garbage collection**: Blob GC runs after backup creation, deletion, and retention cleanup. A blob is deleted only when zero remaining bundles reference it, **aborts completely if any bundle on disk is corrupt/unparseable** (preventing false unreferenced deletions), and skips blobs younger than a **10-minute grace window** (`Duration(minutes: 10)`) to protect concurrent writes.
- **Retention policy**: Configurable in days (`[0, 3, 7, 14, 30, 60, 90]`, where `0` keeps backups indefinitely).
- **Legacy v1 compatibility**: Older bundles with inline base64 `_images` maps remain fully restorable (`_imageRefs` is checked first, falling back to `_images`).
- **Included modules**: Every registered module present at backup time — `anime_data.json` (including `categories`, `externalMeta`, `localArchive`, `seriesLink`, `episodeMapping`, and `resource:<key>` extensions), `recommendations.json`, `playback_progress.json`, `profile.json`, and `media_sources.json` (non-secret SMB profiles) — plus `images/` (covers and `images/avatar_<uuid>.jpg`). The per-module restore dialog offers whichever modules exist in the selected bundle without touching unselected or absent modules.
- **Excluded device-local state**: `storage_config.json`, `webdav_config.json`, `.sync_base/`, `metadata_updates.json`, `metadata_covers/`, `ai_insights.json`, `ai_insight_cards.json`, `anime_ai_secrets.json`, `ai_models/`, and all download/library state (`downloads_config.json` SMB passwords, `downloads_state.json`, `library_transfers.json`, `aria2.session`, `index_cache/`, staging directories, media files, and `<LibraryRoot>/.myanime_index.db`) never enter backups and are untouched by restore.

## Atomic writes and corrupt-bundle handling

- **Atomic writes**: Backup bundles and restored files write to uniquely named temporary files and rename atomically (`tmp`-then-rename) so crashes or concurrent saves never produce truncated files.
- **Corrupt-bundle handling**: Unparseable bundles are flagged `corrupt` in the backup list with **Restore** disabled. `runAutoBackupIfNeeded()` is re-entrancy guarded and explicitly ignores `corrupt` bundles when checking whether today's daily backup already succeeded, retrying automatically on the next trigger (app launch, app resume, or the 15-minute auto-sync timer).

## Restore validation and safety

- **Pre-write validation**: `restoreBackup()` validates all selected module JSON payloads before modifying any file on disk and sanitizes image paths to flat `images/<name>` entries (rejecting `../` traversal and absolute paths).

### The critical safety rule: WebDAV auto-sync around restore

When WebDAV auto-sync is enabled, **restoring a backup disables `autoSync` in `webdav_config.json` before the first restored byte is written** (without any `mounted` widget guard). Leaving auto-sync enabled over a restored older snapshot would cause the next background sync to misinterpret missing recent records as fresh local deletions and propagate them to other devices.

`BackupService.restoreBackup()` returns:

```dart
class RestoreResult {
  final bool ok;
  final bool wroteAnything;
  final int missingImages;
}
```

- **Failure recovery**: Auto-sync is re-enabled automatically **only** when `!result.ok && !result.wroteAnything` (local files are provably untouched). If a failure occurs after anything was written, auto-sync remains off for safety.
- **Post-restore workflow (`backup_page.dart`)**:
  1. Notifies open pages (`AutoSyncService.notifyLocalDataChangedNow()`) and reschedules reminders (`ReminderService.notifyDataChanged()`).
  2. Surfaces a localized warning when `missingImages > 0` (for example, if a bundle JSON was copied without `backups/blobs/`).
  3. When WebDAV is configured, prompts the user to **Force upload** the restored data under `.lock` (holding `SyncWakeLock`) so the restored state becomes authoritative everywhere, or skip and keep auto-sync paused until manually re-enabled.

## ZIP export/import and Markdown export

- **Allowlisted ZIP export/import (`import_export_service.dart`)**: Exports all existing registered module JSON files and `images/`. Import enforces strict path-traversal protection: archives containing path-traversal entries (`../` or paths resolving outside `AnimeStorage.getAppDir()`) are rejected outright, and only allowlisted registered module filenames and flat `images/<name>` files are extracted (protecting `webdav_config.json` and `storage_config.json`). Modules absent from an older ZIP archive leave corresponding local files untouched.
- **Markdown export**: Generates an LLM-friendly watch history sorted by `firstAirDate` (undated titles last) containing titles, type, broadcast schedule, episode bounds, derived viewing status, watched/total counts, reference URLs, and personal notes.
