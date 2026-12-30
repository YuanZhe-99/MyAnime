# 函数索引

每个模块或包占一行，列出其核心职责与建议首先阅读的入口类型及函数。`lib/` 与 `tool/` 中所有非平凡声明均在源码上方配有结构化的 Function Explanation Layer `///` 文档注释（`Purpose:`、`Inputs:`、`Returns:`、`Side effects:` 与 `Notes:`）。

| 模块 | 职责 | 入口声明 |
|---|---|---|
| `lib/main.dart` | 应用启动入口：桌面窗口与系统托盘初始化、提醒调度、自动同步、桌面小组件桥接，以及 `full` 构建风味下的后台更新服务启动 | `main` |
| `lib/app` | 根组件 `MaterialApp.router`、`full`/`store` 构建风味门控、`go_router` 外壳与路由、Material 3 / Expressive 主题门面、模块注册与记录转换 | `MyAnimeApp`, `AppFlavor`, `kanaRouteRedirect`, `AppTheme`, `AnimeStorageAdapter`, `buildAnimeModule`, `animeReplicaMigration`, `animeWorkspace` |
| `lib/features/anime/models` | 核心 `Anime` 领域模型、JST 排期与季度计算、外部元数据与关联关系、本地存档、23 类分类表、分集目录与映射、播放进度及元数据更新建议类型 | `Anime`, `AnimeData`, `AnimeType`, `AnimeRating`, `AnimeExternalMeta`, `AnimeCategory`, `PlaybackProgressData`, `MetadataUpdateEntry` |
| `lib/features/anime/services` | 串行化原子存储中枢 `AnimeStorage`、多源检索 `AnimeSearchService`、WebDAV 预览期间暂停后台更新、`SeriesIndex` 系列分组、资源自动刷新、播放进度同步及统计洞察事实构建 | `AnimeStorage`, `AnimeSearchService`, `MetadataUpdateService.pauseForPreview`, `SeriesIndex`, `SeriesEditor`, `PlaybackProgressService`, `groupForSeriesView`, `buildStatsSummaryInsightFacts` |
| `lib/features/anime/views` | 首页日历、管理页季度／系列浏览、统计与排行视图、番剧详情页、统一匹配页 `AnimeMatchPage` 与编辑页 `AnimeEditPage`、观看页 `ResourcePicker` 及原生 `media_kit` 播放器与控件 | `HomePage`, `homeCalendarHeader`, `ManagementPage`, `StatisticsPage`, `AnimeDetailPage`, `AnimeMatchPage`, `AnimeEditPage`, `ResourcePicker`, `openAnimeWatch`, `AnimePlayerPage`, `MediaKitAnimePlayer`, `AnimePlayerControls` |
| `lib/features/categories` | 确定性优先的三级分类解析（`user` → `mapped` → `ai`）、前台会话涓流分类器及设置页手动「立即分类」条目 | `resolveCategories`, `CategoryClassifier`, `CategorizeNowTile` |
| `lib/features/recommendations` | 基于口味画像与制作公司偏好的片库确定性排序、缺失续作封面／简介拉取、可选 AI 推荐理由提示词，以及无冲突同步的推荐垃圾箱、钉选与相关推荐列表 | `RecommendationService`, `RecommendationStore`, `mergeRecommendations`, `SequelInfoService`, `RecommendationsPage`, `RecommendationTrashPage`, `RelatedRecommendationsCard` |
| `lib/features/ai` | 系统 AI（`GenAiBackend`）、本地 `llama.cpp` GGUF 模型与在线 AI 来源路由、单飞优先级队列、设备本地分类／统计洞察缓存及 AI 设置控件 | `OnDeviceAiService`, `MethodChannelGenAiBackend`, `createAiSourceRouter`, `AiInsightsCache`, `AiInsightStore`, `AiSettingsTiles`, `AiInsightCard` |
| `lib/features/downloads` | 平台下载与多媒体库集成（Windows、macOS、Android `full` 构建风味）：托管／应用私有 `aria2c`、Android SAF 与 SMB2/3 桥接、macOS 书签、后台库间传输及 `media_sources.json` 同步 | `MyAnimeDownloadService`, `DownloadCapability`, `Aria2ProcessManager`, `DesktopAria2Installer`, `AndroidSafFilesystem`, `AndroidSmbFilesystem`, `MacOsDownloadsBridge`, `MediaLibraryPage`, `DownloadTasksPage`, `DownloadSettingsPage` |
| `lib/features/profile` | 建立在 `myapps_profile` 之上的应用存储、图片选择与 Riverpod 适配器，负责同步名称、圆形头像与全屏交互式头像编辑器 | `ProfileStore`, `ProfileNotifier`, `ProfileHeader`, `ProfileAvatar`, `showAvatarEditor` |
| `lib/features/kana` | 可选的纯前端平假名／片假名五十音、浊音、拗音与发音规则速查页面 | `KanaPage` |
| `lib/features/settings` | 支持双栏分栏的设置主页、带自动同步安全编排的备份与恢复页、逐组件字号与实时预览的桌面小组件设置页、隐私政策页及 GPL-3.0 开源许可页 | `SettingsPage`, `BackupPage`, `HomeWidgetSettingsPage`, `HomeWidgetPreview`, `PrivacyPolicyPage`, `LicensePage` |
| `lib/shared/providers` | 基于 `AnimeStorage` 持久化的设备本地 `AppSettings` 状态与 `AppSettingsNotifier` | `AppSettings`, `AppSettingsNotifier` |
| `lib/shared/services` | 共享引擎门面（`WebDAVService`、`BackupService`、`ImportExportService`、`AutoSyncService`、`HomeWidgetService`）、`.myanimeitem` 与 PNG 分享卡导出、重复项合并、每日提醒、桌面托盘与 Shelf 本地 HTTP API | `WebDAVService`, `AutoSyncService`, `BackupService`, `ImportExportService`, `HomeWidgetService`, `ShareService`, `FileOpenService`, `DuplicateService`, `ReminderService`, `LocalApiServer`, `TrayService` |
| `lib/shared/utils` | 形状感知自适应分栏与列容量计算、JST 时间工具、日历尺寸计算、OpenCC 繁简转换、季标签序号解析、播放时钟格式化及跟随主题协调的状态颜色 | `canSplitLayout`, `useNavigationRail`, `listColumnCount`, `navBarAwarePadding`, `dataSettingsMaxWidth`, `useDetailTwoPane`, `JstTime`, `ChineseConvert`, `seasonOrdinal`, `StatusColors` |
| `lib/shared/views` | WebDAV 连接配置、分步检查与预览重试、设备级隐私确认、待同步修改与重试时间、实时同步进度、强制上传／下载确认和手动冲突审阅 | `WebDAVConfigPage`, `MyAppsReplicaPanel`, `ReplicaErrorLabels`, `ReplicaSetupLabels` |
| `lib/shared/widgets` | `ShellScaffold` 导航外壳（Expressive 紧凑悬浮栏、Material 3 底栏、侧边导航栏）、虚拟化多列行构建器、长按操作面板、删除确认、重复检查页与合集导入流程 | `ShellScaffold`, `adaptiveTileRow`, `adaptiveTileRows`, `showAnimeActionsSheet`, `confirmDelete`, `DuplicateCheckPage`, `showImportBundleFlow` |
| `lib/l10n` | 四语言 ARB 本地化资源目录（`app_en.arb`、`app_zh.arb`、`app_zh_TW.arb`、`app_ja.arb`）及生成的 Flutter `AppLocalizations` | `AppLocalizations` |
| `packages/myapps_data` | WebDAV 锁、心跳和事务日志、v2 备份包、增量恢复点、ZIP 传输、自动同步、状态和端点隐私提醒 | `SyncEngine`, `BackupEngine`, `ModuleTimeline`, `MyAppsBackupTimeline`, `ZipTransfer`, `AutoSyncScheduler`, `MyAppsWebDavStatus` |
| `packages/myapps_ui` | 共享 Git 子模块：Material 3 与 Expressive 主题构建器（`myapps_ui`）、纯 Dart 自适应布局原语（`myapps_adaptive`）及同步个人资料／头像组件（`myapps_profile`） | `MyAppsNavigationShell`, `MyAppsPaneBody`, `ProfileRepository` |
| `packages/myapps_ai` | 共享 Git 子模块：Android AICore 与 Apple Foundation Models 原生插件 `myapps_ai_platform`、`llama.cpp` GGUF 本地推理运行时、31 模板在线来源管理器及统一 AI 设置界面 | `MyAppsAiSettingsPage`, `OnlineSourceManager` |
| `packages/myapps_widget` | 共享 Git 子模块：Android 与 iOS 桌面小组件外层封装传输桥接（`com.yuanzhe.myapps_widget/bridge`）、已放置尺寸查询、待处理动作队列及预览界面容器 | `MyAppsWidgetBridge`, `WidgetPreviewSurface` |
| `packages/myapps_resources` | 共享 Git 子模块：五大番剧资料库元数据适配器、跨源同番合并 `MetadataClient.mergeResults`、`FetchPlanner` 调度规划器及可插拔剧集 `ResourceAdapter`（Anime Garden、中文括号字幕组解析、BEP-9 磁力链接） | `MetadataClient`, `ResourceAdapter`, `FetchPlanner` |
| `packages/myapps_downloads` | 共享 Git 子模块：`aria2` JSON-RPC 2.0 与纯 Dart HTTP(S) 断点续传 `DownloadManager`、两阶段目录模板整理器、外部文件匹配器、带 `.myanime_index.lock` 自动回收的随库 SQLite `.myanime_index.db` 及 `MediaLibraryHub` | `DownloadManager`, `MediaLibraryHub`, `LibraryIndexDb`, `matchLocalMediaFiles` |
| `packages/flutter_inappwebview_macos` | 本地维护的 macOS WebView 覆盖包，合入上游 PR #2870 协议可用性补丁以兼容 Xcode 26.6 并保持 macOS 13.0 最低部署目标 | `MacOSInAppWebViewPlatform` |
| `packages/media_kit_libs_windows_video` | 本地维护的 Windows `media_kit` 覆盖包，在 x64 上保留上游 `libmpv` 二进制，在原生 Windows ARM64 上编译无库注册桩 | `MediaKitLibsWindowsVideo` |
| `tool` | 双语文档镜像与链接校验脚本、OpenCC 繁简字典表生成器、iOS／Windows 图标生成脚本、Apple `FoundationModels` 弱链接检查脚本及 Android 16 KB `libaria2c.so` 编译与 APK/AAB 风味校验脚本 | `check_docs.dart`, `gen_chinese_convert.dart`, `check_weak_link.sh`, `build_android_aria2.sh`, `check_full_has_aria2.sh`, `check_store_no_aria2.sh` |
