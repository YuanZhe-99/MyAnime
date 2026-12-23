# Series Linking

MyAnime!!!!! groups an anime franchise's seasons, split cours, theatrical films, and OVAs into an ordered **series**, powering the detail page's **Series** card, prev/next season buttons, missing-sequel hints, recommendation series ordering, and Management's **View by series** mode. Implementation lives in `lib/features/anime/services/series_service.dart`, `manage_grouping.dart`, `lib/shared/utils/season_label.dart`, and `lib/features/anime/views/series_widgets.dart` (see [`../functions/INDEX.md`](../functions/INDEX.md)), backed by `Anime.seriesLink` ([`../data-formats.md`](../data-formats.md)).

## Core concepts

| Term | Meaning |
|---|---|
| **Series** | Ordered list of library records belonging to one work. |
| **Curated series** | Records sharing a user-assigned `seriesLink.seriesId` UUID; automatic grouping never splits or merges two curated series. |
| **Derived series** | In-memory group (`auto:<smallest member id>`) computed deterministically from database relations and normalized base titles without writing to disk. |
| **Auto record** | Record without `seriesLink`, eligible to join a derived or single unambiguous curated series. |
| **Standalone record** | Record with `seriesLink.standalone == true`; excluded from all automatic edges and series cards. |

## Automatic grouping and derived season labels

`SeriesIndex.build` indexes the library in `O(N)` time without mutating storage:

- **Base title keys & ordinals**: Collects `title`, `titleJa`, `externalMeta.titleRomaji`, `externalMeta.titleEn`, and `synonyms`, converts full-width ASCII to half-width, strips season/cour/final markers (`stripSeasonMarkers`: `第N季`/`第N期`, `Season N`, `2nd Season`, `S2`, `Part N`, `Cour N`, `The Final Season`, `最终季`/`完結編`, trailing `II`–`IV`), folds via `AnimeSearchService.foldTitle`, and drops short tokens (`< 2` CJK/kana or `< 4` Latin characters). Season ordinals read explicit title markers first (unnumbered final seasons = `99`), falling back to `Anime.season`, else `1`.
- **Automatic default `season` label fixup**: When a record's `season` is still the default (`Season 1` or empty), `loadFixingSeasonLabels` / `AnimeEditPage` derives `Season N` from explicit season numbers in the work's titles (ignoring split-cour markers such as `Part 2` or `第2クール`) via `patchSeasonLabels` **without advancing `modifiedAt`**, never overwriting custom user labels (`S2`, `第二季`, arc names).
- **Edge hierarchy**:
  1. **E1 — Database relation (strength 3)**: One record's `externalMeta.relations` links to the other via `prequel`, `sequel`, `parent`, `sideStory`, or `summary` (see [Database relations](#database-relations)).
  2. **E2 — Exact title + distinct season label (strength 2)**: Identical `displayTitle` with distinct trimmed `season` strings.
  3. **E3 — Shared base title key (strength 1)**: Shared base key unless the pair looks like a duplicate (same season ordinal and same or missing `firstAirDate`, handled instead by [`duplicate-detection.md`](duplicate-detection.md)).
- **Deterministic union-find**: Auto records form connected components first; an auto component attaches to a curated series only when a single curated series holds the strictly strongest edge (ties attach to none). Ordering sorts explicit `order` ascending first, then `firstAirDate` (nulls last), season ordinal, `createdAt`, and `id`.

## Database relations

Refreshes (`fetchByUrl` / background refresh, plus silent `refreshRelationsInBackground` after saving in `AnimeMatchPage`) populate `externalMeta.relations`:

- **Canonical database keys (`canonicalDatabaseKey`)**: Normalizes `anilist.co/anime/<id>` → `anilist:<id>`, `myanimelist.net/anime/<id>` → `mal:<id>`, and `bgm.tv` / `bangumi.tv` / `chii.in` `/subject/<id>` → `bgm:<id>` across `infoUrl` and `externalMeta.ratings[].sourceUrl`, linking Season 1 and Season 2 even when recorded in different languages.
- **Relation effects**: `prequel`, `sequel`, `parent`, `sideStory`, and `summary` create E1 grouping edges; `spinOff` and `alternative` surface only as labeled **Suggestions** (score `1.0`, alongside base-key similarity suggestions `>= 0.6` raw / `>= 0.5` ordered) inside the **Manage series** sheet/dialog; `other` is informational only.
- **Missing-sequel hint**: When the final member of a series lists a `sequel` absent from the library, a **Next: \<title\> (\<source\>)** card (with synced thumbnail and synopsis fetched in `full` builds; see [`categories-and-recommendations.md`](categories-and-recommendations.md#missing-sequel-cards)) appears above the Series card and opens the create/match page prefilled via `NextSeasonPrefill.fromRelation`.

## Manual curation and cross-feature interactions

`SeriesEditor` operations persist atomically via `AnimeStorage.addOrUpdateAll` with fresh UTC `modifiedAt` timestamps:

- **Materialize on first edit**: Assigning links or reordering a derived series stamps one shared `seriesId` UUID across its current members.
- **Link to series / Remove from series / Reorder / Let the app decide / Add next season**: Managed from the detail page's **Series** card menu (or app-bar link icon when ungrouped), opening a centered `Dialog` (`560 × 640`) on split viewports or a modal bottom sheet on compact screens. Member taps and prev/next buttons push keyed detail routes so back navigation works across multi-season hops.
- **Sync, share & duplicate interactions**: `seriesLink` rides standard whole-record WebDAV merge (with a dedicated series-state line in the conflict dialog when `seriesLink` differs), is stripped on `.myanimeitem` export and dropped on import ([`share-and-import.md`](share-and-import.md)), and is preserved whole during local duplicate merges.
