# lib/features/anime/views/anime_match_page.dart

Full-screen unified workflow fusing online multi-source search, metadata field merging/manual editing, custom Watch URL management, multi-provider/multi-select resource binding, and visual episode alignment.

- **Step 1 (`AnimeMatchStep.search`):** Searches all metadata adapters in parallel and clusters high-confidence duplicates via `AnimeSearchService.mergeResults` into one card per anime (with a toggle to inspect raw per-source hits), alongside direct manual-entry actions.
- **Step 2 (`AnimeMatchStep.configure`):** Uses a two-tab switcher on phones (`1. Metadata`, `2. Resources & align`) and a two-pane split on expanded foldables/desktop (`useDetailTwoPane`).
  - **Metadata tab:** Side-by-side cover gallery (current, per-source posters, local picker), single-toggle consensus rows when all sources agree, selectable source-option cards with inline custom entry when sources diverge, and merged `externalMeta` ratings/tags.
  - **Resources & align tab:** Per-provider cards iterating `resourceSources`, auto-discovering exact IDs and suspected/keyword matches with readable names, counts and latest samples, multi-select checkboxes, inline provider search, custom HTTP(S) `watchUrl` with explicit clear (`AnimeEpisodeService.editWatchPage`), season selector, and `EpisodeOffsetAligner` with previous-season continuation suggestions from `SeriesIndex`.
- **Store flavor:** When `!AppFlavor.isFull`, immediately delegates to `AnimeEditPage` without instantiating search or resource adapters.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `AnimeMatchStep` | enum | B | Select Step 1 (`search`) or Step 2 (`configure`). |
| `AnimeMatchPage` | widget | A | Full-screen unified search, edit and multi-provider resource matching page; accepts optional `initialCandidate` from `MetadataUpdatesPage` to open Step 2 directly without re-searching. |
| `_ProviderDraft` | class | B | Hold editable multi-bindings, alignment state and preview rows for one adapter. |
| `_initData` | method | B | Load existing record, prior-season continuation offset and saved bindings. |
| `_runMetadataSearch` | method | A | Stream multi-source metadata search results and rank merged candidates. |
| `_selectMergedCandidate` | method | A | Seed Step 2 fields from a merged candidate and launch resource discovery. |
| `_discoverResources` | method | A | Query each `ResourceAdapter.search` and merge trusted IDs without contacting metadata databases. |
| `_toggleProviderMatch` | method | B | Add or remove a binding in a provider's multi-select list and refresh alignment preview. |
| `_save` | method | A | Download chosen cover and atomically persist metadata, `watchUrl` edit and provider bindings. |
