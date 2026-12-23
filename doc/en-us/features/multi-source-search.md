# Multi-Source Search

`lib/features/anime/services/anime_search_service.dart` (built on the five metadata adapters and `MetadataClient.mergeResults` in `packages/myapps_resources`) provides cross-language anime search, candidate merging, and by-URL metadata refresh in **`full` builds only** (see [`../architecture.md`](../architecture.md)).

## Sources and supplied metadata

Each query fetches up to 10 candidates per provider across five public sources (treating individual source failures as empty results so a single unreachable site never blocks search):

| Field | `bangumi.tv` (v0 API) | MyAnimeList (Jikan v4) | AniList (GraphQL) | `acgsecrets.hk` (JSON-LD) | `filmarks.com` (HTML) |
|---|---|---|---|---|---|
| `title` / `titleJa` | ✅ | ✅ | ✅ | ✅ | title only |
| `titleRomaji` / `titleEn` | — | ✅ | ✅ | — | — |
| `synonyms` | ✅ (`infobox`) | ✅ | ✅ | ✅ | — |
| `episodes` | ✅ | ✅ | ✅ | when present | — |
| `firstAirDate` | ✅ | ✅ | ✅ | ✅ | — |
| `endDate` | ✅ (`infobox`) | ✅ | ✅ | — | — |
| `airDayOfWeek` | ✅ (`infobox`) | ✅ | ✅ | — | — |
| `airTime` | — | ✅ (JST only) | ✅ | — | — |
| `format` / `status` | — | ✅ | ✅ | — | — |
| `durationMinutes` | — | ✅ | ✅ | — | — |
| `genres` / `studios` | ✅ (tags + `infobox`) | ✅ | ✅ | — | — |
| `score` / `votes` / `rank` | ✅ | ✅ | ✅ (no rank) | — | — |
| `coverImageUrl` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `summary` | ✅ | ✅ | ✅ | — | — |
| `relations` (by-URL refresh) | ✅ (`/subjects`) | ✅ (`/full`) | ✅ (`Media(id:)`) | — | — |

### Broadcast schedule normalization

- **AniList airing timestamps**: Prefers `nextAiringEpisode.airingAt` (falling back to the first `airingSchedule` node, then `startDate.weekday`), converting Unix timestamps to Japan Standard Time (`UTC+9`).
- **Late-night `25:00` JST alignment**: Broadcasts before **04:00 JST** belong to the previous evening's Japanese programming block (for example `01:00` Thursday is stored as Wednesday `"25:00"`), shifting `airDayOfWeek` and wall-clock `firstAirDate` together so `getEpisodeCalendarDate()` places episodes on the official broadcast date without a one-week forward-snap.
- **Timezone & free-text weekday guards**: Jikan `broadcast.time` is accepted only when `broadcast.timezone == "Asia/Tokyo"`, and `parseBangumiWeekday` parses Simplified, Traditional, and Japanese weekday strings while returning `null` for irregular schedules (`不定期`).

## Two-round cross-language search and streaming results

`searchAll(query, {preferredLanguage, onResults, onProgress})` executes up to two parallel rounds:

1. **Round 1 — Per-source script targeting**: Sends the Simplified variant to `bangumi.tv`, Traditional to `acgsecrets.hk`, `Accept-Language: ja` to `filmarks.com`, and the raw query to MyAnimeList and AniList.
2. **Round 2 — Cross-language backfill**: Harvests up to three high-confidence titles (`>= 0.45` relevance: Japanese kana, Romaji/English, and Chinese Han) from Round 1 and re-queries **only** the providers that returned zero hits in Round 1 (enabling Chinese queries to match Japanese-only `filmarks.com` listings). Never recurses beyond one extra round.

- **Incremental streaming & progress**: As each provider responds in either round, `onResults` emits the re-ranked combined list immediately while `onProgress` updates per-source status chips (pending spinner, result count tick, or failed warning, with separate denominators per round).
- **Relevance scoring**: `relevance(result, queryVariants)` evaluates LCS-Dice, character-set Dice, and substring containment across every known title and synonym on both raw text and `foldTitle` (half-width, lowercase, stripped punctuation, Simplified Chinese via OpenCC).

## acgsecrets.hk season pages

Because `acgsecrets.hk` exposes no search API, `_searchAcgsecrets` fetches four seasonal pages (`https://acgsecrets.hk/bangumi/<YYYYMM>/` — current, next, and two preceding quarters) in parallel with a 15 s per-page timeout, caches parsed JSON-LD entries in memory for **30 minutes** (including in-flight futures), tolerates string or numeric `numberOfEpisodes` and scalar/list `alternateName` per entry, and keeps local fuzzy matches scoring at least `0.3`.

## Candidate merging (`AnimeMatchPage`) and `AnimeSearchDialog`

- **Unified matching (`AnimeMatchPage`)**: Uses `MetadataClient.mergeResults` to group high-confidence hits for the same work across providers into one card, letting the user inspect consensus values, resolve divergent fields per provider, pick from a cross-source cover gallery, and bind episode resource adapters in a single flow.
- **Standalone search dialog (`AnimeSearchDialog`)**: Supports sorting (relevance, premiere date, episode count, source — missing values always sort last), source and has-cover/has-air-date filtering, group-by-source view, and long-press/hover full-title inspection.

## Refreshing saved metadata by URL

`fetchByUrl(url)` and `refreshAll(urls)` re-query `anilist.co/anime/<id>`, `myanimelist.net/anime/<id>`, and `bgm.tv` / `bangumi.tv` / `chii.in` `/subject/<id>` (fetching `/v0/subjects/<id>` plus `/v0/subjects/<id>/subjects` for normalized `relations`), folding updates into `externalMeta` via `AnimeExternalMeta.mergedWith` without modifying personal ratings, watch progress, or `modifiedAt` (see [`metadata-auto-update.md`](metadata-auto-update.md) and [`series-linking.md`](series-linking.md)).

## Flavor gating

`AnimeSearchService` does not check `AppFlavor` internally so desktop `LocalApiServer` ([`../platform-notes.md`](../platform-notes.md)) can call it directly. Every mobile/store-reachable UI entry point — `router.dart` (`AnimeMatchPage` vs. `AnimeEditPage`), `anime_edit_page.dart`, `anime_detail_page.dart` (*Refresh database info* and `SequelInfoService`), `recommendations_page.dart`, `management_page.dart`, `settings_page.dart`, and `main.dart` (`MetadataUpdateService`) — explicitly gates on `AppFlavor.isFull`. Keep `PRIVACY_POLICY.md` updated whenever external data sources change.
