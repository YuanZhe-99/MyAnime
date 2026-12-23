# Worked Example: WebDAV Sync

This walkthrough traces the 10-step WebDAV sync flow ([`../sync.md`](../sync.md)) and `mergeAnimeData()` ([`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md)) across two concrete scenarios on **Device A** (phone) and **Device B** (desktop). Both devices have synced previously and share an identical `.sync_base/anime_data.json`.

## Scenario 1: one-sided edit -> auto-resolve

### Base snapshot (shared by both devices)

```json
{
  "animes": [
    {
      "id": "a1b2c3",
      "title": "Sample Anime",
      "startEpisode": 1,
      "endEpisode": 12,
      "episodeStatuses": { "1": "watched", "2": "watched" },
      "modifiedAt": "2026-07-20T09:00:00.000Z"
    }
  ]
}
```

### Device A marks episode 3 watched

```json
{
  "id": "a1b2c3",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched" },
  "modifiedAt": "2026-07-22T03:15:00.000Z"
}
```

Device B has not edited `a1b2c3`; its local and remote copies still match the base snapshot.

### Device A runs sync

1. **Acquire `.lock`** on the WebDAV server with Device A's `clientId`, upload `token`, UTC timestamp, and 60 s TTL.
2. **Download remote `anime_data.json`** (HTTP 200; `modifiedAt` is still `2026-07-20T09:00:00.000Z`).
3. **Load local `anime_data.json` and `.sync_base/anime_data.json`**.
4. **Evaluate per-record changes**: For `a1b2c3`, `localChanged = true` (`2026-07-22` > `2026-07-20`) and `remoteChanged = false`.
5. **Auto-resolve one-sided edit**: Device A's version wins cleanly without entering the conflict branch, even with `autoResolve: false`.
6. **Conflict check**: Zero conflicts.
7. **Re-read local file**: No mid-sync local writes occurred.
8. **Upload merged JSON** under the held `.lock`.
9. *(Skipped — no conflicts.)*
10. **Update `.sync_base/anime_data.json`** to `modifiedAt = 2026-07-22T03:15:00.000Z` and release `.lock`.

When Device B syncs next, it sees `localChanged = false` and `remoteChanged = true`, adopting episode 3 as watched automatically.

## Scenario 2: both sides edit differently -> conflict

Starting from the synchronized `2026-07-22T03:15:00.000Z` baseline:

### Device A updates the title while offline

```json
{
  "id": "a1b2c3",
  "title": "Sample Anime: Cour 2",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched" },
  "modifiedAt": "2026-07-22T05:00:00.000Z"
}
```

### Device B marks episode 4 watched and syncs first

```json
{
  "id": "a1b2c3",
  "title": "Sample Anime",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched", "4": "watched" },
  "modifiedAt": "2026-07-22T05:30:00.000Z"
}
```

Device B syncs cleanly against the old remote state, so the WebDAV server now holds Device B's `05:30` record.

### Device A syncs next

1. **Acquire `.lock`**.
2. **Download remote `anime_data.json`** (Device B's `05:30` version).
3. **Load local (`05:00`) and base (`03:15`) snapshots**.
4. **Evaluate per-record changes**: Both `localChanged` and `remoteChanged` are `true`.
5. *(Not one-sided.)*
6. **Detect conflict**: `serialize(local) != serialize(remote)` and `autoResolve` is `false`, producing a `RecordConflict<Anime>` pairing Device A's `localRecord` and Device B's `remoteRecord`.
7. **Re-read local file**: Unchanged during network I/O.
8. *(Upload skipped while conflict is unresolved.)*
9. **Manual resolution**: `WebDAVConfigPage` opens the conflict dialog (or records a pending conflict notice if triggered by background auto-sync). The user keeps Device A's updated title (`"Sample Anime: Cour 2"`) alongside Device B's episode 4 progress; `buildResolved` merges `extraJson` from both copies via `withPreservedUnknownJson`. (If the user dismisses the dialog instead, nothing is uploaded and the conflict remains pending.)
10. **Finalize under fresh `.lock`**: `finalizePendingSync` re-acquires `.lock` (in case the initial 60 s lease elapsed while the user reviewed the dialog), uploads the complete resolved `anime_data.json`, updates `.sync_base/anime_data.json`, and releases `.lock`. Device B adopts the resolved record cleanly on its next sync.
