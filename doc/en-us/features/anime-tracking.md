# Anime Model and Tracking

The core domain model is `Anime` in `lib/features/anime/models/anime.dart` (indexed in [`../functions/INDEX.md`](../functions/INDEX.md)). For serialized JSON schemas and `extraJson` rules see [`../data-formats.md`](../data-formats.md); this document covers cour quarter placement, JST air-date math, status and rating rules, local-archive metadata, and detail/edit page layouts.

## Quarter placement

Quarter placement follows Japanese broadcast **cour** conventions (~3 months per seasonal quarter):

- `startQuarter` derives `(year, quarter)` from `firstAirDate.month`: Jan–Mar → Q1, Apr–Jun → Q2, Jul–Sep → Q3, Oct–Dec → Q4.
- `airsInQuarter(year, quarter)` determines whether an anime belongs in a seasonal listing:
  - **When `manualType` is set** (other than `longRunning`), placement spans a fixed number of quarters from `startQuarter`: `allAtOnce` / `singleCour` = 1, `halfYear` = 2, `fullYear` = 4 (`manualType` always overrides episode-count estimates).
  - **Without `manualType`** and with `endEpisode` set, placement computes `actualWeeks = (episodeCount - 1) + weekOffsetFor(lastEpisode)` and maps weeks to quarters with a ~2-week tolerance per cour boundary (`<= 15` → 1, `<= 28` → 2, `<= 41` → 3, `<= 54` → 4, else `ceil(weeks / 13)`).
  - **Long-running** (`endEpisode == null`, no `manualType`) checks overlap against an estimated 51-week window from `firstAirDate`.
  - Records without `firstAirDate` appear under the **Other** tab in Management.

## Episode air dates and late-night rollover

Both `getEpisodeAirDate(episodeNumber)` and `getEpisodeCalendarDate(episodeNumber)` add `(episodeOffset + weekOffsetFor(episodeNumber))` calendar weeks to `firstAirDate` and snap forward to the next `airDayOfWeek` when weekdays differ so episode 1 never precedes `firstAirDate`:

- `getEpisodeAirDate()` applies `airTime` in JST (defaulting to `23:59` JST when blank), rolling late-night values >= `24:00` (such as `"25:00"` = `01:00` the next calendar day) onto their actual UTC/JST broadcast instant.
- `getEpisodeCalendarDate()` omits time-of-day rollover, keeping late-night `24:00`/`25:00` broadcasts on their scheduled Japanese programming date.

## Viewing status, personal ratings, and database metadata

- **Derived viewing status**: `completed`, `watching`, `dropped`, and `notStarted` are computed dynamically from `episodeStatuses` (see [`../data-formats.md`](../data-formats.md)).
- **Personal ratings vs. external database scores**:
  - `AnimeRating` stores the user's personal `0–10` overall and five sub-scores (`visual`, `story`, `character`, `music`, `enjoyment`), displayed in the **Rating** card and used by personal Statistics/Ranking views.
  - `externalMeta.ratings` stores normalized `0–10` public scores and source URLs from external databases, displayed in a separate **Database Info** card below the personal rating card. External searches and background refreshes ([`multi-source-search.md`](multi-source-search.md), [`metadata-auto-update.md`](metadata-auto-update.md)) never modify `AnimeRating`, `episodeStatuses`, or other user-owned fields; differences on core fields become review proposals instead.

## Local archive metadata

Each anime can carry an optional `AnimeLocalArchive` record (`localArchive`; see [`../data-formats.md`](../data-formats.md#animelocalarchive)) tracking personal archived copies (`archived`, `source` medium `BD`/`DVD`/`WEB`/`TV`, `resolution` `2160p`–`480p`, `copies`, and free-text repository `location`):

- Edited in the collapsible **Local Archive** section of the edit form, rendered as a read-only card on the detail page, and filterable (**All / Archived / Not archived**) in Management's View & filters panel.
- Synced across the user's own devices via WebDAV and included in local backups, but stripped from `.myanimeitem` share exports and omitted from shared PNG image cards ([`share-and-import.md`](share-and-import.md)).

## Watch actions, detail layout, and edit/match layout

- **Unified Watch entry (`openAnimeWatch`)**: Home and Detail share `openAnimeWatch` on the root navigator. In `full` builds, Watch presents saved custom HTTP(S) links alongside bound episode releases (`ResourcePicker`, local/SMB offline media cards, and the in-app `media_kit` player, prioritizing the most recently paused unwatched episode before the earliest unwatched episode; passing 95% marks a numbered episode watched — see [`watch-url-lookup.md`](watch-url-lookup.md#playback-progress)). In `store` builds, Watch opens valid custom HTTP(S) links in the external browser while ignoring retired `anime1.me` hosts.
- **Adaptive two-pane detail page**: When `useDetailTwoPane` (`canSplitLayout` in [`../adaptive-layout.md`](../adaptive-layout.md)) holds, the detail page places a fixed left pane (cover art, titles, schedule info line, category chips, Watch row, and progress bar) beside an independently scrolling right pane (Rating card, Database Info card, Local Archive card, Notes, Missing-sequel & Series cards, Related card, and episode grid).
- **Adaptive edit and unified match pages**: In `full` builds, adding or editing opens `AnimeMatchPage` (Step 1 cross-source merged candidate search + manual entry; Step 2 two-tab / foldable two-pane metadata consensus picker, cover gallery, multi-provider resource binding, and `Get / Real` episode offset slider). `store` builds (and direct manual editing) use `AnimeEditPage`, whose two-pane layout pins the cover picker and title fields on the left while scrolling remaining fields on the right within a single `Form`.
