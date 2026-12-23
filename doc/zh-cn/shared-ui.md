# 共享界面基础（`MyApps-UI`）

共享的主题构建、自适应布局原语、导航外壳、设置页通用控件以及个人资料组件统一维护在 `MyApps-UI` Git 子模块中（`packages/myapps_ui`，相对路径 `../MyApps-UI.git`，当前固定于 `v0.1.8`）。该库自身的完整文档位于 `packages/myapps_ui/doc/en-us/`。

## 职责边界与子包划分

`packages/myapps_ui` 提供三个通过 `pubspec.yaml` 路径依赖接入的子包：

- **`myapps_ui`**：Material 3 与 Expressive `ThemeData` 构建器、`MyAppsNavigationShell`（紧凑悬浮胶囊底栏、经典通栏底栏与左／右侧边导航栏，并通过固定内容插槽在窗口缩放和导航栏位置切换时完整保留子页面状态）、`MyAppsPaneBody` 设置双栏容器、自适应横向换行设置选项行，以及在线 API 配置原语。
- **`myapps_adaptive`**：零 Flutter 组件依赖的纯 Dart 窗口形状判定与多列排版算术（`canSplitLayout`、`useNavigationRail`、`columnCapacity`、`listRowCount` 及公共断点常量）。
- **`myapps_profile`**：共享个人资料数据模型（`ProfileData`）、逐字段后写者胜合并（`mergeProfileData`）、后台 isolate EXIF 方向校正与 512 × 512 JPEG 裁剪、`ProfileRepository`、`ProfileAvatar`、`ProfileHeader` 及全屏交互式 `AvatarEditorPage`。

## 应用侧门面与适配器

MyAnime!!!!! 仅保留应用级门面（facade）、领域策略与持久化适配器，不在应用层重复实现共享组件：

- **主题（`lib/app/theme.dart` 与 `lib/app/app.dart`）**：注入深紫色品牌种子色（`0xFF673AB7`），保持 `AppUiStyle` / `NavPlacement` 的序列化键值兼容，并将 `DynamicColorBuilder` 壁纸动态取色严格限制在 Android 12+。
- **自适应布局（`lib/shared/utils/adaptive_layout.dart`）**：重导出 `myapps_adaptive` 公共阈值，并定义 MyAnime 专属最小列宽与分栏宽度（番剧条目、假名表、排行筛选行、剧集网格与统计页并排窗格；见 [`adaptive-layout.md`](adaptive-layout.md)）。
- **导航与设置（`ShellScaffold`、`SettingsPage`）**：管理 `go_router` 路由表、可选假名标签页显隐、`AppSettingsNotifier` 持久化，以及公共＋应用专属 ARB 多语言文案（由 `test/shared_l10n_test.dart` 校验一致性）。
- **个人资料（`lib/features/profile/` 与 `lib/app/data_modules.dart`）**：`ProfileStore` 注入 `AnimeStorage.getAppDir()` 根目录、原子写入器、`ImageService` 文件解析与清理及 `AutoSyncService` 通知；`data_modules.dart` 保持 `profile.json` 为第四个注册模块；`ProfileNotifier` 订阅同步与备份恢复后的重载事件。
- **开源许可署名（`lib/features/settings/views/license_page.dart`）**：明确标注 `MyApps-UI`（`myapps_ui`、`myapps_adaptive`、`myapps_profile`）、源码仓库地址及 GNU GPL v3 协议。

## 更新子模块流程

严禁在应用垫片文件中重新写回共享主题、导航、布局规则或个人资料实现。需要修改 `MyApps-UI` 时：

1. 在 `packages/myapps_ui` 内切到 `main` 分支完成修改与验证（含 `packages/myapps_ui/tool/check_docs.py`）并创建版本标签。
2. 先将共享库的提交与标签同时推送到 `origin` 和 `github` 两个远程仓库。
3. 在本仓库 `packages/myapps_ui` 检出已发布标签，回到根目录运行 `flutter analyze` 与 `flutter test` 验证通过后，再提交子模块指针更新。
