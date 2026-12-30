# Worked Example: Backup, Corruption, and Restore

This example shows how [backup history](../backup-restore.md) preserves a series, its cover and later edits when you delete a point.

## 1. Creating deduplicated backups

Create a backup after adding a series and its cover. Call that point A. Record an episode and save B, then change the title and save C. The three points share the cover. If you delete A, B keeps the series and episode. Restoring C also brings back the edited title. If you delete B instead, C keeps both changes relative to A.

## 2. Handling a corrupted bundle

The list flags missing segments. Restore verifies every required segment and image before replacing data. Keep the complete backup folder. If a surviving point is damaged, automatic cleanup stops.

## 3. Restoring an older backup while WebDAV auto-sync is active

Select a time, choose the modules to restore and confirm. The app pauses automatic sync before writing and saves a protection point. Check the restored library, then allow synchronization on the WebDAV page when ready. Automatic sync remains a separate choice.

### Failure before first write

If validation fails before any write, the previous automatic sync setting can be restored. Once any data is written, automatic sync stays off.
