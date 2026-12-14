# 架构

资源匹配和后续下载阶段的计划见 [v2.0.0 路线图](roadmap.md)。

P3 公共资料实现与适配见 [shared-ui.md](shared-ui.md)，格式和模块顺序保持不变。

P2 使用公共导航和实际内容约束，见 [shared-ui.md](shared-ui.md)。

公共主题和布局基础现在由 MyApps-UI 提供；职责划分、接入方式和升级顺序见
[shared-ui.md](shared-ui.md)。

本页描述应用外壳、状态管理方式、导航、本地化和仓库布局，外加 `AGENTS.md` 的"核心架构"一节中跨领域架构规则。数据模型见 [`data-formats.md`](data-formats.md)，构建在此外壳之上的同步子系统见 [`sync.md`](sync.md)。

## 应用外壳

- `lib/main.dart` — 应用入口点。
- `lib/app/app.dart` — 根 `MaterialApp`/`App` 组件接线。
- `lib/app/router.dart` — 基于 `go_router` 的导航。路由器使用一个 `ShellRoute` 包住各导航标签——默认（设置 › 通用 › 导航栏位置，1.7.2）在每个窗口上渲染为底栏：默认 Expressive 界面风格的紧凑悬浮栏（`_ExpressiveNavBar`，1.7.2 重新设计；页面绘制到它之后，并用 `navBarAwarePadding` 留出空间），或 Material 3 风格的经典 `NavigationBar`；同一项设置还可以把它改为侧边 `NavigationRail`（位于左侧或右侧），仅在 600 逻辑像素及以上的窗口，或在每个窗口上，见 [`adaptive-layout.md`](adaptive-layout.md)：
  - 主页（`/home`，`home_page.dart`）
  - 管理（`/manage`，`management_page.dart`）
  - 统计（`/stats`，`statistics_page.dart`）
  - 假名（`/kana`，`kana_page.dart`）——仅当**设置 › 通用 › 五十音速查**开启时出现；自 1.6.0 起默认关闭，关闭时 `/kana` 重定向到 `/home`（见 [`features/kana-reference.md`](features/kana-reference.md)）
  - 设置（`/settings`，`settings_page.dart`）

  非标签路由（动画详情、动画编辑/新增、元数据更新审阅、推荐、重复检查）与外壳路由一起声明，并压栈在它之上（如 `/anime/detail/:id`、`/anime/edit`、`/anime/edit/:id`、`/metadata-updates`、`/recommendations`、`/duplicate-check`）。`/recommendations`（1.6.0）只能从推荐开启时显示的首页应用栏操作进入（见 [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md)）。
- `lib/app/theme.dart` — 视觉体系：Google Material 3（带 `ColorScheme.fromSeed` 的 `ThemeData`），自 1.7.1 起有两种界面风格——原版 Material 3 与默认的 Expressive 近似；Android 12+ 可通过 `dynamic_color` 用壁纸颜色覆盖种子色。
- `lib/app/flavor.dart` — 构建风味逻辑（见下文）。

## 构建风味

风味逻辑位于 `lib/app/flavor.dart`，根据分发渠道控制哪些功能可达：

| 风味 | Dart define | 在线搜索 | 分发渠道 |
| --- | --- | --- | --- |
| `full` | `--dart-define=FLAVOR=full` | 启用 | GitHub Releases、侧载构建、直接 APK、桌面安装包 |
| `store` | `--dart-define=FLAVOR=store` | 在面向商店的 UI 中禁用 | Google Play 和 App Store 构建 |

在线动画搜索必须对商店构建保持隐藏。UI 门控使用 `AppFlavor.isFull`（见 `anime_edit_page.dart`）。`AnimeSearchService` 本身**不**强制风味门控——它是共享工具——因此每个新的商店可达调用方都必须显式门控访问。桌面本地 API 服务器（见 [`platform-notes.md`](platform-notes.md)）可以调用 `AnimeSearchService.searchAll()`，因为它是纯桌面功能，不是商店/移动端表面。搜索源本身见 [`features/multi-source-search.md`](features/multi-source-search.md)。

## 状态管理

状态管理全程使用 `flutter_riverpod`。不使用 Provider 和 Bloc，常规变更不应引入它们。

## 本地化（l10n）

- 支持语言：英语、日语、简体中文、繁体中文。
- ARB 模板是 `lib/l10n/app_en.arb`。
- 生成的本地化文件位于 `lib/l10n/` 下。

## 仓库结构

```text
lib/
  main.dart
  app/
    app.dart
    flavor.dart
    router.dart
    theme.dart
  features/
    ai/                       # on-device AI layer (1.6.0)
      services/
        ai_insights_cache.dart  # ai_insights.json, the per-device AI cache (1.6.0)
        genai_backend.dart
        on_device_ai_service.dart
        output_validation.dart
        prompt_templates.dart   # versioned classification prompt (1.6.0)
      widgets/ai_settings_tiles.dart
    anime/
      models/
        anime.dart
        anime_category.dart     # category taxonomy and genre mapping (1.6.0)
      services/
        anime_search_service.dart
        anime_storage.dart
        series_service.dart     # series grouping and curation (1.6.0)
      views/
        home_page.dart
        management_page.dart
        statistics_page.dart
        quarter_picker_dialog.dart
        anime_detail_page.dart
        anime_edit_page.dart
        anime_search_dialog.dart
        category_widgets.dart   # category chips and editor (1.6.0)
        series_widgets.dart     # series card and manage sheet (1.6.0)
    categories/               # automatic categories (1.6.0)
      services/category_service.dart
      widgets/categorize_now_tile.dart
    downloads/                # device-local Phase 2 downloads, multi-library DBs & synced SMB profiles
      models/
        synced_media_sources.dart
      services/
        android_saf_filesystem.dart
        android_smb_filesystem.dart
        aria2_process_manager.dart
        desktop_smb_connector.dart
        download_capability.dart
        download_config.dart
        download_service.dart
        macos_downloads_bridge.dart
        media_sources_merge.dart
        media_sources_store.dart
      views/
        download_settings_page.dart
        download_tasks_page.dart
        downloads_page.dart
        media_library_page.dart
    kana/views/kana_page.dart
    profile/                  # synced display name and avatar (1.7.0)
      models/profile_data.dart
      services/
        profile_merge.dart
        profile_store.dart
      providers/profile_provider.dart
      views/
        profile_avatar.dart
        profile_header.dart
    recommendations/          # recommendations (1.6.0)
      services/
        recommendation_service.dart  # deterministic ranking
        reason_prompt.dart
        ai_reason_service.dart       # optional on-device AI reasons
      views/recommendations_page.dart
    settings/views/
      backup_page.dart
      license_page.dart
      privacy_policy_page.dart
      settings_page.dart
  shared/
    providers/app_settings.dart
    services/
      auto_sync_service.dart
      backup_service.dart
      duplicate_service.dart
      file_open_service.dart
      home_widget_service.dart  # Android/iOS home-screen widgets (MyApps-Widget facade)
      image_service.dart
      import_export_service.dart
      local_api_server.dart
      reminder_service.dart
      share_service.dart
      sync_merge.dart
      sync_progress.dart
      sync_wake_lock.dart
      tray_service.dart
      webdav_service.dart
    utils/
      chinese_convert.dart
      chinese_convert_data.dart
      jst_time.dart
      season_label.dart       # season ordinals, markers, next label (1.6.0)
      status_colors.dart      # completed/dropped colors from the scheme (1.7.0)
    views/webdav_config_page.dart
    widgets/
      duplicate_check_page.dart
      import_bundle_dialog.dart
  l10n/
```

主要测试（在相关处镜像上述结构）：

- `test/anime_json_test.dart` — 未知 JSON 保留和自动解决的同步合并行为。
- `test/backup_service_test.dart` — 备份格式 v2 blob 去重、引用计数 blob GC、旧内联图像恢复、图像名净化、恢复校验、损坏捆绑检测。
- `test/audit_fixes_test.dart` — 相同内容冲突抑制和前向吸附的剧集播出日期。
- `test/duplicate_service_test.dart` — 重复检测（同 id、同 URL、同标题-季度）、传递性分组和合并语义。
- `test/bundle_import_test.dart` — `.myanimeitem` v1 向后兼容、v2 多动画捆绑格式，以及导出个人数据剥离。
- `test/local_archive_ui_test.dart` — 本地存档小节的渲染、archived 开关、片源下拉框，以及存档枚举标签辅助函数。
- `test/anime_storage_test.dart` — 串行化的写入队列：并行 `addOrUpdate` 与配置 setter、依据新读出的记录的 `updateRecord`、包操作中的 `extraJson`、没有遗留临时文件（1.6.7）。
- `test/local_api_server_test.dart` — 本地 API 的浏览器来源策略（1.6.7）。
- `test/home_events_test.dart` — 首页日历的播出索引与逐日扫描的对照（1.6.7）。
- `test/golden/webdav_golden_test.dart` — 五个请求序列／磁盘格式黄金文件（首次同步、冲突收尾、强制上传、备份 v2 布局、ZIP 条目列表）；共享引擎的完整场景矩阵在 `myapps_data` 中。
- `test/on_device_ai_test.dart` 和 `test/ai_settings_tiles_ui_test.dart` — 用假后端测试端侧 AI 的门、状态映射、
  队列、节奏控制和输出解析，并按平台测试设置中的各行（1.6.0）。
- `test/categories_test.dart` — 分类表与 ARB 完整性、类型标签映射、解析顺序、黄金提示词字符串、指纹、AI 缓存的加载/保存/修剪、
  `categories` 的 JSON 往返（包括 `[]` 和未知 id）、分类器的开关门控，以及分类标签与编辑器组件（1.6.0）。

`tool/` 包含临时脚本（图标生成、搜索源校验、中文转换表生成器），不在发布关键路径上。例外是
`tool/check_weak_link.sh`，iOS 和 macOS 的 CI 任务会运行它（见 [`ci-cd.md`](ci-cd.md)）。

在 `lib/` 之外，仓库在 `packages/` 下带有两个本地 Dart 包，都是 `pubspec.yaml` 中的路径依赖：
`packages/myapps_data`，即下文所述的共享引擎子模块；以及 `packages/myapps_ai/packages/myapps_ai_platform`（1.6.0），一个纳入版本
控制的本地 Flutter 插件，在 iOS 和 macOS 上桥接 Apple 的 Foundation Models 框架。Android 上的对应部分是
`packages/myapps_ai/packages/myapps_ai_platform/android/src/main/kotlin/com/yuanzhe/myapps_ai/GenAiChannel.kt`。见 [`on-device-ai.md`](on-device-ai.md) 和
[`platform-notes.md`](platform-notes.md)。

## 共享包（`myapps_data`）

WebDAV 同步引擎、备份引擎、ZIP 传输引擎和自动同步调度器**不在此仓库**。它们位于共享的 `myapps_data` 包中，作为 git 子模块嵌入在 `packages/myapps_data`，并作为 pub 路径依赖被消费。MyAnime、MyDay 和 MyDevice 都使用它，这正是它们的线上格式、备份格式和锁语义保持互通的原因。

- **留在这里的内容：** 所有模型、`AnimeStorage`、`mergeAnimeData` 包装器、Markdown 导出，以及每个页面。
- **移走的内容：** 传输、锁生命周期、合并流水线、`.sync_base` 快照、图像同步、备份捆绑与 blob 存储、ZIP 允许列表和同步调度。
- **接缝：** [`functions/app/data_modules.md`](functions/app/data_modules.md) 声明了基于 `AnimeStorage` 的 `StorageAdapter`，以及依次描述 `anime_data.json`、（自 1.6.2 起）`recommendations.json`、（自 1.6.5 起）`playback_progress.json` 和（自 1.7.0 起）`profile.json` 的 `DataModule`（共四个模块）。它是数据文件名和备份模块键的唯一真实来源。
- **门面：** `WebDAVService`、`BackupService`、`ImportExportService` 和 `AutoSyncService` 保留它们此前的公共 API 并委托给该包。它们的形态被刻意冻结，使调用点和测试继续工作；行为变更属于该包。

`.gitmodules` 使用相对 URL `../MyApps-DATA.git`，因此它按克隆所跟踪的远程解析——Gitea 克隆从 Gitea 拉取，GitHub 克隆从 GitHub 拉取，而且任何主机名都不会被提交。全新克隆需要 `git clone --recurse-submodules` 或 `git submodule update --init`。

## 核心架构规则

这些规则适用于整个代码库，在阅读任何单个功能区域之前值得先内化：

- **状态管理：** `flutter_riverpod`；常规变更不用 Provider 或 Bloc。
- **导航：** `go_router`，带 `ShellRoute` 和上面列出的四个或五个标签。
- **视觉体系：** Google Material 3——由单个种子色（`AppTheme.seedColor`）经 `ColorScheme.fromSeed` 生成，自 1.7.1 起有两种界面风格（原版 Material 3，或默认的 **Expressive**——主题层面的近似，有更圆的形状、更粗的标题和紧凑悬浮导航栏；两者配色相同），仅在 Android 12+ 上额外使用 `dynamic_color` 壁纸取色（自 1.7.0 起；`flex_color_scheme` 已移除）。见 [`functions/app/theme.md`](functions/app/theme.md)。
- **响应式布局：** 一条共享规则决定界面何时可以拆成分栏或多列，以及列表分成几列；另有一条只看宽度的规则
  判定窗口是否宽到可以把导航放在侧边。两者都位于 `shared/utils/adaptive_layout.dart`，推导见
  [`adaptive-layout.md`](adaptive-layout.md)。**不要新增内联的宽度断点**——截至 1.5.4，`lib/` 中一个
  也不剩了。容量请对 `shellContentWidth` 测量而非原始屏幕宽度，因为侧边导航栏并不归页面支配。
- **文件 I/O：** 应通过 `AnimeStorage.getAppDir()`，使自定义存储路径（见 [`data-formats.md`](data-formats.md) 中的 `storage_config.json`）一致工作。
- **JSON 格式化：** 所有写入磁盘的数据都用 `JsonEncoder.withIndent('  ')` 美化打印——这对同步很重要，因为它让未变化的文件命中原始相等快速路径（见 [`sync.md`](sync.md)）。
- **时间戳：** 动画模型的时间戳使用 UTC，通常为 `DateTime.now().toUtc()`。本地时间的 `modifiedAt` 值会破坏同步冲突检测，因为三方合并要跨不同时区的设备比较 `modifiedAt`。
- **日历/播出逻辑：** 通过 `shared/utils/jst_time.dart` 感知 JST。相比之下，提醒时间比较使用本地系统时间，不是 JST——见 [`features/reminders.md`](features/reminders.md)。
- **未知 JSON 字段：** 通过 `extraJson` 模式保留（见 [`data-formats.md`](data-formats.md)），使旧版应用在常规保存、导入或同步合并中不会删除新字段。


## 分集播放（1.6.4）

完整版观看入口共用分集对应页与播放器页。映射为纯计算并绑定来源，媒体凭据仅存于会话。Windows 媒体库本地补丁在 ARM64 上禁用 x64 二进制，改用 WebView 播放。Anime1.me 站点在 1.9.9 停止运营后已移除，通用的分集映射层、原生播放器、控件与同步播放进度均予以保留，供后续来源使用。

自 1.6.5 起，原生路由在 media_kit 的视频之上绘制应用自己的控件（`anime_player_controls.dart`），并通过 `PlaybackProgressService` 把同步的续播位置记录到 `playback_progress.json`，即第三个已注册的数据模块。播放超过一集的 95% 即标记为已看。分集对应页在折叠屏和宽窗口上遵循共享的分栏规则。

AI 来源路由与 WebDAV 设备确认：见 [shared-ai.md](shared-ai.md) 与 [sync.md](sync.md)。

桌面小组件传输（MyApps-Widget，1.9.5）：见 [shared-widget.md](shared-widget.md)。

## Anime Garden · 2.0.0

full 版从番剧详情打开 Anime Garden，按 Bangumi ID、别名及季度查找。多来源选择页独立于原单链接播放器。确认绑定、编号偏移、来源偏好及限量缓存存入每条番剧可选的 `resource:animeGarden` 扩展字段，沿用番剧记录级冲突提示、WebDAV、备份与 ZIP。缓存仅保留第一页的资源元数据，一小时后标记过期并按需刷新。store 版保留数据，禁用入口与请求。

每个来源实现 `ResourceAdapter` 并在 `resourceSources` 注册工厂。来源自行负责传输、认证、候选匹配、分页和链接校验。绑定与缓存按 `resource:<来源键>` 分开保存。

## 2.0.1 · Auto Fetch

MyApps-Resources 统一管理五个番剧资料适配器、标题匹配和自动任务排序。MyAnime 负责网络策略、数据转换、确认界面和写入。自动任务在前台按缺失字段和等待时间排序，单部番剧至少间隔 30 分钟，滚动 15 分钟最多 12 项、24 小时最多 48 项。次数按任务计算，每项可能访问多个来源。资料刷新、补缺搜索和资源查询分别计时。强制扫描绕过自动预算、时效和退避，保留请求间隔及用户确认。资源自动更新默认关闭，开启后沿用联网策略。只写缓存时保留番剧修改时间。
