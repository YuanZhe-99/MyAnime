# Adaptive layout

This document specifies the app-wide geometry rules governing **when a view splits** into two panes or multiple columns, **how many columns** a grid or feed receives, and **where primary navigation sits**. All calculations live in `lib/shared/utils/adaptive_layout.dart` (delegating shared primitives to `myapps_adaptive`; see [`shared-ui.md`](shared-ui.md) and [`functions/INDEX.md`](functions/INDEX.md)) so every page on a given device and orientation makes consistent layout decisions.

## When to split

A window may split into two panes or multiple columns when **all three** conditions hold:

| Constant | Value | Purpose |
|---|---|---|
| `splitMinWidth` | `600.0` | Material *medium* width boundary (`sw600dp` on Android). |
| `splitMinHeight` | `480.0` | Compact/medium height boundary rejecting short landscape phone viewports. |
| `splitMinAspect` | `0.82` | Minimum `width / height` ratio distinguishing square/landscape panels from tall portrait screens. |

```dart
bool canSplitLayout(double width, double height) {
  if (width < splitMinWidth) return false;
  if (height < splitMinHeight) return false;
  if (height <= 0) return false;
  return width / height >= splitMinAspect;
}
```

### Why the aspect test is load-bearing

Width alone cannot distinguish a near-square foldable inner display from a 3:4 portrait inner display or tablet. For example, the Galaxy Z Fold 8 unfolds to a 4:3 *landscape* panel (2448 × 1848 px), making it 3:4 (`0.755`) when held in portrait, whereas near-square foldables such as the Galaxy Z Fold 7 (`0.90`), Galaxy Z Fold 8 Ultra (`0.90`), and Pixel 9 / 10 Pro Fold (`0.96`) comfortably accommodate two columns in both orientations:

| Device | Inner panel, px | Portrait W:H | Portrait W, dp | Portrait | Landscape |
|---|---|---|---|---|---|
| Galaxy Z Fold 5 | 1812 × 2176 | 0.83 | 659–690 | split | split |
| Galaxy Z Fold 6 | 1856 × 2160 | 0.86 | 675–707 | split | split |
| Galaxy Z Fold 7 | 1968 × 2184 | 0.90 | 716–750 | split | split |
| **Galaxy Z Fold 8** | **2448 × 1848 (4:3 landscape)** | **0.755** | **672–704** | **single** | **split** |
| Galaxy Z Fold 8 Ultra | 2256 × 2504 | 0.90 | 820–859 | split | split |
| Pixel 9 / 10 Pro Fold | 2076 × 2152 | 0.96 | 755–791 | split | split |

- **Aspect threshold (`0.82`)**: Sits cleanly between 3:4 portrait panels (`0.75`–`0.755`, including 4:3 and 16:10 tablets in portrait, which stay single-column) and near-square foldables (`0.83`–`0.96`).
- **Width floor (`600.0`)**: Rejects all folded cover screens (~356–416 dp) while admitting every unfolded panel.
- **Height floor (`480.0`)**: Prevents phones in landscape (~915 × 412 dp) or folded cover screens in landscape (~657 × 416 dp) from splitting into two cramped panes.

## How many columns

Once `canSplitLayout` passes, column counts are derived from available content width and each content type's minimum readable item width:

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

| Caller | Minimum (dp) | Max | Rationale |
|---|---|---|---|
| Anime lists (`listColumnCapacity`) | `320` | 4 | Preserves readable title lines beside a 40 × 56 cover and up to two trailing action icons. |
| Kana tables | `330` | 2 | Reserves 44 dp for the row label and ~57 dp per gojuon column. |
| Kana rule cards | `320` | 2 | Keeps prose cards at a comfortable reading measure. |
| Ranking filter dropdowns | `280` | 2 | Prevents localized dropdown labels (especially Japanese) from truncating before the arrow. |
| Metadata update & episode cards | `360` | 4 | Leaves ~220 dp for `old → new` field diffs inside proposal cards and room for episode release tiles. |

`listColumnCount` returns `1` when `canSplitLayout` is false, `columnCapacity` when the tab's preference is `listColumnsAuto`, or the user's chosen count clamped to `columnCapacity` (so a 4-column desktop preference clamps safely on a phone and restores when widened). Tiles flow **left to right, then top to bottom** using row builders (`adaptiveTileRows` / virtualized `adaptiveTileRow`) rather than `GridView`.

| Viewport | Splits | List content (dp) | Anime list columns | Kana table columns |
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

## Two blocks side by side: Statistics summary and trend chart

The Statistics summary view places the four status cards in a 2 × 2 left pane (`statsSummaryPaneWidth`, `(contentWidth * 0.34).clamp(260, 360)`) beside the trend chart when all three conditions hold, centering the shorter 2 × 2 grid vertically against the chart (`CrossAxisAlignment.center`):

```dart
canSplitLayout(screenWidth, screenHeight)   // does the window have the shape?
  && useStatsSideBySide(contentWidth)       // is there room for both blocks (260 + 380 + 12)?
  && _trendData.isNotEmpty                  // is there a chart at all?
```

| Viewport | Splits | Content (dp) | Numbers beside chart | Pane (dp) | Chart (dp) |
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

## Where navigation lives

Navigation rail eligibility uses a width-only threshold so short landscape windows (such as phones at 915 × 412 dp) can trade abundant horizontal width for scarce vertical height when desired:

```dart
bool useNavigationRail(double screenWidth) => screenWidth >= navRailMinWidth; // 600.0
```

- **Navigation placement (`AppSettings.navPlacement`)**: Configured under **Settings › General › Navigation position**:
  - **Bottom** (default) — Renders the bottom navigation bar on all window widths.
  - **Side on wide** — Switches to a vertical `NavigationRail` (centered destinations, `groupAlignment: 0`, 81 dp including divider) once `useNavigationRail` is true.
  - **Side** — Forces the side `NavigationRail` on all windows. When a side rail is active, `navRailOnRight` optionally places it on the right edge.
- **Expressive compact floating bar & scroll insets**: Under the default **Expressive** interface style, bottom navigation renders as a centered pill floating above content (`Scaffold(extendBody: true)`), and `ShellScaffold` elevates `viewPadding.bottom` so floating action buttons clear the bar. Every scrolling view inside the shell navigator (including Settings detail sub-pages) wraps explicit padding with `navBarAwarePadding(context, padding)` so the final items scroll cleanly above the floating bar; modal sheets opened from shell tabs pass `useRootNavigator: true`. Classic **Material 3** uses a standard non-overlapping `NavigationBar`.
- **Width & inset helpers**: `shellContentWidth` subtracts `navRailWidth` (81 dp) when `useNavigationRail` holds, and `shellListBottomInset` reserves 80 dp of FAB clearance below 600 dp (16 dp at 600 dp and above). Because the legacy width-only helpers check `useNavigationRail(width)` rather than `navPlacement`, bottom-bar mode on wide windows conservatively under-estimates width by 81 dp, whereas forced side-rail mode on narrow phones leaves ~81 dp less room than assumed; prefer context-aware `MyAppsNavigationShell` content constraints where available.

## Measure the screen for the gate, the content for the capacity

`canSplitLayout` and `useNavigationRail` read `MediaQuery.sizeOf(context)` (the whole window) so app-bar heights do not distort aspect ratios, whereas column capacities and nested sub-pages read the actual content box:

- Shell pages subtract the navigation rail via measured shell constraints or `shellContentWidth`.
- Full-window routes pushed outside `ShellRoute` (`/metadata-updates`, `/recommendations`, `/anime/edit`, Watch) measure the raw window without subtracting a non-existent rail.
- **Data settings** center the WebDAV form and backup history within the available pane, capped at `dataSettingsMaxWidth` (720 dp). The restore list scrolls independently of its confirmation and cancel buttons at larger text sizes.
- **Pages hosted inside the Settings detail pane** must measure their own constraints with `LayoutBuilder` rather than `MediaQuery.sizeOf(context)`. For example, `MyAppsOnlineSourcesPage` splits its list and editor only when its own box reaches 840 dp, staying single-column when hosted inside the right-hand Settings pane.

## Folding and unfolding

`android/app/src/main/AndroidManifest.xml` includes `screenLayout|screenSize|smallestScreenSize|density` in `MainActivity`'s `android:configChanges`. Folding or unfolding resizes the Flutter viewport in place without recreating the Android `Activity`, preserving scroll state and form inputs across live single-column ↔ two-pane transitions.

## Where these rules are used

| Call site | Rule | Behavior |
|---|---|---|
| `anime_detail_page.dart`, `anime_edit_page.dart`, `anime_match_page.dart` | `useDetailTwoPane` (`canSplitLayout`) | Fixed header/cover/titles or step controls on the left; scrollable cards, fields, or bindings on the right. |
| `resource_picker.dart`, `anime_episode_page.dart` | `useDetailTwoPane` + `columnCapacity` (`360`) | Binding & episode grid in the left pane (`detailLeftPaneWidth`); release filters and cards in multi-column right pane. |
| `home_page.dart`, `management_page.dart`, `statistics_page.dart` | `listColumnCount` | 1–4 adaptive columns per tab preference. |
| `management_page.dart` (search & filter bar) | `canSplitLayout` | Inline Quarter/Series `SegmentedButton` + `Dialog` (max 560 dp) when split; single tonal icon + `ModalBottomSheet` when compact. |
| `settings_page.dart` | `canSplitLayout` (`MyAppsPaneBody`) | Primary settings list on the left; active sub-page (Widgets, AI, WebDAV, Backup, Duplicates, Privacy, License) on the right. |
| `kana_page.dart` | `canSplitLayout` + `columnCapacity` (`330` / `320`) | Two-column table pairing (gojuon + yoon left; dakuten + rules right) when two 330 dp columns fit. |
| `metadata_updates_page.dart` | `canSplitLayout` + `columnCapacity` (`360`) | Virtualized `ListView.builder` rows via `adaptiveTileRow` measured against the full pushed window. |
| `recommendations_page.dart` | `listColumnCount` (Home preference) | Pushed outside the shell; reuses `homeListColumns` against the full window width. |
| `series_widgets.dart`, `category_widgets.dart` | `canSplitLayout` | Opens centered `Dialog` (max 560 dp) when split, or `ModalBottomSheet` when compact. |
| `shell_scaffold.dart` | `useNavigationRail` + `navPlacement` | Controls side `NavigationRail` vs. bottom navigation bar. |
| `MyAppsOnlineSourcesPage` | Own `LayoutBuilder` width (`>= 840`) | Splits source list and editor only when its own container is at least 840 dp wide. |

### Where the ranking filter panel diverges

Packing form controls onto horizontal rows is a width-fitting question rather than a two-pane split, so Statistics Ranking uses width-only thresholds (benefiting landscape phones at 915 × 412 dp most):

- Time and type dropdowns share one row from **572 dp** of panel width up (`columnCapacity` at `280`).
- Sort field (leading, left-aligned with the dropdown above), score source, and direction share one row from **674 dp** up (`useRankingSortRow`: `200 + 280 + 170` plus gaps); below 674 dp, score source sits on its own row above sort field and direction.

| Viewport | Panel width (dp) | Filter row | Sort row | Panel height (dp) |
|---|---|---|---|---|
| Z Fold 8 landscape 933 | 820 | yes | yes | **124** |
| Z Fold 8 portrait 704 | 591 | yes | no | **176** |
| Pixel 10 Pro Fold 791 | 678 | yes | yes | **124** |
| Z Fold 7 832 / 750 | 719 / 637 | yes / yes | yes / no | **124** / **176** |
| Z Fold 6 675 · Z Fold 5 659 | 562 / 546 | no | no | 244 |
| Tablet 1024 / 768 | 911 / 655 | yes | yes / no | **124** / **176** |
| Phone landscape 915 × 412 | 802 | yes | yes | **124** |
| Phone portrait 412 | 380 | no | no | 244 |

## Divergence from Google's guidance and test coverage

Google's Material 3 guidance evaluates window size classes strictly by width and height without aspect ratio. MyAnime!!!!! intentionally adds the `0.82` aspect-ratio check so 3:4 portrait inner foldable panels and portrait tablets remain comfortable single-column views while landscape and square unfolded panels split automatically.

Geometry math and rendered layouts across every device profile above are verified by `test/adaptive_layout_test.dart`, `test/detail_layout_test.dart`, `test/list_columns_ui_test.dart`, `test/detail_layout_ui_test.dart`, `test/kana_layout_ui_test.dart`, `test/settings_two_pane_ui_test.dart` (executed in `zh` to avoid Flutter test Ahem font em-square label inflation), `test/statistics_layout_ui_test.dart`, `test/metadata_updates_layout_ui_test.dart`, and `test/shell_nav_ui_test.dart`.
