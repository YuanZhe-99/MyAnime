# lib/features/anime/views/home_page.dart

P2：布局函数传入页面上下文并使用实际导航内容约束；
全窗口路由不扣除不存在的导航。

`HomePage` 是应用的默认标签：一个感知 JST 的日历（`table_calendar`），显示所选日期播出哪些剧集，外加跨每部被跟踪动画的已播出但未看剧集的滚动列表。它读取 `AppSettings`（经 `flutter_riverpod`，[`../../../shared/providers/app_settings.md`](../../../shared/providers/app_settings.md)）决定日历布局/时间基准以及要恢复哪种视图格式（整月、两周或单周）——本页自己不保留任何日历格式状态，因此所选视图能同时挺过标签切换和应用重启。它用 `JstTime`（[`../../../shared/utils/jst_time.md`](../../../shared/utils/jst_time.md)）和 `calendar_preferences.dart`（[`../../../shared/utils/calendar_preferences.md`](../../../shared/utils/calendar_preferences.md)）做日期数学，并经 `AnimeStorage`（[`../services/anime_storage.md`](../services/anime_storage.md)）持久化剧集状态变更。日历/时间基准功能描述见 [`../../../../features/home-management-statistics.md`](../../../../features/home-management-statistics.md)，本页消费的底层剧集播出日期逻辑见 [`../../../../features/anime-tracking.md`](../../../../features/anime-tracking.md)。

## 声明

| 声明 | 种类 | Tier | 用途 |
|---|---|---|---|
| `HomePage.new` | 构造函数（`HomePage`） | B | 创建 `HomePage` 实例。 |
| `HomePage.createState` | 方法（`HomePage`） | B | 为此组件创建可变状态对象。 |
| `_HomePageState.initState` | 方法（`_HomePageState`） | B | 注册同步重载回调并触发首次加载。 |
| `_HomePageState.dispose` | 方法（`_HomePageState`） | B | 注销同步重载回调。 |
| [`_load`](#_load) | 方法（`_HomePageState`） | A | 从存储重载所有动画。 |
| [`_getEventsForDay`](#_geteventsforday) | 方法（`_HomePageState`） | A | 收集给定日历日播出的每个剧集。 |
| [`_today`](#_today) | 方法（`_HomePageState`） | A | 在所选主页日历时间基准下返回"今天"。 |
| [`airingCalendarDate`](#airingcalendardate) | 顶层函数 | A | 在所选时间基准下解析一集的日历日期。 |
| `buildAiringIndex` | 顶层函数，`@visibleForTesting` | B | 按日历日期给所有播出剧集分组，让日历直接查日而不是重新扫描资料库（1.6.7）。 |
| [`_getEpisodeDisplayAirDate`](#_getepisodedisplayairdate) | 方法（`_HomePageState`） | A | 在所选时间基准下解析一集的显示播出日期/时间。 |
| [`_getUnwatchedEpisodes`](#_getunwatchedepisodes) | 方法（`_HomePageState`） | A | 构建已播出但未看剧集的排序列表，每部动画一条。 |
| [`_countUnwatchedAiredEpisodes`](#_countunwatchedairedepisodes) | 方法（`_HomePageState`） | A | 统计每部动画中所有已播出未看剧集。 |
| [`_toggleWatched`](#_togglewatched) | 方法（`_HomePageState`） | A | 在已看与未看之间切换一集。 |
| [`_showAddOptions`](#_showaddoptions) | 方法（`_HomePageState`） | A | 显示新增/导入选择对话框并打开结果动画。 |
| `_HomePageState.build` | 方法（`_HomePageState`，组件构建） | B | 构建日历区块、所选日列表和未看列表。 |
| `_buildCalendarSection` | 方法（组件辅助） | B | 构建按当前视口和文本缩放定尺寸、宽度设上限的日历网格及其时间基准注记。 |
| `_calendarDateLocale` | 方法（`_HomePageState`） | B | 选日历月/日期文本使用的语言区域。 |
| `_formatCalendarMonth` | 方法（`_HomePageState`） | B | 格式化日历页头的月份标签。 |
| `_calendarWeekdayLabel` | 方法（`_HomePageState`） | B | 格式化一个星期行标签（日式单字符或本地化）。 |
| `_startingDayOfWeek` | 方法（`_HomePageState`） | B | 把周起始星期转换为 `TableCalendar` 的枚举。 |
| `_calendarTimeNote` | 方法（`_HomePageState`） | B | 本地化当前时间基准的解释性说明。 |
| `_showActions` | 方法（`_HomePageState`） | B | 展示某个动画的长按操作面板并重新加载。 |
| `_siteHasEpisode` | 方法（`_HomePageState`） | B | 当季对应结果是否包含这一集的明确页面。 |
| `_buildEpisodeTile` | 方法（组件辅助） | B | 渲染一个剧集行（封面、标题、播出日期、观看按钮——观看站点已列出该集时为主色——观看切换、长按操作）。 |
| `AiringEpisode.new` | 构造函数（`AiringEpisode`） | B | 把一部动画与它的一个集编号配对。 |

## 文档

### `Future<void> _load()` <a id="_load"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 72 行）
- **用途：** 把完整动画列表从存储重载进 `_allAnime`。
- **输入：** 无。
- **返回：** `Future<void>`。
- **副作用：** 调用 `AnimeStorage.loadFixingSeasonLabels(seasonLabelFixups)`（1.6.1，可能在不改动 `modifiedAt` 的情况下改写默认季标签）；`setState` `_allAnime`。
- **算法：** Await [`AnimeStorage.loadFixingSeasonLabels`](../services/anime_storage.md#loadfixingseasonlabels)`(seasonLabelFixups)`；仍 mounted 时 `setState(() => _allAnime = data.animeList)`。
- **用法：**
  ```dart
  @override
  void initState() {
    super.initState();
    AutoSyncService.instance.addOnLocalDataChanged(_load);
    _load();
  }
  ```
  （`_HomePageState.initState`，同一文件；也在 `build` 中接成 `RefreshIndicator.onRefresh`，并注册给 `AutoSyncService`，使后台同步/恢复触发重载）
- **备注：** 在 `initState` 中注册给 [`AutoSyncService.addOnLocalDataChanged`](../../../shared/services/auto_sync_service.md#addonlocaldatachanged) 并在 `dispose` 注销，使后台同步或备份恢复替换本地数据后日历自动刷新。

### `List<AiringEpisode> _getEventsForDay(DateTime day, HomeCalendarTimeBasis timeBasis)` <a id="_geteventsforday"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 82 行）
- **用途：** 收集跨每部被跟踪动画、日历日期（在给定时间基准下）匹配 `day` 的每个剧集。
- **输入：** `day`；`timeBasis` — `HomeCalendarTimeBasis.jst` 或 `.local`。
- **返回：** `List<AiringEpisode>`。
- **副作用：** 无。
- **算法：**
  1. 把 `day` 规范化为纯日期 `DateTime`。
  2. 对每部动画，从 `startEpisode` 到 `endEpisode ?? startEpisode` 循环每个剧集。
  3. 对每个剧集，经 [`airingCalendarDate`](#airingcalendardate) 计算其日历日期；等于 `dayOnly` 时添加 `AiringEpisode(anime: anime, episode: ep)`。
- **用法：**
  ```dart
  eventLoader: (day) =>
      _getEventsForDay(day, settings.homeCalendarTimeBasis),
  ```
  （`_HomePageState.build`，`TableCalendar.eventLoader`——`selectedEvents` 也直接用）
- **备注：** 对没有 `endEpisode` 的长期连载动画，只扫描 `startEpisode` 本身（循环上界是 `anime.endEpisode ?? anime.startEpisode`），因此开放结局系列的未来剧集在这里绝不出现在日历事件中。

### `DateTime _today(HomeCalendarTimeBasis timeBasis)` <a id="_today"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 105 行）
- **用途：** 返回日历应高亮并默认选中其日期的纯日期"今天"，在所选主页日历时间基准下。
- **输入：** `timeBasis`。
- **返回：** `DateTime`（纯日期）。
- **副作用：** 无。
- **算法：** 对 `timeBasis` 做 `switch`：`jst` → `JstTime.today()`；`local` → `JstTime.localToday()`。
- **用法：**
  ```dart
  final calendarToday = _today(settings.homeCalendarTimeBasis);
  final focusedDay = _focusedDay ?? calendarToday;
  final selectedDay = _selectedDay ?? calendarToday;
  ```
  （`_HomePageState.build`，同一文件）
- **备注：** 这是 [`../../../../features/home-management-statistics.md`](../../../../features/home-management-statistics.md) 描述的"日历日期网格默认日本时间，但可以切换到设备本地时区"行为的具体实现。

### `DateTime? airingCalendarDate(Anime anime, int episode, HomeCalendarTimeBasis timeBasis)` <a id="airingcalendardate"></a>
- **种类：** 顶层函数（1.6.7 之前是 `_HomePageState` 的方法）
- **来源：** `lib/features/anime/views/home_page.dart`（约第 117 行）
- **用途：** 解析一集在日历网格归属中应落在哪个日历日，尊重本地时间切换，同时把一次性放送固定在其 JST 发布日期上。
- **输入：** `anime`；`episode`；`timeBasis`。
- **返回：** `DateTime?`（纯日期），动画日程数据不完整时为 `null`。
- **副作用：** 无。
- **算法：**
  1. `timeBasis` 为 `jst`，或动画的 `effectiveType` 为 `allAtOnce` 时，直接返回 [`anime.getEpisodeCalendarDate(episode)`](../models/anime.md#getepisodecalendardate)（JST 日历日期，不回卷）。
  2. 否则（本地基准、非一次性放送）：经 [`anime.getEpisodeAirDate(episode)`](../models/anime.md#getepisodeairdate) 取 JST 播出时刻；为 `null` 时回退到 JST 日历日期；否则经 `JstTime.toLocal` 转换为本地时间并取其纯日期部分。
- **用法：**
  ```dart
  final calDate = airingCalendarDate(anime, ep, timeBasis);
  if (calDate != null && calDate == dayOnly) {
    events.add(AiringEpisode(anime: anime, episode: ep));
  }
  ```
  （`_getEventsForDay`，同一文件）
- **备注：** 这是"即使切换到本地时间，动画播出时间戳仍按日本时间计算"背后的机制——底层播出*时刻*总是来自模型基于 JST 的逻辑；只有最终的本地/JST 日期转换发生在这里。见 [`../../../../features/home-management-statistics.md`](../../../../features/home-management-statistics.md)。

### `DateTime? _getEpisodeDisplayAirDate(Anime anime, int episode, HomeCalendarTimeBasis timeBasis)` <a id="_getepisodedisplayairdate"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 141 行）
- **用途：** 解析剧集块上作为文本显示的播出日期/时间，遵循与 [`airingCalendarDate`](#airingcalendardate) 相同的本地/JST 和一次性放送规则，但在相关时返回完整播出时刻（不只是日期）。
- **输入：** `anime`；`episode`；`timeBasis`。
- **返回：** `DateTime?`。
- **副作用：** 无。
- **算法：**
  1. `effectiveType == allAtOnce` 时返回 JST 日历日期。
  2. 否则经 `getEpisodeAirDate` 取 JST 播出时刻；不可用时返回 `null`。
  3. `timeBasis == local` 时把它转换为本地时间（`JstTime.toLocal`）返回，否则原样返回 JST 时刻。
- **用法：**
  ```dart
  final airDate = _getEpisodeDisplayAirDate(
    ep.anime,
    ep.episode,
    settings.homeCalendarTimeBasis,
  );
  ```
  （`_buildEpisodeTile`，同一文件，格式化显示的播出日期字符串）
- **备注：** 与 [`airingCalendarDate`](#airingcalendardate) 不同，这保留完整日内时刻（不只是日期），因为它喂给显示文本而不是日历网格归属。

### `List<AiringEpisode> _getUnwatchedEpisodes()` <a id="_getunwatchedepisodes"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 162 行）
- **用途：** 构建日历下方显示的"已播出但未看"列表——每部动画最早的一条未看、已播出剧集，按播出日期排序。
- **输入：** 无。
- **返回：** `List<AiringEpisode>`。
- **副作用：** 无。
- **算法：**
  1. 对每部动画，从 `startEpisode` 向上扫描；找第一条状态为（或默认为）`unwatched` 的剧集。
  2. 该剧集有播出日期（JST，经 `getEpisodeAirDate`）且不晚于 `JstTime.now()`（即已经播出）时，加入结果列表。
  3. 无论是否合格，都在每部动画的第一条未看剧集后 `break`——每部动画只考虑一个候选。
  4. 按播出日期升序排序结果，`null` 播出日期排最后。
- **用法：**
  ```dart
  final unwatched = _getUnwatchedEpisodes();
  ```
  （`_HomePageState.build`，同一文件）
- **备注：** 因为扫描在每部动画的第一条未看剧集处 `break`，第 3 集未看但第 4 集已播出的动画在这里只会浮出第 3 集——更靠后的已播出剧集在更早的一集被解决之前保持隐藏。

### `int _countUnwatchedAiredEpisodes()` <a id="_countunwatchedairedepisodes"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 193 行）
- **用途：** 统计每部动画中所有仍未看的已播出剧集，供未看列表上方的摘要文本使用。
- **输入：** 无。
- **返回：** `int`。
- **副作用：** 无。
- **算法：** 与 [`_getUnwatchedEpisodes`](#_getunwatchedepisodes) 不同，这**不**在每部动画的第一条未看剧集处停下——它扫描每部动画的每个剧集，为每个 `unwatched`（或未设置）且播出日期不晚于现在的剧集增加计数。
- **用法：**
  ```dart
  l10n.homeUnwatched(unwatched.length, unwatchedEpisodeCount),
  ```
  （`_HomePageState.build`，未看小节页头——`unwatched.length` 是来自 `_getUnwatchedEpisodes` 的动画数，`unwatchedEpisodeCount` 是本方法的剧集总数）
- **备注：** 这正是页头能显示比可见行数更大的剧集数的原因——可见列表每部动画上限一行，而这个计数反映每个积压剧集。

### `Future<void> _toggleWatched(AiringEpisode ep)` <a id="_togglewatched"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 216 行）
- **用途：** 从主页的剧集块在 `watched` 与 `unwatched` 之间切换一集。
- **输入：** `ep` — 被切换的 `AiringEpisode`（动画 + 集编号）。
- **返回：** `Future<void>`。
- **副作用：** 调用 `AnimeStorage.addOrUpdate`；经 `_load()` 重载。
- **算法：** 翻转该集状态：任何非 `watched` 的变成 `watched`；`watched` 变成 `unwatched`。经 `copyWith(episodeStatuses: ..., modifiedAt: ...)` 持久化并 `_load()`。
- **用法：**
  ```dart
  onPressed: () => _toggleWatched(ep),
  ```
  （`_buildEpisodeTile`，同一文件）
- **备注：** 与详情页的 [`_toggleEpisode`](anime_detail_page.md#_toggleepisode)（循环三种状态）不同，这是普通的二态切换——它绝不可能设置 `skippedThisWeek`。

### `Future<void> _showAddOptions()` <a id="_showaddoptions"></a>
- **种类：** `_HomePageState` 的方法
- **来源：** `lib/features/anime/views/home_page.dart`（约第 236 行）
- **用途：** 显示"创建"vs"导入"选择对话框，然后导航到用户选择的流程并打开结果动画的详情页。
- **输入：** 无。
- **返回：** `Future<void>`。
- **副作用：** 显示 `SimpleDialog`；经 `context.push` 导航；可能运行导入捆绑流程（文件系统读）；每步经 `_load()` 重载。
- **算法：**
  1. 显示提供"创建"或"导入"的 `SimpleDialog`；未作选择被关闭则返回。
  2. `'create'` 时：push `/anime/edit`，重载，返回新 ID 时 push `/anime/detail/$newId` 并再次重载。
  3. `'import'` 时：运行 `showImportBundleFlow(context)`，重载，导入任何 ID 时 push 第一个导入 ID 的详情页并再次重载。
- **用法：**
  ```dart
  floatingActionButton: FloatingActionButton(
    onPressed: _showAddOptions,
    tooltip: l10n.animeAdd,
    child: const Icon(Icons.add),
  ),
  ```
  （`_HomePageState.build`，同一文件）
- **备注：** 与 `ManagementPage._showAddOptions`（[`management_page.md`](management_page.md#_showaddoptions)）结构相同，只是本页之后不把日历跳到任何特定日期（管理版的跳转到新动画的季度）。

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

## 个人资料头像

自 1.7.0 起，`build` 把应用栏的 `leading` 设为一个 `IconButton`（提示文字 `profileOpenSettings`），其中放着 `ProfileAvatar(radius: 16)`，因此头像位于“MyAnime!!!!!”标题左侧；点击它会调用 `context.go('/settings')`，其头部可编辑名称和头像。未设置个人资料时头像显示占位图。见 [`../../profile/views/profile_avatar.md`](../../profile/views/profile_avatar.md) 和 [`../../../../features/profile.md`](../../../../features/profile.md)。

## 推荐操作

自 1.6.0（M5）起，当 `AppSettings.recommendationsEnabled` 开启时，`build` 会在应用栏最前面、`listColumnsButton`
之前放一个 `IconButton`（`Icons.recommend_outlined`，提示文字为 `recommendationsTitle`），点击后压栈
`/recommendations`。推荐关闭时（默认）没有该操作。见
[`../../recommendations/views/recommendations_page.md`](../../recommendations/views/recommendations_page.md)
和 [`../../../../features/categories-and-recommendations.md`](../../../../features/categories-and-recommendations.md)。


## 1.6.4 变更

_siteHasEpisode 改为检查明确链接，不再直接比较站点与本地编号。_buildEpisodeTile 通过 openAnimeWatch 打开本地对应集，并在返回后重载。

## 1.6.7 变更

- **播出索引。** 日历的 `eventLoader` 和所选日期列表每次构建都会为每个可见日调用 `_getEventsForDay`，每次调用都扫描每条记录的所有集数。现在 `buildAiringIndex(list, basis)` 一次性按日历日期给集数分组；只有资料库列表（按对象标识比较）或时间基准变化时 `_getEventsForDay` 才重建它，并每次返回一个新的可变列表（调用方会对它排序）。`test/home_events_test.dart` 对两种时间基准，把索引与旧的逐日扫描做对照。
- `_AiringEpisode` 现在是公开的 `AiringEpisode`，`_getEpisodeCalendarDate` 是顶层的 `airingCalendarDate`，以便测试索引；行为不变。
- 列表缩略图传入 `cacheHeight`（56 逻辑像素乘以设备像素比），不再为 40 x 56 的图块解码整张封面。

## 2.0.1 · Watch

首页和详情页共用 `openAnimeWatch`。full 版在同一页面选择已保存的 HTTP(S) 链接或分集资源，保留传入的集数。store 版只打开有效的自定义网页。跳过已停服的 `anime1.me` 及其子域名。清空或更换链接会清除旧的集数映射，保留独立的资源绑定。后续播放和下载通过同一入口扩展。
