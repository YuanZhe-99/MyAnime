# 架构设计

用户确认启用 [WebDAV](sync.md) 后，`animeWorkspace` 统一承接注册模块读写、图片、备份及传输。应用仍使用原模型解码与校验，按记录保存修订和待发状态。下文的原文件存储规则适用于尚未切换的安装。

本文档说明 **MyAnime!!!!!** 的应用外壳、构建风味、状态管理、本地化（l10n）、仓库目录结构、共享子模块以及跨模块核心架构规则。持久化数据模型与文件格式见 [`data-formats.md`](data-formats.md)，WebDAV 同步流程见 [`sync.md`](sync.md)。

## 应用外壳

- `lib/main.dart` —— 应用启动入口：初始化桌面窗口与系统托盘、每日提醒调度、WebDAV 自动同步、桌面小组件刷新桥接，并在 `full` 构建风味下启动后台资料库更新服务。
- `lib/app/app.dart` —— 根组件 `MyAnimeApp`，在 `DynamicColorBuilder` 内封装 `MaterialApp.router`，统一注入桌面鼠标／触控板拖拽滚动行为、主题配色与多语言代理。
- `lib/app/router.dart` —— 基于 `go_router` 的声明式路由器。`ShellRoute` 在 `ShellScaffold` 内承载主导航标签页：
  - **首页**（`/home`，`home_page.dart`）
  - **管理**（`/manage`，`management_page.dart`）
  - **统计**（`/stats`，`statistics_page.dart`）
  - **假名**（`/kana`，`kana_page.dart`）—— 仅在开启**设置 › 通用 › 假名速查**时显示；关闭时访问 `/kana` 会自动重定向至 `/home`（见 [`features/kana-reference.md`](features/kana-reference.md)）。
  - **设置**（`/settings`，`settings_page.dart`）

  与外壳并列推入的全窗口路由包括：番剧详情（`/anime/detail/:id`）、添加或匹配番剧（`/anime/edit`、`/anime/edit/:id` —— `full` 构建打开统一的 `AnimeMatchPage`，`store` 构建打开 `AnimeEditPage`）、可用更新审核（`/metadata-updates`）、推荐与推荐垃圾箱（`/recommendations`、`/recommendations/trash`）、重复检查（`/duplicate-check`），以及（Windows、macOS 与 Android `full` 构建）下载任务（`/downloads`）和媒体库（`/media-library`，当 `DownloadCapability.isSupported` 为 `false` 时自动重定向至 `/home`）。
- `lib/app/theme.dart` —— Material 3 主题门面（委托 `myapps_ui` 实现），以深紫色 `0xFF673AB7` 为种子色，提供默认的 **Expressive**（更大圆角、按下形变按钮、加重标题字重、紧凑悬浮导航栏）与经典 **Material 3** 两种界面风格，并在 Android 12+ 上支持壁纸动态取色。
- `lib/app/flavor.dart` —— 编译期构建风味判定（`AppFlavor`）。
- `lib/app/data_modules.dart` —— 在 `AnimeStorage` 之上注册所有参与同步与备份的 `DataModule` 的唯一事实来源。

## 构建风味

`lib/app/flavor.dart` 按分发渠道门控功能可见性：

| 构建风味 | Dart 编译宏 | 在线搜索、剧集资源与下载功能 | 分发渠道 |
| --- | --- | --- | --- |
| `full` | `--dart-define=FLAVOR=full`（默认） | 启用（Windows、macOS 与 Android 支持下载；iOS 不包含下载） | GitHub Releases、桌面安装包、直装 APK、侧载 IPA |
| `store` | `--dart-define=FLAVOR=store` | 界面中禁用；打包期剔除原生 `libaria2c.so` | Google Play 与 App Store 商店构建 |

在线番剧检索、剧集资源适配器以及下载与媒体库管理必须对 `store` 构建保持不可达。所有商店构建可达的界面入口均显式检查 `AppFlavor.isFull`（下载功能同时检查 `DownloadCapability.isSupported`）。底层服务如 `AnimeSearchService` 与 `MetadataUpdateService` 自身不绑定风味判断，以便桌面端专用的 `LocalApiServer` 直接复用。详见 [`features/multi-source-search.md`](features/multi-source-search.md) 与 [`features/downloads.md`](features/downloads.md)。

## 状态管理与本地化

- **状态管理**：全仓统一采用 `flutter_riverpod`，常规功能开发不引入 `provider` 或 `bloc`。
- **本地化（`lib/l10n/`）**：支持四种界面语言——英文（`app_en.arb`，权威模板）、简体中文（`app_zh.arb`）、繁体中文（`app_zh_TW.arb`）与日文（`app_ja.arb`），通过 `flutter gen-l10n` 生成代码。

## 仓库目录结构

```text
lib/
  main.dart
  app/                        # MyAnimeApp, AppFlavor, GoRouter, AppTheme, DataModule registry
  features/
    ai/                       # System AI, local llama.cpp & online AI routing, caches, settings UI
    anime/
      models/                 # Anime, AnimeCategory, AnimeEpisode, PlaybackProgress, MetadataUpdate
      services/               # AnimeStorage, AnimeSearchService, MetadataUpdateService, SeriesIndex, playback
      views/                  # Home, Manage, Stats, Detail, Match/Edit, Watch ResourcePicker, native player
    categories/               # Deterministic + optional AI category resolution and CategorizeNowTile
    downloads/                # aria2c lifecycle, desktop installer, SAF/SMB/bookmark bridges, library UI
    kana/                     # Optional hiragana/katakana quick-reference page
    profile/                  # App storage, picker, and Riverpod adapters over myapps_profile
    recommendations/          # Deterministic ranking, AI pitch prompts, sequel fetcher, synced trash & pins
    settings/                 # Settings hub, Backup & Restore, Widget preview/scale, Privacy & License pages
  shared/
    providers/                # Device-local AppSettings & AppSettingsNotifier
    services/                 # WebDAV/Backup/ZIP/AutoSync/Widget facades, Share, Import, Reminders, Tray, API
    utils/                    # Adaptive layout math, JST clock, OpenCC conversion, season ordinals, colors
    views/                    # WebDAVConfigPage
    widgets/                  # ShellScaffold, adaptive tile rows, action sheets, duplicate check, import flow
  l10n/                       # ARB catalogs and generated localizations
packages/
  myapps_data/                # Submodule: WebDAV sync, backup timeline & image reuse, ZIP transfer, auto-sync engines
  myapps_ui/                  # Submodule: Material 3 / Expressive theme, adaptive layout, navigation, profile
  myapps_ai/                  # Submodule: Android AICore / Apple Foundation Models, llama.cpp, online sources
  myapps_widget/              # Submodule: Android & iOS home-screen widget envelope bridge and preview UI
  myapps_resources/           # Submodule: five metadata adapters, candidate merging, Anime Garden resource adapter
  myapps_downloads/           # Submodule: aria2 RPC, HTTP resume, template organizer, .myanime_index.db hub
  flutter_inappwebview_macos/ # Vendored macOS WebView override (Xcode 26.6 protocol availability fix)
  media_kit_libs_windows_video/ # Vendored Windows media_kit override (x64 libmpv + native ARM64 stub)
test/                         # Unit, widget, layout, and WebDAV/backup golden test suites
tool/                         # check_docs.dart, OpenCC generator, icon generators, CI weak-link & aria2 checks
```

各模块职责与核心入口声明的完整索引见 [`functions/INDEX.md`](functions/INDEX.md)。

## 共享子模块与服务门面

`packages/` 下的六个 `MyApps-*` 共享库均作为 Git 子模块嵌入，并在 `.gitmodules` 中使用相对同级路径（`../MyApps-*.git`），从而自动解析到当前克隆所跟踪的远端（`origin` 或 `github`），不在仓库内硬编码主机地址。全新克隆后必须执行 `git clone --recurse-submodules` 或 `git submodule update --init --recursive`。

- **`myapps_data`** 负责 WebDAV 传输协议、`.lock` 生命周期与心跳、同步事务日志、`.sync_base/` 基线快照、通用三方合并引擎、本机备份时间线与图片去重、基于允许列表的 ZIP 导入导出以及自动同步调度器。MyAnime 在 `lib/app/data_modules.dart` 中按固定顺序注册五个数据模块：
  1. `anime_data.json`（核心番剧片库）
  2. `recommendations.json`（同步推荐垃圾箱、钉选、详情页相关推荐与缺失续作资料）
  3. `playback_progress.json`（应用内播放器续播位置）
  4. `profile.json`（同步个人资料名称与圆形头像引用）
  5. `media_sources.json`（可选的无密码 SMB 服务器配置）
- **稳定的应用门面（facade）**：`WebDAVService`、`BackupService`、`ImportExportService`、`AutoSyncService` 与 `HomeWidgetService` 对外保持既有公开接口不变，内部委托给共享包执行。共享行为的改动应在对应子模块仓库内完成并推送双远端打标后，再更新主仓子模块指针。
- UI、AI 与桌面小组件的职责边界详见 [`shared-ui.md`](shared-ui.md)、[`shared-ai.md`](shared-ai.md) 与 [`shared-widget.md`](shared-widget.md)。

## 核心架构规则

- **统一的自适应布局出口**：双栏分栏判定、侧边导航栏阈值与多列容量计算一律通过 `lib/shared/utils/adaptive_layout.dart`（见 [`adaptive-layout.md`](adaptive-layout.md)）。禁止在页面组件内硬编码新的宽度断点；列容量必须基于 `shellContentWidth`（或嵌套窗格内的 `LayoutBuilder`）计算，绝不能直接用原始屏幕宽度。
- **统一的存储根目录间接层**：应用数据文件读写一律通过 `AnimeStorage.getAppDir()` 获取路径，以保证桌面端自定义存储目录迁移与运行一致。体积庞大的设备本地文件（`ai_models/`、`myapps_downloads/`、`<LibraryRoot>/.myanime_index.db`）刻意置于注册数据模块之外，不参与同步与备份。
- **双空格格式化 JSON**：所有落盘 JSON 均使用 `JsonEncoder.withIndent('  ')` 格式化，使未发生内容变更的合并文件与本地保存结果逐字节一致，直接命中 WebDAV 同步的原始字符串相等快速路径。
- **跨设备比较一律使用 UTC 时间戳**：`modifiedAt` 及各同步模块时间戳必须存储为 UTC（`DateTime.now().toUtc()`）。后台缓存刷新（`patchExternalMeta`、`patchSeasonLabels`、剧集资源缓存刷新）必须保留原有的 `modifiedAt`，防止公开缓存写入复活其他设备已删除的记录或制造虚假编辑冲突。
- **JST 放送排期计算与本地提醒时钟分离**：剧集播出日期及 `25:00` 深夜跨日逻辑统一按日本标准时间计算（`lib/shared/utils/jst_time.dart`），而每日提醒触发时刻则按设备本地时区比对（`flutter_timezone`）。
- **向前兼容的未知 JSON 键保留（`extraJson`）**：所有持久化数据模型在解析、编辑、合并与写回时均将当前版本不认识的 JSON 键（以及类型不匹配的值）保存在 `extraJson` 中，确保旧版客户端绝不会意外删掉新版客户端写入的数据字段。
