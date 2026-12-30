# Data Formats

After [v2 activation](sync.md), `.replica-v2/active/` holds `replica.sqlite`, writer identity, sync configuration and verified media. `view/` is a rebuildable display cache. Original module files stop updating. Registry-based ZIP and backup exports exclude the database, identity, credentials and pending queue.

`incrementalBackupEnabled` in `storage_config.json` defaults to false. It controls the format of future local backups. Independent `backups/timeline-v3/` manifests, segments and images stay on this device.

This document specifies the `Anime` domain model (`lib/features/anime/models/anime.dart`), forward-compatible JSON serialization (`extraJson`), and the complete inventory of synced and device-local files persisted by **MyAnime!!!!!**. For per-record WebDAV merge rules see [`sync.md`](sync.md) and [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md); for cour placement see [`features/anime-tracking.md`](features/anime-tracking.md).

## The `Anime` model

### Identity and URLs

- `id` — Stable lowercase UUID v4 across edits, sync, and duplicate merges.
- `title` — Primary display title (Chinese/English); falls back to `titleJa` when omitted.
- `titleJa` — Optional Japanese title (at least one of `title` or `titleJa` is required).
- `season` — Free-text season label (default `"Season 1"`). When `season` still holds a default value (`Season 1` or empty), loading normalizes it to `Season N` if a title explicitly names season `N` (ignoring split-cour markers like `Part 2`), without advancing `modifiedAt` (see [`features/series-linking.md`](features/series-linking.md)).
- `infoUrl` — External database reference page URL.
- `watchUrl` — Custom HTTP(S) streaming or episode page URL.

### Schedule, episodes, and derived status

- `airDayOfWeek` — Broadcast weekday in Japan Standard Time (`1` = Monday … `7` = Sunday; `null` when `effectiveType == AnimeType.allAtOnce`).
- `airTime` — Broadcast time in JST (`"HH:mm"`), supporting late-night Japanese TV notation past midnight such as `"25:00"` (`01:00` the following calendar day).
- `firstAirDate` — Optional premiere date. When `airDayOfWeek` differs from `firstAirDate`'s weekday, both `getEpisodeAirDate()` (JST instant with late-night rollover; blank `airTime` = `23:59` JST) and `getEpisodeCalendarDate()` (JST programming date without midnight rollover) snap forward so episode 1 never precedes `firstAirDate`.
- `startEpisode` / `endEpisode` — Inclusive episode bounds (`startEpisode` defaults to `1`; `endEpisode == null` indicates an open-ended or long-running work; `totalEpisodes = endEpisode! - startEpisode + 1`).
- `episodeStatuses` — Map of episode number to `EpisodeStatus` (`unwatched`, `watched`, `skippedThisWeek`).
- `episodeWeekOffsets` — Map of episode number to integer week shifts; `weekOffsetFor(ep)` sums all offsets with key `<= ep` to model delays or multi-episode premieres.
- **Derived viewing status**: `AnimeViewingStatus` (`completed`, `watching`, `dropped`, `notStarted`) is computed dynamically from `episodeStatuses` and never stored as a separate mutable field.

### `AnimeType` and `AnimeRating`

```dart
enum AnimeType {
  singleCour,   // <= 13 episodes
  halfYear,     // 14-26 episodes
  fullYear,     // 27-52 episodes
  longRunning,  // no end episode set, ongoing
  allAtOnce,    // all episodes released at once
}
```

- `effectiveType` returns `manualType` when set, otherwise `autoType` inferred from `totalEpisodes`.
- `AnimeRating` holds personal scores on a `0–10` scale: optional manual `overall` plus five sub-scores (`visual`, `story`, `character`, `music`, `enjoyment`). `effectiveOverall` returns `overall` when present, otherwise the mean of non-null sub-scores.

### `AnimeExternalMeta` and `AnimeExternalRating`

Optional public metadata fetched from external anime databases (`externalMeta`), strictly separated from user-owned `AnimeRating`:

```json
"externalMeta": {
  "synonyms": ["Frieren at the Funeral"],
  "titleRomaji": "Sousou no Frieren",
  "titleEn": "Frieren: Beyond Journey's End",
  "format": "TV",
  "status": "FINISHED",
  "durationMinutes": 24,
  "genres": ["Adventure", "Drama"],
  "studios": ["Madhouse"],
  "endDate": "2024-03-22T00:00:00.000Z",
  "ratings": [
    {
      "source": "AniList",
      "sourceUrl": "https://anilist.co/anime/154587",
      "score": 9.2,
      "scoreMax": 10.0,
      "votes": 300000,
      "rank": 1,
      "fetchedAt": "2026-08-26T12:00:00.000Z"
    }
  ],
  "relations": [
    {
      "source": "AniList",
      "type": "sequel",
      "targetUrl": "https://anilist.co/anime/182255",
      "title": "葬送のフリーレン 第2期",
      "format": "TV"
    }
  ],
  "refreshedAt": "2026-08-26T12:00:00.000Z"
}
```

- `ratings` (`AnimeExternalRating`) and `relations` (`AnimeExternalRelation`: `prequel`, `sequel`, `parent`, `sideStory`, `summary`, `spinOff`, `alternative`, `other` with `rawType` preserved) are keyed per `source`; `AnimeExternalMeta.mergedWith(other)` updates only fields/sources supplied by the fresh fetch without erasing contributions from other databases.
- Optional `episodeCatalog` (`AnimeEpisodeCatalog`) stores public episode-directory snapshots (`sourceUrl`, `categoryUrl`, `title`, `checkedAt`, `complete`, `pages`).
- Omitted completely from JSON when empty (`hasAnyData == false`). Background refreshes write via `AnimeStorage.patchExternalMeta` without touching `modifiedAt`.
- **Where it travels**: Included in `anime_data.json`, WebDAV sync, backups, ZIP exports, the Local HTTP API, and `.myanimeitem` share/import files; never drawn onto shared PNG cards.

### `AnimeLocalArchive`

Optional record of a user's kept physical or NAS media copy (`localArchive`), omitted when empty:

```json
"localArchive": {
  "archived": true,
  "source": "bd",
  "resolution": "fhd1080p",
  "copies": 2,
  "location": "NAS-01, HDD-C3"
}
```

- `source` (`ArchiveSource`: `bd`, `dvd`, `web`, `tv`, `other`) and `resolution` (`ArchiveResolution`: `uhd2160p`, `fhd1080p`, `hd720p`, `sd480p`, `other`) are independent axes.
- **Where it travels**: Included in `anime_data.json`, WebDAV sync, backups, ZIP exports, and the loopback/Basic-Auth Local HTTP API; **stripped** from `.myanimeitem` exports and never drawn on shared PNG cards because storage locations describe personal infrastructure.

### `AnimeSeriesLink`

Optional curated series membership (`seriesLink`), omitted when empty (see [`features/series-linking.md`](features/series-linking.md)):

```json
"seriesLink": { "seriesId": "0b5d0c1e-7f59-4f3e-9d5e-2a1c1b9e8f00", "order": 2 }
```

```json
"seriesLink": { "standalone": true }
```

- Uses a shared group UUID (`seriesId`) rather than prev/next pointers so deleting or merging records never leaves dangling references. `standalone: true` excludes the record from automatic grouping.
- **Where it travels**: Included in `anime_data.json`, WebDAV sync, backups, and ZIP exports; **stripped on `.myanimeitem` export and dropped on import** so foreign library group IDs never block automatic grouping.

### `categories`, `episodeMapping`, and `resource:<key>` extensions

- **`categories`**: Optional `List<String>` of taxonomy IDs (`["romance", "school"]`). **Exception to omit-when-empty**: an explicit empty list `[]` ("user chose no categories") is serialized and synced so it does not revert to automatic classification; only `null` omits the key. Included in sync, backups, ZIP, and `.myanimeitem` share/import.
- **`episodeMapping`**: Optional source-bound user episode mapping (`sourceUrl`, `group`, `first`, `last`, per-episode `overrides`), advancing `modifiedAt` on manual edit and cleared when `watchUrl` changes.
- **`resource:<sourceKey>`** (e.g. `resource:animeGarden`): Stored on each `Anime` record and preserved automatically across WebDAV sync, backups, and ZIP exports. Holds confirmed `binding`, `season`, episode `offset`, per-release `corrections`, ranking `preferences`, and a bounded paginated release `cache` (up to 1,000 releases within 512 KiB per anime per source, trimming tail rows cleanly if larger; cache-only refreshes preserve `modifiedAt`, while binding/offset/preference edits advance `modifiedAt`). Never stores media credentials or private tracker tokens.

### Compatibility (`extraJson`), UTC timestamps, and JSON formatting

- **Unknown-field preservation (`extraJson`)**: `AnimeData`, `Anime`, and all nested sub-models capture unrecognized JSON keys (and values failing typed casts) into `extraJson`, emit them first in `toJson()`, and union them via `withPreservedUnknownJson` during three-way merges.
- **UTC timestamps**: `modifiedAt` and all sync timestamps use UTC (`DateTime.now().toUtc()`).
- **Pretty-printing**: Every persisted JSON file uses `JsonEncoder.withIndent('  ')`.

## Persisted Data Inventory

Default data root: `Documents/MyAnime` on desktop (customizable via `storage_config.json`) or the app documents directory on mobile.

| Data | Location | Synced | Notes |
| --- | --- | --- | --- |
| Anime library | `anime_data.json` | Yes (Module 1) | Per-record three-way merge by `id` and UTC `modifiedAt` |
| Recommendations, pins, trash & sequel cards | `recommendations.json` | Yes (Module 2) | Conflict-free set/timestamp merge; created on first use |
| In-app playback resume points | `playback_progress.json` | Yes (Module 3) | Conflict-free per-episode LWW merge (`local://` keys for local/SMB files); created on first use |
| User profile (display name & avatar ref) | `profile.json` | Yes (Module 4) | Conflict-free per-field LWW merge; created on first edit |
| SMB media source profiles (no passwords) | `media_sources.json` | Yes (Module 5) | Conflict-free per-ID LWW merge; created when an SMB library is saved |
| Cover art & profile avatars | `images/` | Yes | Additive sync for files referenced by `anime_data.json` or `profile.json` |
| Device UI, layout, reminder, API & AI preferences | `storage_config.json` | No | Device-local settings, custom storage path, and WebDAV/online-AI privacy acknowledgements |
| WebDAV credentials & auto-sync toggle | `webdav_config.json` | No | Device-local WebDAV endpoint and credentials |
| Three-way merge baselines & lock journal | `.sync_base/` | No | Per-module base snapshots, `upload_lock.json`, and sync transaction journal |
| Local v2 backups & image blob store | `backups/backup_*.json`, `backups/blobs/` | No | Content-addressed (`<sha256><ext>`) deduplicated image store with reference-counted GC |
| Background metadata queue & prefetched covers | `metadata_updates.json`, `metadata_covers/` | No | Device-local update proposals, auto-fetch schedules, failure backoff, and optional cover cache |
| AI category & statistics caches | `ai_insights.json`, `ai_insight_cards.json` | No | Device-local rebuildable AI caches |
| Online AI API keys & local GGUF weights | `anime_ai_secrets.json`, `ai_models/` | No | Device-local plaintext `SecretStore` and downloaded GGUF models; never synced or backed up |
| Home-screen widget envelope | Platform shared prefs / iOS App Group | No | `envelope.myanime.upNext` / `myapps_widget.envelope.myanime.upNext` |
| Downloads state, SMB passwords & library DBs | `<AppSupport>/myapps_downloads/`, `<LibraryRoot>/.myanime_index.db` | No | `downloads_config.json`, `downloads_state.json`, `library_transfers.json`, `aria2.session`, `index_cache/`, staging, and portable SQLite indexes |

### Secondary synced modules

#### `recommendations.json`
Stores global and per-anime recommendation trash (`hidden`, `hiddenSequels`), pinned cards (`pinned`, `pinnedSequels`), persisted detail-page `related` lists (including optional `aiReason` and `aiReasonModel`), and `sequelInfo` (up to 600-character synopsis and base64 112 px JPEG `coverThumb` <= 24 KB, deleted automatically when trashed). See [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#the-file-recommendationsjson) and [`sync.md`](sync.md#the-recommendations-file).

#### `playback_progress.json`
Stores active resume points keyed by `<animeId>/<localEpisode>`, `<animeId>/extra/<pageUrl>`, or synthetic path-free `local://` identifiers for downloaded/SMB episodes. Positions under 5% are ignored; passing 95% deletes the entry and marks numbered episodes watched (see [`features/watch-url-lookup.md`](features/watch-url-lookup.md#playback-progress)).

### `profile.json`

Fourth registered module storing the user's optional display name and circular avatar reference (see [`features/profile.md`](features/profile.md) and [`sync.md`](sync.md#the-profile-file)):

```json
{
  "version": 1,
  "displayName": "Yuan",
  "displayNameUpdatedAt": "2026-10-01T14:06:42.530801Z",
  "avatar": "images/avatar_2953ac52-337e-4271-a8e1-bcd97ee416ba.jpg",
  "avatarUpdatedAt": "2026-10-01T14:08:59.163627Z"
}
```

Each field carries an independent UTC timestamp for conflict-free field-level last-writer-wins merging. Clearing a field writes explicit `null` with a fresh timestamp. Each new 512 × 512 JPEG avatar receives a unique `images/avatar_<uuid>.jpg` filename so additive image sync never needs to overwrite existing remote files.

### `media_sources.json` and portable `.myanime_index.db`

- **`media_sources.json`**: Optional fifth module syncing non-secret SMB server profiles (`id`, `name`, `smb.{host,port,share,basePath,username,domain}`, `layout`, `readOnly`, `enabled`, UTC `updatedAt`). SMB passwords remain strictly in device-local `downloads_config.json`.
- **Portable `.myanime_index.db` & `.myanime_index.lock`**: Each mounted library stores a single-file SQLite 3 database (`library_meta` with `uuid` and `revision`, `media_entries`, cascading `media_subtitles`, and `file_fingerprints`). Live transactions execute on a root-scoped local mirror (`index_cache/`) with `PRAGMA journal_mode = DELETE` and publish atomically as sidecar snapshots coordinated by `.myanime_index.lock` (JSON lease with owner `token` and UTC `createdAt`, 60-second TTL, automatic stale-lock recovery). Legacy `.myanime_index.json` indexes migrate automatically on mount. HTTP Range validators live in staging as `*.validator.part`. See [`features/downloads.md`](features/downloads.md).

### `.myanimeitem` (share and file-import format)

- **Version 1 (single anime)**: `{"version": 1, "anime": {...}, "coverImage": "<base64>", "coverImageExt": ".jpg"}`
- **Version 2 (multi-anime bundle)**: `{"version": 2, "items": [{"anime": {...}, "coverImage": "...", "coverImageExt": ".jpg"}, ...]}`

Outbound exports strip `episodeStatuses`, `episodeWeekOffsets`, `localArchive`, and `seriesLink` while preserving `externalMeta`, `categories`, and public episode mappings. Inbound imports assign a fresh UUID, drop any incoming `seriesLink`, validate `coverImageExt` (`\.[A-Za-z0-9]{1,5}`, fallback `.jpg`) and `images/<plain name>` paths, write covers under fresh UUID filenames, and run duplicate conflict resolution on v2 bundles (see [`features/share-and-import.md`](features/share-and-import.md)).
