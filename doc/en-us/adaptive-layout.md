# Adaptive layout

P5 shares automatic/selected counts and designed settings panes; see [shared-ui.md](shared-ui.md).

P2 uses shared navigation and measured content constraints; see [shared-ui.md](shared-ui.md).

Shared implementation ownership and fresh-clone instructions: [shared-ui.md](shared-ui.md).

This is the app-wide rule for **when a layout may split** — into two panes on the anime detail page
and the settings page, or into multiple columns in the three data-browsing modules, on the kana page
and on the metadata review page — and, once it may, **how many columns** it gets. A second,
narrower rule decides **where navigation lives**. Both live in
[`lib/shared/utils/adaptive_layout.dart`](functions/shared/utils/adaptive_layout.md), a module that
deliberately imports nothing but `dart:core` so every decision is directly unit-testable without a
widget tree.

Before this file existed the rule lived only inside the detail page's own helper and read as a
detail-page rule. It is not: the same three thresholds now gate the multi-column lists, the kana
page and the settings panes as well, so one device answers the same way everywhere in the app.

## When to split

Split when **all three** of these hold:

| Constant | Value | What it is |
|---|---|---|
| `splitMinWidth` | `600.0` | Material's *medium* width class; Android's `sw600dp`. |
| `splitMinHeight` | `480.0` | The compact/medium height boundary. |
| `splitMinAspect` | `0.82` | Width divided by height. |

```dart
bool canSplitLayout(double width, double height) {
  if (width < splitMinWidth) return false;
  if (height < splitMinHeight) return false;
  if (height <= 0) return false;
  return width / height >= splitMinAspect;
}
```

Each condition earns its place, and none of them alone is enough.

### The aspect test is the load-bearing one

**It is why this is not a plain width breakpoint, and the Galaxy Z Fold 8 is why it has to exist.**
The Fold 8 unfolds to a 4:3 *landscape* panel (2448 × 1848 px), so held in portrait it is 3:4 —
**narrower relative to its height than the near-square Fold 7 it replaced**, despite being newer,
while the Fold 8 Ultra went the other way. One generation now spans roughly 672 to 954 logical
pixels unfolded, and one device needs two different answers at one width.

Pixel counts are authoritative; logical pixels depend on the density bucket and on Samsung's
user-adjustable **Display size** setting, so a plausible range is shown.

| Device | Inner panel, px | Portrait W:H | Portrait W, dp | Portrait | Landscape |
|---|---|---|---|---|---|
| Galaxy Z Fold 5 | 1812 × 2176 | 0.83 | 659–690 | split | split |
| Galaxy Z Fold 6 | 1856 × 2160 | 0.86 | 675–707 | split | split |
| Galaxy Z Fold 7 | 1968 × 2184 | 0.90 | 716–750 | split | split |
| **Galaxy Z Fold 8** | **2448 × 1848 (4:3 landscape)** | **0.755** | **672–704** | **single** | **split** |
| Galaxy Z Fold 8 Ultra | 2256 × 2504 | 0.90 | 820–859 | split | split |
| Pixel 9 / 10 Pro Fold | 2076 × 2152 | 0.96 | 755–791 | split | split |

`0.82` sits near the middle of the gap between the Fold 8's portrait `0.755` and the Fold 7 /
Fold 8 Ultra's portrait `0.90`, with roughly 9% margin on each side. A `720` threshold would have
failed the Fold 8, the Fold 5 and the Fold 6 outright; `840` would have left only the Ultra.

### The width floor

Every unfolded panel clears 600 dp by at least 59 dp even at the denser end of the range, and every
folded cover screen sits well below it: Z Fold 7 / 8 Ultra roughly 360 dp, Z Fold 8 roughly
356–416 dp, Pixel 10 Pro Fold roughly 411 dp.

### The height floor

The aspect test alone admits *wide and short* viewports. Without the floor, a folded Z Fold 8 cover
screen rotated to landscape (~657 × 416 dp) and an ordinary phone in landscape (~915 × 412 dp)
would both split into two cramped panes. Google gives the same advice independently: for a phone or
an open flippable in landscape the window width is typically medium but the height is compact, and
two-pane layouts are not practical there.

### The consequence worth knowing

The rule is about **shape, not device class**, so a 4:3 tablet in portrait (768 × 1024 → 0.75) and a
16:10 tablet in portrait (0.625) also stay single column, exactly like the Fold 8 in portrait. Both
split in landscape.

## How many columns

Once splitting is allowed, the count comes from the width the content actually gets and a minimum
width per column:

```dart
int columnCapacity(
  double contentWidth, {
  required double minItemWidth,
  double gap = listTileGap,
  int maxColumns = listMaxColumns,
}) => ((contentWidth + gap) / (minItemWidth + gap))
        .floor()
        .clamp(1, maxColumns);
```

This is the adaptive-minimum-width approach Google recommends for feed layouts — fit as many
columns of at least a minimum width as the space allows — rather than a hardcoded count per
breakpoint. Each caller brings the minimum its own content needs:

| Caller | Minimum | Max | Why that number |
|---|---|---|---|
| Anime lists (`listColumnCapacity`) | `320` | 4 | What a tile needs before its 40 × 56 cover, two lines of text and up to two trailing icon buttons squeeze the title to nothing. |
| Kana tables | `330` | 2 | A five-column table spends 44 on its row label, so 330 leaves ≈ 57 per cell — level with what the same table gets on a phone in one column. |
| Kana rule cards | `320` | 2 | Paragraph cards; a third column would fall below a comfortable reading measure. |
| Ranking filter dropdowns | `280` | 2 | An `OutlineInputBorder` dropdown whose longest localized label is Japanese; narrower and the label truncates before the arrow. Also governs the custom-range buttons below them. |
| Metadata update cards | `360` | 4 | A proposal card spends 24 on its own padding, and each change row inside it spends 24 on a checkbox, 8 on a gap and a fixed 84 on the field label. 360 leaves about 220 for the struck-through old value, the arrow and the new one, which keeps a typical pair on one line. |

`listColumnCount` combines the gate with the capacity: one column when `canSplitLayout` is false,
otherwise the capacity when the user's preference is `listColumnsAuto`, otherwise the preference
clamped to the capacity. Clamping rather than rejecting is what lets a preference set on a desktop
survive being carried onto a folded phone and come back on unfolding.

Content width is `shellContentWidth(screenWidth)` less whatever padding the page adds — see
[the section below](#measure-the-screen-for-the-gate-the-content-for-the-capacity).

| Viewport | Splits | List content | Anime list columns | Kana table columns |
|---|---|---|---|---|
| Z Fold 8 landscape 933 × 704 | yes | 852 | 2 | 2 |
| Z Fold 8 portrait 704 × 933 | no | — | 1 | 1 |
| Z Fold 8 Ultra 954 × 859 / 859 × 954 | yes | 873 / 778 | 2 / 2 | 2 / 2 |
| Pixel 10 Pro Fold 791 × 820 | yes | 710 | 2 | 2 |
| Z Fold 7 832 × 750 / 750 × 832 | yes | 751 / 669 | 2 / 2 | 2 / 1 |
| Z Fold 6 675 × 786 · Z Fold 5 659 × 791 | yes | 594 / 578 | 1 / 1 | 1 / 1 |
| Tablet 1024 × 768 | yes | 943 | 2 | 2 |
| Tablet 768 × 1024 | no | — | 1 | 1 |
| Phone landscape 915 × 412 | no | — | 1 | 1 |
| Desktop 1600 × 900 | yes | 1519 | 4 | 2 |

**A tablet in landscape now gets two anime-list columns where 1.5.3 gave three.** The navigation
rail takes 81 of its 1024, and a third column of the remaining 943 would be 306 wide — under the
320 minimum. The count changed because the room did; the rule did not.

Tiles are laid out **left to right, then top to bottom**. See
[`functions/shared/widgets/adaptive_tile_grid.md`](functions/shared/widgets/adaptive_tile_grid.md)
for why that is a builder over rows rather than a `GridView`.

## Two blocks side by side: a width floor on top of the split rule

Some layouts need both questions answered. The statistics summary is the clearest case: four
status counts above a 200 dp trend chart cost roughly 340 of a Z Fold 8's ~640 dp body before a
single anime row appears. Putting the counts in a 2 × 2 grid beside the chart reclaims about 150 —
but only where the chart still has room to plot in.

```dart
canSplitLayout(screenWidth, screenHeight)   // does the window have the shape?
  && useStatsSideBySide(contentWidth)       // is there room for both blocks?
  && _trendData.isNotEmpty                  // is there a chart at all?
```

`useStatsSideBySide` is `contentWidth >= 260 + 380 + 12`. The two minimums are the summary pane
(four cards in a 2 × 2 grid, ≈ 124 each) and the chart (a 32 dp sticky y-axis plus roughly seven
bar groups at 50 dp). The split rule alone is not enough: a Z Fold 5, a Z Fold 6 and a Z Fold 7 in
portrait all pass it and would leave the chart between 215 and 245 dp. They keep the stacked
layout, and need no breakpoint of their own to do so — the same double gate the kana tables use.

`statsSummaryPaneWidth` is `(contentWidth * 0.34).clamp(260, 360)` with **no right-hand cap**,
unlike `settingsLeftPaneWidth`. None can bind: above the gate the pane grows at 0.34 of the width
while the chart grows at 0.66, so the chart's floor is met exactly at the boundary and only more
comfortably above it. That invariant is asserted across the whole range in
`test/adaptive_layout_test.dart` rather than defended by a second clamp.

The third condition is not defensive padding. An empty chart renders `SizedBox.shrink()`, so
without it the cards would sit in a 260 dp pane beside a blank half rather than falling back to
their full-width row.

**The grid is centred against the chart, not hung off the top of it.** 1.5.5 aligned the row to the
start, which left a visible hole under the cards: the 2 × 2 grid is about 160 logical pixels tall
against the chart block's ~268. Because the grid is the shorter child and is a plain `SizedBox`
rather than an `Expanded`, the row's height *is* the chart's, so `CrossAxisAlignment.center` is the
whole fix — no `IntrinsicHeight`, no measuring. `test/statistics_layout_ui_test.dart` pins it by
comparing the pane's rect against its row's.

| Viewport | Splits | Content | Numbers beside chart | Pane | Chart |
|---|---|---|---|---|---|
| Z Fold 8 landscape 933 × 704 | yes | 820 | **yes** | 279 | 529 |
| Z Fold 8 portrait 704 × 933 | no | — | no | — | — |
| Z Fold 8 Ultra 954 / 859 | yes | 841 / 746 | **yes** / **yes** | 286 / 260 | 543 / 474 |
| Pixel 10 Pro Fold 791 × 820 | yes | 678 | **yes** | 260 | 406 |
| Z Fold 7 832 / 750 | yes | 719 / 637 | **yes** / no | 260 / — | 447 / — |
| Z Fold 6 675 · Z Fold 5 659 | yes | 562 / 546 | no / no | — | — |
| Tablet 1024 / 768 | yes / no | 911 / — | **yes** / no | 310 / — | 589 / — |
| Phone landscape 915 × 412 | no | — | no | — | — |
| Desktop 1600 × 900 | yes | 1487 | **yes** | 360 | 1115 |

**The cost of gating this on `canSplitLayout`:** a phone in landscape at 915 × 412 keeps the
stacked layout, although it is the viewport with the least height of any. A width-only rule — the
one `useNavigationRail` uses, and the one the ranking filter panel below uses — would have helped
it. The app-wide split rule was chosen instead, deliberately, for consistency with the detail,
settings and kana pages.

## Where navigation lives

A **second rule, and deliberately a narrower one**:

```dart
bool useNavigationRail(double screenWidth) => screenWidth >= navRailMinWidth; // 600.0
```

`useNavigationRail` says when a window is wide enough for a `NavigationRail` down the side; since 1.7.2 whether
the shell actually uses it is a setting. `AppSettings.navPlacement` (`NavPlacement`; **Settings › General ›
Navigation position**; both interface styles) has three values: **bottom** (the default: the bottom bar on every
window, wide ones included; before 1.7.2 a wide window always got the rail), **side on wide** (the rail once
`useNavigationRail` is true, the bottom bar below it) and **side** (the rail on every window, phones included; not
recommended, because the rail takes width from the content). The shell computes `showRail` from it. A second
setting, `navRailOnRight` (*Side navigation position*, shown while the placement is not bottom), moves the rail to
the right of the window in both styles.

The bottom bar follows the interface style. **Expressive** (the default) shows a *compact floating bar*
(`_ExpressiveNavBar`, redesigned in 1.7.2): a pill as wide as its items, centred, with margins from the screen
edges, in which the selected destination shows its icon and label side by side in a tonal pill and the others show
an outlined icon only, with a tooltip. It **floats over the page**: the shell then uses `Scaffold(extendBody: true)`,
so pages draw behind the bar and scroll their last content out from under it. When **Settings › General › Interface
style** is **Material 3**, the bottom bar is the classic full-width `NavigationBar` and content stays above it. The
style setting has no effect while the rail is shown.

**A page that scrolls under the floating bar must leave room for it.** `navBarAwarePadding(context, padding)` adds
`MediaQuery.paddingOf(context).bottom` to the page's own padding: with the floating bar that is the bar's height
(what `extendBody` reports), and elsewhere just the system inset, so the call is harmless. Every list that applies
`shellListBottomInset` wraps its padding in it (Manage's four lists, Stats' main list, Kana's main list); Home and
Settings set no explicit padding, so their lists get the inset automatically. The shell also raises
`viewPadding.bottom` for its child to the same value, because a page's own `Scaffold` places its FAB from
`viewPadding`; without that, the FAB sat behind the bar. The same holds for every page in the shell's navigator,
not only the five tabs: Settings' two-pane detail pages (Home-screen widgets, AI, WebDAV, Backup, Duplicate check, Privacy policy, License) wrap their
padding too, and a `SingleChildScrollView` passes `EdgeInsets.zero` through it, because only a `ListView` with null
padding adds the inset itself. Routes outside the `ShellRoute` and `rootNavigator: true` pushes sit above the bar.
Modal bottom sheets opened from shell pages (the anime actions sheet) use `useRootNavigator: true`, so they cover the
bar instead of opening beneath it.

Both are built from one list of destinations — four, or five while the Kana tab is
on — in
[`shell_scaffold.dart`](functions/shared/widgets/shell_scaffold.md), so they cannot drift apart. The rail
centres its destinations (`groupAlignment: 0`) rather than taking the default top alignment: a rail
top-aligns to sit under a leading menu button or FAB, and this one has neither, so the
destinations pinned to the top of a 704 dp rail would leave its whole lower half empty.

**This is width-only on purpose, and must not be routed through `canSplitLayout`.** A rail is not a
split. It trades width — abundant whenever the test passes — for height, which is not. The case it
helps most is precisely the one the split rule rejects: an ordinary phone in landscape at
915 × 412, where a bottom bar spends 19% of the height on navigation while 915 logical pixels of
width sit unused. On a Z Fold 8 in landscape the window is only 704 tall, and the same trade
applies.

Two consequences follow through the rest of the app:

- `shellContentWidth(screenWidth)` subtracts `navRailWidth` (81 = an 80 dp rail plus its 1 dp
  divider) whenever the rail is showing. Every capacity is measured from that, never from the raw
  screen width.
- `shellListBottomInset(screenWidth)` drops the 80 dp that scrolling pages reserved for the bottom
  bar down to 16 when there is no bottom bar — otherwise the reservation becomes dead space at the
  exact moment vertical room is scarcest. The 80 is the FAB's clearance; the floating bar's own height is
  added on top by `navBarAwarePadding`, described above.

**Known approximation (1.7.2).** `shellContentWidth` and the other width helpers still follow
`useNavigationRail(width)` rather than the chosen placement. With the bottom bar on a wide window they therefore
under-estimate the content width by about 81 dp, which is safe (a column fewer at worst); with the rail on a phone
(*Side*) they over-estimate it by the rail's width, so content can be a little tighter than the capacity assumed.

Not done, deliberately: a `NavigationDrawer` above 1240 dp. The rail is correct through
extra-large here, and a third navigation mode is not worth its cost.

## Measure the screen for the gate, the content for the capacity

`canSplitLayout` and `useNavigationRail` read `MediaQuery.sizeOf(context)` — the whole screen.
Capacities and pane widths read what the content actually gets. The asymmetry is deliberate, for
two separate reasons:

- Measuring the split decision against the `Scaffold` body would subtract the app bar from the
  height and inflate the ratio, reading a Z Fold 8 in portrait as `0.80` instead of `0.755` and
  leaving almost no margin under the threshold.
- The gate asks about the window's *shape*, which the rail does not change. The capacity asks how
  much room is left, which the rail very much does.

**A page that can be hosted in the Settings detail pane is content, not a screen.** The pane passes
the window's `MediaQuery` through unchanged (MyApps-UI rewrites its size only when a fold splits
the pane), so such a page must not read `MediaQuery.sizeOf` to choose its own panes — it would see
the whole window while drawing in half of it. It measures its own box with `LayoutBuilder`. In
1.9.8 this was found in MyApps-AI's online sources page, which split itself at a window width of
840 and squeezed its editor into a strip beside the list; MyApps-AI v0.6.4 measures the page. A
search of `lib/` and the embedded packages found no other page reachable from the pane that reads
the window size.

## Folding and unfolding

`android/app/src/main/AndroidManifest.xml` declares
`screenLayout|screenSize|smallestScreenSize|density` among the activity's `configChanges`, so
folding or unfolding resizes the window **without restarting the activity**. Everything that reads
`MediaQuery.sizeOf` therefore re-evaluates on the next frame, which is all "switch automatically
when the device unfolds" needs — no lifecycle work, and no state to save and restore.

## Where these rules are used

| Call site | Split rule | Notes |
|---|---|---|
| `anime_detail_page.dart` | Yes | Through `useDetailTwoPane`, a one-line delegate to `canSplitLayout`. |
| `home_page.dart`, `management_page.dart`, `statistics_page.dart` | Yes | Through `listColumnCount`. |
| `management_page.dart` (search row & view/filter modal) | Yes | When `canSplitLayout` holds, renders an inline Quarter / Series `SegmentedButton` beside the search field and opens the filter/sort panel as a centered `Dialog` (max 560 dp); otherwise pairs the search field with a single tonal icon button opening a root-navigator `ModalBottomSheet` — no new breakpoint. |
| `settings_page.dart` | Yes | Two panes: the first-level list on the left, the second-level page it leads to on the right. |
| `kana_page.dart` | Yes | Gated by `canSplitLayout`, then by whether two 330 dp tables fit. |
| `anime_edit_page.dart` | Yes | Through `useDetailTwoPane`, like the detail page. The cover and the two title fields are fixed on the left; everything below them scrolls on the right. |
| `statistics_page.dart` (summary) | Yes | Gated by `canSplitLayout`, then by `useStatsSideBySide`; see above. |
| `statistics_page.dart` (ranking filters) | No — width only | Pairing controls onto a row is a packing question, not a two-pane one. |
| `metadata_updates_page.dart` | Yes | Gated by `canSplitLayout`, then by `columnCapacity` at `metaUpdateCardMinWidth`. Pushed **outside** the shell, so it measures the raw window — no `shellContentWidth`, no `shellListBottomInset`. |
| `recommendations_page.dart` | Yes | Through `listColumnCount` with **Home's column preference** (`homeListColumns`); the page has no column button of its own (1.6.0). Pushed outside the shell, so it measures the raw window: the screen width is the content width. |
| `anime_episode_page.dart` | Yes | Through `useDetailTwoPane` (1.6.5): the season-mapping form in a left pane of `detailLeftPaneWidth`, the episodes and extras on the right in columns of `columnCapacity` at `episodeTileMinWidth` (360). Pushed outside the shell, so it measures the raw window. An unfolded Fold 8 in landscape keeps one column of episodes beside the form; a 1400 dp desktop window gets two. Before 1.6.5 it was one flat list with padding set on the `ListView` itself, which also dropped the bottom safe-area inset on gesture-navigation phones; padding now sits inside the scroll views. |
| `series_widgets.dart` (manage sheet) | Yes | `showSeriesManageSheet` (1.6.0) opens a `Dialog` capped at 560 × 640 when `canSplitLayout` holds and a modal bottom sheet otherwise — no new breakpoint. The series card itself needs no rule: it lives in `_buildDetailChildren`, so the detail page's own split puts it in the right pane. |
| `category_widgets.dart` (category editor) | Yes | `showCategoryEditor` (1.6.0) opens a `Dialog` capped at 560 wide when `canSplitLayout` holds and a modal bottom sheet otherwise — the same pattern as the series manage sheet. The chips themselves live in `_buildHeaderChildren`, so in the detail page's two-pane layout they stay in the left pane. |
| `shell_scaffold.dart` | No — `useNavigationRail` | Width only; see above. |
| `MyAppsOnlineSourcesPage` (MyApps-AI) | No — own width | Editor beside the list when the page's own box is 840 or wider (MyApps-AI v0.6.4); reached from the Settings detail pane. |

**The `kana_page.dart` exception recorded here in 1.5.3 is resolved.** It used to carry its own
inline `constraints.maxWidth >= 720` for the rule cards' two-column `Wrap`, and was left alone
because changing it would have altered tablet-portrait behaviour nobody had asked about. Routing it
through `columnCapacity` in 1.5.4 turns out to *preserve* that behaviour rather than change it: the
rail leaves a tablet in portrait 655 dp of rule width, which the `720` literal would have failed
and the shared arithmetic passes.

**Correction, made in 1.5.5.** This section claimed after 1.5.4 that no second layout rule remained
anywhere in `lib/`. That was wrong: `statistics_page.dart` still carried an inline
`constraints.maxWidth < 560` deciding whether the ranking view's two custom-range buttons shared a
row. It was overlooked because the search that produced the claim covered the pages 1.5.4 touched
rather than the whole tree. It now asks the same question the filter dropdowns above it ask, in the
same way — `columnCapacity` at `rankingFilterMinWidth` — which moves the threshold from 560 to 572
and changes nothing else. With that folded in, the claim holds: **every width decision in `lib/`
now goes through `adaptive_layout.dart`.**

**A page with no rule at all, found in 1.5.6.** The claim above is about the decisions that exist,
and `metadata_updates_page.dart` had none: no `LayoutBuilder`, no `MediaQuery`, no breakpoint of any
kind — one column of proposal cards stretched to whatever the window was, which on an unfolded Fold
is several hundred logical pixels of dead space per row. It now takes the same double gate as the
kana tables at its own minimum. Two things make it unlike the pages above it in the table: it is
pushed **outside** the shell, so it measures the raw window and must not subtract a navigation rail
that is not there or reserve room for a bottom bar that is not either; and it keeps
`ListView.builder`, so it composes rows with `adaptiveTileRow` rather than `adaptiveTileRows` —
the latter materializes every tile and would throw the virtualization away.

### Where the ranking filter panel diverges

The ranking panel's two pairings are **width-only**, and deliberately not `canSplitLayout`:

- the time and type dropdowns share a row from 572 dp of panel width up (`columnCapacity` at 280);
- the sort field, score source and direction share one from 674 dp up (`useRankingSortRow`, which
  is `200 + 280 + 170` plus two gaps — a dropdown and two segmented buttons, rather than two equal
  halves, which is why it is a separate and larger threshold).

Packing controls onto a line asks whether they fit, not whether the window has the shape for two
panes. Reading it as a split would have excluded a phone in landscape, where the panel costs 244 of
412 dp — proportionally the worst case in the app, and the one the pairing helps most. Below 572
nothing changes, so the phone-in-portrait layout is exactly what it was.

**The order inside the sort row changed in 1.5.6; the threshold did not.** 1.5.5 led with the score
source, which put a pill button under the `時間` dropdown's outlined left edge and read as a
dropdown sandwiched between two pills. The sort field now leads, so it left-aligns with the
dropdown above it and the two segmented buttons group at the right. `useRankingSortRow` is a sum,
so it is blind to the order and stays 674.

**The one-row order is not carried into the stacked shape**, where the score source keeps its own
line above the sort field and direction. There is nothing to align to below 674 — the sort field
already starts at the left edge — and moving the score source below the dropdown it controls would
mean reading "sort by X" before learning whether X is your own rating or a database.

| Viewport | Panel width | Filter row | Sort row | Panel height |
|---|---|---|---|---|
| Z Fold 8 landscape 933 | 820 | yes | yes | 244 → **124** |
| Z Fold 8 portrait 704 | 591 | yes | no | 244 → **176** |
| Pixel 10 Pro Fold 791 | 678 | yes | yes | 244 → **124** |
| Z Fold 7 832 / 750 | 719 / 637 | yes / yes | yes / no | **124** / **176** |
| Z Fold 6 675 · Z Fold 5 659 | 562 / 546 | no | no | 244 (unchanged) |
| Tablet 1024 / 768 | 911 / 655 | yes | yes / no | **124** / **176** |
| Phone landscape 915 × 412 | 802 | yes | yes | 244 → **124** |
| Phone portrait 412 | 380 | no | no | 244 (unchanged) |

## Divergence from Google's guidance

Google's adaptive-layout guidance says window size classes are "explicitly not determined by the
size of the device screen" and "not intended for *isTablet*-type logic", and directs apps to decide
from available width rather than aspect ratio. This app **deliberately diverges** on one point: the
aspect test. It is not an oversight. Width alone cannot give the Fold 8 two different answers in
its two orientations, and that behaviour — split in landscape, original single column in portrait —
is the requirement the rule exists to satisfy.

Everything else follows Google exactly: the width and height floors are its breakpoints, the column
capacity is its feed guidance, and the navigation rail at medium width and up is its recommendation,
which the *Side on wide* navigation position follows (since 1.7.2 the default is the bottom bar everywhere, a setting away from it).

## Tests

- `test/adaptive_layout_test.dart` — the gate, the rail rule, the content width, the capacity, the
  preference clamping, the settings pane width and the row math, pinned at the real logical-pixel
  geometry of every device in the tables above, with the device named in a comment so a regression
  names the device it would break. It also asserts that `useDetailTwoPane` and `canSplitLayout`
  still agree, so the delegation cannot silently drift.
- `test/detail_layout_test.dart` — the detail page's pane and cover sizing.
- `test/list_columns_ui_test.dart`, `test/detail_layout_ui_test.dart`, `test/detail_header_ui_test.dart`,
  `test/kana_layout_ui_test.dart`, `test/settings_two_pane_ui_test.dart`,
  `test/statistics_layout_ui_test.dart`, `test/metadata_updates_layout_ui_test.dart` and
  `test/shell_nav_ui_test.dart` — the rendered result, driven through the real pages at the same
  geometries.

`flutter_test` renders every glyph of its default font as a full em square, which inflates a label
to roughly two and a half times its real width. That is why `settings_two_pane_ui_test.dart` runs
in Simplified Chinese: the English option labels would overflow their rows in the test environment
and nowhere else, and short Chinese labels let the test measure the real layout rather than filter
errors around a fake one.

## Model management

Local model management is a pushed, scrollable route without a split breakpoint. Shared model tiles use the available content width; the parent settings pane retains its existing geometry. Online source management in MyAnime uses the shared scrollable editor.

The resource picker follows `useDetailTwoPane` and `detailLeftPaneWidth`. Expanded layouts separate binding and episodes from filters and releases. Folding restores a single column while retaining selections, filters and input.
