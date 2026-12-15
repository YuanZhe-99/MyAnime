# lib/features/anime/services/anime_storage.dart

纯静态 `AnimeStorage` 类：`anime_data.json`（持久化的 `AnimeData` 列表）和 `storage_config.json`（每个设备本地偏好——主题、语言区域、日历周起始/布局/时间基准、存储路径覆盖等）的唯一磁盘访问点。它解析活动的应用数据目录（默认 vs 自定义路径），执行原子 tmp-重命名写入，并在每次保存后通知 `AutoSyncService`/`ReminderService`。`storage_config.json` 中持久化的完整字段清单和持久化数据清单表见 [`../../../../data-formats.md`](../../../../data-formats.md)，`AutoSyncService` 如何响应 `save()` 见 [`../../../../sync.md`](../../../../sync.md)。本类加载和保存的 `Anime`/`AnimeData` 模型在 [`../models/anime.md`](../models/anime.md) 中记录。

## 声明

| 声明 | 种类 | Tier | 用途 |
|---|---|---|---|
| [`_getDefaultAppDir`](#getdefaultappdir) | 静态方法（`AnimeStorage`） | A | 解析（需要时创建）默认的 `Documents/MyAnime` 风格应用目录。 |
| [`_getConfigFile`](#getconfigfile) | 静态方法（`AnimeStorage`） | A | 返回 `storage_config.json`，无论自定义数据路径如何总是在默认位置。 |
| [`_loadConfig`](#loadconfig) | 静态方法（`AnimeStorage`） | A | 每进程一次从配置加载自定义存储路径覆盖。 |
| [`getAppDir`](#getappdir) | 静态方法（`AnimeStorage`） | A | 返回活动的应用数据目录（配置了自定义路径则用它，否则默认）。 |
| [`_getFile`](#getfile) | 静态方法（`AnimeStorage`） | A | 为活动应用目录下的给定文件名构建 `File`。 |
| [`getDataFile`](#getdatafile) | 静态方法（`AnimeStorage`） | A | 返回主 `anime_data.json` 文件，供直接底层访问。 |
| [`getStoragePath`](#getstoragepath) | 静态方法（`AnimeStorage`） | A | 返回活动存储目录路径，供 UI 显示。 |
| [`setStoragePath`](#setstoragepath) | 静态方法（`AnimeStorage`） | A | 更新自定义存储目录并迁移受管数据文件。 |
| [`load`](#load) | 静态方法（`AnimeStorage`） | A | 把 `anime_data.json` 加载进 `AnimeData`。 |
| `_dataQueue` | 静态字段（`AnimeStorage`） | B | 串行化 `anime_data.json` 每次读-改-写的共享 `AtomicWriteQueue`（1.6.7）。 |
| `_configQueue` | 静态字段（`AnimeStorage`） | B | `storage_config.json` 的共享 `AtomicWriteQueue`（1.6.7）。 |
| [`_writeData`](#writedata) | 静态方法（`AnimeStorage`） | A | 不入队的资料库写入：唯一临时文件原子写入，然后通知自动同步、提醒和桌面小组件。 |
| `_exclusiveData` | 静态方法（`AnimeStorage`） | B | 在 `_dataQueue` 内执行一次资料库读-改-写并返回其结果。 |
| [`updateRecord`](#updaterecord) | 静态方法（`AnimeStorage`） | A | 以刚读出的存储副本计算并替换一条记录；id 不存在或结果为 `null` 时不写入。 |
| [`flushPendingWrites`](#flushpendingwrites) | 静态方法（`AnimeStorage`） | B | 在 `_dataQueue` 上等待一个空操作屏障，确保先前的排队写入落盘后再读取 `anime_data.json`。 |
| [`updateLibrary`](#updatelibrary) | 静态方法（`AnimeStorage`） | A | 以刚重新读出的副本重写资料库，并保留未知的顶层字段。 |
| [`save`](#save) | 静态方法（`AnimeStorage`） | A | 经写入队列持久化 `AnimeData`，然后通知自动同步和提醒。 |
| [`patchExternalMeta`](#patchexternalmeta) | 静态方法（`AnimeStorage`） | A | 刷新缓存的外部元数据，**不**把记录标记为已编辑。 |
| [`patchSeasonLabels`](#patchseasonlabels) | 静态方法（`AnimeStorage`） | A | 用从标题推导出的季标签替换默认季标签，**不**把记录标记为已编辑。 |
| [`loadFixingSeasonLabels`](#loadfixingseasonlabels) | 静态方法（`AnimeStorage`） | A | 修正默认季标签后加载片库。 |
| [`addOrUpdate`](#addorupdate) | 静态方法（`AnimeStorage`） | A | 按 `id` 插入或替换一条动画记录并保存。 |
| [`addOrUpdateAll`](#addorupdateall) | 静态方法（`AnimeStorage`） | A | 用一次加载和一次保存插入或替换多条动画记录。 |
| [`deleteAnime`](#deleteanime) | 静态方法（`AnimeStorage`） | A | 按 `id` 移除一条动画记录并保存。 |
| [`readConfig`](#readconfig) | 静态方法（`AnimeStorage`） | A | 把 `storage_config.json` 作为原始 JSON 映射读取。 |
| `_writeConfig` | 静态方法（`AnimeStorage`） | B | 不入队的配置写入（唯一临时文件原子写入），在 `_configQueue` 内使用。 |
| [`writeConfig`](#writeconfig) | 静态方法（`AnimeStorage`） | A | 经配置队列替换 `storage_config.json`。 |
| [`updateConfig`](#updateconfig) | 静态方法（`AnimeStorage`） | A | 排队的少数配置键读-改-写；所有 setter 都用它。 |
| [`getThemeMode`](#getthememode) | 静态方法（`AnimeStorage`） | A | 读取持久化的主题模式字符串。 |
| [`setThemeMode`](#setthememode) | 静态方法（`AnimeStorage`） | A | 持久化（或清除）主题模式字符串。 |
| [`getLocaleTag`](#getlocaletag) | 静态方法（`AnimeStorage`） | A | 读取持久化的语言区域标签。 |
| [`setLocaleTag`](#setlocaletag) | 静态方法（`AnimeStorage`） | A | 持久化（或清除）语言区域标签。 |
| [`getWeekStartDay`](#getweekstartday) | 静态方法（`AnimeStorage`） | A | 读取持久化的全局日历周起始日。 |
| [`setWeekStartDay`](#setweekstartday) | 静态方法（`AnimeStorage`） | A | 持久化全局日历周起始日。 |
| [`getHomeCalendarLayout`](#gethomecalendarlayout) | 静态方法（`AnimeStorage`） | A | 读取持久化的主页日历日名布局偏好。 |
| [`setHomeCalendarLayout`](#sethomecalendarlayout) | 静态方法（`AnimeStorage`） | A | 持久化主页日历日名布局偏好。 |
| [`getHomeCalendarTimeBasis`](#gethomecalendartimebasis) | 静态方法（`AnimeStorage`） | A | 读取持久化的主页日历 JST-vs-本地时间基准偏好。 |
| [`setHomeCalendarTimeBasis`](#sethomecalendartimebasis) | 静态方法（`AnimeStorage`） | A | 持久化主页日历 JST-vs-本地时间基准偏好。 |
| [`getHomeCalendarFormat`](#gethomecalendarformat) | 静态方法（`AnimeStorage`） | A | 读取持久化的主页日历视图格式偏好。 |
| [`setHomeCalendarFormat`](#sethomecalendarformat) | 静态方法（`AnimeStorage`） | A | 持久化主页日历视图格式偏好。 |
| `getManageViewMode` | 静态方法（`AnimeStorage`） | B | 读取 `manageViewMode`（1.6.2）：`series`，或为 null 表示默认的季度视图。 |
| `setManageViewMode` | 静态方法（`AnimeStorage`） | B | 持久化 `manageViewMode`；null 会删除该键，因此只存储系列视图。 |
| `getManageSeriesSort` | 静态方法（`AnimeStorage`） | B | 读取 `manageSeriesSort`（1.6.2）：`title` 或 `modified`，或为 null 表示默认值。 |
| `setManageSeriesSort` | 静态方法（`AnimeStorage`） | B | 持久化 `manageSeriesSort`；null 会删除该键。 |
| [`getMetadataUpdatePolicy`](#getmetadataupdatepolicy) | 静态方法（`AnimeStorage`） | A | 读取持久化的后台资料更新策略。 |
| [`setMetadataUpdatePolicy`](#setmetadataupdatepolicy) | 静态方法（`AnimeStorage`） | A | 持久化后台资料更新策略。 |
| [`getMetadataPrefetchCovers`](#getmetadataprefetchcovers) | 静态方法（`AnimeStorage`） | A | 读取是否预下载候选封面。 |
| [`setMetadataPrefetchCovers`](#setmetadataprefetchcovers) | 静态方法（`AnimeStorage`） | A | 持久化是否预下载候选封面。 |
| [`getKanaTabEnabled`](#getkanatabenabled) | 静态方法（`AnimeStorage`） | A | 读取是否显示五十音速查标签。 |
| [`setKanaTabEnabled`](#setkanatabenabled) | 静态方法（`AnimeStorage`） | A | 持久化是否显示五十音速查标签。 |
| [`getWidgetTextScale`](#getwidgettextscale) | 静态方法（`AnimeStorage`） | A | 读取大号（2×2）桌面小组件的字号缩放（1.9.4）。 |
| [`setWidgetTextScale`](#setwidgettextscale) | 静态方法（`AnimeStorage`） | A | 持久化大号（2×2）桌面小组件的字号缩放（1.9.4）。 |
| [`getWidgetStripTextScale`](#getwidgetstriptextscale) | 静态方法（`AnimeStorage`） | A | 读取横条小组件自己的字号缩放，未设置时为 null（1.9.7）。 |
| [`setWidgetStripTextScale`](#setwidgetstriptextscale) | 静态方法（`AnimeStorage`） | A | 持久化横条小组件自己的字号缩放（1.9.7）。 |
| [`getUiStyle`](#getuistyle) | 静态方法（`AnimeStorage`） | A | 读取已存储的界面风格名称，并迁移 1.7.0 的 `classicNavBar` 键（1.7.1；取代 `getFloatingNavBar`）。 |
| [`setUiStyle`](#setuistyle) | 静态方法（`AnimeStorage`） | A | 持久化界面风格并丢弃被取代的 `classicNavBar` 键（1.7.1；取代 `setFloatingNavBar`）。 |
| [`getNavPlacement`](#getnavplacement) | 静态方法（`AnimeStorage`） | A | 读取已存储的导航位置名称（1.7.2）。 |
| [`setNavPlacement`](#setnavplacement) | 静态方法（`AnimeStorage`） | A | 持久化导航位置；底部时移除该键（1.7.2）。 |
| [`getNavRailRight`](#getnavrailright) | 静态方法（`AnimeStorage`） | A | 读取侧边导航栏是否位于右侧（1.7.2）。 |
| [`setNavRailRight`](#setnavrailright) | 静态方法（`AnimeStorage`） | A | 持久化侧边导航栏所在的一侧；左侧时移除该键（1.7.2）。 |
| [`getOnDeviceAiEnabled`](#getondeviceaienabled) | 静态方法（`AnimeStorage`） | A | 读取是否开启端侧 AI。 |
| [`setOnDeviceAiEnabled`](#setondeviceaienabled) | 静态方法（`AnimeStorage`） | A | 持久化是否开启端侧 AI。 |
| [`getAutoCategoriesEnabled`](#getautocategoriesenabled) | 静态方法（`AnimeStorage`） | A | 读取是否开启自动分类。 |
| [`setAutoCategoriesEnabled`](#setautocategoriesenabled) | 静态方法（`AnimeStorage`） | A | 持久化是否开启自动分类。 |
| [`getRecommendationsEnabled`](#getrecommendationsenabled) | 静态方法（`AnimeStorage`） | A | 读取是否开启推荐。 |
| [`setRecommendationsEnabled`](#setrecommendationsenabled) | 静态方法（`AnimeStorage`） | A | 持久化是否开启推荐。 |
| [`getOnDeviceAiPreferFast`](#getondeviceaipreferfast) | 静态方法（`AnimeStorage`） | A | 读取是否优先使用更快的端侧模型。 |
| [`setOnDeviceAiPreferFast`](#setondeviceaipreferfast) | 静态方法（`AnimeStorage`） | A | 持久化是否优先使用更快的端侧模型。 |
| `_getListColumns` | 静态方法（`AnimeStorage`） | B | 读取某个模块存储的列表列数偏好。 |
| `_setListColumns` | 静态方法（`AnimeStorage`） | B | 持久化某个模块的列表列数偏好。 |
| `getHomeListColumns` | 静态方法（`AnimeStorage`） | B | 读取首页模块的列表列数偏好。 |
| `setHomeListColumns` | 静态方法（`AnimeStorage`） | B | 持久化首页模块的列表列数偏好。 |
| `getManageListColumns` | 静态方法（`AnimeStorage`） | B | 读取管理模块的列表列数偏好。 |
| `setManageListColumns` | 静态方法（`AnimeStorage`） | B | 持久化管理模块的列表列数偏好。 |
| `getStatsListColumns` | 静态方法（`AnimeStorage`） | B | 读取统计模块的列表列数偏好。 |
| `setStatsListColumns` | 静态方法（`AnimeStorage`） | B | 持久化统计模块的列表列数偏好。 |

## 文档

### `static Future<bool> patchExternalMeta(Map<String, AnimeExternalMeta> updates)` <a id="patchexternalmeta"></a>
- **种类：** `AnimeStorage` 的静态方法
- **用途：** 一次性为多部番剧写入刷新后的外部元数据。
- **输入：** `updates` —— 按番剧 id 索引的外部元数据。
- **返回：** `Future<bool>` —— 是否真的写入了内容。
- **副作用：** 至少匹配到一个 id 时重写 `anime_data.json`，这也会通过 [`save`](#save) 通知自动同步与提醒。
- **算法：**
  1. 空批次立即返回 false。
  2. 重新读取当前数据。
  3. 对每条匹配的记录替换 `externalMeta`，**并把该记录已有的 `modifiedAt` 传回去**。
  4. 至少匹配到一条时保存。
- **用法：** 缓存元数据唯一的写入路径 —— 由后台更新器以及详情页的手动「刷新资料库信息」按钮 使用。
- **备注：** **刻意不碰 `modifiedAt`。** `mergeRecords` 判断一条记录是否变化，只比较 `modifiedAt` 与同步
  基线，从不比较内容，因此在这里更新它会导致：(a) 让另一台设备删除的记录复活，因为本地「已修改」的记录
  能在远端删除中幸存；(b) 为用户从未做过的编辑弹出冲突对话框。不动它会让 `localChanged` 恒为 false，
  使两者都不可能发生。

  刷新到的数据仍然会传播：远端没有碰过这条记录时，合并保留本地副本，而上传与否是按文件原文比较决定的。
  当远端**确实**改动了它时，远端获胜、这次缓存更新被丢弃 —— 这对缓存而言是正确的，因为更新器会重新抓取。

  第 3 步的显式传回是必需的，不是装饰性的：`Anime.copyWith` 在省略该参数时会把 `modifiedAt` 填成当前
  时间。见 [`../../../../sync.md`](../../../../sync.md) 与
  [`../../../../features/metadata-auto-update.md`](../../../../features/metadata-auto-update.md)。

  写入前会立即重读，因此一次长时间的后台扫描不会把陈旧快照覆盖到并发的用户编辑之上。

### `static Future<bool> patchSeasonLabels(Map<String, String> labels)` <a id="patchseasonlabels"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（约第 292 行）
- **用途：** 用从标题推导出的季标签替换默认季标签，不把记录标记为已编辑。
- **输入：** `labels` —— 按番剧 id 索引的新标签，来自 `seasonLabelFixups`
  （[`series_service.md`](series_service.md#seasonlabelfixups)）。
- **返回：** `Future<bool>` —— 是否真的写入了内容。
- **副作用：** 至少有一条记录仍带默认标签时重写 `anime_data.json`，这也会通过 [`save`](#save) 通知自动同步与提醒。
- **算法：**
  1. 空映射立即返回 false。
  2. 重新读取当前数据。
  3. 对每条在 `labels` 中有条目、且 `season` 仍通过 `isDefaultSeasonLabel` 的记录，设置 `season`，
     **并把该记录已有的 `modifiedAt` 传回去**。
  4. 至少有一条记录改变时保存（保留 `extraJson`）。
- **备注：** 1.6.1 新增。出于 [`patchExternalMeta`](#patchexternalmeta) 所述的理由保留 `modifiedAt`：
  每台运行 1.6.1 或更高版本的设备都推导出相同的标签，因此这次修正不需要冲突；来自远端的较新编辑直接胜出，
  并在下一次加载时再次被修正。重新读取加上默认标签检查，意味着用户刚输入的标签绝不会被覆盖。见
  [`../../../../features/series-linking.md`](../../../../features/series-linking.md)。

### `static Future<AnimeData> loadFixingSeasonLabels(Map<String, String> Function(List<Anime> records) fixups)` <a id="loadfixingseasonlabels"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（约第 317 行）
- **用途：** 修正默认季标签后加载片库。
- **输入：** `fixups` —— 根据加载的记录计算要写入的标签；传入 `seasonLabelFixups`。
- **返回：** `Future<AnimeData>` —— 片库；有任何改动时为重新读取的结果。
- **副作用：** 可能调用 [`patchSeasonLabels`](#patchseasonlabels)。
- **算法：** [`load`](#load)；对记录运行 `fixups`；映射为空或 `patchSeasonLabels` 什么都没写时返回第一次加载的结果，
  否则再次 `load()`。
- **用法：**
  ```dart
  final data = await AnimeStorage.loadFixingSeasonLabels(seasonLabelFixups);
  ```
  （`home_page.dart`、`management_page.dart` 与 `anime_detail_page.dart` 中的 `_load`）
- **备注：** 1.6.1 新增。推导逻辑位于 `series_service.dart`，而本文件并不导入它，因此以参数传入。
  由显示季标签的页面（首页、管理页、详情页）使用，使从旧版本构建同步来的记录在下一次显示时得到修正。

### `static Future<Directory> _getDefaultAppDir()` <a id="getdefaultappdir"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 30 行）
- **用途：** 解析默认应用数据目录（`<平台文档目录>/MyAnime`），缺失时创建它。
- **输入：** 无。
- **返回：** `Future<Directory>`。
- **副作用：** 可能创建平台文档目录下的 `MyAnime` 子目录。
- **算法：** 解析 `getApplicationDocumentsDirectory()`（来自 `path_provider`），拼接 `'MyAnime'`，不存在时递归创建。
- **用法：**
  ```dart
  return _getDefaultAppDir();
  ```
  （`AnimeStorage.getAppDir`，同一文件，未配置自定义路径时）
- **备注：** `storage_config.json` 本身总是住在这里（见 [`_getConfigFile`](#getconfigfile)），与任何自定义数据路径覆盖无关。

### `static Future<File> _getConfigFile()` <a id="getconfigfile"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 44 行）
- **用途：** 返回 `storage_config.json` 文件，它无论自定义存储路径如何总是位于默认应用目录。
- **输入：** 无。
- **返回：** `Future<File>`。
- **副作用：** 无直接（委托给 `_getDefaultAppDir`，它可能创建目录）。
- **算法：** `File(p.join((await _getDefaultAppDir()).path, _configFileName))`。
- **用法：**
  ```dart
  static Future<Map<String, dynamic>> readConfig() async {
    final file = await _getConfigFile();
  ```
  （`AnimeStorage.readConfig`，同一文件）
- **备注：** 这正是通过 `setStoragePath` 移动动画数据存储路径时绝不移动 `storage_config.json` 本身的原因——配置文件（和存在其中的自定义路径设置）必须留在固定位置以便被发现。

### `static Future<void> _loadConfig()` <a id="loadconfig"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 54 行）
- **用途：** 每进程恰好一次，把 `storage_config.json` 中的自定义存储路径覆盖加载进内存 `_customPath`。
- **输入：** 无。
- **返回：** 无。
- **副作用：** 设置静态 `_customPath` 和 `_configLoaded` 字段；首次调用读取 `storage_config.json`。
- **算法：** `_configLoaded` 已为 `true` 时无操作。否则读取配置文件（如果存在）并从其 `storagePath` 键设置 `_customPath`；读取/解码期间的任何异常被静默吞掉。此后无条件把 `_configLoaded` 设为 `true`，即使失败。
- **用法：**
  ```dart
  static Future<Directory> getAppDir() async {
    await _loadConfig();
  ```
  （`AnimeStorage.getAppDir`，同一文件）
- **备注：** 因为失败的加载仍标记 `_configLoaded = true`，首次启动的瞬态读取错误会让进程剩余时间（直到重启）永久回退到默认路径，而不是在下一次调用时重试。

### `static Future<Directory> getAppDir()` <a id="getappdir"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 72 行）
- **用途：** 返回应用当前应读写动画数据文件的目录——设置且非空的自定义路径，否则默认的 `Documents/MyAnime` 目录。
- **输入：** 无。
- **返回：** `Future<Directory>`。
- **副作用：** 可能创建解析出的目录（自定义或默认，如果不存在）；触发 `_loadConfig()` 的一次性配置读取。
- **算法：**
  1. `await _loadConfig()`。
  2. `_customPath` 已设置且非空时，解析/创建那个 `Directory` 并返回。
  3. 否则返回 `_getDefaultAppDir()`。
- **用法：**
  ```dart
  final appDir = await AnimeStorage.getAppDir();
  if (Platform.isWindows) {
    await Process.run('explorer', [appDir.path]);
  ```
  （`lib/features/settings/views/settings_page.dart`，`_openDataFolder`——"打开数据文件夹"按钮）
- **备注：** 本类中每个其他文件解析方法（`_getFile`、`getDataFile`、`load`、`save`，以及应用内每个存储逐动画数据或图像的其他服务）都走这个方法，因此 `_customPath` 更新的那一刻，存储路径变更对它们全部生效。

### `static Future<File> _getFile(String name)` <a id="getfile"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 89 行）
- **用途：** 为当前活动应用目录下的给定文件名构建 `File` 句柄。
- **输入：** `name` — 如 `'anime_data.json'`。
- **返回：** `Future<File>`。
- **副作用：** 无直接（委托给 `getAppDir`，它可能创建目录）。
- **算法：** `File(p.join((await getAppDir()).path, name))`。
- **用法：**
  ```dart
  static Future<File> getDataFile() => _getFile(_dataFileName);
  ```
  （`AnimeStorage.getDataFile`，同一文件）
- **备注：** 无。

### `static Future<File> getDataFile()` <a id="getdatafile"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 99 行）
- **用途：** 为需要原始文件/路径而非解析后 `AnimeData` 模型的调用方返回 `anime_data.json` 的 `File` 句柄。
- **输入：** 无。
- **返回：** `Future<File>`。
- **副作用：** 无直接（经 `_getFile`/`getAppDir`，可能创建应用目录）。
- **算法：** `_getFile(_dataFileName)`。
- **用法：** 目前本仓库中没有其他地方调用——其他每个调用方都走 [`load`](#load)/[`save`](#save) 取解析模型。直接使用会是这样：
  ```dart
  final file = await AnimeStorage.getDataFile();
  ```
- **备注：** 保留为公共底层逃生舱（如未来某个功能需要原始文件，比如无需完整 JSON 解析地读取其原始字节/大小），尽管应用目前没有东西用它。

### `static Future<String> getStoragePath()` <a id="getstoragepath"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 106 行）
- **用途：** 把活动存储目录路径作为纯字符串返回，供设置中显示。
- **输入：** 无。
- **返回：** `Future<String>`。
- **副作用：** 无直接（经 `getAppDir`，可能创建目录）。
- **算法：** `(await getAppDir()).path`。
- **用法：**
  ```dart
  Future<void> _loadStoragePath() async {
    final path = await AnimeStorage.getStoragePath();
    if (mounted) setState(() => _storagePath = path);
  }
  ```
  （`lib/features/settings/views/settings_page.dart`）
- **备注：** 无。

### `static Future<bool> setStoragePath(String? newPath)` <a id="setstoragepath"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 116 行）
- **用途：** 更改自定义存储目录（`null` 时重置为默认），并把受管数据文件迁移到新位置。
- **输入：** `newPath` — 绝对路径，或 `null` 重置为默认位置。
- **返回：** `Future<bool>` — 成功为 `true`，任何步骤抛出为 `false`。
- **副作用：** 更新 `_customPath`；读写 `storage_config.json`；可能从旧目录复制-删除 `anime_data.json` 到新目录。
- **算法：**
  1. 经 `getAppDir()` 捕获 `oldDir`（用本次调用*之前*生效的路径）。
  2. 设置 `_customPath = newPath`；在配置映射中更新 `storagePath`（设置它，`newPath` 为 `null` 时 `remove` 它）并经 [`updateConfig`](#updateconfig) 写回配置。
  3. 再经 `getAppDir()` 解析 `newDir`（现在反映新路径）；与 `oldDir` 相同路径时立即返回 `true`（无需迁移）。
  4. 对 `_dataFileNames` 中的每个受管数据文件名（目前只有 `anime_data.json`）：目标文件已存在则不动它（目标胜出）；否则源文件存在则复制到目标并删除源。
  5. 此序列中任何位置的任何异常都被捕获并转为 `false` 返回。
- **用法：**
  ```dart
  final ok = await AnimeStorage.setStoragePath(pathToSet);
  if (ok) {
    await _loadStoragePath();
  ```
  （`lib/features/settings/views/settings_page.dart`，从设置更改存储路径）
- **备注：** 目标处的既有数据总是胜过迁移数据——新路径已存在文件时（如上次会话用过该位置），旧目录的副本被静默留在原地而不是覆盖它。图像和其他非 `_dataFileNames` 文件不被此方法迁移。

### `static Future<AnimeData> load()` <a id="load"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 154 行）
- **用途：** 把 `anime_data.json` 加载并解析进 `AnimeData`。
- **输入：** 无。
- **返回：** `Future<AnimeData>` — 文件缺失或空白时为 `const AnimeData()`（空）。
- **副作用：** 从活动应用目录读取 `anime_data.json`。
- **算法：** 解析数据文件；不存在或修剪后内容为空时返回空 `AnimeData`；否则 `jsonDecode` 并委托给 `AnimeData.fromJson`（见 [`../models/anime.md`](../models/anime.md#animedata-fromjson)）。
- **用法：**
  ```dart
  final data = await AnimeStorage.load();
  if (mounted) setState(() => _allAnime = data.animeList);
  ```
  （`lib/features/anime/views/home_page.dart`）
- **备注：** 格式错误（非空但无效）的 JSON 文件把 `jsonDecode`/`FormatException` 传播给调用方，而不是在这里被捕获——每个直接调用 `load()` 的 UI 调用点都在自己的 `initState`/异步加载流程内，没有针对此失败模式的专门 try/catch。

### `static Future<void> flushPendingWrites()` <a id="flushpendingwrites"></a>
- **返回：** `Future<void>`，在 `_dataQueue` 上所有更早排队的写入完成后结束。
- **备注：** 由 `openAnimeWatch` 在 `AnimeStorage.load()` 之前调用，确保刚关闭的 `ResourcePicker` 发起的异步资源缓存写入在立即重新进入观看页时立即可见。

### `static Future<void> save(AnimeData data)` <a id="save"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 182 行）
- **用途：** 把 `AnimeData` 持久化到 `anime_data.json`，并通知依赖数据变更的系统。
- **输入：** `data`。
- **返回：** 无。
- **副作用：** 原子覆盖 `anime_data.json`；调用 `AutoSyncService.instance.notifySaved()`（见 [`../../../../sync.md`](../../../../sync.md)）和 `ReminderService.notifyDataChanged()`，使计划通知正文保持最新。
- **算法：** 解析数据文件，用 `JsonEncoder.withIndent('  ')` 序列化 `data.toJson()`（缩进为什么对同步的未变化文件快速路径承载负载见 [`../../../../data-formats.md`](../../../../data-formats.md)），把 [`_writeData`](#writedata) 排入 `_dataQueue`；`_writeData` 用 `myapps_data` 的 `atomicWriteString`（唯一命名的临时文件再重命名）写入，然后触发自动同步、提醒和桌面小组件通知。
- **用法：**
  ```dart
  await AnimeStorage.save(AnimeData(animes: list));
  ```
  （`lib/shared/services/file_open_service.dart`，批量 `.myanimeitem` 导入后）
- **备注：** 应用中每个变更路径（`addOrUpdate`、`deleteAnime`，以及导入/重复合并/本地 API 代码中的每个直接 `save(AnimeData(...))` 调用）都汇入这一个方法，因此自动同步和提醒永远不需要调用方单独触发。

### `static Future<void> addOrUpdate(Anime anime)` <a id="addorupdate"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 197 行）
- **用途：** 插入一条新动画记录或替换同 `id` 的既有记录，然后持久化。
- **输入：** `anime`。
- **返回：** 无。
- **副作用：** 经 [`load`](#load)/[`save`](#save) 对 `anime_data.json` 做完整读-改-写（带 `save` 的自动同步/提醒通知）。
- **算法：** 加载当前数据，经 `indexWhere` 找 `id` 匹配的既有记录索引；找到则在那里替换，否则追加；保存结果列表。
- **用法：**
  ```dart
  await AnimeStorage.addOrUpdate(updated);
  ```
  （`lib/features/anime/views/anime_edit_page.dart`，保存编辑后的动画）
- **备注：** 对另一个并发的 `addOrUpdate`/`deleteAnime` 调用不并发安全（经典读-改-写竞争）——考虑到应用对每个数据目录是单用户/单进程，可接受。

### `static Future<void> addOrUpdateAll(Iterable<Anime> animes)` <a id="addorupdateall"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 224 行）
- **用途：** 一次写入即添加或替换多条动画记录（1.6.0）。
- **输入：** `animes` — 按 `id` 区分的记录；重复 id 以后出现者为准。
- **返回：** 无。
- **副作用：** 对 `anime_data.json` 做一次 [`load`](#load) 和一次 [`save`](#save)，因此只有一次自动同步通知。输入为空时什么都不做。
- **算法：** 为更新构建按 id 索引的映射；遍历加载出的列表，原位替换每条匹配的记录（并从映射中移除），然后把剩下的作为新记录追加。
- **用法：**
  ```dart
  await AnimeStorage.addOrUpdateAll(editor.removeFromSeries(anime));
  ```
  （`lib/features/anime/views/anime_detail_page.dart`，`_runSeriesAction`；系列管理面板和新建页的 `_saveNew` 也使用）
- **备注：** 供系列整理使用，它可能一次改写系列的每个成员——见 [`series_service.md`](series_service.md)。与 [`patchExternalMeta`](#patchexternalmeta) 不同，它原样写入给定的记录：调用方自行标记 `modifiedAt`（`SeriesEditor` 就是这样做的），因此每次写入都是同步眼中的普通用户编辑。

### `static Future<void> deleteAnime(String id)` <a id="deleteanime"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 214 行）
- **用途：** 按 id 移除一条动画记录并持久化结果。
- **输入：** `id`。
- **返回：** 无。
- **副作用：** 经 `load`/`save` 对 `anime_data.json` 做完整读-改-写。
- **算法：** 加载当前数据，过滤掉 `id` 匹配的任何记录，保存过滤后的列表。
- **用法：**
  ```dart
  await AnimeStorage.deleteAnime(_anime!.id);
  ```
  （`lib/features/anime/views/anime_detail_page.dart`，删除当前查看的动画）
- **备注：** `id` 不匹配任何既有记录时是空操作（不是错误）。

### `static Future<Map<String, dynamic>> readConfig()` <a id="readconfig"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 227 行）
- **用途：** 把 `storage_config.json` 作为原始、无类型 JSON 映射读取——每个设备本地偏好的共享后端存储。
- **输入：** 无。
- **返回：** `Future<Map<String, dynamic>>` — 文件缺失或空白时为 `{}`。
- **副作用：** 读取 `storage_config.json`。
- **算法：** 存在性和空白内容检查提前返回 `{}`；否则 `jsonDecode` 文件内容。
- **用法：**
  ```dart
  final config = await AnimeStorage.readConfig();
  ```
  （`lib/shared/services/tray_service.dart`，读取托盘/开机自启偏好）
- **备注：** 与 `load()` 不同，格式错误（非空、无效 JSON）的配置文件在这里也会传播解码异常——这一层没有针对损坏配置文件的防御性 try/catch。

### `static Future<void> writeConfig(Map<String, dynamic> config)` <a id="writeconfig"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 240 行）
- **用途：** 持久化完整的 `storage_config.json` 映射。
- **输入：** `config` — 要写入的完整映射（本文件每个 getter/setter 对都读取整个映射、改动一个键并全部写回）。
- **返回：** 无。
- **副作用：** 原子覆盖 `storage_config.json`。
- **算法：** 把 `_writeConfig` 排入 `_configQueue`；它用 `JsonEncoder.withIndent('  ')` 序列化 `config`，并用 `atomicWriteString` 写入。
- **用法：**
  ```dart
  final config = await AnimeStorage.readConfig();
  config['themeMode'] = mode;
  await AnimeStorage.writeConfig(config);
  ```
  （下方每个 `setXxx` 方法使用的模式，`lib/shared/services/tray_service.dart` 也直接用）
- **备注：** 会覆盖它未给出的每个键。自 1.6.7 起，只改少数键应走 [`updateConfig`](#updateconfig)，它在队列内重新读取；设置页会同时触发多次写入，此前未串行化的读-改-写会让后一次写入把先前的旧值写回来。

### `static Future<String?> getThemeMode()` <a id="getthememode"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 253 行）
- **用途：** 读取持久化的主题模式偏好。
- **输入：** 无。
- **返回：** `Future<String?>` — `'light'`、`'dark'` 或 `null`（跟随系统）。
- **副作用：** 无（经 `readConfig`，只读文件访问）。
- **算法：** `(await readConfig())['themeMode'] as String?`。
- **用法：**
  ```dart
  final modeStr = await AnimeStorage.getThemeMode();
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 无。

### `static Future<void> setThemeMode(String? mode)` <a id="setthememode"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 263 行）
- **用途：** 持久化（或清除）主题模式偏好。
- **输入：** `mode` — `'light'`/`'dark'`，或 `null` 移除键（跟随系统）。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 读取配置，`mode` 为 `null` 时移除 `themeMode` 否则设置它，写回配置。
- **用法：**
  ```dart
  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    final str = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => null,
    };
    AnimeStorage.setThemeMode(str);
  }
  ```
  （`lib/shared/providers/app_settings.dart`）
- **备注：** 无。

### `static Future<String?> getLocaleTag()` <a id="getlocaletag"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 278 行）
- **用途：** 读取持久化的语言区域标签（如 `'en'`、`'zh_TW'`）。
- **输入：** 无。
- **返回：** `Future<String?>` — `null` 表示"使用系统语言区域"。
- **副作用：** 无。
- **算法：** `(await readConfig())['locale'] as String?`。
- **用法：**
  ```dart
  final localeTag = await AnimeStorage.getLocaleTag();
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 无。

### `static Future<void> setLocaleTag(String? tag)` <a id="setlocaletag"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 288 行）
- **用途：** 持久化（或清除）语言区域标签。
- **输入：** `tag` — `null` 移除键。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 读-改-写，与 `setThemeMode` 形态相同。
- **用法：**
  ```dart
  final tag = locale.countryCode != null
      ? '${locale.languageCode}_${locale.countryCode}'
      : locale.languageCode;
  AnimeStorage.setLocaleTag(tag);
  ```
  （`lib/shared/providers/app_settings.dart`，`setLocale`）
- **备注：** 无。

### `static Future<int> getWeekStartDay()` <a id="getweekstartday"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 303 行）
- **用途：** 读取持久化的全局日历周起始日。
- **输入：** 无。
- **返回：** `Future<int>` — 总是规范化的星期值（Dart 的周一=1..周日=7），默认为周日。
- **副作用：** 无。
- **算法：** 从配置读取 `weekStartDay` 并经过 `normalizeWeekStartDay`（在 `lib/shared/utils/calendar_preferences.dart`），后者为缺失/越界值代入 `defaultWeekStartDay`（周日）。
- **用法：**
  ```dart
  final weekStartDay = await AnimeStorage.getWeekStartDay();
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 日式主页日历布局激活时忽略此值——见 [`../../../../data-formats.md`](../../../../data-formats.md)。

### `static Future<void> setWeekStartDay(int weekday)` <a id="setweekstartday"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 313 行）
- **用途：** 持久化全局日历周起始日。
- **输入：** `weekday`。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 经 `normalizeWeekStartDay` 规范化 `weekday`；规范化值等于默认值（周日）时移除 `weekStartDay` 键而不是显式存储；否则存储规范化值。
- **用法：**
  ```dart
  void setWeekStartDay(int weekday) {
    final normalized = normalizeWeekStartDay(weekday);
    state = state.copyWith(weekStartDay: normalized);
    AnimeStorage.setWeekStartDay(normalized);
  }
  ```
  （`lib/shared/providers/app_settings.dart`）
- **备注：** 为默认值存储"无键"意味着从未改过此偏好的配置文件保持逐字节精简，而不是累积默认值。

### `static Future<String?> getHomeCalendarLayout()` <a id="gethomecalendarlayout"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 329 行）
- **用途：** 读取持久化的主页日历日名布局偏好（本地 vs 日式）。
- **输入：** 无。
- **返回：** `Future<String?>` — `null` 表示默认本地布局。
- **副作用：** 无。
- **算法：** `(await readConfig())['homeCalendarLayout'] as String?`。
- **用法：**
  ```dart
  final homeCalendarLayout = _parseHomeCalendarLayout(
    await AnimeStorage.getHomeCalendarLayout(),
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 无。

### `static Future<void> setHomeCalendarLayout(String? layout)` <a id="sethomecalendarlayout"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 339 行）
- **用途：** 持久化（或清除）主页日历日名布局偏好。
- **输入：** `layout` — `null` 移除键并恢复默认本地布局。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 读-改-写，与 `setThemeMode` 形态相同。
- **用法：**
  ```dart
  AnimeStorage.setHomeCalendarLayout(
    layout == HomeCalendarLayout.local ? null : layout.name,
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`setHomeCalendarLayout`）
- **备注：** 无。

### `static Future<String?> getHomeCalendarTimeBasis()` <a id="gethomecalendartimebasis"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 354 行）
- **用途：** 读取持久化的主页日历时间基准偏好（JST vs 本地）。
- **输入：** 无。
- **返回：** `Future<String?>` — `null` 表示默认 JST 基准。
- **副作用：** 无。
- **算法：** `(await readConfig())['homeCalendarTimeBasis'] as String?`。
- **用法：**
  ```dart
  final homeCalendarTimeBasis = _parseHomeCalendarTimeBasis(
    await AnimeStorage.getHomeCalendarTimeBasis(),
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 此偏好只影响主页日历的日期网格——动画日程时间戳本身始终基于 JST（见 [`../../../../data-formats.md`](../../../../data-formats.md)）。

### `static Future<void> setHomeCalendarTimeBasis(String? basis)` <a id="sethomecalendartimebasis"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 364 行）
- **用途：** 持久化（或清除）主页日历时间基准偏好。
- **输入：** `basis` — `null` 移除键并恢复默认 JST 基准。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 读-改-写，与 `setThemeMode` 形态相同。
- **用法：**
  ```dart
  AnimeStorage.setHomeCalendarTimeBasis(
    basis == HomeCalendarTimeBasis.jst ? null : basis.name,
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`setHomeCalendarTimeBasis`）
- **备注：** 无。

### `static Future<String?> getHomeCalendarFormat()` <a id="gethomecalendarformat"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 385 行）
- **用途：** 读取持久化的主页日历视图格式（整月、两周或单周）。
- **输入：** 无。
- **返回：** `Future<String?>` — `null` 表示默认的整月视图。
- **副作用：** 无。
- **算法：** `(await readConfig())['homeCalendarFormat'] as String?`。
- **用法：**
  ```dart
  final homeCalendarFormat = _parseHomeCalendarFormat(
    await AnimeStorage.getHomeCalendarFormat(),
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`_loadPersisted`）
- **备注：** 存储的字符串是 `table_calendar` 的 `CalendarFormat` 枚举名，因此只可能写入 `'twoWeeks'` 和 `'week'`。

### `static Future<void> setHomeCalendarFormat(String? format)` <a id="sethomecalendarformat"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`（第 395 行）
- **用途：** 持久化（或清除）主页日历视图格式偏好。
- **输入：** `format` — `null` 移除键并恢复默认的整月视图。
- **返回：** 无。
- **副作用：** 写入 `storage_config.json`。
- **算法：** 读-改-写，与 `setThemeMode` 形态相同。
- **用法：**
  ```dart
  AnimeStorage.setHomeCalendarFormat(
    format == CalendarFormat.month ? null : format.name,
  );
  ```
  （`lib/shared/providers/app_settings.dart`，`setHomeCalendarFormat`）
- **备注：** 无。

### `static Future<String?> getMetadataUpdatePolicy()` <a id="getmetadataupdatepolicy"></a>
- **种类：** `AnimeStorage` 的静态方法
- **用途：** 读取原始的 `metadataAutoUpdate` 字符串。
- **返回：** `Future<String?>` —— 未存储时为 `null`。
- **备注：** `null` 表示平台默认（移动端 `noCellular`、桌面 `always`），由
  `MetadataUpdateService.effectivePolicy` 经 `parseMetadataUpdatePolicy` 解析。这个方法刻意返回原始
  字符串而非枚举，与 `getHomeCalendarLayout` 把解析留给调用方的做法一致。

### `static Future<void> setMetadataUpdatePolicy(String? policy)` <a id="setmetadataupdatepolicy"></a>
- **种类：** `AnimeStorage` 的静态方法
- **输入：** `policy` —— `MetadataUpdatePolicy` 的名称；`null` 会移除该键。
- **副作用：** 写入 `storage_config.json`。
- **备注：** 读-改-写，形态与 `setThemeMode` 相同。

### `static Future<bool> getMetadataPrefetchCovers()` <a id="getmetadataprefetchcovers"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` —— 默认为 false。
- **备注：** 默认关闭，因为封面是后台更新缓存中唯一的大体积数据；它存储的其余内容全是纯文字。

### `static Future<void> setMetadataPrefetchCovers(bool enabled)` <a id="setmetadataprefetchcovers"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 默认值 `false` 会从配置中移除而不是存下来，与 `setWeekStartDay` 处理自身默认值的方式一致。

### `static Future<bool> getKanaTabEnabled()` <a id="getkanatabenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` —— 仅当 `storage_config.json` 含 `kanaTabEnabled: true` 时为 `true`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.6.0 新增。对已有安装同样默认关闭，因为假名练习如今由独立的 MyNihongo!!!!! 应用承担。由
  `AppSettingsNotifier._loadPersisted` 读取。

### `static Future<void> setKanaTabEnabled(bool enabled)` <a id="setkanatabenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 开启时写入 `kanaTabEnabled: true`，关闭时移除该键，形态与 `setMetadataPrefetchCovers` 相同。

### `static Future<double> getWidgetTextScale()` <a id="getwidgettextscale"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<double>` —— `config['widgetTextScale']` 的 double 值；缺失或不是数字时为 `1.0`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.9.4 新增。调用方用 `HomeWidgetService.clampTextScale` 限定范围；由
  `AppSettingsNotifier._loadPersisted` 和 `HomeWidgetService.refresh` 读取。自 1.9.7 起它只是大号小组件的倍数；
  横条使用 [`getWidgetStripTextScale`](#getwidgetstriptextscale)。

### `static Future<void> setWidgetTextScale(double scale)` <a id="setwidgettextscale"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 1.9.4 新增。默认值 `1.0` 时移除该键，否则写入该数值。

### `static Future<double?> getWidgetStripTextScale()` <a id="getwidgetstriptextscale"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<double?>` —— `config['widgetStripTextScale']` 的 double 值；缺失或不是数字时为 `null`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.9.7 新增。null 表示横条跟随 [`getWidgetTextScale`](#getwidgettextscale)，1.9.4–1.9.6 只有一个共用字号的安装即按此读取。
  调用方用 `HomeWidgetService.clampTextScale` 限定范围；由 `AppSettingsNotifier._loadPersisted` 和
  `HomeWidgetService.refresh` 读取。

### `static Future<void> setWidgetStripTextScale(double scale)` <a id="setwidgetstriptextscale"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 1.9.7 新增。始终写入该数值，包括 `1.0`，因为键缺失表示「与大号小组件相同」。

### `static Future<String?> getUiStyle()` <a id="getuistyle"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<String?>` —— 当 `config['uiStyle'] == 'material3'` **或** 1.7.0 的键 `config['classicNavBar'] == true` 时为 `'material3'`；否则为 `null`，表示默认的 Expressive 风格。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.7.1 新增；取代 `getFloatingNavBar`。`classicNavBar` 回退是一种迁移：关闭过悬浮栏的 1.7.0 用户（经典栏现在属于 Material 3）保持经典外观。该键这样被读取一次，并在下一次 `setUiStyle` 写入时删除。仅限设备本地，从不同步。由 `AppSettingsNotifier._loadPersisted` 读取。

### `static Future<void> setUiStyle(String? name)` <a id="setuistyle"></a>
- **种类：** `AnimeStorage` 的静态方法
- **输入：** `name`——`'material3'`，或 `null` 表示默认的 Expressive 风格。
- **副作用：** 写入 `storage_config.json`。
- **备注：** 1.7.1 新增；取代 `setFloatingNavBar`。始终移除 `classicNavBar`；仅在 Material 3 时写入 `uiStyle: "material3"`，否则移除 `uiStyle`，因此只存储非默认的选择。

### `static Future<String?> getNavPlacement()` <a id="getnavplacement"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<String?>` —— `config['navPlacement']` 为 `'sideOnWide'` 或 `'side'` 时返回它；否则为 `null`，表示默认（每个窗口都用底栏）。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.7.2 新增。未知的值按默认读取。仅限设备本地，从不同步；对两种界面风格都生效。由 `AppSettingsNotifier._loadPersisted` 读取，并映射为 `NavPlacement`。

### `static Future<void> setNavPlacement(String? name)` <a id="setnavplacement"></a>
- **种类：** `AnimeStorage` 的静态方法
- **输入：** `name`——`'sideOnWide'`、`'side'`，或 `null` 表示底部。
- **副作用：** 写入 `storage_config.json`。
- **备注：** 1.7.2 新增。只为两个非默认值写入 `navPlacement`；其他情形移除该键，因此只存储非默认的选择。

### `static Future<bool> getNavRailRight()` <a id="getnavrailright"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` —— 仅当 `storage_config.json` 含 `navRailRight: true` 时为 `true`；默认在左侧。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.7.2 新增。仅限设备本地，从不同步；只要显示侧边导航栏，就对两种界面风格生效。

### `static Future<void> setNavRailRight(bool right)` <a id="setnavrailright"></a>
- **种类：** `AnimeStorage` 的静态方法
- **输入：** `right`。
- **副作用：** 写入 `storage_config.json`。
- **备注：** 1.7.2 新增。开启时写入 `navRailRight: true`，关闭时移除该键，形态与 `setKanaTabEnabled` 相同。

### `static Future<bool> getOnDeviceAiEnabled()` <a id="getondeviceaienabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` —— 仅当 `storage_config.json` 含 `onDeviceAiEnabled: true` 时为 `true`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.6.0（M3）新增。默认关闭；关闭期间不会向端侧模型发出任何请求。由
  `AppSettingsNotifier._loadPersisted` 读取，并把值传给 `OnDeviceAiService.setEnabled`。参见
  [`../../../../on-device-ai.md`](../../../../on-device-ai.md)。

### `static Future<void> setOnDeviceAiEnabled(bool enabled)` <a id="setondeviceaienabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 开启时写入 `onDeviceAiEnabled: true`，关闭时移除该键，形态与 `setKanaTabEnabled` 相同。

### `static Future<bool> getAutoCategoriesEnabled()` <a id="getautocategoriesenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` — 仅当 `storage_config.json` 含 `autoCategoriesEnabled: true` 时为 `true`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.6.0（M4）新增。默认关闭，且仅限本设备。由 `AppSettingsNotifier._loadPersisted` 读取并交给
  `CategoryClassifier.instance.enabled`，详情页在显示分类标签前也会读取。见
  [`../../../../features/categories-and-recommendations.md`](../../../../features/categories-and-recommendations.md)。

### `static Future<void> setAutoCategoriesEnabled(bool enabled)` <a id="setautocategoriesenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 开启时写入 `autoCategoriesEnabled: true`，关闭时移除该键，形态与 `setOnDeviceAiEnabled` 相同。

### `static Future<bool> getRecommendationsEnabled()` <a id="getrecommendationsenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` — 仅当 `storage_config.json` 含 `recommendationsEnabled: true` 时为 `true`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.6.0（M5）新增。默认关闭，且仅限本设备。由 `AppSettingsNotifier._loadPersisted` 读取；开启期间，
  首页显示推荐操作按钮。见
  [`../../../../features/categories-and-recommendations.md`](../../../../features/categories-and-recommendations.md)。

### `static Future<void> setRecommendationsEnabled(bool enabled)` <a id="setrecommendationsenabled"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 开启时写入 `recommendationsEnabled: true`，关闭时移除该键，形态与 `setAutoCategoriesEnabled` 相同。

### `static Future<bool> getOnDeviceAiPreferFast()` <a id="getondeviceaipreferfast"></a>
- **种类：** `AnimeStorage` 的静态方法
- **返回：** `Future<bool>` —— 仅当 `storage_config.json` 含 `onDeviceAiPreferFast: true` 时为 `true`。
- **副作用：** 读取 `storage_config.json`。
- **备注：** 1.6.0（M3）新增。仅限 Android，且只在 AICore 同时提供两种尺寸的模型时才有意义。

### `static Future<void> setOnDeviceAiPreferFast(bool enabled)` <a id="setondeviceaipreferfast"></a>
- **种类：** `AnimeStorage` 的静态方法
- **副作用：** 写入 `storage_config.json`。
- **备注：** 开启时写入 `onDeviceAiPreferFast: true`，关闭时移除该键。


## 1.6.4 变更

patchExternalMeta 接受按记录 id 索引的可选 expectedWatchUrls。受保护更新合入当前元数据，拒绝来源变化、旧快照或不完整替换。其他元数据更新保留已有目录，手动对应不受影响。

### `static Future<void> _writeData(AnimeData data)` <a id="writedata"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`
- **用途：** 把资料库写入 `anime_data.json` 并通知自动同步、提醒服务和桌面小组件，不经过队列。
- **输入：** `data`。
- **返回：** 无。
- **副作用：** 原子重写 `anime_data.json`；调用 `AutoSyncService.instance.notifySaved()`、`ReminderService.notifyDataChanged()` 与 `HomeWidgetService.notifyDataChanged()`。
- **备注：** 已在 `_dataQueue` 内运行的代码必须调用它，绝不能调用公开的 `save`（它会排在正在运行的操作之后而死锁）。取代旧的 `_atomicWrite`（固定 `.tmp` 名）。

### `static Future<bool> updateRecord(String id, Anime? Function(Anime current) update)` <a id="updaterecord"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`
- **用途：** 用按当前已存记录算出的值替换一条记录。
- **输入：** `id`；`update` 接收已存记录并返回替换值，返回 `null` 表示不写入。
- **返回：** `Future<bool>` — 是否写入了记录。
- **副作用：** 一次排队读取，写入时再一次 `_writeData`。
- **备注：** 读取发生在队列内，所以只套用用户改动字段的页面（编辑表单、详情页的集数切换、`PlaybackProgressService.markWatched`）不会覆盖页面打开后变化的集数状态或外部元数据。id 不存在则不写入；`extraJson` 原样保留。

### `static Future<bool> updateLibrary(List<Anime>? Function(List<Anime> current) update)` <a id="updatelibrary"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`
- **用途：** 在写入队列内，用刚重新读出的副本重写整个资料库。
- **输入：** `update` 接收已存记录的可变副本，返回新列表，或返回 `null` 表示不写入。
- **返回：** `Future<bool>` — 是否写入了资料库。
- **副作用：** 一次排队读取，写入时再一次 `_writeData`。
- **备注：** 保留 `AnimeData.extraJson`。`addOrUpdate`、`addOrUpdateAll`、`patchExternalMeta`、`patchSeasonLabels`、`deleteAnime` 以及 `FileOpenService.applyBundle` / `replaceAnime` / `deleteAnimeByIds` 都建立在它之上，因此都不会丢掉期间保存的记录，也不会丢掉更新版本写入的未知顶层字段（此前的包操作写 `AnimeData(animes: list)`，不带这些字段）。`loadFixingSeasonLabels` 留在队列之外，调用 `patchSeasonLabels`。

### `static Future<void> updateConfig(void Function(Map<String, dynamic> config) change)` <a id="updateconfig"></a>
- **种类：** `AnimeStorage` 的静态方法
- **来源：** `lib/features/anime/services/anime_storage.dart`
- **用途：** 修改 `storage_config.json` 的若干键而不丢失并发修改。
- **输入：** `change` — 同步回调，就地修改刚读出的配置映射。
- **返回：** 无。
- **副作用：** 排队的 `storage_config.json` 读-改-写。
- **备注：** 本文件所有 setter、`setStoragePath`、设置页的 API 与提醒写入、`TrayService` 和 `ReminderService` 都使用它。在其内部要调用 `_writeConfig`，不能调用 `writeConfig`。

## 1.6.7 变更

`anime_data.json` 与 `storage_config.json` 的写入由两个静态 `AtomicWriteQueue` 串行化，临时文件名也改为唯一（`atomicWriteString`），两个重叠的写入者不再共用 `<file>.tmp`。`test/anime_storage_test.dart` 覆盖 20 个并行 `addOrUpdate`、并行 setter、包操作中的 `extraJson`、id 不存在的 `updateRecord`，以及没有遗留临时文件。
