# MyAnime!!!!! 文档（概念）

**MyAnime!!!!!**（每个面向用户的名称中都有五个感叹号——应用标题、安装包元数据、macOS bundle 名称、iOS 显示名称和窗口标题）是一款隐私优先的动画追番应用。它结合了感知 JST 的日历、季度与系列管理、系列关联、统计与排名、自动分类与推荐（支持可选的系统、本地或在线 AI）、统一的多源动画搜索与后台更新、可插拔分集资源发现（Anime Garden）、支持字幕与同步/便携续播的原生离线播放、第二阶段下载与多媒体库 SMB/NAS 管理（Windows、macOS 和 Android `full` 构建）、每日提醒、Android/iOS 桌面小组件、同步的个人资料、分享/导出流程、WebDAV 同步、本地备份、桌面本地 API 服务器、托盘行为、开机自启，以及可选的假名速查模块（自 1.6.0 起默认关闭）。

- **作者 / 包 id：** `yuanzhe`、`com.yuanzhe.my_anime`
- **许可证：** GPL-3.0
- **平台：** Windows、Android、iOS、macOS（Linux 项目文件存在，部分桌面服务有 Linux 分支，但 Linux 不是主要发布目标；不面向 Web）
- **框架：** Flutter，Dart SDK `^3.11.3`；CI 使用 Flutter `3.44.2`

本树保存**概念**文档——架构、数据格式、算法和实例演练——为需要理解应用*为什么*这样行为的用户和代理而写。逐函数的 API 文档单独位于 [`functions/`](functions/)（索引见 [`functions/INDEX.md`](functions/INDEX.md)），翻译规则在 [`translation-guide.md`](translation-guide.md) 中。

**这些文档是代码的权威描述。** 仓库的 `AGENTS.md` 刻意只保留给代理的指令——工作流、编写规则、行为契约和发布流程——并在这里指向其余一切。代码变更时，这些页面先行更新；当文档与代码不一致时，以代码核实后修正页面。

共享引擎与基础组件位于 `packages/` 下的六个同级 git 子模块中：

- `packages/myapps_data` — 共享 WebDAV 同步、备份和 ZIP 引擎（文档位于 `packages/myapps_data/doc/zh-cn/`）。
- `packages/myapps_ui` — 共享 Material 3 / Expressive 主题、自适应布局、导航外壳与个人资料库（[`shared-ui.md`](shared-ui.md)）。
- `packages/myapps_ai` — 共享系统 / 本地（`llama.cpp`） / 在线 AI 运行时与界面（[`shared-ai.md`](shared-ai.md)）。
- `packages/myapps_widget` — 共享桌面小组件外层封装传输层（[`shared-widget.md`](shared-widget.md)）。
- `packages/myapps_resources` — 与来源解耦的元数据聚合、候选合并、分集资源适配器（Anime Garden）及自动抓取规划（`packages/myapps_resources/README.md`）。
- `packages/myapps_downloads` — 纯 Dart `aria2` JSON-RPC / HTTP(S) 下载管理器、可配置目录整理、手动复制匹配器、随库便携 SQLite 索引 DB（`.myanime_index.db`）及多媒体库中枢（`packages/myapps_downloads/README.md`）。

## 目录

### 核心概念

- [`architecture.md`](architecture.md) — 应用外壳、状态管理、导航、本地化（l10n）、仓库布局、共享子模块，以及整个代码库遵循的核心架构规则。
- [`adaptive-layout.md`](adaptive-layout.md) — 面向手机、折叠屏设备、平板和桌面的全应用分栏、多列与侧边导航栏规则。
- [`data-formats.md`](data-formats.md) — `Anime` 模型的字段、磁盘 JSON 格式，以及完整持久化数据清单（哪些同步、哪些仅设备本地）。
- [`sync.md`](sync.md) — 端到端的 WebDAV 同步算法：加锁、下载、三方合并、冲突处理、重试、心跳、图像同步、自动同步触发，以及全部五个已注册模块（`anime_data.json`、`recommendations.json`、`playback_progress.json`、`profile.json` 及可选 `media_sources.json`）。
- [`backup-restore.md`](backup-restore.md) — 本地备份格式 v2（内容寻址图像 blob、GC、保留）、恢复安全规则，以及 ZIP/Markdown 导入导出。
- [`platform-notes.md`](platform-notes.md) — Windows/macOS/iOS/Android 平台注意事项、第二阶段存储与 `aria2c` 说明，以及桌面本地 API 服务器、托盘和开机自启行为。
- [`on-device-ai.md`](on-device-ai.md) — 端侧 AI 的平台事实（Android AICore、Apple Foundation Models）、策略、代码布局、弱链接和设备检查清单。
- [`shared-ui.md`](shared-ui.md) — MyApps-UI 职责归属（主题、自适应布局、导航外壳、设置组件与共享个人资料）。
- [`shared-ai.md`](shared-ai.md) — MyApps-AI 职责归属（系统 AI、本地 GGUF 模型、在线来源与隐私门控）。
- [`shared-widget.md`](shared-widget.md) — MyApps-Widget 职责归属与外层封装传输。
- [`ci-cd.md`](ci-cd.md) — CI 任务和工作流注意事项、构建/校验命令集、`tool/` 脚本和全新克隆（子模块）步骤。
- [`roadmap.md`](roadmap.md) — MyAnime v2 路线图，涵盖第一阶段（`MyApps-Resources`）、统一匹配/观看以及第二阶段（`MyApps-Downloads`）的交付状态与待办实机检查。
- [`version-history.md`](version-history.md) — 逐版本摘要。在改动一个看起来奇怪的行为前值得先查；多条记录是刻意的安全修复。

### 功能区域

- [`features/anime-tracking.md`](features/anime-tracking.md) — `Anime` 模型和季度归属/跟踪逻辑。
- [`features/series-linking.md`](features/series-linking.md) — 系列关联（1.6.0）：自动把一部作品的各季归为系列、手动整理、系列卡片与 `seriesLink` 字段。
- [`features/categories-and-recommendations.md`](features/categories-and-recommendations.md) — 自动分类（1.6.0）：分类表、类型标签映射、端侧 AI 补全、`categories` 字段与 `ai_insights.json` 缓存；推荐（1.6.0）：基于片库的确定性排序、可选 AI 理由，以及可同步的「不感兴趣」垃圾箱。
- [`features/home-management-statistics.md`](features/home-management-statistics.md) — 主页、管理和统计三个标签（含按系列查看、AI 洞察卡片以及下载任务 / 媒体库入口）。
- [`features/kana-reference.md`](features/kana-reference.md) — 纯 UI 的假名速查模块，自 1.6.0 起默认关闭。
- [`features/profile.md`](features/profile.md) — 同步的个人资料（1.7.0）：名称和头像、出现位置、编辑、头像处理与同步。
- [`features/multi-source-search.md`](features/multi-source-search.md) — 多源动画搜索、去重、模糊匹配、跨源候选合并和风味门控。
- [`features/metadata-auto-update.md`](features/metadata-auto-update.md) — 后台资料刷新与探索队列、可选资源自动抓取、限流退避、网络策略及更新建议审阅。
- [`features/watch-url-lookup.md`](features/watch-url-lookup.md) — 分集播放、映射、原生播放器控件、内嵌/外挂字幕、同步与便携续播及 `ResourcePicker` 观看集成（Anime1.me 已于 1.9.9 移除）。
- [`features/downloads.md`](features/downloads.md) — 第二阶段下载、两阶段整理、Android 内置 / 桌面隔离 `aria2c`、本地/SAF/SMB 多媒体库、随库 `.myanime_index.db` 便携 SQLite DB（自动迁移旧版 `.myanime_index.json`）、后台跨库复制/移动、手动复制自动匹配及无密码 `media_sources.json` 同步。
- [`features/share-and-import.md`](features/share-and-import.md) — 分享/导出流程和 `.myanimeitem` 文件导入/导出。
- [`features/duplicate-detection.md`](features/duplicate-detection.md) — 重复分组和合并逻辑。
- [`features/reminders.md`](features/reminders.md) — 移动/桌面提醒通知调度。
- [`features/home-screen-widgets.md`](features/home-screen-widgets.md) — Android/iOS「接下来」桌面小组件（2×2 与 2×1 横条）：显示什么、快照格式以及原生刷新。

### 算法

- [`algorithms/three-way-merge.md`](algorithms/three-way-merge.md) — 深入探讨支撑 WebDAV 同步的泛型 `mergeRecords<T>` 引擎。

### 实例演练

- [`examples/sync-walkthrough.md`](examples/sync-walkthrough.md) — 一个具体的双设备同步场景，从自动解决到手动冲突解决。
- [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md) — 一个具体的备份/损坏/恢复场景，包括 WebDAV 自动同步交互。

## 相关文档树

- [`functions/INDEX.md`](functions/INDEX.md) — 逐源文件的函数解释层页面（镜像 `lib/` 的 Tier A/B 声明表）。
- [`../en-us/README.md`](../en-us/README.md) — 本文档树的权威英文原文，与中文树按 [`translation-guide.md`](translation-guide.md) 保持 1:1 结构镜像。
