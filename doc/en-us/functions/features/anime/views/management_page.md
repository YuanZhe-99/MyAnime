# lib/features/anime/views/management_page.dart

P2: layout helpers now receive this page context and use actual shell constraints;
full-window routes do not subtract navigation they do not contain.

`ManagementPage` is the seasonal quarter browser: a swipeable `PageView` of quarters (2000–2040)
plus a final "Other" page for anime with no `firstAirDate`, a jump-to-quarter picker
([`quarter_picker_dialog.md`](quarter_picker_dialog.md)), a global title search (with an inline
clear button), and unified view, sort, local-archive (all / archived / not archived), and — while
automatic categories are on (1.6.0 M4) — category filters that narrow every list on the page. The
AppBar stays focused on page-level entry actions: available metadata updates
(`Icons.cloud_sync_outlined`, full builds), download tasks (`Icons.download_outlined`), media
library & organize (`Icons.perm_media_outlined`, distinct from the Manage tab's
`Icons.video_library`), and the wide-screen column button. It reads and writes through
`AnimeStorage` ([`../services/anime_storage.md`](../services/anime_storage.md)) and places anime
into quarters using [`Anime.airsInQuarter`](../models/anime.md#airsinquarter). See
[`../../../../features/home-management-statistics.md`](../../../../features/home-management-statistics.md)
for the feature overview and
[`../../../../features/anime-tracking.md`](../../../../features/anime-tracking.md#quarter-placement)
for the quarter-placement rules this page's grouping relies on.

Since 1.6.2 the page has a second layout, the **series view**: one expandable row per series of two
or more records, and a plain row for every other record, with a sort choice (newest premiere first,
title, recently edited). On split layouts (`canSplitLayout`), an inline Quarter / Series segmented
switch sits directly beside the search field next to a labeled **Filters** button that opens a
centered `Dialog` (capped at 560 dp); on compact layouts, a single tonal **View & filters** button
beside the search field opens a root-navigator `ModalBottomSheet` carrying view mode, series sort,
local-archive filter, and category filter. Active filters and the series sort surface as compact
removable chips above the list (taking zero extra height in the default quarter view with no active
filters). Both the view and the sort are remembered device-locally in `storage_config.json`
(`manageViewMode`, `manageSeriesSort`). The grouping itself is the pure
[`groupForSeriesView`](../services/manage_grouping.md#groupforseriesview).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `ManagementPage.new` | constructor (`ManagementPage`) | B | Create a `ManagementPage` instance. |
| `ManagementPage.createState` | method (`ManagementPage`) | B | Create the mutable state object for this widget. |
| `_isOtherPage` | getter (`_ManagementPageState`) | B | Whether the currently displayed page is the "Other" (no-date) page. |
| [`_ManagementPageState.initState`](#initstate-mgmt) | method (`_ManagementPageState`) | A | Load data and position the `PageView` on the current quarter. |
| `_ManagementPageState.dispose` | method (`_ManagementPageState`) | B | Unregister listeners and dispose the search and page controllers. |
| `_onDownloadsChanged` | method (`_ManagementPageState`) | B | Refresh the Management AppBar download badge when active tasks change. |
| `_onMetadataUpdatesChanged` | method (`_ManagementPageState`) | B | Rebuild the available-updates badge when the queue changes. |
| [`_pendingUpdateCount`](#_pendingupdatecount) | getter (`_ManagementPageState`) | A | How many records await an update decision. |
| [`_currentPageAnimeIds`](#_currentpageanimeids) | getter (`_ManagementPageState`) | A | The anime the user is currently looking at — the "this page" scope. |
| `_openMetadataUpdates` | method (`_ManagementPageState`) | B | Push the available-updates review screen. |
| [`_load`](#_load) | method (`_ManagementPageState`) | A | Reload all anime from storage. |
| [`_animeForQuarter`](#_animeforquarter) | method (`_ManagementPageState`) | A | Filter and sort the anime airing in a given quarter. |
| [`_otherAnime`](#_otheranime) | getter (`_ManagementPageState`) | A | Anime with no `firstAirDate`, sorted by title. |
| [`_searchResults`](#_searchresults) | method (`_ManagementPageState`) | A | Filter and sort anime by a case-insensitive title substring match. |
| [`_applyArchiveFilter`](#_applyarchivefilter) | method (`_ManagementPageState`) | A | Narrow a list to the selected local-archive and category filters. |
| `_archiveFilterLabel` | method (`_ManagementPageState`) | B | Localize an `_ArchiveFilter` value for the filter menu. |
| `_quarterLabel` | method (`_ManagementPageState`) | B | Format a quarter as "`year` `season name`". |
| `_dayLabel` | method (`_ManagementPageState`) | B | Localize a day-of-week number for the anime tile subtitle. |
| [`_deleteAnime`](#_deleteanime) | method (`_ManagementPageState`) | A | Confirm and delete an anime record. |
| [`_showAddOptions`](#_showaddoptions) | method (`_ManagementPageState`) | A | Show the add/import choice dialog and open + jump to the resulting anime. |
| [`_jumpToAnimeQuarter`](#_jumptoanimequarter) | method (`_ManagementPageState`) | A | Page the view to the quarter (or "Other" page) containing a given anime. |
| [`_setViewMode`](#_setviewmode) | method (`_ManagementPageState`) | A | Switch between the quarter and series views (1.6.2). |
| [`_seriesGroups`](#_seriesgroups) | method (`_ManagementPageState`) | A | Group the filtered library for the series view (1.6.2). |
| `_seriesSortLabel` | method (`_ManagementPageState`) | B | Localize a series-view sort for its menu (1.6.2). |
| [`_buildSeriesView`](#_buildseriesview) | method (widget helper) | A | Render the series view (1.6.2). |
| [`_showQuarterPicker`](#_showquarterpicker) | method (`_ManagementPageState`) | A | Open the quarter picker dialog and page the view to the chosen quarter. |
| `_activeFilterCount` | method (`_ManagementPageState`) | B | Count active local-archive and category filters for the filter badge. |
| `_clearFilters` | method (`_ManagementPageState`) | B | Reset local-archive and category filters without changing view mode or sort. |
| [`_showViewFilterSheet`](#_showviewfiltersheet) | method (`_ManagementPageState`) | A | Open unified view, sort, and filter controls as a centered dialog on split layouts or a root-navigator bottom sheet on compact layouts. |
| `_buildSearchBar` | method (widget helper) | B | Render the search field (with clear button) alongside the adaptive view/filter controls. |
| `_buildActiveControlsBar` | method (widget helper) | B | Render removable active-filter chips and the series-sort chip when non-default state is active. |
| `_ManagementPageState.build` | method (`_ManagementPageState`, widget build) | B | Build the page scaffold (streamlined AppBar, search/filter bar, quarter or series view, FAB). |
| `_buildSearchResults` | method (widget helper) | B | Render the global search results list. |
| `_buildQuarterView` | method (widget helper) | B | Render the quarter navigation row and swipeable `PageView`. |
| `_showActions` | method (`_ManagementPageState`) | B | Show the long-press action sheet for one anime and reload. |
| `_buildAnimeTile` | method (widget helper) | B | Render one anime row (the subtitle appends the watch site's newest episode when stored); swipe-to-edit/delete at one column, long-press actions always. |
| `_Quarter.new` | constructor (`_Quarter`) | B | Pair a year and quarter number. |

## Documentation

### `void initState()` <a id="initstate-mgmt"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 58)
- **Purpose:** Register the sync-reload callback, trigger the first data load, and position the
  `PageView` on the quarter containing today's date.
- **Inputs:** None.
- **Returns:** `None`.
- **Side effects:** Registers with `AutoSyncService`; calls `_load()`; creates `_pageController`.
- **Algorithm:**
  1. Register `_load` with
     [`AutoSyncService.addOnLocalDataChanged`](../../../shared/services/auto_sync_service.md#addonlocaldatachanged)
     and call `_load()`.
  2. Compute the current quarter from `DateTime.now()`: `((now.month - 1) ~/ 3) + 1`.
  3. Find that quarter's index in the static `_quarters` list via `indexWhere`; fall back to index
     `0` if not found (should not happen given `_quarters` spans 2000–2040).
  4. Construct `_pageController` with `initialPage: _currentQuarterIndex`.
- **Usage:**
  ```dart
  @override
  void initState() {
    super.initState();
    AutoSyncService.instance.addOnLocalDataChanged(_load);
    _load();
    ...
  }
  ```
  (same file — this override itself)
- **Notes:** Unlike the other views in this batch, this `initState` does real inline computation
  (locating the current-quarter index) rather than only delegating to a helper, which is why it is
  documented as Tier A here.

### `Future<void> _load()` <a id="_load"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 88)
- **Purpose:** Reload the full anime list from storage into `_allAnime`.
- **Inputs:** None.
- **Returns:** `Future<void>`.
- **Side effects:** Calls `AnimeStorage.loadFixingSeasonLabels(seasonLabelFixups)` (1.6.1), which may
  rewrite default season labels without touching `modifiedAt`, `AnimeStorage.getOnDeviceAiEnabled()` and, only
  while on-device AI is on, `AiInsightsCache.load()`; `setState`s `_allAnime` and `_insights`.
- **Algorithm:** Await
  [`AnimeStorage.loadFixingSeasonLabels`](../services/anime_storage.md#loadfixingseasonlabels)`(seasonLabelFixups)`, then — only while on-device AI is on —
  `AiInsightsCache.load()` (1.6.0 M4, without pruning; otherwise `_insights` is `null`, so
  AI-suggested categories stop matching the filter once AI is off); if mounted, `setState` both `_allAnime = data.animeList` and `_insights`.
- **Usage:**
  ```dart
  AutoSyncService.instance.addOnLocalDataChanged(_load);
  _load();
  ```
  (`_ManagementPageState.initState`, same file; also called after every mutating action to refresh
  the view)
- **Notes:** None.

### `List<Anime> _animeForQuarter(_Quarter quarter)` <a id="_animeforquarter"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 98)
- **Purpose:** Compute the anime list shown on one quarter's page, filtered by
  [`airsInQuarter`](../models/anime.md#airsinquarter) and sorted for display.
- **Inputs:** `quarter`.
- **Returns:** `List<Anime>`.
- **Side effects:** None.
- **Algorithm:**
  1. Run `_allAnime` through [`_applyArchiveFilter`](#_applyarchivefilter), then keep those where
     `a.airsInQuarter(quarter.year, quarter.q)` is `true`.
  2. Sort by `airDayOfWeek` (missing values sort last, using `8` as a sentinel), then by
     `displayTitle` for anime sharing the same air day.
- **Usage:**
  ```dart
  final quarter = _quarters[index];
  final animeList = _animeForQuarter(quarter);
  ```
  (`_buildQuarterView`, same file)
- **Notes:** None.

### `List<Anime> get _otherAnime` <a id="_otheranime"></a>
- **Kind:** getter of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 115)
- **Purpose:** Compute the anime list shown on the trailing "Other" page — records with no
  `firstAirDate`, which [`airsInQuarter`](../models/anime.md#airsinquarter) can never place into a
  quarter.
- **Inputs:** None.
- **Returns:** `List<Anime>`.
- **Side effects:** None.
- **Algorithm:** Run `_allAnime` through [`_applyArchiveFilter`](#_applyarchivefilter), filter to `firstAirDate == null`, sort by `displayTitle`.
- **Usage:**
  ```dart
  otherCount: _otherAnime.length,
  ```
  (`_showQuarterPicker`, same file; also read directly in `_buildQuarterView` for the "Other" page)
- **Notes:** None.

### `List<Anime> _searchResults()` <a id="_searchresults"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 125)
- **Purpose:** Compute the global search result list from the search field's current text.
- **Inputs:** None (reads `_searchQuery`).
- **Returns:** `List<Anime>`.
- **Side effects:** None.
- **Algorithm:** Lowercase `_searchQuery`; run `_allAnime` through [`_applyArchiveFilter`](#_applyarchivefilter); filter to those whose `title` or `titleJa`
  (lowercased) contains it; sort the matches by `displayTitle`.
- **Usage:**
  ```dart
  Widget _buildSearchResults(ThemeData theme, AppLocalizations l10n) {
    final results = _searchResults();
    ...
  ```
  (`_buildSearchResults`, same file)
- **Notes:** Matches against both the primary and Japanese title independently — an anime matches if
  *either* field contains the query, not just the one currently displayed.

### `List<Anime> _applyArchiveFilter(List<Anime> animes)` <a id="_applyarchivefilter"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 130)
- **Purpose:** Narrow a candidate list to the local-archive and category filters currently selected in
  the AppBar, so one rule serves all three list builders on this page.
- **Inputs:** `animes` — the unfiltered candidates (always `_allAnime` today).
- **Returns:** `List<Anime>`.
- **Side effects:** None (reads `_archiveFilter`, `_categoryFilter`, `_insights` and
  `appSettingsProvider`).
- **Algorithm:** 1) `switch` on the private `_ArchiveFilter` enum — `all` returns the input untouched,
  `archived` keeps `a.localArchive?.archived == true`, `notArchived` keeps the complement
  (`!= true`). 2) When `_categoryFilter` is set **and** `autoCategoriesEnabled` is on, keep only the
  records whose [`resolveCategories`](../../categories/services/category_service.md#resolvecategories)
  ids (own, mapped or AI, using `_insights`) contain it.
- **Usage:**
  ```dart
  return _applyArchiveFilter(_allAnime).where((a) {
    return a.airsInQuarter(quarter.year, quarter.q);
  }).toList()
  ```
  (`_animeForQuarter`, same file; also `_otherAnime` and `_searchResults`)
- **Notes:** `notArchived` deliberately folds together "never recorded" (`localArchive == null`) and
  "explicitly recorded as not kept" (`archived: false`), because the question the filter answers is
  "what still needs downloading". The filter is view state only — it is not persisted to
  `storage_config.json` and resets to `all` whenever the shell rebuilds this page. The category
  filter (`_categoryFilter`, `null` for all) is view state in exactly the same way, chosen inside
  [`_showViewFilterSheet`](#_showviewfiltersheet) only while automatic categories are on (*All
  categories*, then every taxonomy id with its [`categoryLabel`](category_widgets.md#categorylabel)).
  Turning automatic categories off hides the category section, drops it from `_activeFilterCount`
  and the active-chip strip, and stops the filter applying even if a value is still held.
### `Future<void> _deleteAnime(Anime anime)` <a id="_deleteanime"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 176)
- **Purpose:** Confirm with the user, then delete an anime record.
- **Inputs:** `anime`.
- **Returns:** `Future<void>`.
- **Side effects:** Shows a confirm dialog (`confirmDelete`); calls `AnimeStorage.deleteAnime`;
  reloads via `_load()`.
- **Algorithm:** Await `confirmDelete(context, anime.displayTitle)`; return if declined; else
  `AnimeStorage.deleteAnime(anime.id)` followed by `_load()`.
- **Usage:**
  ```dart
  confirmDismiss: (direction) async {
    if (direction == DismissDirection.startToEnd) {
      ...
    } else {
      await _deleteAnime(anime);
      return false;
    }
  },
  ```
  (`_buildAnimeTile`, swipe-to-delete on a `Dismissible`)
- **Notes:** The `Dismissible`'s `confirmDismiss` always returns `false` regardless of outcome — the
  tile is never actually dismissed by the framework; the list simply refreshes (via `_load()`) once
  the record is gone.

### `Future<void> _showAddOptions(BuildContext context)` <a id="_showaddoptions"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 188)
- **Purpose:** Show a "Create" vs. "Import" choice dialog, then navigate to whichever flow was
  chosen, open the resulting anime's detail page, and jump the quarter view to it.
- **Inputs:** `context`.
- **Returns:** `Future<void>`.
- **Side effects:** Shows a `SimpleDialog`; navigates via `context.push`; may run the import-bundle
  flow (file-system read); reloads via `_load()`; pages `_pageController` to the new anime's quarter.
- **Algorithm:**
  1. Show a `SimpleDialog` offering `'create'`/`'import'`; return if dismissed without a choice.
  2. If `'create'`: push `/anime/edit`, reload; if an ID came back, push its detail page, reload
     again, then call [`_jumpToAnimeQuarter`](#_jumptoanimequarter) with the new ID.
  3. If `'import'`: run `showImportBundleFlow(context)`, reload; if any IDs were imported, push the
     detail page for the first imported ID, reload again, then jump to its quarter.
- **Usage:**
  ```dart
  floatingActionButton: FloatingActionButton(
    onPressed: () => _showAddOptions(context),
    tooltip: l10n.animeAdd,
    child: const Icon(Icons.add),
  ),
  ```
  (`_ManagementPageState.build`, same file)
- **Notes:** Structurally identical to `HomePage._showAddOptions`
  ([`home_page.md`](home_page.md#_showaddoptions)), but this version additionally jumps the
  `PageView` to the new anime's quarter afterward, which is why Management (unlike Home) needs the
  extra `_jumpToAnimeQuarter` step.

### `int get _pendingUpdateCount` <a id="_pendingupdatecount"></a>
- **Kind:** getter of `_ManagementPageState`
- **Purpose:** Report how many records are waiting for an update decision.
- **Returns:** `int` from `MetadataUpdateService.instance.pendingCount`.
- **Side effects:** None.
- **Notes:** Zero hides the app-bar badge entirely, so the action never appears with nothing behind
  it. The badge is additionally gated on `AppFlavor.isFull`, since it leads to online lookups. See
  [`../../../../features/metadata-auto-update.md`](../../../../features/metadata-auto-update.md).

### `List<String> get _currentPageAnimeIds` <a id="_currentpageanimeids"></a>
- **Kind:** getter of `_ManagementPageState`
- **Purpose:** List the anime the user is currently looking at.
- **Returns:** `List<String>` of anime ids.
- **Side effects:** None.
- **Notes:** This getter *defines* what "update this page" means on the review screen: the search
  results while searching, otherwise every visible member of the series view (1.6.2), or the current
  quarter page or the "Other" page. The scope is
  passed into `MetadataUpdatesPage` rather than recomputed there, so a batch action always covers
  exactly what was on screen.

### `void _jumpToAnimeQuarter(String animeId)` <a id="_jumptoanimequarter"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 240)
- **Purpose:** Page the quarter `PageView` to whichever quarter (or the "Other" page) contains the
  given anime.
- **Inputs:** `animeId`.
- **Returns:** `None`.
- **Side effects:** May call `_pageController.jumpToPage`.
- **Algorithm:**
  1. Find the anime in `_allAnime` by `id`; return if not found.
  2. If its [`startQuarter`](../models/anime.md#startquarter) is `null` (no `firstAirDate`), jump to
     the "Other" page index (`_quarters.length`) unless already there.
  3. Otherwise find the matching `(year, quarter)` entry in `_quarters` and jump to it unless already
     on that page.
- **Usage:**
  ```dart
  await context.push('/anime/detail/$newId');
  await _load();
  _jumpToAnimeQuarter(newId);
  ```
  (`_showAddOptions`, same file)
- **Notes:** Uses `startQuarter` (the anime's *starting* cour), not the fuller
  [`airsInQuarter`](../models/anime.md#airsinquarter) span logic — an anime that spans multiple
  quarters (e.g. a `fullYear` type) is always jumped to its first quarter, not any later one it also
  airs in. Since 1.6.2 it returns at once when the page controller has no clients — in the series
  view there are no pages to jump between.

### `Future<void> _showQuarterPicker()` <a id="_showquarterpicker"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 264)
- **Purpose:** Open the year/quarter picker dialog
  ([`showQuarterPickerDialog`](quarter_picker_dialog.md#showquarterpickerdialog)), scoped to the
  range of years actually present in the data (plus the current and next year), and page the view
  to whatever the user picks.
- **Inputs:** None.
- **Returns:** `Future<void>`.
- **Side effects:** Shows a dialog; may call `_pageController.jumpToPage`.
- **Algorithm:**
  1. Collect every distinct year from every anime's `startQuarter` into a set, plus the current year
     and the next year, then take the min/max of that set as the picker's year bounds.
  2. Call `showQuarterPickerDialog` with a `countBuilder` that reports, per `(year, quarter)`, how
     many anime satisfy `airsInQuarter` — and an "Other" option whose count is `_otherAnime.length`.
  3. If the result is the "Other" selection, jump to the "Other" page index; otherwise find the
     matching quarter in `_quarters` and jump to it (in both cases, only if not already on that
     page).
- **Usage:**
  ```dart
  GestureDetector(
    onTap: _showQuarterPicker,
    child: Center(
      child: Row(
  ```
  (`_buildQuarterView`, tapping the quarter label in the navigation row)
- **Notes:** The per-cell counts shown in the picker come from `airsInQuarter` (a quarter's full
  potential membership), while `_animeForQuarter` used elsewhere applies the same filter — so the
  counts always match what the corresponding page actually shows.

### `Future<void> _showViewFilterSheet({required bool canSplit})` <a id="_showviewfiltersheet"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart`
- **Purpose:** Present unified view-mode, series-sort, local-archive, and category controls as a
  centered dialog on split layouts (`canSplit == true`, max width 560 dp) or a root-navigator modal
  bottom sheet on compact layouts.
- **Inputs:** `canSplit` — result of `canSplitLayout` for the current window.
- **Returns:** `Future<void>`.
- **Side effects:** Shows a modal dialog or bottom sheet; updates view mode, series sort, and
  filters live as chips or segments are tapped.
- **Algorithm:**
  1. Build a scrollable modal body wrapped in `StatefulBuilder` + `Consumer` so changes immediately
     refresh both the modal and the underlying page.
  2. Show the View mode `SegmentedButton` only when `canSplit` is `false` (split layouts already
     display the inline Quarter / Series segmented switch beside the search field).
  3. Show Series sort chips when `manageViewMode == ManageViewMode.series`, Local archive chips
     always, Category chips when `autoCategoriesEnabled` is `true`, and a **Clear filters** header
     button whenever `_activeFilterCount` is positive.
  4. Open via `showDialog` (`maxWidth: 560`, with a **Done** button) when `canSplit` is `true`, or
     `showModalBottomSheet(useRootNavigator: true, showDragHandle: true)` otherwise so it covers
     the floating navigation bar.
- **Usage:**
  ```dart
  onPressed: () => _showViewFilterSheet(canSplit: canSplit),
  ```
  (`_buildSearchBar` and `_buildActiveControlsBar`, same file)
- **Notes:** Reuses `canSplitLayout` with no custom width breakpoint, matching
  `showCategoryEditor` and `showSeriesManageSheet`.

### `void _setViewMode(ManageViewMode mode)` <a id="_setviewmode"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart`
- **Purpose:** Switch between the quarter pages and the series view (1.6.2).
- **Inputs:** `mode`.
- **Returns:** `None`.
- **Side effects:** `AppSettingsNotifier.setManageViewMode` — `storage_config.json`
  (`manageViewMode`, written only for `series`); may replace `_pageController`.
- **Algorithm:** When returning to the quarter view, dispose the controller and create a new one at
  `_currentQuarterIndex`; then set the mode.
- **Usage:** The inline Quarter / Series `SegmentedButton` in `_buildSearchBar` on split layouts,
  and the View section inside [`_showViewFilterSheet`](#_showviewfiltersheet) on compact layouts.
- **Notes:** The old controller was detached while the series view showed, so a fresh one is what
  brings the user back to the quarter they last looked at.

### `List<ManageSeriesGroup> _seriesGroups(ManageSeriesSort sort)` <a id="_seriesgroups"></a>
- **Kind:** method of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 800)
- **Purpose:** Build the series-view rows from the page's state (1.6.2).
- **Inputs:** `sort`.
- **Returns:** `List<ManageSeriesGroup>`.
- **Side effects:** None.
- **Algorithm:** The ids that survive [`_applyArchiveFilter`](#_applyarchivefilter) become the
  `keep` predicate of
  [`groupForSeriesView`](../services/manage_grouping.md#groupforseriesview)`(_allAnime, …)`.
- **Usage:** `_buildSeriesView`, `_currentPageAnimeIds`.
- **Notes:** Series are computed over the whole library; the filters only decide which members
  show.

### `Widget _buildSeriesView(ThemeData theme, AppLocalizations l10n, int columns, ManageSeriesSort sort)` <a id="_buildseriesview"></a>
- **Kind:** widget helper of `_ManagementPageState`
- **Source:** `lib/features/anime/views/management_page.dart` (approx. line 828)
- **Purpose:** Render the series view (1.6.2).
- **Inputs:** `theme`, `l10n`, `columns`, `sort`.
- **Returns:** `Widget`.
- **Side effects:** None; remembers expanded groups in `_expandedGroups` for the session.
- **Algorithm:** `manageNoSearchResults` when there are no rows. Otherwise a `ListView.builder` with
  the shell's bottom inset: a single-member row is the ordinary `_buildAnimeTile`; a group is an
  `ExpansionTile` (`PageStorageKey` of the group key, `Icons.account_tree_outlined`, the label, and
  `manageSeriesMembers(count, completed)`) whose children are the members' tiles laid out by
  `adaptiveTileRows` at the page's column count.
- **Usage:** `build`, when not searching and `manageViewMode` is `series`.
- **Notes:** Search still replaces the whole body with the flat result list, in either view. Since 1.7.2 every list in this page (the search results, both quarter-view lists and this series list) wraps its bottom padding in `navBarAwarePadding(context, EdgeInsets.only(bottom: shellListBottomInset(width)))`: the Expressive floating bar floats over the page, so the last row has to scroll to just above it. The 80 inside `shellListBottomInset` remains the FAB's clearance. See [`../../../shared/utils/adaptive_layout.md`](../../../shared/utils/adaptive_layout.md#navbarawarepadding).

## List layout and row actions

Since 1.5.3 this page's list can render in multiple columns, and every row carries a long-press
action sheet.

`build` reads `MediaQuery.sizeOf(context)`, asks
[`canSplitLayout`](../../../shared/utils/adaptive_layout.md#cansplitlayout) whether this viewport
may split at all, and passes the result of
[`listColumnCount`](../../../shared/utils/adaptive_layout.md#listcolumncount) — the stored
preference clamped to what the width fits — down to the list builders. The width it measures the
capacity against is
[`shellContentWidth`](../../../shared/utils/adaptive_layout.md#shellcontentwidth), not the raw
screen width: since 1.5.4 the shell may be showing a navigation rail, and 81 logical pixels of it
are not this list's to spend. The gate still reads the untouched screen size, because it asks
about the window's shape rather than the room left inside it. The tiles are laid out left
to right then top to bottom by
[`adaptiveTileRows` / `adaptiveTileRow`](../../../shared/widgets/adaptive_tile_grid.md), and the
app bar carries a
[`listColumnsButton`](../../../shared/widgets/adaptive_tile_grid.md#listcolumnsbutton) that is
hidden whenever only one column fits. The preference is one of three independent values on
`AppSettings`, persisted in `storage_config.json`, so each of the three modules remembers its own.
Folding or unfolding a device changes the window size without restarting the activity, so the
column count follows on the next frame. The rule and its derivation are in
[`../../../../adaptive-layout.md`](../../../../adaptive-layout.md).

Long-pressing a row — or right-clicking it on desktop — opens
[`showAnimeActionsSheet`](../../../shared/widgets/anime_actions_sheet.md), which shows every stored
title in full, untruncated, plus edit and delete. The rows themselves still truncate to one line,
which is exactly why the sheet exists.

Reading that preference is why this page became a `ConsumerStatefulWidget` in 1.5.3; it previously
held no Riverpod state at all.


## Changes in 1.6.4

The anime row uses animeEpisodeProgressLabel to distinguish local episode progress from raw site numbering.

## Changes in 1.6.7

`_showAddOptions` checks `context.mounted` (its `context` parameter shadows the state's) after each await, which clears four `use_build_context_synchronously` lints; the list thumbnail passes `cacheHeight` so a full-size cover is not decoded for a 40 x 56 tile.
