# Home, Management, and Statistics

The three main data-browsing tabs. See [`anime-tracking.md`](anime-tracking.md) for the underlying
model/quarter logic and [`../architecture.md`](../architecture.md) for how these tabs sit in the
`go_router` shell.

## Home (`home_page.dart`)

- JST-aware calendar with an optional local-time date grid.
- Localized/Japanese calendar labels: the calendar can display either localized app-language
  month/weekday labels, or Japanese 日月火水木金土 labels.
- Configurable week start: the global week-start preference defaults to Sunday; when the Japanese
  calendar layout is active, the effective week start is locked to Sunday regardless of the global
  preference.
- The home calendar date grid defaults to Japan time, but can be switched to the device's local
  timezone. Even when switched to local time, anime airing timestamps are still calculated in
  Japan time — blank air times are treated as 23:59 JST by the anime model (see
  [`../data-formats.md`](../data-formats.md)).
- Current-format calendar button text.
- The chosen calendar view (full month, two weeks, or week) is remembered. It lives in
  `AppSettings` rather than in page state, so it survives both bottom-nav tab switches and app
  restarts; only a non-default view is written to `storage_config.json`.
- Responsive calendar layout: the weekday header row is sized from the label text and the device
  font scale, so 日月火水木金土 are never clipped; the grid is capped at 560 logical pixels wide and
  centred, so square, landscape, tablet, and desktop windows do not stretch the day cells; and on
  short viewports the row height shrinks (down to 34 from the usual 52), with tighter cell margins
  and smaller airing markers, so a six-week month still fits above the episode list.
- Unwatched aired episodes are surfaced directly on the calendar.
- Since 1.7.0 the profile avatar sits at the left of the app-bar title and opens Settings when tapped (see [`profile.md`](profile.md)).
- While recommendations are on (1.6.0), a recommendations action in the app bar, before the column
  button, opens "What to watch next" (`/recommendations`), which lays its cards out with Home's column
  preference. With recommendations off (the default) the action is absent. See
  [`categories-and-recommendations.md`](categories-and-recommendations.md).

## Management (`management_page.dart`)

- Seasonal quarter browser, and since 1.6.2 a series view (below).
- Global search with a one-tap clear button.
- Dynamic year/quarter picker.
- An "Other" page for anime without `firstAirDate` (which can't be quarter-placed — see
  [`anime-tracking.md`](anime-tracking.md)).
- Creating a new anime navigates to the detail page, then returns Management to the anime's
  quarter when applicable.
- Streamlined AppBar keeping only page-level entry actions — available updates
  (`Icons.cloud_sync_outlined`), download tasks (`Icons.download_outlined`), media library &
  organize (`Icons.perm_media_outlined`, distinct from the Manage tab icon), and the wide-screen
  column button — while moving view, sort, and filter controls beside the search field.
- Unified **View & filters** controls: on compact windows a single tonal filter button beside the
  search field opens a modal bottom sheet (`useRootNavigator: true`) covering view mode, series
  sort, local-archive filter, and (while automatic categories are on, 1.6.0) category filter; on
  split windows (`canSplitLayout`, such as unfolded foldables in landscape, tablets, and desktop),
  an inline Quarter / Series segmented switch sits right beside the search field next to a labeled
  **Filters** button opening a centered `Dialog` (max width 560 dp). Active filters surface as
  removable chips above the list (taking zero extra vertical height in the default quarter view
  when no filters are active). Category and archive filters remain view state only — never
  persisted — and narrow the quarter pages, "Other", series view, and search results. See
  [`categories-and-recommendations.md`](categories-and-recommendations.md).
- **View by series** (1.6.2). Switching between the quarter pages and the series view (from the
  inline switch on split layouts or the View & filters sheet on compact ones) shows **one
  expandable row per series** of two or more records — labelled by the first member's title without
  season markers, with "N entries · M completed" — whose members, in series order, are the ordinary
  tiles (laid out with the tab's column count); every other record — in no series, standalone, or
  the only member left after filtering — is its ordinary row. Series come from the same grouping as
  the detail page's series card ([`series-linking.md`](series-linking.md)), computed over the
  **whole** library, so the archive and category filters only hide members and never change which
  records belong together. The series sort choice inside the View & filters sheet/dialog orders the
  rows by **newest premiere first** (the default; undated rows last), **title**, or **recently
  edited**, and the active sort is shown in the compact status chip above the series list. The view
  and the sort are remembered **device-locally** in `storage_config.json` (`manageViewMode`,
  `manageSeriesSort`, each written only when not the default); expanded rows are remembered only
  for the session. Search still shows its flat result list in either view, and "update this page"
  covers every visible series member.
- **Download Tasks & Media Library** (2.1.0, `full` builds on Windows, macOS, and Android only).
  App-bar actions open dedicated **Download Tasks** (`/downloads`) and **Media Library**
  (`/media-library`) sub-pages for managing active/queued downloads, one-tap clearing of completed
  tasks, multi-library local/SAF/SMB browsing, background library-to-library copy/move, and
  manual-copy incremental scan & organize (see [`downloads.md`](downloads.md)).

## Statistics (`statistics_page.dart`)

- Quarter/year/all scopes.
- Summary counts.
- Full-range scrollable trend charts with focused quarter/year selection; quarter/year granularity
  is selectable for all-scope trends.
- Expandable lists grouped by derived status (completed/watching/dropped/not-started).
- Since 1.7.0 the *Completed* and *Dropped* colors (summary cards, trend legend and bars) are derived from the active theme through `StatusColors` — green harmonized toward the primary color, and the scheme's error color — instead of fixed green and red, so they follow dark mode and dynamic color. Share images keep their own fixed light palette.
- A separate **Ranking** view for rating-based ranking, supporting:
  - all/quarter/year/custom-quarter-range filters
  - type filtering
  - a score source: the user's own rating, or the database (remote) score — averaged across every
    source that scored the anime, or pinned to one source such as bangumi.tv. The two sources list
    different anime, not the same list reordered: ranking by your own rating drops everything
    unrated, and ranking by the database drops everything never fetched from one
  - overall or sub-score sorting for your own rating (see `AnimeRatingField` in
    [`../data-formats.md`](../data-formats.md)); the sub-score picker is replaced by the source
    picker under the database source, since an external database reports a single scalar
  - ascending/descending order
  - direct quarter/year pickers
  - cover thumbnails
  - image export/share for the current filtered ranking (see
    [`share-and-import.md`](share-and-import.md))

### AI insight cards (1.9.1)

With AI on, the summary view shows a compact AI card after the trend chart and the ranking view one
after its filters. The summary card reads the period's momentum (completion and drop rates against
the previous quarter or year), which categories and studios dominated and how they ended, and
suggests one backlog title to finish or drop; the ranking card characterizes how strictly the user
rates, which sub-score drives their top ratings, and where their scores differ most from the
databases'. The numbers are worked out by `statistics_insight_facts.dart`; see
[On-device AI — Statistics insight cards](../on-device-ai.md#statistics-insight-cards).

## List layout and row actions

All three tabs share two behaviours added in 1.5.3.

**Multi-column lists.** Given a window that is wide enough and square enough to split — the same
rule the detail page uses, derived in [`../adaptive-layout.md`](../adaptive-layout.md) — the lists
that have always been a single column fill the width instead, left to right then top to bottom. An
app-bar column button offers **Auto** (as many columns as fit, up to four) or a pinned count of 1
to 4; it is hidden entirely when only one column fits, so it never appears on a phone or on a
folded cover screen. **Each of the three tabs remembers its own count**, device-locally, in
`storage_config.json`. A foldable unfolding widens the window without restarting the app, so the
count follows immediately; folding back clamps it to one column without forgetting the choice.

Since 1.5.4 the width the count is measured against excludes the shell's navigation rail, which
takes 81 logical pixels on any window 600 wide or more. That is a real difference at one size: a
tablet in landscape now gets two columns where it previously got three, because a third of the
943 that remain would be 306 wide, under the 320 dp a tile needs. The room changed, not the rule.

Since 1.7.2 the Manage, Stats and Kana lists add the Expressive floating bar's height to their bottom padding
(`navBarAwarePadding`), because pages draw behind that bar; the last row scrolls to just above it. The Home and
Settings lists get the same inset without explicit padding.

## Statistics on a wide window

Two changes in 1.5.5, both about the vertical space the page spends before showing any anime. Both
are derived in [`../adaptive-layout.md`](../adaptive-layout.md).

**Numbers beside the chart.** The four status counts become a 2 × 2 grid in a left pane with the
trend chart beside them, instead of a row of four above it. That reclaims roughly 150 logical
pixels — on a Z Fold 8 in landscape the two blocks used to cost about 340 of a ~640 dp body. It
applies where the window can split *and* the chart would still have 380 dp to plot in, so a Z Fold
5, a Z Fold 6 and a Z Fold 7 held in portrait keep the stacked layout. A phone in landscape keeps
it too: the split rule rejects short windows, and that rule was reused here rather than the
width-only one, for consistency with the detail, settings and kana pages.

**A shorter ranking filter panel.** The time and type filters share a row from 572 dp of panel
width up, and the score source, sort field and direction share one from 674 up — about 244 dp of
filter chrome down to 124. This is a width-only decision, so a phone in landscape gets it as well,
which is where it matters most: the panel used to cost 244 of that viewport's 412 dp. Below 572
nothing changes, so a phone in portrait sees exactly the panel it always had.

Management's swipe gestures are the one thing that changes shape: swipe-right-to-edit and
swipe-left-to-delete stay exactly as they were at one column, and are dropped above it, because a
horizontal drag inside one narrow cell is ambiguous. Nothing is lost — the long-press sheet carries
both actions.

**Long-press row actions.** Every row in every tab truncates the anime title to one line, which
makes long names unreadable in place. Long-pressing a row — or right-clicking it on desktop — opens
a bottom sheet showing every stored title in full, selectable and free to wrap, with **Edit** and
**Delete** beneath. Delete goes through the same confirmation, and the same five-minute "don't ask
again" window, as deleting from the detail page.


## Mapped site progress (1.6.4)

Home highlights only an actual source-bound mapped episode link. Home and detail share the same watch entry. Detail and management display local/site numbers for verified season progress; ambiguous cases retain explicitly labeled raw site progress. Statistics and personal watch status remain independent of playback.
