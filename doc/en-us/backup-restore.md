# Backup, Restore, Export, and Import

Local backups, ZIP archives, and Markdown exports are exposed through `lib/shared/services/backup_service.dart` and `import_export_service.dart` (facades over `myapps_data`), while the safety-critical restore and WebDAV auto-sync workflow is coordinated by `lib/features/settings/views/backup_page.dart`. See [`data-formats.md`](data-formats.md) for the persisted-data inventory and [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md) for a step-by-step scenario.

## Backup history

Use **Create backup** to save a recovery point. Daily backups follow the same rules. The first point includes all registered records and their referenced images. Later points store changes and reuse identical images. Unchanged data reuses the last point. Backups work before WebDAV setup and stay on this device. Keep the entire `backups/` directory together when moving history.

The history groups points by date. Use the menu beside a time to restore or delete it. Deleting A from A → B → C merges the data B still needs into B. Deleting B instead keeps A and stores the changes from A to C. The remaining times, records and images are preserved. Automatic expiration follows the same rules. If validation fails, check available space, the records and their images before retrying.

The file store compares registered modules. After [WebDAV setup](sync.md), backups read committed SQLite revisions. Restore checks dependencies and protects current data before replacement. Review the result in WebDAV settings before allowing synchronization. Automatic sync stays off until you enable it.

## Restoring existing bundles

Existing JSON bundles and their images remain available in the same list. Only the timeline receives new points.

Each `backups/backup_*.json` bundle stores serialized JSON payloads for every existing registered data module plus an `_imageRefs` map pointing to content-addressed blobs under `backups/blobs/<sha256><ext>`:

- **Content-addressed deduplication**: Identical cover and avatar images are stored once by SHA-256 hash and shared across all backup bundles.
- **Reference-counted garbage collection**: Blob GC runs after bundle deletion or retention cleanup. A blob is deleted only when zero remaining bundles reference it, **aborts completely if any bundle on disk is corrupt/unparseable** (preventing false unreferenced deletions), and skips blobs younger than a **10-minute grace window** (`Duration(minutes: 10)`) to protect concurrent writes.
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
  3. Check the data and approve synchronization in WebDAV settings.

## ZIP export/import and Markdown export

- **Allowlisted ZIP export/import (`import_export_service.dart`)**: Exports all existing registered module JSON files and `images/`. Import enforces strict path-traversal protection: archives containing path-traversal entries (`../` or paths resolving outside `AnimeStorage.getAppDir()`) are rejected outright, and only allowlisted registered module filenames and flat `images/<name>` files are extracted (protecting `webdav_config.json` and `storage_config.json`). Modules absent from an older ZIP archive leave corresponding local files untouched.
- **Markdown export**: Generates an LLM-friendly watch history sorted by `firstAirDate` (undated titles last) containing titles, type, broadcast schedule, episode bounds, derived viewing status, watched/total counts, reference URLs, and personal notes.
