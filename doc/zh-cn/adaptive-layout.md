# 自适应布局

本文档定义全应用统一的几何布局规则：**何时允许分栏**（拆分为左右双栏或多列列表）、**列表可容纳多少列**，以及**主导航栏放置在底部还是侧边**。所有计算集中在 `lib/shared/utils/adaptive_layout.dart`（底层复用 `myapps_adaptive` 原语；见 [`shared-ui.md`](shared-ui.md) 与 [`functions/INDEX.md`](functions/INDEX.md)），确保同一台设备在同一朝向下在所有页面给出一致的布局决策。

## 何时允许分栏

仅当以下**三个条件同时满足**时，窗口才允许拆分为左右双栏或多列网格：

| 常量 | 数值 | 作用 |
|---|---|---|
| `splitMinWidth` | `600.0` | Material *medium* 宽度窗口等级起点（对应 Android `sw600dp`）。 |
| `splitMinHeight` | `480.0` | 紧凑／中等高度边界，排除手机横屏等宽而扁的视口。 |
| `splitMinAspect` | `0.82` | 最小宽高比（`width / height`），区分接近方形／横屏面板与狭长竖屏。 |

```dart
bool canSplitLayout(double width, double height) {
  if (width < splitMinWidth) return false;
  if (height < splitMinHeight) return false;
  if (height <= 0) return false;
  return width / height >= splitMinAspect;
}
```

### 为何宽高比判定不可或缺

仅凭宽度无法区分接近正方形的折叠屏内屏与 3:4 竖持内屏或竖屏平板。例如 Galaxy Z Fold 8 展开后是一块 4:3 **横向**内屏（2448 × 1848 px），竖持时宽高比为 3:4（`0.755`），应保持单列阅读；而接近正方形的 Galaxy Z Fold 7（`0.90`）、Galaxy Z Fold 8 Ultra（`0.90`）以及 Pixel 9 / 10 Pro Fold（`0.96`）在横竖两个方向都足以容纳双栏：

| 设备 | 内屏物理像素 | 竖屏宽高比 | 竖屏逻辑宽度（dp） | 竖屏 | 横屏 |
|---|---|---|---|---|---|
| Galaxy Z Fold 5 | 1812 × 2176 | 0.83 | 659–690 | 分栏 | 分栏 |
| Galaxy Z Fold 6 | 1856 × 2160 | 0.86 | 675–707 | 分栏 | 分栏 |
| Galaxy Z Fold 7 | 1968 × 2184 | 0.90 | 716–750 | 分栏 | 分栏 |
| **Galaxy Z Fold 8** | **2448 × 1848（4:3 横屏）** | **0.755** | **672–704** | **单栏** | **分栏** |
| Galaxy Z Fold 8 Ultra | 2256 × 2504 | 0.90 | 820–859 | 分栏 | 分栏 |
| Pixel 9 / 10 Pro Fold | 2076 × 2152 | 0.96 | 755–791 | 分栏 | 分栏 |

- **宽高比阈值（`0.82`）**：恰好落在 3:4 竖持面板（`0.75`–`0.755`，包括竖持的 4:3 与 16:10 平板，同样保持单栏）与接近方形折叠屏（`0.83`–`0.96`）的正中间。
- **宽度下限（`600.0`）**：排除所有折叠态外屏（约 356–416 dp），同时放行所有展开态内屏。
- **高度下限（`480.0`）**：防止普通手机横屏（约 915 × 412 dp）或折叠屏外屏横屏（约 657 × 416 dp）被挤成局促的左右两栏。

## 列数如何计算

通过 `canSplitLayout` 门控后，实际列数由页面内容可用宽度与各类条目的最小可读宽度决定：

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

| 调用场景 | 最小列宽（dp） | 最大列数 | 取值依据 |
|---|---|---|---|
| 番剧列表（`listColumnCapacity`） | `320` | 4 | 扣除 40 × 56 封面与末尾最多两个操作图标后，保证两行文字不被挤没。 |
| 假名五十音表 | `330` | 2 | 扣除 44 dp 行首标签后每格约 57 dp，与手机单列宽度相当。 |
| 假名发音规则卡片 | `320` | 2 | 段落说明卡片超过两列会导致行宽过短。 |
| 排行筛选下拉框 | `280` | 2 | 保证日文等较长本地化标签在下拉箭头前不被截断。 |
| 更新建议与剧集卡片 | `360` | 4 | 为更新建议卡片内 `旧值 → 新值` 对比行留出约 220 dp，并适配剧集资源卡片。 |

`listColumnCount` 在 `canSplitLayout` 为 `false` 时返回 `1`；在用户偏好为 `listColumnsAuto` 时返回 `columnCapacity`；否则将用户指定列数夹紧（clamp）到 `columnCapacity` 上限（使桌面端设好的 4 列偏好在折叠态自动收为 1 列，展开后无损恢复）。条目按**从左到右、再从上到下**顺序通过行构建器（`adaptiveTileRows` 或保持虚拟化的 `adaptiveTileRow`）排布，而不使用固定高宽比的 `GridView`。

| 视口尺寸 | 允许分栏 | 列表内容宽（dp） | 番剧列表列数 | 假名表列数 |
|---|---|---|---|---|
| Z Fold 8 横屏 933 × 704 | 是 | 852 | 2 | 2 |
| Z Fold 8 竖屏 704 × 933 | 否 | — | 1 | 1 |
| Z Fold 8 Ultra 954 × 859 / 859 × 954 | 是 | 873 / 778 | 2 / 2 | 2 / 2 |
| Pixel 10 Pro Fold 791 × 820 | 是 | 710 | 2 | 2 |
| Z Fold 7 832 × 750 / 750 × 832 | 是 | 751 / 669 | 2 / 2 | 2 / 1 |
| Z Fold 6 675 × 786 · Z Fold 5 659 × 791 | 是 | 594 / 578 | 1 / 1 | 1 / 1 |
| 平板横屏 1024 × 768 | 是 | 943 | 2 | 2 |
| 平板竖屏 768 × 1024 | 否 | — | 1 | 1 |
| 手机横屏 915 × 412 | 否 | — | 1 | 1 |
| 桌面窗口 1600 × 900 | 是 | 1519 | 4 | 2 |

## 两个区块并排：统计总览卡片与趋势图

在统计页总览视图中，当以下三个条件同时满足时，四张状态计数卡会排成 2 × 2 左栏（`statsSummaryPaneWidth` = `(contentWidth * 0.34).clamp(260, 360)`）并与右侧趋势图垂直居中并排（`CrossAxisAlignment.center`）：

```dart
canSplitLayout(screenWidth, screenHeight)   // does the window have the shape?
  && useStatsSideBySide(contentWidth)       // is there room for both blocks (260 + 380 + 12)?
  && _trendData.isNotEmpty                  // is there a chart at all?
```

| 视口尺寸 | 允许分栏 | 内容宽度（dp） | 计数卡与图表并排 | 左栏宽（dp） | 图表宽（dp） |
|---|---|---|---|---|---|
| Z Fold 8 横屏 933 × 704 | 是 | 820 | **是** | 279 | 529 |
| Z Fold 8 竖屏 704 × 933 | 否 | — | 否 | — | — |
| Z Fold 8 Ultra 954 / 859 | 是 | 841 / 746 | **是** / **是** | 286 / 260 | 543 / 474 |
| Pixel 10 Pro Fold 791 × 820 | 是 | 678 | **是** | 260 | 406 |
| Z Fold 7 832 / 750 | 是 | 719 / 637 | **是** / 否 | 260 / — | 447 / — |
| Z Fold 6 675 · Z Fold 5 659 | 是 | 562 / 546 | 否 / 否 | — | — |
| 平板 1024 / 768 | 是 / 否 | 911 / — | **是** / 否 | 310 / — | 589 / — |
| 手机横屏 915 × 412 | 否 | — | 否 | — | — |
| 桌面窗口 1600 × 900 | 是 | 1487 | **是** | 360 | 1115 |

## 导航栏位置与悬浮底栏避让

侧边导航栏适用性仅按窗口宽度判定，以便手机横屏（如 915 × 412 dp）在开启侧栏模式时能够用充裕的横向宽度换取宝贵的纵向高度：

```dart
bool useNavigationRail(double screenWidth) => screenWidth >= navRailMinWidth; // 600.0
```

- **导航栏位置（`AppSettings.navPlacement`）**：由**设置 › 通用 › 导航栏位置**控制：
  - **全部底部**（默认）——在所有窗口宽度下均使用底部导航栏。
  - **宽屏侧边**——当 `useNavigationRail` 成立时切换为竖向侧边导航栏（目的地垂直居中 `groupAlignment: 0`，含分隔线共 81 dp）。
  - **全部侧边**——在所有窗口下强制显示侧边导航栏。显示侧边导航栏时，可通过 `navRailOnRight` 将其移至窗口右侧。
- **Expressive 紧凑悬浮栏与滚动内边距**：默认的 **Expressive** 界面风格将底部导航渲染为居中悬浮于页面之上的紧凑胶囊（`Scaffold(extendBody: true)`），同时由 `ShellScaffold` 抬高子树的 `viewPadding.bottom` 使悬浮按钮（FAB）高于底栏。外壳导航器内所有显式设置 `padding` 的滚动视图（包含双栏设置页右侧的各个子页面）统一通过 `navBarAwarePadding(context, padding)` 叠加底部安全间距，使末尾条目能够滚出悬浮栏上方；从外壳页面弹出的模态底部面板统一传入 `useRootNavigator: true`。**Material 3** 风格则使用不遮挡页面内容的经典通栏 `NavigationBar`。
- **宽度与内边距辅助函数**：`shellContentWidth` 在 `useNavigationRail` 成立时扣除 `navRailWidth`（81 dp），`shellListBottomInset` 在 600 dp 以下预留 80 dp 的 FAB 避让高度（600 dp 及以上为 16 dp）。由于旧版无上下文辅助函数按 `useNavigationRail(width)` 而非 `navPlacement` 估算，宽窗口选用底部栏时会保守少算 81 dp，手机强制选用侧栏时则会多算 81 dp；优先使用感知上下文的 `MyAppsNavigationShell` 内容约束。

## 门控量屏幕，容量量内容

`canSplitLayout` 与 `useNavigationRail` 读取 `MediaQuery.sizeOf(context)`（完整窗口尺寸），避免顶栏高度拉高宽高比；而列容量与嵌套子页面则必须测量实际分配到的内容区域宽度：

- 外壳内的标签页通过实测外壳约束或 `shellContentWidth` 扣除侧边导航栏宽度。
- 推入 `ShellRoute` 之外的全窗口路由（`/metadata-updates`、`/recommendations`、`/anime/edit`、观看页）直接使用窗口宽度，不扣除并不存在的侧边导航栏。
- **数据设置**中的 WebDAV 表单与备份时间线在可用区域内居中，最大宽度为 `dataSettingsMaxWidth`（720 dp）。放大文字后恢复模块列表可滚动，确认与取消按钮保持可用。
- **可嵌入设置详情栏的子页面**必须用 `LayoutBuilder` 测量自身容器宽度，绝不能读取 `MediaQuery.sizeOf(context)` 判断自身是否再次分栏。例如 `MyAppsOnlineSourcesPage` 仅在自身容器达到 840 dp 时才并排显示来源列表与编辑器，因此在设置右栏内会自动保持清爽的单列导航。

## 折叠与展开

`android/app/src/main/AndroidManifest.xml` 在 `MainActivity` 的 `android:configChanges` 中声明了 `screenLayout|screenSize|smallestScreenSize|density`。折叠屏开合时仅原地调整 Flutter 视口尺寸而不重建 Android `Activity`，滚动位置与正在输入的表单内容在单栏与双栏切换间无缝保留。

## 规则应用一览

| 页面或组件 | 适用规则 | 布局行为 |
|---|---|---|
| `anime_detail_page.dart`、`anime_edit_page.dart`、`anime_match_page.dart` | `useDetailTwoPane`（`canSplitLayout`） | 左栏固定封面、标题或步骤概览；右栏独立滚动卡片、表单字段或资源绑定。 |
| `resource_picker.dart`、`anime_episode_page.dart` | `useDetailTwoPane` + `columnCapacity`（`360`） | 左栏（`detailLeftPaneWidth`）展示资源绑定与集数网格；右栏多列展示筛选器与资源卡片。 |
| `home_page.dart`、`management_page.dart`、`statistics_page.dart` | `listColumnCount` | 按各标签页记住的列数偏好排为 1–4 列。 |
| `management_page.dart`（搜索与视图筛选栏） | `canSplitLayout` | 分栏窗口内联显示季度／系列 `SegmentedButton` 并以居中 `Dialog`（上限 560 dp）打开筛选；紧凑窗口使用单个筛选图标打开 `ModalBottomSheet`。 |
| `settings_page.dart` | `canSplitLayout`（`MyAppsPaneBody`） | 左栏为一级设置列表，右栏承载当前打开的二级设置页（小组件、AI、WebDAV、备份、重复检查、隐私、许可）。 |
| `kana_page.dart` | `canSplitLayout` + `columnCapacity`（`330` / `320`） | 能并排放下两列 330 dp 表格时拆为左右双列（左：五十音＋拗音；右：浊音＋发音规则）。 |
| `metadata_updates_page.dart` | `canSplitLayout` + `columnCapacity`（`360`） | 在外壳外全窗口推入，基于 `ListView.builder` + `adaptiveTileRow` 保持多列虚拟化滚动。 |
| `recommendations_page.dart` | `listColumnCount`（复用首页列数偏好） | 在外壳外全窗口推入，沿用 `homeListColumns` 计算全窗口列数。 |
| `series_widgets.dart`、`category_widgets.dart` | `canSplitLayout` | 分栏窗口弹出居中 `Dialog`（上限 560 dp），紧凑窗口弹出模态底部面板。 |
| `shell_scaffold.dart` | `useNavigationRail` + `navPlacement` | 控制显示侧边 `NavigationRail` 还是底部导航栏。 |
| `MyAppsOnlineSourcesPage` | 自身 `LayoutBuilder` 宽度（`>= 840`） | 仅当页面自身容器达到 840 dp 时才并排展示来源列表与编辑器。 |

### 排行筛选面板的纯宽度例外

将多个表单控件合排到同一行属于水平容纳问题而非双栏分屏，因此统计页排行视图的筛选栏采用纯宽度阈值（对 915 × 412 dp 的手机横屏收益最大）：

- 时间范围与类型下拉框在面板宽度达到 **572 dp** 起合为一行（`columnCapacity`，最小宽 `280`）。
- 排序字段（居左，与上方时间下拉框左边缘对齐）、评分来源与升降序按钮在 **674 dp** 起合为一行（`useRankingSortRow`：`200 + 280 + 170` 加间距）；低于 674 dp 时评分来源独占首行，位于其所控制的排序字段上方。

| 视口尺寸 | 面板宽度（dp） | 筛选合行 | 排序合行 | 面板总高（dp） |
|---|---|---|---|---|
| Z Fold 8 横屏 933 | 820 | 是 | 是 | **124** |
| Z Fold 8 竖屏 704 | 591 | 是 | 否 | **176** |
| Pixel 10 Pro Fold 791 | 678 | 是 | 是 | **124** |
| Z Fold 7 832 / 750 | 719 / 637 | 是 / 是 | 是 / 否 | **124** / **176** |
| Z Fold 6 675 · Z Fold 5 659 | 562 / 546 | 否 | 否 | 244 |
| 平板 1024 / 768 | 911 / 655 | 是 | 是 / 否 | **124** / **176** |
| 手机横屏 915 × 412 | 802 | 是 | 是 | **124** |
| 手机竖屏 412 | 380 | 否 | 否 | 244 |

## 与 Google 官方建议的取舍及测试覆盖

Google 的 Material 3 自适应布局指南仅按窗口宽高划定尺寸等级而不检查宽高比。MyAnime!!!!! 有意引入 `0.82` 宽高比条件，使 3:4 竖持折叠屏内屏与竖屏平板保持舒适的单列阅读体验，而在展开横屏或接近方形内屏上自动切换为双栏／多列。

上述全部设备几何剖面的算术与实际页面渲染由 `test/adaptive_layout_test.dart`、`test/detail_layout_test.dart`、`test/list_columns_ui_test.dart`、`test/detail_layout_ui_test.dart`、`test/kana_layout_ui_test.dart`、`test/settings_two_pane_ui_test.dart`（在简体中文语言下运行，规避 `flutter_test` 默认方块字体将英文标签宽度放大约 2.5 倍的假溢出）、`test/statistics_layout_ui_test.dart`、`test/metadata_updates_layout_ui_test.dart` 与 `test/shell_nav_ui_test.dart` 守护。
