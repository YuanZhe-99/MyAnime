# Data Formats

Since 2.1.5, `library_meta` in schema 1 adds `uuid` and `revision` on write. Primary mirror names include a SHA-256 digest of the effective directory or tree URI. `.myanime_index.lock` coordinates library writers independently of WebDAV. HTTP validators live in staging as `*.validator.part`.

P3 shared profile ownership and adapters: [shared-ui.md](shared-ui.md). Existing formats and module order are retained.

This page describes the `Anime` data model (`lib/features/anime/models/anime.dart`), the
forward-compatibility pattern used everywhere unknown JSON is encountered, and the full inventory
of files the app persists to disk. For how these records get merged across devices, see
[`sync.md`](sync.md) and [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md). For the
quarter-placement logic built on top of these fields, see
[`features/anime-tracking.md`](features/anime-tracking.md).

## The `Anime` model

### Identity

- `id` — a UUID, stable across edits, sync, and merges.
- `title` — main display title (Chinese/English). If null, `titleJa` is used instead.
- `titleJa` — optional Japanese title. At least one of `title`/`titleJa` must be set.
- `season` — a season identifier string, e.g. `"Season 1"`. Since 1.6.1 a default label
  (`Season 1` or empty) is replaced with `Season N` when a title names season N, without changing
  `modifiedAt` — see [`features/series-linking.md`](features/series-linking.md).

### URLs

- `infoUrl` — source/reference page (also where search results save their source URL).
- `watchUrl` — streaming/watch page.

### Schedule

- `airDayOfWeek` — day of week the anime airs, Japan time, encoded as **Monday = 1 .. Sunday = 7**.
  Null when `effectiveType` is `allAtOnce`.
- `airTime` — air time in Japan time as a string, e.g. `"21:00"`. Late-night broadcast slots use
  values past midnight such as `"25:00"` (meaning 01:00 the following calendar day) — this is a
  real convention in Japanese TV scheduling, and the model's `getEpisodeAirDate()` explicitly
  supports parsing hour values ≥ 24 by adding the duration to midnight of the scheduled broadcast
  date.
- `firstAirDate` — optional first-episode date.

When `airDayOfWeek` disagrees with the weekday of `firstAirDate`, episode dates snap forward to
the next occurrence of the air day, so episode 1 never lands before `firstAirDate`. Both
`getEpisodeAirDate()` (JST timestamp, with late-night rollover applied) and
`getEpisodeCalendarDate()` (JST calendar date, no rollover — stays on the scheduled broadcast date
even for `24:00`/`25:00` times) implement this same forward-snap.

### Episodes

- `startEpisode` — first episode number, default 1.
- `endEpisode` — last episode number; `null` means long-running/unknown end. `totalEpisodes` is
  derived as `endEpisode! - startEpisode + 1` when `endEpisode` is set, else `null`.
- `episodeStatuses` — a per-episode status map (key = episode number) of `EpisodeStatus`
  (`unwatched`, `watched`, `skippedThisWeek`).
- `episodeWeekOffsets` — cumulative week adjustments for batch premieres, delays, and schedule
  corrections. `weekOffsetFor(episodeNumber)` sums every offset entry whose key is `<=` the
  requested episode number, and that cumulative offset feeds directly into both episode-date
  getters and into quarter placement (see
  [`features/anime-tracking.md`](features/anime-tracking.md)).

### Status derivation

Viewing status (`AnimeViewingStatus`: `completed`, `watching`, `dropped`, `notStarted`) is
**derived from `episodeStatuses`**, not stored as a separate field. There is no persisted "status"
value to fall out of sync with the episode data.

### `AnimeType`

```dart
enum AnimeType {
  singleCour,   // ≤13 episodes
  halfYear,     // 14–26 episodes
  fullYear,     // 27–52 episodes
  longRunning,  // no end episode set, ongoing
  allAtOnce,    // all episodes released at once (Netflix style)
}
```

- `autoType` infers the type purely from episode count via the thresholds above.
- `manualType` is an optional override that, when set, **always takes precedence**: `effectiveType`
  returns `manualType` if present, otherwise falls back to `autoType`.

### `AnimeRating`

Optional per-anime rating with a manual overall score plus five sub-scores, all on a 0–10 scale:

- `overall` — manual overall score.
- `visual`, `story`, `character`, `music`, `enjoyment` — sub-scores (visual/direction, story,
  character, music/sound, enjoyment/recommendation).

`effectiveOverall` returns `overall` when set; otherwise it averages whichever sub-scores are
non-null (`scores.fold(...) / scores.length`), returning `null` only when every sub-score is also
null. In short: **manual overall wins; if empty, the effective overall is the average of filled
sub-scores.**

### `AnimeExternalMeta` and `AnimeExternalRating`

Optional per-anime record of **public metadata pulled from external anime databases** by the online
search (see [`features/multi-source-search.md`](features/multi-source-search.md)). Stored under the
`externalMeta` key:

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
  "refreshedAt": "2026-08-26T12:00:00.000Z"
}
```

- `synonyms` — alternate titles in any language, as reported by the sources.
- `titleRomaji` / `titleEn` — romanized and English titles. These do **not** replace `title` /
  `titleJa`; they are extra names, used for display, for the search dialog's "all titles" sheet, and
  as cross-language backfill queries.
- `format` — release format (`TV`, `MOVIE`, `OVA`, `ONA`, `SPECIAL`), stored as the source reports
  it. This is **not** `AnimeType`: `AnimeType` describes cour length and drives scheduling, while
  `format` is descriptive metadata only.
- `status` — broadcast status as the source reports it (`FINISHED`, `RELEASING`, `Finished Airing`,
  …). Deliberately unnormalized: viewing status stays derived from `episodeStatuses`, and this
  field never feeds it.
- `durationMinutes` — per-episode runtime.
- `genres`, `studios` — tags and animation studios.
- `endDate` — date the final episode aired, when known.
- `refreshedAt` — UTC timestamp of the last refresh.
- `watchProgress` — **removed in 1.9.9** when Anime1.me shut down (previously 1.5.7–1.9.8). Any
  `watchProgress` object already present inside `externalMeta` in stored JSON is preserved verbatim
  through `extraJson` so older and newer records round-trip without data loss.
- `relations` — since 1.6.0, the related works the databases list, as `AnimeExternalRelation`
  entries:

  ```json
  "relations": [
    {
      "source": "AniList",
      "type": "sequel",
      "targetUrl": "https://anilist.co/anime/12345",
      "title": "葬送のフリーレン 第2期",
      "format": "TV"
    },
    {
      "source": "AniList",
      "type": "other",
      "targetUrl": "https://anilist.co/anime/67890",
      "title": "Crossover Short",
      "format": "ONA",
      "rawType": "CHARACTER"
    }
  ]
  ```

  `source` is the database's display name and `targetUrl` the related work's page there. `type` is
  normalised to `prequel`, `sequel`, `parent`, `sideStory`, `summary`, `spinOff`, `alternative` or
  `other`; when the source's own name maps to `other`, it is kept verbatim as `rawType`. `title` and
  `format` are what the source reports (Jikan and bangumi.tv give no format). Only anime targets are
  kept. A `type` this build does not recognise is preserved verbatim on write rather than
  downgraded to `other`, and unknown keys inside each entry survive as everywhere else. Written only
  by a refresh, through `AnimeStorage.patchExternalMeta`, never touching `modifiedAt`; search results
  never carry relations. The key is omitted when the list is empty. Series linking reads it — see
  [`features/series-linking.md`](features/series-linking.md).

**`ratings` is separate from `AnimeRating` on purpose.** `AnimeRating` holds the *user's own* scores
and is never written by a fetch; `externalMeta.ratings` holds each external database's score,
normalized onto a 10-point scale (`scoreMax`, default `10`). Every entry keeps the `sourceUrl` it
was read from, which is exactly what a later refresh re-queries — see the refresh flow in
[`features/multi-source-search.md`](features/multi-source-search.md). Entries are keyed by `source`:
refreshing one source replaces that source's entry and leaves the others alone.

`AnimeExternalMeta.mergedWith(other)` implements that fold. Scalar and list fields are taken from
`other` only when it actually supplies them, so refreshing against AniList — which reports no
studios for some titles — never erases the studios bangumi.tv contributed. `relations` are replaced
per source like `ratings`: a source that supplies any replaces its own earlier list, and the other
sources' lists are kept.

**The whole object is omitted when empty**, following the same rule as `AnimeLocalArchive`:
`hasAnyData` is false for an all-empty record, `Anime.toJson()` then writes no `externalMeta` key,
and `Anime.fromJson()` discards an all-empty parsed record. An anime that never had a search result
applied serializes exactly as it did before this field existed.

**Where it does and does not travel.** Unlike `AnimeLocalArchive`, this is public information about
the work rather than personal infrastructure, so it is **not** stripped from share files. Every part
of it — `ratings`, `watchProgress` and `relations` included — travels the same way:

| Surface | Included? |
|---|---|
| `anime_data.json` on disk | **Yes** |
| WebDAV sync | **Yes** — rides the ordinary whole-record merge, no sync-layer change |
| Backup bundles | **Yes** |
| Local HTTP API | **Yes** |
| Shared image cards | **No** — never drawn |
| `.myanimeitem` share files | **Yes** — public metadata, not personal data; import carries it through since 1.6.0 (earlier builds dropped it on import) |

### `AnimeLocalArchive`

Optional per-anime record of a **downloaded local copy** — whether one is kept, at what quality, in
how many copies, and where. Stored under the `localArchive` key:

```json
"localArchive": {
  "archived": true,
  "source": "bd",
  "resolution": "fhd1080p",
  "copies": 2,
  "location": "NAS-01, HDD-C3"
}
```

- `archived` — whether a local copy is kept. This is the "big switch"; everything else is detail.
- `source` — `ArchiveSource`: `bd`, `dvd`, `web`, `tv`, `other`. Displayed as `BD`/`DVD`/`WEB`/`TV`.
- `resolution` — `ArchiveResolution`: `uhd2160p`, `fhd1080p`, `hd720p`, `sd480p`, `other`.
  Displayed as `2160p`/`1080p`/`720p`/`480p`. Source and resolution are separate axes, so `BD`
  `1080p` and `WEB` `1080p` are distinguishable.
- `copies` — how many archived copies are kept (a positive integer).
- `location` — free-text repository code or physical location. Free text deliberately, so several
  codes can be listed in one field when the copies live in different places.

Both enums serialize by their Dart `.name`, matching `AnimeType` and `EpisodeStatus`. The enum
member names are storage identifiers, not display strings — `fhd1080p` is what lands on disk,
`1080p` is what the user sees.

**The whole object is omitted when empty.** `AnimeLocalArchive.hasAnyData` is
`archived || <any detail set> || extraJson.isNotEmpty`; `Anime.toJson()` writes a `localArchive` key
only when that is true, and `Anime.fromJson()` discards an all-empty parsed record. An anime that
never touched the feature therefore serializes byte-identically to how it did before the feature
existed — which is why adding it required no change to the WebDAV request goldens.

**Where it does and does not travel.** This is personal infrastructure information, so:

| Surface | Included? |
|---|---|
| `anime_data.json` on disk | **Yes** |
| WebDAV sync (the user's own devices) | **Yes** — no sync-layer change was needed; the field rides the ordinary whole-record merge |
| Backup bundles | **Yes** — backups carry `anime_data.json` verbatim |
| Local HTTP API (`/anime/list` etc.) | **Yes** — loopback-bound and Basic-Auth protected |
| Shared image cards | **No** — never drawn |
| `.myanimeitem` share files | **No** — stripped alongside `episodeStatuses`/`episodeWeekOffsets` |

See [`features/share-and-import.md`](features/share-and-import.md) for the sharing side of that
table.

### `AnimeSeriesLink`

Optional (1.6.0) record of the **series** the user placed an anime in — see
[`features/series-linking.md`](features/series-linking.md). Stored under the `seriesLink` key, in one
of two shapes:

```json
"seriesLink": {
  "seriesId": "0b5d0c1e-7f59-4f3e-9d5e-2a1c1b9e8f00",
  "order": 2
}
```

```json
"seriesLink": { "standalone": true }
```

- `seriesId` — a lowercase UUID v4 shared by every member of one curated series.
- `order` — optional positive integer: the member's position after the user reordered the series.
- `standalone` — written only when `true`: the user took the record out of every series. If a
  hand-edited file carries both `standalone` and `seriesId`, `standalone` wins and `seriesId` is
  preserved untouched.

Membership is a shared group id, not prev/next pointers, so no record ever references another
record's `id`: deleting, merging or importing a record cannot leave a dangling link. A record
without the key is an **auto** record that the app groups by itself; nothing about a derived series
is stored.

**The whole object is omitted when empty** (`hasAnyData`), as for `AnimeLocalArchive`, so a library
the user never curated serializes byte-identically to 1.5.7 and needs no migration. The object has
its own `extraJson`, which `withPreservedUnknownJson` deep-merges; unparseable values — a numeric
`seriesId`, a string `order` — are preserved verbatim and treated as absent.

**Where it does and does not travel.**

| Surface | Included? |
|---|---|
| `anime_data.json` on disk | **Yes** |
| WebDAV sync | **Yes**, verbatim — rides the ordinary whole-record merge, no sync-layer change |
| Backup bundles | **Yes**, verbatim |
| ZIP export and import | **Yes**, verbatim |
| Local HTTP API | **No** — unchanged; the API's own record projection does not include it |
| Shared image cards | **No** |
| `.myanimeitem` share files | **No** — stripped on export **and dropped on import**. A foreign `seriesId` means nothing in another library and would pin the imported record out of automatic grouping. This differs on purpose from `localArchive`, which import carries through. |

### `categories`

Since 1.6.0, the user's own classification (see
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)): a JSON
list of category ids from the app's taxonomy.

```json
"categories": ["romance", "school"]
```

| Stored value | Meaning |
|---|---|
| key absent | Automatic: categories come from the genre mapping, else the on-device model |
| a non-empty list | The user's choice; it wins |
| `[]` | The user decided there are no categories; it wins too |

**This is the one exception to omit-when-empty.** `[]` is written, synced and backed up, because
dropping it would turn "none" back into automatic. Only an absent field (`null` in Dart) omits the
key. Ids this build does not know are kept and written back but not shown; a value that is not a
list of strings is preserved verbatim in `extraJson` and treated as absent. The field is not personal
data: it syncs through the ordinary whole-record merge, is included in backups and ZIP export, and
stays in `.myanimeitem` share files and survives their import. Classifications the model produced
are **not** stored here — they live in `ai_insights.json` (below).

### Compatibility: unknown-JSON-field preservation (`extraJson`)

`Anime`, `AnimeRating`, `AnimeLocalArchive`, `AnimeExternalMeta`, `AnimeExternalRating`, and
`AnimeData` (the top-level `{animes: [...]}` container) each carry an `extraJson` map holding any JSON keys the current app version doesn't
recognize. The pattern:

- `fromJson()` computes `extraJson` as "every key in the raw JSON minus the known keys for this
  type" (via an internal `_unknownJson` helper), and also routes any value that fails to parse as
  its expected type (e.g. a rating sub-score that isn't a `num`) back into `extraJson` instead of
  discarding it.
- `toJson()` starts from a copy of `extraJson` and then overlays the known fields on top, so
  unknown keys ride along unchanged.
- `withPreservedUnknownJson(sources)` merges `extraJson` from multiple candidate sources (e.g. the
  local and remote copy of the same record during a sync merge) so a field unknown to *this*
  version of the app, but present on either side, survives the merge.

This is what lets an older app version avoid silently deleting a field introduced by a newer
version during ordinary saves, imports, or sync merges — see the merge engine in
[`algorithms/three-way-merge.md`](algorithms/three-way-merge.md) for how `extraJson` participates
in per-record sync merges specifically.

### Timestamps

`modifiedAt` is a `DateTime`, always stored and compared in **UTC** (`DateTime.now().toUtc()`).
Local-time `modifiedAt` values would break sync conflict detection, since the three-way merge
algorithm compares `modifiedAt` timestamps from devices that may be in different timezones — see
[`sync.md`](sync.md).

### JSON pretty-printing

All JSON written to disk — data files, sync uploads, backups — uses
`JsonEncoder.withIndent('  ')`. This is not just cosmetic: sync writes merged JSON with the same
formatting as local `AnimeStorage` saves, so an unchanged file hits a raw string-equality fast path
on the next sync instead of triggering a spurious re-upload.

## Persisted Data Inventory

The default app data directory is `Documents/MyAnime` on desktop, or the platform app documents
directory on mobile. Custom storage paths are stored in `storage_config.json`; changing the path
migrates data files, backups, and images.

| Data | File | Synced | Notes |
| --- | --- | --- | --- |
| Anime records | `anime_data.json` | Yes | Per-record by `id` and `modifiedAt`; unknown fields preserved |
| Recommendation trash bins and related lists | `recommendations.json` | Yes | Since 1.6.2: the global trash, trashed missing-sequel cards, and each record's persisted Related list with its own trash; since 1.6.3 also pins and each missing sequel's synopsis and cover thumbnail; since 1.8.12 each related AI reason records the model identity that wrote it (`aiReasonModel`); conflict-free set merge; created only when first needed |
| Playback progress | `playback_progress.json` | Yes | Since 1.6.5: the resume point of each episode played in the app; newer position wins per key, finished episodes stay deleted; conflict-free; created only when first needed |
| Profile (display name and avatar) | `profile.json` | Yes | Since 1.7.0: the user's display name and avatar path, each with its own timestamp; last writer wins per field; conflict-free; created only when first set |
| Synced SMB media source profiles | `media_sources.json` | Yes | Since 2.1.0: optional fifth module carrying password-free SMB server profiles (`host`, `port`, `share`, `basePath`, `username`, `domain`, `layout`, `readOnly`); conflict-free per-id LWW merge; created only when an SMB library is saved |
| Cover images and avatar | `images/` | Yes | Referenced-only additive sync by filename; since 1.7.0 also the profile avatar (`images/avatar_<uuid>.jpg`) |
| Theme mode | `storage_config.json` | No | Device-specific preference |
| Locale | `storage_config.json` | No | Device-specific preference |
| Calendar week start day | `storage_config.json` | No | Device-specific preference, default Sunday, ignored while Japanese home calendar layout is active |
| Home calendar layout | `storage_config.json` | No | Device-specific local-vs-Japanese calendar label preference |
| Home calendar time basis | `storage_config.json` | No | Device-specific JST-vs-local date grid preference; anime schedule timestamps remain JST-based |
| Home calendar view format | `storage_config.json` | No | Device-specific last-used calendar view (`homeCalendarFormat`: `twoWeeks` or `week`; absent means the default full month) |
| List column count, per module | `storage_config.json` | No | Device-specific column preference for the home, management and statistics lists (`homeListColumns` / `manageListColumns` / `statsListColumns`: 1–4; absent means auto, i.e. fill whatever the width allows) |
| Manage view mode and series sort | `storage_config.json` | No | Device-specific (1.6.2): `manageViewMode` (`series`; absent means the quarter view) and `manageSeriesSort` (`title` or `modified`; absent means newest premiere first) |
| Storage path override | `storage_config.json` | No | Device-specific path |
| Auto-backup enabled | `storage_config.json` | No | Device-specific config |
| Backup retention days | `storage_config.json` | No | Device-specific config |
| Reminder enabled/time/last reminder date | `storage_config.json` | No | Device-specific local-time reminder config and internal state |
| Home-screen widget snapshot | Android `myapps_widget` shared preferences / iOS App Group `UserDefaults`, key `envelope.myanime.upNext` / `myapps_widget.envelope.myanime.upNext` (1.9.5; a MyApps-Widget envelope). Until 1.9.4: `MyAnimeWidget` / `myanime_widget_snapshot`, still read as a fallback | No | Outside the app data directory; derived from `anime_data.json` and rewritten on every change; never backed up or shared. See [`features/home-screen-widgets.md`](features/home-screen-widgets.md) and [`shared-widget.md`](shared-widget.md) |
| API server enabled/listen address/port/credentials | `storage_config.json` | No | Local desktop config; credentials must not be committed |
| Tray and launch-at-startup preferences | `storage_config.json` | No | Local desktop config |
| Kana tab shown | `storage_config.json` | No | Device-specific `kanaTabEnabled`; absent means hidden (1.6.0) |
| Interface style | `storage_config.json` | No | Device-specific `uiStyle` (1.7.1); written only as `"material3"` when Material 3 is chosen; absent means Expressive (the default, which also shows the compact floating navigation bar) |
| Navigation position | `storage_config.json` | No | Device-specific `navPlacement` (1.7.2); written only as `"sideOnWide"` or `"side"`; absent means `bottom`, the bottom bar on every window (the default, for both interface styles); unknown values read as `bottom` |
| Navigation rail side | `storage_config.json` | No | Device-specific `navRailRight` (1.7.2); written only as `true` when the side rail sits on the right; absent means left (both interface styles) |
| Bottom navigation bar style (superseded) | `storage_config.json` | No | Device-specific `classicNavBar` (1.7.0), replaced by `uiStyle` in 1.7.1: still read once as Material 3 when it is `true`, and removed on the next interface-style write |
| On-device AI switch and model-size preference | `storage_config.json` | No | Device-specific `onDeviceAiEnabled` and `onDeviceAiPreferFast` (Android); absent means off (1.6.0) |
| Automatic categories | `storage_config.json` | No | Device-specific `autoCategoriesEnabled`; absent means off (1.6.0) |
| Recommendations | `storage_config.json` | No | Device-specific `recommendationsEnabled`; absent means off (1.6.0) |
| Home-screen widget text size | `storage_config.json` | No | Device-specific `widgetTextScale` (1.9.4): a number from 0.9 to 1.5; absent means 1.0. Since 1.9.7 it applies to the large (2×2) widget only. Copied into the widget snapshot as `textScale` |
| Strip widget text size | `storage_config.json` | No | Device-specific `widgetStripTextScale` (1.9.7): a number from 0.9 to 1.5 for the 2×1 strip; absent means "same as `widgetTextScale`", so it is always written once set, including 1.0. Copied into the widget payload as `stripTextScale` |
| WebDAV configuration | `webdav_config.json` | No | Local secret/config only |
| Sync base snapshots | `.sync_base/anime_data.json`, `.sync_base/recommendations.json`, `.sync_base/playback_progress.json`, `.sync_base/profile.json`, `.sync_base/media_sources.json` | No | Local merge tracking, one per module |
| Local backups | `backups/backup_*.json` | No | Local recovery; v2 bundles reference deduplicated image blobs |
| Backup image blobs | `backups/blobs/` | No | Content-addressed (`sha256`), shared across backups, reference-counted GC |
| Background update queue | `metadata_updates.json` | No | Per-device attempt/backoff state plus downloaded update candidates; rebuildable cache |
| Prefetched candidate covers | `metadata_covers/` | No | Only when cover prefetch is enabled; pruned when its proposal is resolved |
| Background update policy | `storage_config.json` | No | Device-specific `metadataAutoUpdate` (`off`/`noCellular`/`always`; absent means `noCellular` on mobile, `always` on desktop) and `metadataPrefetchCovers` |
| On-device AI results | `ai_insights.json` | No | Per-device cache of AI category classifications (1.6.0); not backed up; rebuildable; pruned of deleted records on load. Its `hiddenRecommendations` list was the per-device *Not interested* list in 1.6.0–1.6.1 and is migrated to `recommendations.json`, then left empty, since 1.6.2 |
| AI insight cards | `ai_insight_cards.json` | No | Per-device cache of the Statistics insight cards (1.9.1), keyed `statsSummary` and `statsRanking`: `{"version": 1, "insights": {<view>: <AiInsightEntry>}}`; not backed up; rebuildable; regenerated when its fingerprint changes |
| Downloads state, credentials & portable indexes | `downloads_config.json`, `downloads_state.json`, `downloads_library.json`, `library_transfers.json`, `aria2.session`, `index_cache/`, `<LibraryRoot>/.myanime_index.db` | No | Since 2.1.0 (upgraded from legacy `.myanime_index.json` to SQLite `.myanime_index.db` with auto-migration): live outside `AnimeStorage.getAppDir()` (under `<ApplicationSupportDirectory>/myapps_downloads/` and each library root); SMB passwords, local paths, library sort/custom order, staging files, and portable SQLite indexes never sync and never enter backups or ZIP exports |

`metadata_updates.json` and `metadata_covers/` are neither synced nor backed up, and that needs no
special handling: the sync and backup engines only touch the file names registered in
`ModuleRegistry` plus `images/`, and neither is registered in `lib/app/data_modules.dart`. Both do
live under `AnimeStorage.getAppDir()`, so a storage-path change carries them along. See
[`features/metadata-auto-update.md`](features/metadata-auto-update.md).

`ai_insights.json` (1.6.0) and `ai_insight_cards.json` (1.9.1) follow the same mechanism: they are not registered either, so they are neither
synced nor backed up, and they move with the storage path. The first one's schema is in
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md).

`recommendations.json` (1.6.2) is the opposite case: it **is** registered, as the second module
after `anime_data.json`, so it syncs, is backed up, is included in ZIP export, and has its own
`.sync_base/recommendations.json`. Its schema, and why its merge never produces a conflict, are in
[`features/categories-and-recommendations.md`](features/categories-and-recommendations.md#the-file-recommendationsjson)
and [`sync.md`](sync.md#the-recommendations-file). It refers to library records by id only; the
only titles it stores are the database titles of trashed sequels, plus any generated reasons. Since
1.6.3 it also holds pins and, per missing sequel still shown, the database's synopsis (at most 600
characters) and a base64 JPEG cover thumbnail (112 px wide, at most 24 KB) — public data about the
work, deleted when the card is trashed. The thumbnail is deliberately **not** a file in `images/`,
whose sync never deletes. It is not part of `.myanimeitem` share files.

`playback_progress.json` (1.6.5) is the third registered module, so it also syncs, is backed up,
is included in ZIP export, and has its own `.sync_base/playback_progress.json`. It holds one resume
point per episode played in the in-app native player:

```json
{
  "version": 1,
  "entries": {
    "3f2b…/7": {
      "animeId": "3f2b…",
      "episode": 7,
      "pageUrl": "https://example.com/episodes/19159",
      "positionMs": 754000,
      "durationMs": 1420000,
      "updatedAt": "2026-09-26T12:34:56.000Z"
    },
    "3f2b…/extra/https://example.com/episodes/20001": {
      "animeId": "3f2b…",
      "pageUrl": "https://example.com/episodes/20001",
      "positionMs": 120000,
      "durationMs": 600000,
      "updatedAt": "2026-09-25T08:00:00.000Z"
    }
  }
}
```

Keys are `<animeId>/<localEpisode>` — the same local numbering as `episodeStatuses` — and
`<animeId>/extra/<pageUrl>` for extra pages without a local number. Entries are sorted by key and
unknown keys survive at both levels. A position under 5% of the episode is never written, and a
position past 95% deletes the entry (see
[`features/watch-url-lookup.md`](features/watch-url-lookup.md#playback-progress-165)). It stores
no media address or credential; `pageUrl` is the public episode page. It is not part of
`.myanimeitem` share files.

`profile.json` (1.7.0) is the fourth registered module, so it also syncs, is backed up, is included in
ZIP export, and has its own `.sync_base/profile.json`. It holds the user's display name and avatar
(see [`features/profile.md`](features/profile.md)):

```json
{
  "version": 1,
  "displayName": "Yuan",
  "displayNameUpdatedAt": "2026-10-01T14:06:42.530801Z",
  "avatar": "images/avatar_2953ac52-337e-4271-a8e1-bcd97ee416ba.jpg",
  "avatarUpdatedAt": "2026-10-01T14:08:59.163627Z"
}
```

- `displayName` / `displayNameUpdatedAt` — the name and when it last changed (UTC). Trimmed on save;
  clearing it writes `"displayName": null` with a new timestamp.
- `avatar` / `avatarUpdatedAt` — the avatar as a path relative to the data directory
  (`images/avatar_<uuid>.jpg`, a 512 x 512 JPEG) and when it last changed (UTC). A removed avatar is
  written as an explicit `"avatar": null` with its timestamp, so the removal syncs.
- A field is written only once it has a timestamp; a field with no timestamp means "never set" and
  always loses a merge to one that was set. Each field merges by last writer wins, independently of
  the other — see [`sync.md`](sync.md#the-profile-file). Unknown keys survive. `version` is `1`.
- The avatar image is an ordinary file in `images/`, so it syncs through the engine's referenced-only
  additive image phase (the module reports it through `profileReferencedImages`), and is backed up and
  exported with the other images. Each new avatar gets a fresh file name, because image sync never
  overwrites an existing file; replaced avatars are deleted locally only, so old ones remain on the
  WebDAV server and other devices.
- Builds older than 1.7.0 never request `profile.json`, so it does not affect them.
- It is not part of `.myanimeitem` share files.

### `storage_config.json`

Holds every device-local preference from the table above that isn't WebDAV configuration: theme
mode, locale, calendar week-start/layout/time-basis/view-format preferences, storage path override,
auto-backup enabled + retention days (`backupRetentionDays`), reminder settings, API server
enabled/listen address/port/credentials, tray/launch-at-startup preferences, and the background
metadata-update settings (`metadataAutoUpdate`, `metadataPrefetchCovers`), the per-module list
column counts (`homeListColumns`, `manageListColumns`, `statsListColumns`), whether the Kana
tab is shown (`kanaTabEnabled`, written only when on), and the on-device AI switch and "Prefer the
faster model" preference (`onDeviceAiEnabled`, `onDeviceAiPreferFast`, each written only when on;
see [`on-device-ai.md`](on-device-ai.md)), and whether automatic categories are on
(`autoCategoriesEnabled`, written only when on), and whether recommendations are on
(`recommendationsEnabled`, written only when on), and since 1.6.2 the Manage tab's view and
series sort (`manageViewMode`, `manageSeriesSort`, each written only when not the default). Since 1.7.1 it also holds the interface style (`uiStyle`, written only as `"material3"`; absent means Expressive, including its compact floating navigation bar). The 1.7.0 key `classicNavBar` is superseded: still read once as Material 3, removed on the next write. Since 1.7.2 it also holds the navigation position (`navPlacement`, written only as `"sideOnWide"` or `"side"`; absent means the bottom bar on every window) and the rail side (`navRailRight`, written only as `true`). None of this file is
synced — it is intentionally device-specific, which is the right home for a network policy that
should differ between a desktop on Ethernet and a phone on a data plan.

### `webdav_config.json`

WebDAV connection details and sync preferences (server URL, credentials, auto-sync toggle). Never
synced itself — it's the configuration that drives sync, not data sync would touch. See
[`sync.md`](sync.md).

### `.sync_base/`

Holds `.sync_base/anime_data.json`, the last-known-merged snapshot used as the three-way merge
base on the next sync — and since 1.6.2 `.sync_base/recommendations.json`, since 1.6.5
`.sync_base/playback_progress.json`, since 1.7.0 `.sync_base/profile.json`, and since 2.1.0
`.sync_base/media_sources.json`, the same for those modules — and `.sync_base/upload_lock.json`,
which lets the next launch detect an upload that was interrupted mid-flight. See [`sync.md`](sync.md)
for how both are used.

### `backups/`

- `backups/backup_*.json` — backup bundles (format v2 described in
  [`backup-restore.md`](backup-restore.md)).
- `backups/blobs/<sha256><ext>` — content-addressed image blobs referenced by bundles via an
  `_imageRefs` map.

### `.myanimeitem` (share/file-import format)

JSON file used for exporting/importing individual or multiple anime (see
[`features/share-and-import.md`](features/share-and-import.md) for the surrounding UI flow).

- **Version 1** (single anime): `{"version": 1, "anime": {...}, "coverImage": "<base64>",
  "coverImageExt": ".jpg"}` — `coverImage`/`coverImageExt` are optional.
- **Version 2** (multi-anime bundle): `{"version": 2, "items": [{"anime": {...}, "coverImage":
  "<base64>", "coverImageExt": ".jpg"}, ...]}` — each item has the same optional cover fields as
  v1.
- On import, `coverImageExt` is used only when it is a dot plus one to five ASCII letters or digits
  (otherwise `.jpg`), and a record's own `coverImage` is kept only when it is `images/<plain name>`
  (1.6.7); the cover is always written under a fresh UUID name inside `images/`.

Export strips personal data (`episodeStatuses`, `episodeWeekOffsets`, `localArchive`, and since
1.6.0 `seriesLink`) from each `anime` payload before writing. Import always assigns a new UUID and
never overwrites an existing local record; it drops any `seriesLink` a file carries, and since 1.6.0
it carries `externalMeta` through (earlier builds dropped it on import although export kept it);
`categories` is neither stripped on export nor dropped on import (1.6.0); multi-anime bundle imports run the same conflict detection as
[`features/duplicate-detection.md`](features/duplicate-detection.md) to decide whether an
incoming record collides with a local one, offering keep-local/use-imported/merge per conflict.


## Episode directory and corrections (1.6.4)

Optional externalMeta.episodeCatalog stores sourceUrl, categoryUrl, title, catId, indexTitle, indexEpisodes, UTC checkedAt, complete and pages (url/title/label/group). Optional Anime.episodeMapping stores sourceUrl, group, first, last and overrides keyed by local episode number. Bounds are inclusive site numbers; an empty override leaves an episode unmapped. Derived links are recomputed from the current record and these inputs. Unknown fields survive JSON round trips; existing records need no migration. Cache writes preserve modifiedAt; manual corrections update it. Both fields travel through existing sync, backup and item-import paths; no media URL, token or cookie is serialized.

## AI sources and WebDAV privacy

MyApps-AI v0.6.4 is explicitly split into runtime, platform, models, local UI and llama.cpp packages. Settings uses the unified section skeleton. Global source selection is device-local (`aiSourceSelection`), defaults to system AI, and never chooses online as fallback. Qwen3.5 0.8B/2B Q4_K_M and Gemma 4 E2B Q4_0 run on CPU by default; the GPU is used only when turned on in the source section and only where verified, and GPU failures are recorded on the device. Custom GGUF models can be added from a Hugging Face repository after a mandatory warning, and models can be renamed. The device-local keys `aiComputePreference`, `aiGpuFailures`, `aiCustomModels` and `aiModelAliases` never sync and never enter backups. Downloads require explicit actions, use pinned URLs and SHA-256, and live under `ai_models/` outside data modules, sync, backup and ZIP. Model leases prevent removal during use. Source switches cancel old work and release model resources. System proofreading remains independent in MyNihongo.

WebDAV notice version 1 must be acknowledged on each device before connection testing, manual/force sync or background sync. The record is in device-local storage_config.json. Existing configurations stay intact while sync is paused; the WebDAV page displays a review banner. Declining saves no configuration and makes no request. JSON/images have no application-level encryption; HTTPS protects transit, HTTP does not. Wire format, locks and conflict policy remain unchanged.

Online sources use shared online UI/backend and MyApps-UI inputs. Provider records and plaintext API keys are device-local; keys use SecretStore and never enter sync/backup/ZIP. Explicit selection and host-specific privacy acknowledgement are required. Prompts contain category/recommendation inputs; no online fallback. An online source holds several models; selections are `online:model:<source>:<model>`, and earlier `provider:<id>` selections keep working.

## Anime Garden · 2.0.0

Full builds open Anime Garden from anime details and look up Bangumi IDs, aliases and seasons. The source picker is independent of the single-link player. Optional `resource:animeGarden` extensions on each anime carry confirmed bindings, numbering offsets, preferences and a bounded first page of metadata. They inherit record-level conflict prompts, WebDAV, backup and ZIP behavior. Cached results expire after one hour and refresh on demand. Store builds preserve data and disable access and requests.

Each source implements `ResourceAdapter` and registers a factory in `resourceSources`. Adapters own transport, authentication, matching, pagination and link validation. Bindings and caches are isolated by `resource:<source key>`.

`binding` is an adapter-defined string. `season` and `offset` control episode parsing. `corrections` stores overrides by hash or by provider, release ID and title. `preferences` only affects ordering. `cache` holds the query, match identity, UTC timestamp, public next cursor and accumulated paginated rows (up to 1,000 rows within a 512 KiB budget per anime per source; tail rows trim cleanly if oversized instead of dropping the snapshot). Manual bindings take priority. Cache writes preserve `modifiedAt`. Explicit binding, correction and preference changes advance it.

## 2.0.1 · Auto Fetch

`autoFetchResources` in `storage_config.json` defaults to false. In `metadata_updates.json`, `autoFetch.jobs` tracks waiting, attempt time, reservations and failure counts per task. `autoFetch.recent` holds the last 24 hours of automatic tasks. Both files are device-local.

## Phase 2 · Device-Local Downloads, Portable Library DBs & Synced SMB Profiles

Download tasks, device-local configs/passwords/library sort order, staging folders, and portable per-library SQLite indexes (`downloads_config.json`, `downloads_state.json`, `downloads_library.json`, `library_transfers.json`, `aria2.session`, `index_cache/*.db`, and `<LibraryRoot>/.myanime_index.db`, automatically migrating legacy `.myanime_index.json` / `index_*.json`) live outside `AnimeStorage.getAppDir()` and never enter WebDAV sync, backups, or ZIP exports. Synced `playback_progress.json` records local/SMB episodes under path-free `local://` logical identifiers only.

`media_sources.json` is the optional fifth module registered in `lib/app/data_modules.dart` (`mediaSources`), created only when an SMB library is configured. It syncs password-free SMB server profiles (`id`, `name`, `smb.{host,port,share,basePath,username,domain}`, `layout`, `readOnly`, `enabled`, `updatedAt`) with conflict-free per-id LWW merge (`mergeMediaSourcesJson`). SMB passwords stay strictly device-local in `downloads_config.json`. See [`features/downloads.md`](features/downloads.md).
