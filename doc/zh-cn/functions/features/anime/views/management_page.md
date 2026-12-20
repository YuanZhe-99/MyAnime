# lib/features/anime/views/management_page.dart

P2：布局函数传入页面上下文并使用实际导航内容约束；
全窗口路由不扣除不存在的导航。

`ManagementPage` 是季浏览器：一个可滑动的季度 `PageView`（2000–2040）外加一个为没有 `firstAirDate` 的动画准备的末尾"其他"页、跳转季度选择器（[`quarter_picker_dialog.md`](quarter_picker_dialog.md)）、全局标题搜索（带行内一键清除按钮），以及收窄本页每个列表的统一视图、排序、本地存档筛选（全部 / 已存档 / 未存档）和——自动分类开启时（1.6.0 M4）——分类筛选。AppBar 保持聚焦于页面级入口操作：可用资料更新（`Icons.cloud_sync_outlined`，完整版）、下载任务（`Icons.download_outlined`）、媒体库与整理（`Icons.perm_media_outlined`，与管理标签页的 `Icons.video_library` 区分），以及宽屏列数按钮。它通过 `AnimeStorage`（[`../services/anime_storage.md`](../services/anime_storage.md)）读写，并用 [`Anime.airsInQuarter`](../models/anime.md#airsinquarter) 把动画放进季度。功能概览见 [`../../../../features/home-management-statistics.md`](../../../../features/home-management-statistics.md)，本页分组依赖的季度归属规则见 [`../../../../features/anime-tracking.md`](../../../../features/anime-tracking.md#quarter-placement)。

自 1.6.2 起本页有第二种布局，即**系列视图**：每个有两条或更多记录的系列占一个可展开的行，其他每条记录各占一个普通行，并提供排序选择（最新首播在前、标题、最近编辑）。在分栏布局（`canSplitLayout`）下，季度／系列内联分段开关直接位于搜索框旁，右侧配带文字的**筛选**按钮并打开居中 `Dialog`（上限 560 dp）；在紧凑布局下，搜索框旁仅放一个柔和色调的**视图与筛选**图标按钮，打开使用根导航器的 `ModalBottomSheet`，集中承载显示方式、系列排序、本地存档筛选与分类筛选。激活的筛选条件与系列排序会以紧凑的可移除标签浮现在列表上方（默认按季度查看且无筛选时不占额外高度）。视图和排序都在本设备的 `storage_config.json` 中记住（`manageViewMode`、`manageSeriesSort`）。分组本身是纯函数 [`groupForSeriesView`](../services/manage_grouping.md#groupforseriesview)。

## 声明

| 声明 | 种类 | Tier | 用途 |
|---|---|---|---|
| `ManagementPage.new` | 构造函数（`ManagementPage`） | B | 创建 `ManagementPage` 实例。 |
| `ManagementPage.createState` | 方法（`ManagementPage`） | B | 为此组件创建可变状态对象。 |
| `_isOtherPage` | getter（`_ManagementPageState`） | B | 当前显示的页面是否是"其他"（无日期）页。 |
| [`_ManagementPageState.initState`](#initstate-mgmt) | 方法（`_ManagementPageState`） | A | 加载数据并把 `PageView` 定位到当前季度。 |
| `_ManagementPageState.dispose` | 方法（`_ManagementPageState`） | B | 注销监听器并释放搜索控制器与页面控制器。 |
| `_onDownloadsChanged` | 方法（`_ManagementPageState`） | B | 活跃下载任务变化时刷新管理页应用栏下载角标。 |
| `_onMetadataUpdatesChanged` | 方法（`_ManagementPageState`） | B | 队列变化时重建可用更新角标。 |
| [`_pendingUpdateCount`](#_pendingupdatecount) | getter（`_ManagementPageState`） | A | 有多少记录在等待更新决定。 |
| [`_currentPageAnimeIds`](#_currentpageanimeids) | getter（`_ManagementPageState`） | A | 用户当前正在查看的番剧 —— 即「本页」作用域。 |
| `_openMetadataUpdates` | 方法（`_ManagementPageState`） | B | 推入可用更新审阅界面。 |
| [`_load`](#_load) | 方法（`_ManagementPageState`） | A | 从存储重载所有动画。 |
| [`_animeForQuarter`](#_animeforquarter) | 方法（`_ManagementPageState`） | A | 过滤并排序在给定季度播出的动画。 |
| [`_otherAnime`](#_otheranime) | getter（`_ManagementPageState`） | A | 没有 `firstAirDate` 的动画，按标题排序。 |
| [`_searchResults`](#_searchresults) | 方法（`_ManagementPageState`） | A | 按不区分大小写的标题子串匹配过滤并排序动画。 |
| [`_applyArchiveFilter`](#_applyarchivefilter) | 方法（`_ManagementPageState`） | A | 把列表收窄到所选的本地存档筛选和分类筛选。 |
| `_archiveFilterLabel` | 方法（`_ManagementPageState`） | B | 为筛选菜单本地化 `_ArchiveFilter` 值。 |
| `_quarterLabel` | 方法（`_ManagementPageState`） | B | 把季度格式化为"`year` `season name`"。 |
| `_dayLabel` | 方法（`_ManagementPageState`） | B | 本地化星期几数字供动画块副标题使用。 |
| [`_deleteAnime`](#_deleteanime) | 方法（`_ManagementPageState`） | A | 确认并删除一条动画记录。 |
| [`_showAddOptions`](#_showaddoptions) | 方法（`_ManagementPageState`） | A | 显示新增/导入选择对话框并打开 + 跳转到结果动画。 |
| [`_jumpToAnimeQuarter`](#_jumptoanimequarter) | 方法（`_ManagementPageState`） | A | 把视图翻页到含给定动画的季度（或"其他"页）。 |
| [`_setViewMode`](#_setviewmode) | 方法（`_ManagementPageState`） | A | 在季度视图和系列视图之间切换（1.6.2）。 |
| [`_seriesGroups`](#_seriesgroups) | 方法（`_ManagementPageState`） | A | 为系列视图对筛选后的片库分组（1.6.2）。 |
| `_seriesSortLabel` | 方法（`_ManagementPageState`） | B | 为菜单本地化系列视图的排序方式（1.6.2）。 |
| [`_buildSeriesView`](#_buildseriesview) | 方法（组件辅助） | A | 渲染系列视图（1.6.2）。 |
| [`_showQuarterPicker`](#_showquarterpicker) | 方法（`_ManagementPageState`） | A | 打开季度选择器对话框并把视图翻页到所选季度。 |
| `_activeFilterCount` | 方法（`_ManagementPageState`） | B | 统计已激活的本地存档与分类筛选数量供角标显示。 |
| `_clearFilters` | 方法（`_ManagementPageState`） | B | 重置本地存档与分类筛选，保留视图模式与系列排序不变。 |
| [`_showViewFilterSheet`](#_showviewfiltersheet) | 方法（`_ManagementPageState`） | A | 在分栏布局下打开居中对话框、在紧凑布局下打开根导航器底部面板，统一承载视图、排序与筛选控制。 |
| `_buildSearchBar` | 方法（组件辅助） | B | 渲染搜索输入框（带一键清除按钮）及自适应视图／筛选控件。 |
| `_buildActiveControlsBar` | 方法（组件辅助） | B | 在存在非默认状态时渲染可移除的已激活筛选标签与系列排序标签。 |
| `_ManagementPageState.build` | 方法（`_ManagementPageState`，组件构建） | B | 构建页面脚手架（精简应用栏、搜索／筛选栏、季度或系列视图、FAB）。 |
| `_buildSearchResults` | 方法（组件辅助） | B | 渲染全局搜索结果列表。 |
| `_buildQuarterView` | 方法（组件辅助） | B | 渲染季度导航行和可滑动的 `PageView`。 |
| `_showActions` | 方法（`_ManagementPageState`） | B | 展示某个动画的长按操作面板并重新加载。 |
| `_buildAnimeTile` | 方法（组件辅助） | B | 渲染一个动画行（有已存进度时副标题追加观看站点的最新一集）；单列时可滑动编辑/删除，长按操作则始终可用。 |
| `_Quarter.new` | 构造函数（`_Quarter`） | B | 把年和季度编号配对。 |

## 文档

### `void initState()` <a id="initstate-mgmt"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 58 行）
- **用途：** 注册同步重载回调、触发首次数据加载，并把 `PageView` 定位到含今天日期的季度。
- **输入：** 无。
- **返回：** 无。
- **副作用：** 注册给 `AutoSyncService`；调用 `_load()`；创建 `_pageController`。
- **算法：**
  1. 把 `_load` 注册给 [`AutoSyncService.addOnLocalDataChanged`](../../../shared/services/auto_sync_service.md#addonlocaldatachanged) 并调用 `_load()`。
  2. 从 `DateTime.now()` 计算当前季度：`((now.month - 1) ~/ 3) + 1`。
  3. 经 `indexWhere` 在静态 `_quarters` 列表中找到该季度的索引；找不到时回退索引 `0`（给定 `_quarters` 覆盖 2000–2040，不应发生）。
  4. 用 `initialPage: _currentQuarterIndex` 构造 `_pageController`。
- **用法：**
  ```dart
  @override
  void initState() {
    super.initState();
    AutoSyncService.instance.addOnLocalDataChanged(_load);
    _load();
    ...
  }
  ```
  （同一文件——这个覆盖本身）
- **备注：** 与本批其他视图不同，这个 `initState` 做真实的内联计算（定位当前季度索引），而不只是委托给辅助方法，因此这里记为 Tier A。

### `Future<void> _load()` <a id="_load"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 88 行）
- **用途：** 把完整动画列表从存储重载进 `_allAnime`。
- **输入：** 无。
- **返回：** `Future<void>`。
- **副作用：** 调用 `AnimeStorage.loadFixingSeasonLabels(seasonLabelFixups)`（1.6.1，可能在不改动 `modifiedAt` 的情况下改写默认季标签）、`AnimeStorage.getOnDeviceAiEnabled()`，并仅在端侧 AI 开启时调用 `AiInsightsCache.load()`；`setState` `_allAnime` 和 `_insights`。
- **算法：** Await [`AnimeStorage.loadFixingSeasonLabels`](../services/anime_storage.md#loadfixingseasonlabels)`(seasonLabelFixups)`，然后——仅在端侧 AI 开启时——`AiInsightsCache.load()`（1.6.0 M4，不做修剪；否则 `_insights` 为 `null`，因此 AI 关闭后 AI 建议的分类不再匹配筛选）；mounted 时同时 `setState` `_allAnime = data.animeList` 和 `_insights`。
- **用法：**
  ```dart
  AutoSyncService.instance.addOnLocalDataChanged(_load);
  _load();
  ```
  （`_ManagementPageState.initState`，同一文件；每个变更操作后也调用它刷新视图）
- **备注：** 无。

### `List<Anime> _animeForQuarter(_Quarter quarter)` <a id="_animeforquarter"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 98 行）
- **用途：** 计算一个季度页面上显示的动画列表，按 [`airsInQuarter`](../models/anime.md#airsinquarter) 过滤并为显示排序。
- **输入：** `quarter`。
- **返回：** `List<Anime>`。
- **副作用：** 无。
- **算法：**
  1. 把 `_allAnime` 过一遍 [`_applyArchiveFilter`](#_applyarchivefilter)，再保留 `a.airsInQuarter(quarter.year, quarter.q)` 为 `true` 的那些。
  2. 按 `airDayOfWeek` 排序（缺失值排最后，用 `8` 作哨兵），然后相同播出日的动画按 `displayTitle` 排序。
- **用法：**
  ```dart
  final quarter = _quarters[index];
  final animeList = _animeForQuarter(quarter);
  ```
  （`_buildQuarterView`，同一文件）
- **备注：** 无。

### `List<Anime> get _otherAnime` <a id="_otheranime"></a>
- **种类：** `_ManagementPageState` 的 getter
- **来源：** `lib/features/anime/views/management_page.dart`（约第 115 行）
- **用途：** 计算末尾"其他"页上显示的动画列表——没有 `firstAirDate` 的记录，[`airsInQuarter`](../models/anime.md#airsinquarter) 永远无法把其放入季度。
- **输入：** 无。
- **返回：** `List<Anime>`。
- **副作用：** 无。
- **算法：** 把 `_allAnime` 过一遍 [`_applyArchiveFilter`](#_applyarchivefilter)，过滤为 `firstAirDate == null`，按 `displayTitle` 排序。
- **用法：**
  ```dart
  otherCount: _otherAnime.length,
  ```
  （`_showQuarterPicker`，同一文件；`_buildQuarterView` 渲染"其他"页时也直接读取）
- **备注：** 无。

### `List<Anime> _searchResults()` <a id="_searchresults"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 125 行）
- **用途：** 从搜索字段的当前文本计算全局搜索结果列表。
- **输入：** 无（读取 `_searchQuery`）。
- **返回：** `List<Anime>`。
- **副作用：** 无。
- **算法：** 小写化 `_searchQuery`；把 `_allAnime` 过一遍 [`_applyArchiveFilter`](#_applyarchivefilter)；再过滤为 `title` 或 `titleJa`（小写后）包含它的那些；按 `displayTitle` 排序匹配项。
- **用法：**
  ```dart
  Widget _buildSearchResults(ThemeData theme, AppLocalizations l10n) {
    final results = _searchResults();
    ...
  ```
  （`_buildSearchResults`，同一文件）
- **备注：** 独立匹配主标题和日文标题——*任一*字段包含查询即匹配，不只是当前显示的那个。

### `List<Anime> _applyArchiveFilter(List<Anime> animes)` <a id="_applyarchivefilter"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 130 行）
- **用途：** 把候选列表收窄到 AppBar 中当前选择的本地存档筛选和分类筛选，使一条规则服务本页全部三个列表构建器。
- **输入：** `animes` — 未筛选的候选（目前总是 `_allAnime`）。
- **返回：** `List<Anime>`。
- **副作用：** 无（读取 `_archiveFilter`、`_categoryFilter`、`_insights` 和 `appSettingsProvider`）。
- **算法：** 1) 对私有 `_ArchiveFilter` 枚举做 `switch`——`all` 原样返回输入，`archived` 保留
  `a.localArchive?.archived == true`，`notArchived` 保留其补集（`!= true`）。2) 当设置了 `_categoryFilter` **且**
  `autoCategoriesEnabled` 开启时，只保留 [`resolveCategories`](../../categories/services/category_service.md#resolvecategories)
  得出的 id（自己的、映射的或 AI 的，使用 `_insights`）中包含它的记录。
- **用法：**
  ```dart
  return _applyArchiveFilter(_allAnime).where((a) {
    return a.airsInQuarter(quarter.year, quarter.q);
  }).toList()
  ```
  （同文件 `_animeForQuarter`；另有 `_otherAnime` 和 `_searchResults`）
- **备注：** `notArchived` 刻意把"从未记录"（`localArchive == null`）和"明确记录为未保留"
  （`archived: false`）合为一类，因为该筛选回答的问题是"还有什么需要下载"。该筛选仅是视图状态——不持久化
  到 `storage_config.json`，外壳每次重建本页时都会重置为 `all`。分类筛选（`_categoryFilter`，`null` 表示全部）
  同样只是视图状态，仅在自动分类开启时出现在 [`_showViewFilterSheet`](#_showviewfiltersheet) 中（先是*全部分类*，
  然后是分类表中每个 id 及其 [`categoryLabel`](category_widgets.md#categorylabel)）。关闭自动分类会隐藏分类区段、
  从 `_activeFilterCount` 和已激活标签条中排除它，并让筛选不再生效，即使仍保存着某个值。
### `Future<void> _deleteAnime(Anime anime)` <a id="_deleteanime"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 176 行）
- **用途：** 与用户确认，然后删除一条动画记录。
- **输入：** `anime`。
- **返回：** `Future<void>`。
- **副作用：** 显示确认对话框（`confirmDelete`）；调用 `AnimeStorage.deleteAnime`；经 `_load()` 重载。
- **算法：** Await `confirmDelete(context, anime.displayTitle)`；拒绝则返回；否则 `AnimeStorage.deleteAnime(anime.id)` 后跟 `_load()`。
- **用法：**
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
  （`_buildAnimeTile`，`Dismissible` 上的滑动删除）
- **备注：** `Dismissible` 的 `confirmDismiss` 无论结果如何总是返回 `false`——块实际上绝不被框架真正移除；记录消失后列表只是经 `_load()` 刷新。

### `Future<void> _showAddOptions(BuildContext context)` <a id="_showaddoptions"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 188 行）
- **用途：** 显示"创建"vs"导入"选择对话框，然后导航到所选流程、打开结果动画的详情页，并把季度视图跳转到它。
- **输入：** `context`。
- **返回：** `Future<void>`。
- **副作用：** 显示 `SimpleDialog`；经 `context.push` 导航；可能运行导入捆绑流程（文件系统读）；经 `_load()` 重载；把 `_pageController` 翻页到新动画的季度。
- **算法：**
  1. 显示提供 `'create'`/`'import'` 的 `SimpleDialog`；未作选择被关闭则返回。
  2. `'create'` 时：push `/anime/edit`，重载；返回 ID 时 push 它的详情页、再次重载，然后用新 ID 调用 [`_jumpToAnimeQuarter`](#_jumptoanimequarter)。
  3. `'import'` 时：运行 `showImportBundleFlow(context)`，重载；导入任何 ID 时 push 第一个导入 ID 的详情页、再次重载，然后跳到它的季度。
- **用法：**
  ```dart
  floatingActionButton: FloatingActionButton(
    onPressed: () => _showAddOptions(context),
    tooltip: l10n.animeAdd,
    child: const Icon(Icons.add),
  ),
  ```
  （`_ManagementPageState.build`，同一文件）
- **备注：** 与 `HomePage._showAddOptions`（[`home_page.md`](home_page.md#_showaddoptions)）结构相同，但这个版本之后额外把 `PageView` 跳到新动画的季度，这正是管理页（与主页不同）需要额外 `_jumpToAnimeQuarter` 步骤的原因。

### `int get _pendingUpdateCount` <a id="_pendingupdatecount"></a>
- **种类：** `_ManagementPageState` 的 getter
- **用途：** 报告有多少记录在等待更新决定。
- **返回：** 来自 `MetadataUpdateService.instance.pendingCount` 的 `int`。
- **副作用：** 无。
- **备注：** 为零时 AppBar 角标完全隐藏，因此这个操作绝不会在背后没有内容时出现。角标另外还门禁于
  `AppFlavor.isFull`，因为它通向在线查询。见
  [`../../../../features/metadata-auto-update.md`](../../../../features/metadata-auto-update.md)。

### `List<String> get _currentPageAnimeIds` <a id="_currentpageanimeids"></a>
- **种类：** `_ManagementPageState` 的 getter
- **用途：** 列出用户当前正在查看的番剧。
- **返回：** 番剧 id 的 `List<String>`。
- **副作用：** 无。
- **备注：** 这个 getter *定义*了审阅界面上「更新本页」的含义：搜索状态下是搜索结果，否则是系列视图中每个可见的成员
  （1.6.2），或当前季度页或「其它」页。作用域是传入 `MetadataUpdatesPage` 的，而不是在那里重新推导，因此批量操作覆盖的始终
  正是屏幕上的内容。

### `void _jumpToAnimeQuarter(String animeId)` <a id="_jumptoanimequarter"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 240 行）
- **用途：** 把季度 `PageView` 翻页到含给定动画的季度（或"其他"页）。
- **输入：** `animeId`。
- **返回：** 无。
- **副作用：** 可能调用 `_pageController.jumpToPage`。
- **算法：**
  1. 在 `_allAnime` 中按 `id` 找动画；找不到则返回。
  2. 它的 [`startQuarter`](../models/anime.md#startquarter) 为 `null`（无 `firstAirDate`）时，除非已在那个页面上，跳到"其他"页索引（`_quarters.length`）。
  3. 否则在 `_quarters` 中找匹配的 `(year, quarter)` 条目并跳到它，除非已在该页面上。
- **用法：**
  ```dart
  await context.push('/anime/detail/$newId');
  await _load();
  _jumpToAnimeQuarter(newId);
  ```
  （`_showAddOptions`，同一文件）
- **备注：** 用 `startQuarter`（动画的*起始* cour），不是更完整的 [`airsInQuarter`](../models/anime.md#airsinquarter) 跨度逻辑——跨多个季度的动画（如 `fullYear` 类型）总是跳到它的第一季，而不是它也在播的任何更晚季度。自 1.6.2 起，页面控制器没有 client 时它立即返回——系列视图中没有可以跳转的页面。

### `Future<void> _showQuarterPicker()` <a id="_showquarterpicker"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 264 行）
- **用途：** 打开年/季选择器对话框（[`showQuarterPickerDialog`](quarter_picker_dialog.md#showquarterpickerdialog)），范围限定为数据中实际出现的年份（外加当前年和下一年），并把视图翻页到用户选择的任何项。
- **输入：** 无。
- **返回：** `Future<void>`。
- **副作用：** 显示对话框；可能调用 `_pageController.jumpToPage`。
- **算法：**
  1. 把每部动画 `startQuarter` 的每个不同年份收集进集合，加当前年和下一年，然后取该集合的 min/max 作为选择器的年份边界。
  2. 调用 `showQuarterPickerDialog`，带一个 `countBuilder`，按 `(year, quarter)` 报告有多少动画满足 `airsInQuarter`——外加一个计数为 `_otherAnime.length` 的"其他"选项。
  3. 结果是"其他"选择时，跳到"其他"页索引；否则在 `_quarters` 中找匹配季度并跳到它（两种情况下都只在未已在该页上时）。
- **用法：**
  ```dart
  GestureDetector(
    onTap: _showQuarterPicker,
    child: Center(
      child: Row(
  ```
  （`_buildQuarterView`，点击导航行中的季度标签）
- **备注：** 选择器中显示的逐格计数来自 `airsInQuarter`（季度的完整潜在成员资格），而别处使用的 `_animeForQuarter` 应用相同过滤——因此计数总是与对应页面实际显示的内容匹配。

### `Future<void> _showViewFilterSheet({required bool canSplit})` <a id="_showviewfiltersheet"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`
- **用途：** 在分栏布局（`canSplit == true`，最大宽 560 dp）下以居中对话框、在紧凑布局下以根导航器模态底部面板的形式统一展示视图模式、系列排序、本地存档与分类控件。
- **输入：** `canSplit` — 当前窗口的 `canSplitLayout` 结果。
- **返回：** `Future<void>`。
- **副作用：** 弹出模态对话框或底部面板；点击标签或分段按钮时实时更新视图模式、系列排序与筛选条件。
- **算法：**
  1. 用 `StatefulBuilder` + `Consumer` 包裹可滚动面板内容，使改动立即同时刷新弹窗与底层页面。
  2. 仅在 `canSplit` 为 `false` 时展示显示方式 `SegmentedButton`（分栏布局已在搜索框旁内联展示季度／系列分段开关）。
  3. 当 `manageViewMode == ManageViewMode.series` 时展示系列排序标签；始终展示本地存档标签；当 `autoCategoriesEnabled` 为 `true` 时展示分类标签；当 `_activeFilterCount` 大于 0 时在顶部展示**清除筛选**按钮。
  4. `canSplit` 为 `true` 时经 `showDialog`（`maxWidth: 560`，底部附**完成**按钮）打开，否则经 `showModalBottomSheet(useRootNavigator: true, showDragHandle: true)` 打开以覆盖悬浮导航栏。
- **用法：**
  ```dart
  onPressed: () => _showViewFilterSheet(canSplit: canSplit),
  ```
  （`_buildSearchBar` 与 `_buildActiveControlsBar`，同一文件）
- **备注：** 复用 `canSplitLayout` 且不新增宽度断点，与 `showCategoryEditor` 和 `showSeriesManageSheet` 保持一致。

### `void _setViewMode(ManageViewMode mode)` <a id="_setviewmode"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`
- **用途：** 在季度页和系列视图之间切换（1.6.2）。
- **输入：** `mode`。
- **返回：** 无。
- **副作用：** `AppSettingsNotifier.setManageViewMode` — `storage_config.json`
  （`manageViewMode`，只在为 `series` 时写入）；可能替换 `_pageController`。
- **算法：** 回到季度视图时，释放控制器并在 `_currentQuarterIndex` 处创建一个新的；然后设置模式。
- **用法：** 分栏布局下位于 `_buildSearchBar` 中的季度／系列内联 `SegmentedButton`，以及紧凑布局下 [`_showViewFilterSheet`](#_showviewfiltersheet) 中的显示方式区段。
- **备注：** 系列视图显示期间旧控制器已被分离，因此正是新建的控制器把用户带回上次查看的季度。

### `List<ManageSeriesGroup> _seriesGroups(ManageSeriesSort sort)` <a id="_seriesgroups"></a>
- **种类：** `_ManagementPageState` 的方法
- **来源：** `lib/features/anime/views/management_page.dart`（约第 800 行）
- **用途：** 根据页面状态构建系列视图的行（1.6.2）。
- **输入：** `sort`。
- **返回：** `List<ManageSeriesGroup>`。
- **副作用：** 无。
- **算法：** 通过 [`_applyArchiveFilter`](#_applyarchivefilter) 的 id 成为
  [`groupForSeriesView`](../services/manage_grouping.md#groupforseriesview)`(_allAnime, …)` 的 `keep` 谓词。
- **用法：** `_buildSeriesView`、`_currentPageAnimeIds`。
- **备注：** 系列在整个片库上计算；筛选只决定显示哪些成员。

### `Widget _buildSeriesView(ThemeData theme, AppLocalizations l10n, int columns, ManageSeriesSort sort)` <a id="_buildseriesview"></a>
- **种类：** `_ManagementPageState` 的组件辅助
- **来源：** `lib/features/anime/views/management_page.dart`（约第 828 行）
- **用途：** 渲染系列视图（1.6.2）。
- **输入：** `theme`、`l10n`、`columns`、`sort`。
- **返回：** `Widget`。
- **副作用：** 无；在本次会话中把展开的分组记在 `_expandedGroups` 里。
- **算法：** 没有行时显示 `manageNoSearchResults`。否则是一个带外壳底部内边距的 `ListView.builder`：只有一个成员的行就是普通的
  `_buildAnimeTile`；分组是一个 `ExpansionTile`（以分组键为 `PageStorageKey`、`Icons.account_tree_outlined`、标签，以及
  `manageSeriesMembers(count, completed)`），其子项是按页面列数由 `adaptiveTileRows` 排布的成员块。
- **用法：** `build`，未在搜索且 `manageViewMode` 为 `series` 时。
- **备注：** 无论哪种视图，搜索仍会用扁平的结果列表替换整个页面主体。自 1.7.2 起，本页的每个列表（搜索结果、季度视图的两个列表以及这个系列列表）都把底部内边距包进 `navBarAwarePadding(context, EdgeInsets.only(bottom: shellListBottomInset(width)))`：Expressive 悬浮栏悬浮在页面之上，因此最后一行必须能滚到恰好位于它之上。`shellListBottomInset` 里的 80 仍是 FAB 的避让空间。见 [`../../../shared/utils/adaptive_layout.md`](../../../shared/utils/adaptive_layout.md#navbarawarepadding)。

## 列表布局与行操作

自 1.5.3 起，本页的列表可以渲染为多列，并且每一行都带有长按操作面板。

`build` 读取 `MediaQuery.sizeOf(context)`，向
[`canSplitLayout`](../../../shared/utils/adaptive_layout.md#cansplitlayout) 询问该视口是否可以拆分，并把
[`listColumnCount`](../../../shared/utils/adaptive_layout.md#listcolumncount) 的结果——被宽度容量钳制后的存储
偏好——向下传给列表构建器。它据以测量容量的宽度是
[`shellContentWidth`](../../../shared/utils/adaptive_layout.md#shellcontentwidth) 而非原始屏幕宽度：自
1.5.4 起外壳可能正在显示侧边导航栏，其中 81 逻辑像素并不归这个列表支配。门控仍然读取未经处理的屏幕尺寸，
因为它问的是窗口的形状，而不是窗口内部还剩多少空间。条目由
[`adaptiveTileRows` / `adaptiveTileRow`](../../../shared/widgets/adaptive_tile_grid.md) 按从左到右、然后从上到下
排布，应用栏中带有一个
[`listColumnsButton`](../../../shared/widgets/adaptive_tile_grid.md#listcolumnsbutton)，当只容得下一列时它会被
隐藏。该偏好是 `AppSettings` 上三个彼此独立的值之一，持久化在 `storage_config.json` 中，因此三个模块各自记住
自己的设置。折叠或展开设备只改变窗口尺寸而不重启 activity，因此列数在下一帧即跟进。规则及其推导见
[`../../../../adaptive-layout.md`](../../../../adaptive-layout.md)。

长按某一行——在桌面端为右键点击——会打开
[`showAnimeActionsSheet`](../../../shared/widgets/anime_actions_sheet.md)，它完整、不截断地展示每一个已存储的
标题，并提供编辑与删除。行本身仍然截断为单行，而这正是该面板存在的原因。

读取该偏好正是本页在 1.5.3 变成 `ConsumerStatefulWidget` 的原因；此前它完全不持有 Riverpod 状态。


## 1.6.4 变更

番剧行使用 animeEpisodeProgressLabel，区分本地分集进度与原始站点编号。

## 1.6.7 变更

`_showAddOptions` 在每次 await 之后检查 `context.mounted`（它的 `context` 参数遮蔽了 State 的 context），消除了四条 `use_build_context_synchronously` 提示；列表缩略图传入 `cacheHeight`，不再为 40 x 56 的图块解码整张封面。
