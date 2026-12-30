# Home, Management, and Statistics

This document covers the three primary browsing tabs inside `ShellScaffold`: **Home**, **Manage**, and **Stats**. For underlying cour math see [`anime-tracking.md`](anime-tracking.md), and for responsive multi-column and pane rules see [`../adaptive-layout.md`](../adaptive-layout.md).

## Home (`home_page.dart`)

- **JST-aware broadcast calendar**: Displays airing episodes on a month, two-week, or single-week grid (persisted device-locally as `homeCalendarFormat` in `storage_config.json`), capped at `560 dp` wide with text-scaler-aware weekday headers and compact row heights on short viewports.
- `homeCalendarHeader` uses the `material_ui` theme, forwards previous and next to the grid's page controller and cycles the selected format in the same order as swipe gestures.
- **Time basis & header style**: Airing instants are always computed in Japan Standard Time (blank `airTime` = `23:59` JST), while the calendar grid can display in **Japan Time (JST)** or **Local Time**, with either localized weekday names or Japanese `日月火水木金土` headers (locking week start to Sunday when active).
- **Watch queue & shortcuts**: Surfaces aired unwatched episodes directly beneath the calendar with one-tap status toggles and Watch shortcuts (`openAnimeWatch`), displays the synced circular profile avatar at the leading edge of the app bar (opening Settings on tap; see [`profile.md`](profile.md)), and shows the **What to watch next** button (`/recommendations`) whenever recommendations are enabled ([`categories-and-recommendations.md`](categories-and-recommendations.md)).

## Management (`management_page.dart`)

- **Quarter browser & global search**: Browse any broadcast quarter via the year-by-quarter grid picker (plus **Other** for records lacking `firstAirDate`), or search across all titles with an inline clear button (`Icons.close`).
- **Streamlined AppBar**: Retains only top-level entry actions — **Available updates** (`Icons.cloud_sync_outlined`, `full` builds), **Download tasks** (`Icons.download_outlined`, `full` desktop/Android builds), **Media library & organize** (`Icons.perm_media_outlined`, `full` desktop/Android builds), and the wide-window column selector.
- **Adaptive View & filters bar**: Uses `canSplitLayout` with zero extra breakpoints:
  - *Compact windows*: A single tonal filter button beside the search field opens a root-navigator `ModalBottomSheet` covering view mode (Quarter vs. Series), series sort order, local-archive filter, and (when enabled) category filter.
  - *Split windows*: Renders an inline **Quarter / Series** `SegmentedButton` beside the search field plus a labeled **Filters** button opening a centered `Dialog` (`maxWidth: 560`).
  - Active filters and series sort render as removable chips above the list, consuming zero extra vertical space in the default unfiltered quarter view.
- **View by series**: Groups multi-entry works using the global `SeriesIndex` ([`series-linking.md`](series-linking.md)) into expandable series rows (*N entries · M completed*) sortable by **Newest premiere first** (default), **Title**, or **Recently edited** (`manageViewMode` and `manageSeriesSort` persisted device-locally in `storage_config.json`; archive/category filters hide non-matching members without altering series membership).

## Statistics (`statistics_page.dart`)

- **Summary & trend charts**: Supports **Quarter**, **Year**, and **All** scopes with viewing-status count cards (`StatusColors` harmonized with the active light/dark/dynamic Material 3 scheme), scrollable historical trend charts (quarter or year granularity in All scope), and expandable per-status lists. On wide split viewports with sufficient width (`useStatsSideBySide`), the four status cards form a centered 2 × 2 left pane beside the trend chart.
- **Ranking view**: Ranks anime across all time, a single quarter/year, or a custom quarter range, filtered by `AnimeType` and sorted ascending or descending by either:
  - **Personal rating** (`overall` or any of the five `AnimeRating` sub-scores, excluding unrated entries), or
  - **External database score** (averaged across all fetched sources or pinned to a single database such as `bangumi.tv`, AniList, or MyAnimeList).
  Width-only filter packing pairs dropdowns onto compact rows from `572 dp` and `674 dp` upward (see [`../adaptive-layout.md`](../adaptive-layout.md)).
- **Share & optional AI insight cards**: Exports multi-page PNG summary/ranking cards, `.myanimeitem` v2 bundles, or sorted TXT title lists ([`share-and-import.md`](share-and-import.md)), and renders compact expandable `AiInsightCard` summaries below the trend chart and ranking filters when AI is enabled ([`../on-device-ai.md`](../on-device-ai.md#statistics-insight-cards)).

## Shared multi-column grids and row actions

- **Per-tab column preferences**: Home, Manage, and Stats each remember their own device-local column preference (**Auto** or `1–4` columns in `storage_config.json`), hiding the column picker whenever only a single column fits and padding bottom scroll insets for the Expressive floating bar (`navBarAwarePadding`).
- **Gestures & long-press / right-click sheet**: Single-column Management rows support horizontal swipe-to-edit and swipe-to-delete (disabled on multi-column grids to avoid gesture ambiguity). Long-pressing (or right-clicking on desktop) any anime tile across all three tabs opens `showAnimeActionsSheet` (`useRootNavigator: true`) displaying all full titles as selectable text alongside **Edit** and **Delete** (with a 5-minute "don't ask again" delete confirmation window).
