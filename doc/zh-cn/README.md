# MyAnime!!!!! 文档

**MyAnime!!!!!**（所有面向用户的应用名称、安装包元数据与窗口标题均包含五个感叹号）是一款注重隐私的跨平台追番管理、视频播放与多媒体库应用，基于 Flutter 构建，支持 **Windows、macOS、Android 与 iOS**。

`doc/en-us/` 是权威英文技术与用户规范，`doc/zh-cn/` 是其 1:1 结构对应的简体中文镜像，由 `dart run tool/check_docs.dart` 自动校验一致性。

## 指南与参考目录

| 文档 | 受众 | 涵盖内容 |
|---|---|---|
| [user-guide.md](user-guide.md) | 用户 | 安装指南、`full` 与 `store` 构建差异、添加与匹配番剧、JST 日历、观看与播放、`aria2c` 下载与 SMB/NAS 媒体库、AI 配置、WebDAV 同步、备份与本地 HTTP API |
| [architecture.md](architecture.md) | 开发者 | 应用外壳、路由、构建风味、Riverpod 状态管理、本地化（l10n）、仓库结构、共享子模块与跨模块核心规则 |
| [functions/INDEX.md](functions/INDEX.md) | 开发者 | `lib/`、`packages/` 与 `tool/` 各模块的职责目录与核心入口声明 |
| [adaptive-layout.md](adaptive-layout.md) | 开发者 | 形状感知分栏门控（`600 × 480`、宽高比 `0.82`）、折叠屏与平板行为、自适应列容量、导航栏位置与 Expressive 悬浮底栏避让 |
| [data-formats.md](data-formats.md) | 开发者 | `Anime` 数据模型、`extraJson` 未知键保留、UTC 与 JSON 规范、持久化数据完整清单（同步数据与设备本地数据）及 `.myanimeitem` 格式 |
| [sync.md](sync.md) | 用户与开发者 | WebDAV 10 步同步流程、`.lock` 租约与 20 秒心跳、逐记录三方合并、手动冲突解决、图片增量同步、隐私提醒确认及五个注册数据模块 |
| [backup-restore.md](backup-restore.md) | 用户与开发者 | 备份格式 v2（`backups/blobs/` SHA-256 去重与引用计数垃圾回收）、损坏包防护、恢复时禁用 WebDAV 自动同步的安全契约、ZIP 与 Markdown 导出导入 |
| [platform-notes.md](platform-notes.md) | 用户与开发者 | Windows、macOS、iOS 与 Android 的系统集成机制、工具链约束、播放器与下载后端、桌面本地 HTTP API、系统托盘与开机自启及当前平台限制 |
| [on-device-ai.md](on-device-ai.md) | 用户与开发者 | AI 隐私门控、单飞优先级队列、Android ML Kit GenAI（AICore）、Apple Foundation Models 与弱链接、统计页洞察卡片及真机检查清单 |
| [shared-ui.md](shared-ui.md) | 开发者 | `MyApps-UI` 集成：Material 3 与 Expressive 主题、自适应布局原语、导航外壳、设置控件与 `myapps_profile` 适配器 |
| [shared-ai.md](shared-ai.md) | 开发者 | `MyApps-AI` 集成：系统 AI 通道、本地 `llama.cpp` GGUF 模型管理、在线 AI 来源与设备本地 `SecretStore` |
| [shared-widget.md](shared-widget.md) | 开发者 | `MyApps-Widget` 集成：外层封装传输、桥接通道、预览控件、旧版快照回退读取与原生小组件渲染端 |
| [ci-cd.md](ci-cd.md) | 开发者与维护者 | GitHub Actions 发布流水线、子模块递归检出、本地构建与验证命令及 `tool/` 脚本说明 |
| [features/anime-tracking.md](features/anime-tracking.md) | 用户与开发者 | 季度（cour）排期定位、JST 播出日期与 `25:00` 深夜跨日规则、观看状态派生、个人评分与外部评分分离、本地存档及详情／编辑双栏布局 |
| [features/home-management-statistics.md](features/home-management-statistics.md) | 用户与开发者 | 首页日历、管理页按季度与按系列视图、自适应视图筛选栏、统计页趋势图、个人与外部资料库排行视图及列表行操作 |
| [features/series-linking.md](features/series-linking.md) | 用户与开发者 | 多季自动归入（资料库关联关系、同标题异季、归一化基础标题键）、默认季标签自动修正、手动系列整理与缺失续作提示 |
| [features/categories-and-recommendations.md](features/categories-and-recommendations.md) | 用户与开发者 | 23 类固定分类表、用户／类型标签／AI 三级解析、确定性片库推荐、AI 推荐理由、钉选、缺失续作卡片、同步推荐垃圾箱与详情页相关推荐 |
| [features/multi-source-search.md](features/multi-source-search.md) | 开发者 | 五大元数据数据源、两阶段跨语言检索、`acgsecrets.hk` 季度缓存、相关度打分、按 URL 刷新与 `AppFlavor.isFull` 风味门控 |
| [features/metadata-auto-update.md](features/metadata-auto-update.md) | 开发者 | 前后台刷新与探索队列、`modifiedAt` 时间戳保留规则、置信度阈值、速率限制与退避、连接类型网络策略及手动检查 |
| [features/watch-url-lookup.md](features/watch-url-lookup.md) | 用户与开发者 | 统一观看页（`ResourcePicker`）、Anime Garden 资源筛选与多页缓存、自定义 `media_kit` 播放控件、内嵌与外挂字幕及同步＋便携播放进度 |
| [features/downloads.md](features/downloads.md) | 用户与开发者 | 两阶段私有暂存与目录模板、Android 内嵌／桌面应用私有 `aria2c`、HTTP(S) 断点续传、本地／SAF／SMB 多媒体库 `.myanime_index.db`、`.myanime_index.lock` 自动回收、后台库间传输与 `media_sources.json` |
| [features/profile.md](features/profile.md) | 用户与开发者 | 同步个人资料（名称与圆形头像）、后台 isolate EXIF 图像处理、全屏交互式头像编辑器与无冲突逐字段合并 |
| [features/home-screen-widgets.md](features/home-screen-widgets.md) | 用户与开发者 | Android RemoteViews 与 iOS WidgetKit「待看」桌面小组件（2×2 与 2×1／锁屏横条）、独立小组件字号与实时预览及 8 天离线前瞻外层封装 |
| [features/share-and-import.md](features/share-and-import.md) | 用户与开发者 | 单番与统计／排行多页 PNG 分享图、`.myanimeitem` v1/v2 导出与个人数据剥离、TXT 导出及文件导入冲突合并 |
| [features/duplicate-detection.md](features/duplicate-detection.md) | 开发者 | 基于并查集的传递性重复检测分组，以及逐字段与整子记录合并优先级 |
| [features/reminders.md](features/reminders.md) | 开发者 | 移动端基于 IANA 时区的 7 天按内容通知调度与桌面端 60 秒周期检查 |
| [features/kana-reference.md](features/kana-reference.md) | 用户与开发者 | 可选的纯前端平假名／片假名五十音、浊音、拗音与发音规则速查标签页 |
| [algorithms/three-way-merge.md](algorithms/three-way-merge.md) | 开发者 | 通用 `mergeRecords<T>` 三方合并算法、基于基线缺席的删除语义、同内容冲突抑制与 `mergeAnimeData` 未知键保留 |
| [examples/sync-walkthrough.md](examples/sync-walkthrough.md) | 开发者 | 双设备 WebDAV 同步端到端推演：单侧编辑自动合并与双侧冲突手动提交 |
| [examples/backup-restore-walkthrough.md](examples/backup-restore-walkthrough.md) | 开发者 | 备份格式 v2 去重、损坏备份包 GC 保护及恢复时暂停 WebDAV 自动同步的完整推演 |
| [translation-guide.md](translation-guide.md) | 贡献者 | `doc/en-us/` 与 `doc/zh-cn/` 的结构对齐规范、行文准则及跨项目与 MyAnime 专属中英术语表 |
| [version-history.md](version-history.md) | 用户与开发者 | 按版本顺序排列的更新日志与历史设计背景 |

## 工具链与共享子模块版本

| 组件 | 版本 | 权威来源 |
|---|---|---|
| Dart SDK / CI Flutter | `^3.11.3` / `3.44.2` | `pubspec.yaml` / `.github/workflows/build.yml` |
| `myapps_data` | `v1.2.0` | `packages/myapps_data` 子模块 |
| `myapps_ui`（`myapps_ui`、`myapps_adaptive`、`myapps_profile`） | `v0.1.8` | `packages/myapps_ui` 子模块 |
| `myapps_ai`（系统 AI、`llama.cpp`、在线来源） | `v0.6.5` | `packages/myapps_ai` 子模块 |
| `myapps_widget`（`myapps_widget`、`myapps_widget_ui`） | `v0.2.0` | `packages/myapps_widget` 子模块 |
| `myapps_resources`（元数据与剧集资源适配器） | `v1.1.1` | `packages/myapps_resources` 子模块 |
| `myapps_downloads`（`aria2` RPC、HTTP 续传、`.myanime_index.db` 中枢） | `v1.2.3` | `packages/myapps_downloads` 子模块 |
| Android 内嵌 `aria2` / OpenSSL / zlib（`full` 构建风味） | `1.37.0` / `3.5.10` / `1.3.1` | `tool/build_android_aria2.sh` |
