# Background Metadata Updates

`lib/features/anime/services/metadata_update_service.dart` (backed by `FetchPlanner` in `packages/myapps_resources`) keeps external ratings, relations, and missing details current while the app is open, and optionally refreshes confirmed episode resource caches (`ResourceRefresh`). Available in **`full` builds only** (see [`../architecture.md`](../architecture.md)).

## Queues, scheduling budgets, and data ownership

Three independent task clocks share the background scheduler:

| Task | Applies to | Writes directly | Requires user review |
|---|---|---|---|
| **Refresh** | Records with a recognized database URL (`infoUrl` / `externalMeta.ratings[].sourceUrl`) | `externalMeta` only | Only if core fields drifted |
| **Discovery** | Records missing a source URL, `firstAirDate`, weekday, `endEpisode`, or cover, or with a mismatched episode count | Nothing directly | **Yes** (produces a proposal) |
| **Resource refresh** *(opt-in)* | Records with a confirmed episode `resource:<key>` binding when `autoFetchResources` is enabled | Bounded `resource:<key>.cache` | No |

- **Task ranking & rolling limits**: `FetchPlanner` prioritizes overdue foreground tasks by missing-field count and waiting time, enforcing a **30-minute per-anime cooldown** and rolling automatic budgets of **12 tasks per 15 minutes** and **48 tasks per 24 hours** (refresh, discovery, and resource attempts track independent clocks).
- **Freshness windows**: Currently airing anime refresh after **24 hours**; finished anime refresh after **14 days**.

## Background writes never advance `modifiedAt`

During WebDAV setup, `pauseForPreview` lets the active background task finish and saves buffered metadata before taking a local snapshot. Scheduled updates resume when the preview is released if the service is still enabled. User edits and manual scans remain subject to the final change check.

Because WebDAV three-way merge ([`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md)) determines whether a record was edited solely by comparing `modifiedAt` against `.sync_base/`, background cache updates (`AnimeStorage.patchExternalMeta` and resource cache writes) **must preserve the existing `modifiedAt`**:

1. **No resurrection of remote deletions**: A record deleted on another device has `localChanged == false` and is dropped cleanly instead of being kept as a local edit.
2. **No spurious conflict dialogs**: Concurrent user edits on another device win cleanly over local cache refreshes without raising conflicts, while raw-file inequality still uploads refreshed cache data whenever no remote edit occurred.

> **Implementation note**: `Anime.copyWith` stamps `DateTime.now().toUtc()` whenever `modifiedAt` is omitted; any cache-writing caller must pass the existing `modifiedAt` explicitly (pinned by `test/metadata_update_test.dart`). Applying a user-confirmed update proposal **does** stamp a fresh UTC `modifiedAt`.

## Eligibility, confidence thresholds, and `AnimeMatchPage` review

- **Split-cour episode guard (`startEpisode == 1`)**: Episode-count mismatches are proposed only when `startEpisode == 1`, so a second-cour entry tracked separately as `startEpisode: 13, endEpisode: 24` (`totalEpisodes == 12` vs. a database's `24`) never triggers false mismatch proposals.
- **High-confidence merging**: Discovery merges corroborated cross-source hits (`AnimeSearchService.mergeResults`). A proposal is marked confident (eligible for batch **Update this page** and **Update all**) only when the top match scores at least **`0.75`** on `AnimeSearchService.relevance` and no distinct rival work sits within **`0.08`**. Ambiguous matches are filed as `needsManualPick` (excluded from batch actions) and can be opened directly into `AnimeMatchPage` Step 2 without re-searching.
- **Conservative diffing (`diffCandidate`)**: Never proposes overwriting a non-empty user field except `endEpisode` on a verified episode-count discrepancy. Saving a record in `AnimeMatchPage` / `AnimeEditPage` clears pending proposals (`markResolved`) and silently backfills `externalMeta.relations` in the background (`refreshRelationsInBackground`).

## Pacing, failure backoff, and network policy

| Operation | Background gap | Manual scan gap | Notes |
|---|---|---|---|
| **Refresh** | `5 s` | `2 s` | Up to 3 parallel URL fetches per record (`bangumi.tv` issues subject + relations GETs; a failing relations call never fails the refresh) |
| **Discovery** | `15 s` | `6 s` | Queries 5 sources across up to 2 rounds |
| **Idle poll / no-match cooldown** | `3 min` / `30 days` | — | Consecutive network failures back off `1 h → 6 h → 24 h → 7 days`; offline ticks abort before incrementing failure counts |

- **Network policy (`metadataAutoUpdate` in `storage_config.json`)**: `off`, `noCellular` (default on Android and iOS), or `always` (default on Windows and macOS). Because `connectivity_plus` detects transport type rather than OS metered billing flags, a Wi-Fi hotspot or active VPN appears as non-cellular. Candidate cover prefetching (`metadataPrefetchCovers`) is off by default.
- **Review screen & manual scan (`/metadata-updates`)**: Reached from the cloud-sync button on Management's AppBar (`adaptiveTileRow` multi-column layout at `360 dp` min width). Shows per-field `current → new` checkboxes, **Apply / Ignore**, **Update this page**, **Update all** (double-confirmed), and **Check for updates** (`buildScanQueue` snapshot with live `scanProgress`, bypassing failure backoff, 30-day cooldown, and `metadataAutoUpdate` while honoring dismissals and offline checks; force scan additionally refreshes fresh URLs and opted-in resource tasks).

## Storage and flavor gating

Proposals, attempt timestamps, `autoFetch` job queues, and prefetched covers live in device-local `metadata_updates.json` and `metadata_covers/` under `AnimeStorage.getAppDir()` (unregistered in `data_modules.dart`, so never synced or backed up; pruned automatically when records are deleted). `main.dart`, `management_page.dart`, and `settings_page.dart` gate all entry points behind `AppFlavor.isFull`.
