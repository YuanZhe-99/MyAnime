# 平台说明

本文档客观说明 **Windows、macOS、iOS 与 Android** 四大支持平台的操作系统集成机制、编译工具链约束、桌面后台服务以及当前已知限制。`full` 与 `store` 构建风味划分见 [`architecture.md`](architecture.md)，发布打包命令见 [`ci-cd.md`](ci-cd.md)。

## Windows

- **安装包与双架构支持**：`installer.iss` 通过单份 Inno Setup 脚本（输出至 `build/installer/`）同时构建原生 **x64**（`iscc installer.iss`）与 **ARM64**（`iscc /DARM64 installer.iss`）安装程序，自动创建开始菜单快捷方式并写入 `.myanimeitem` 注册表文件关联（`MyAnimeItem` → `my_anime.exe "%1"`）。应用图标位于 `windows/runner/resources/app_icon.ico`。
- **MSVC 编译宏与 ARM64 引擎**：在 WinRT 插件头文件仍引用 `<experimental/coroutine>` 期间，Windows 编译需设置 `CL=/D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS`（本地若因上次中断导致 PDB 锁死可附加 `/FS`）。在 Windows ARM64 主机上构建时，须通过 Git 检出对应版本的 Flutter stable 标签（而非使用 x64 压缩包），以便拉取原生 `windows-arm64` 引擎产物。
- **视频播放（`media_kit` 与 WebView2）**：应用内原生播放基于 `media_kit`（`1.2.6`）／`media_kit_video`（`2.0.1`）配合自定义 `AnimePlayerControls`，网页回退使用 `flutter_inappwebview`（`6.2.0-beta.3`，编译期需 NuGet，运行期需 Edge WebView2）。由于上游 `media_kit_libs_windows_video`（`1.0.11`）仅分发 x64 `libmpv`/ANGLE 动态库，本地覆盖包 `packages/media_kit_libs_windows_video` 在 x64 上保留上游二进制，在 **Windows ARM64** 上则编译干净的无库注册桩（绝不向 ARM64 安装包混入 x64 DLL）：Windows ARM64 在线页面使用 WebView2，本地与 SMB 视频条目直接调用系统默认媒体播放器打开。
- **下载与存储（`full` 构建风味）**：本地目录使用原生目录选择器，SMB 共享通过带认证的 UNC 路径（`SmbConnector`）访问。`Aria2ProcessManager` 自动探测应用私有目录 `<ApplicationSupportDirectory>/myapps_downloads/bin/`、WinGet、Scoop、Chocolatey 或 `PATH` 中的 `aria2c.exe`；`DownloadSettingsPage` 同时提供经 SHA-256 校验的一键应用私有安装（`DesktopAria2Installer`，拉取 `motrixapp/aria2` 原生 x64／ARM64 独立二进制，不改动系统 `PATH` 或注册表）与 `winget install aria2.aria2` 快捷安装。

## macOS

- **应用包与 App Sandbox**：应用包名称为 `MyAnime!!!!!`（`macos/Runner/Configs/AppInfo.xcconfig`），最低部署目标为 **macOS 13.0**。`DebugProfile.entitlements` 与 `Release.entitlements` 均声明 `com.apple.security.network.client`、`com.apple.security.files.user-selected.read-write` 与 `com.apple.security.bookmarks.app-scope`。`.myanimeitem` 在 `Info.plist` 中注册 UTI `com.yuanzhe.my-anime.myanimeitem`。
- **WebView 覆盖包**：`packages/flutter_inappwebview_macos` 基于 `1.2.0-beta.3` 合入上游 PR [#2870](https://github.com/pichillilorenzo/flutter_inappwebview/pull/2870)（`8db1d528a2dc467112ec5e1a5233172f3dd828b4`），修复 Xcode 26.6 下 `@available(macOS 10.15, *)` 协议一致性编译错误，同时保持 macOS 13.0 最低部署版本不变。
- **下载与 SMB（`full` 构建风味）**：`AppDelegate.swift`（`com.yuanzhe.my_anime/downloads_macos`）负责跨重启持久化与恢复安全作用域目录书签、经 `NetFS` 挂载 SMB 共享以及在访达（Finder）中定位文件。`DownloadSettingsPage` 提供向沙盒容器内（`<ApplicationSupportDirectory>/myapps_downloads/bin/aria2c`）一键安装 ad-hoc 签名独立 `arm64`/`x64` `aria2c` 的功能及 `brew install aria2` 指引。
- **系统 AI**：与 iOS 共用 `myapps_ai_platform` Darwin 桥接与 `FoundationModels` 弱链接契约（`@available(macOS 26.0, *)`，由 CI `tool/check_weak_link.sh` 强制校验）。

## iOS

- **应用包、图标与最低版本**：`CFBundleDisplayName` 为 `MyAnime!!!!!`，最低部署目标 **iOS 13.0**。应用图标使用带边距的默认、深色与着色三套源图（`assets/icon/app_icon_ios*.png`，由 `tool/generate_ios_icons.dart` 与 `flutter_launcher_icons` 生成），`.myanimeitem` 共用 macOS 的 UTI 声明。签名版 App Store IPA 需在 CI 外配置 Apple 签名证书与描述文件；CI 自动打包无签名的 `full` 侧载包 `MyAnime_sideload.ipa`。
- **主屏与锁屏桌面小组件**：`UpNextWidget` WidgetKit 扩展目标（`ios/UpNextWidget/`，Bundle ID `com.yuanzhe.myAnime.UpNextWidget`，部署目标 **iOS 14.0**，嵌入阶段置于 *Thin Binary* 之前）与 `Runner` 共享 App Group `group.com.yuanzhe.myAnime`（`Runner` 弱链接 `WidgetKit` 以保持 iOS 13 启动兼容）。`myapps_widget` 负责向该 App Group `UserDefaults` 写入外层封装并刷新 `MyAnimeUpNextWidget` 时间线（见 [`shared-widget.md`](shared-widget.md) 与 [`features/home-screen-widgets.md`](features/home-screen-widgets.md)）。
- **系统 AI（`FoundationModels`）**：由 `packages/myapps_ai/packages/myapps_ai_platform/`（`sharedDarwinSource: true`，通道 `com.yuanzhe.myapps_ai/genai`）桥接，所有调用置于 `#if canImport(FoundationModels)` 与 `@available(iOS 26.0, macOS 26.0, *)` 保护之下并采用弱链接（CI 通过 `tool/check_weak_link.sh` 验证 `LC_LOAD_WEAK_DYLIB`，确保在 iOS 18 及更早系统上正常启动）。刻意不声明 Apple Private Cloud Compute 权限。
- **下载能力范围**：iOS 端不启用下载与多媒体库管理（`DownloadCapability.isSupported == false`）；追番日历、WebDAV 同步、备份、桌面小组件、AI 以及 `full` 侧载版的在线搜索与剧集资源浏览均完整支持。

## Android

- **工具链与最低 API**：`minSdk = 26`（Android 8.0，由 ML Kit GenAI 要求），Gradle `9.3.1`，Android Gradle Plugin `9.1.1`，通过 `compilerOptions` 设置 Kotlin `jvmTarget = JvmTarget.JVM_17` 并启用核心库脱糖（desugaring）。在上游部分 Flutter 插件仍直接应用 Kotlin Gradle Plugin 期间，`android/gradle.properties` 保留兼容开关 `android.builtInKotlin=false` 与 `android.newDsl=false`（并在 `settings.gradle.kts` 声明 `org.jetbrains.kotlin.android` `apply false`）。
- **固定依赖版本与 R8 混淆保护**：
  - `file_picker` 精确固定为 `10.3.7`（最后一个同时兼容 `builtInKotlin=false` 且按 `flutter.compileSdkVersion` 编译通过 AGP 9 AAR 元数据检查的版本）。
  - `flutter_inappwebview` 使用兼容 AGP 9 ProGuard 规则的 `6.2.0-beta.3`。
  - 系统 AI 精确固定 `com.google.mlkit:genai-prompt:1.0.0-beta4` 与 `kotlinx-coroutines-android:1.10.2`，并在 `AndroidManifest.xml` 的 `<queries>` 中声明 `<package android:name="com.google.android.aicore"/>`。
  - `android/app/proguard-rules.pro` 保留 ML Kit（`com.google.mlkit.**`、`com.google.android.gms.internal.mlkit_**`）、`kotlinx.coroutines.**` 以及 SMB（`com.hierynomus.**`、`net.engio.mbassy.**`、`*Annotation*`）相关类，防止 release 构建在运行期被 R8 误删。
- **桌面小组件**：`UpNextWidgetProvider`（2×2）与 `UpNextStripWidgetProvider`（2×1）继承 `myapps_widget` 的 `EnvelopeWidgetProvider`，布局严格只使用 `@RemoteView` 支持的组件（`FrameLayout`、`LinearLayout`、`TextView`、`ImageView` —— 绝不使用会导致启动器拒绝添加的普通 `<View>`），并在 Android 12+ 上自动采用 Material You `values-v31` 系统动态配色。
- **下载、SAF、SMB 与内嵌 `aria2c`（`full` 构建风味）**：
  - `DownloadsChannel.kt`（`com.yuanzhe.my_anime/downloads`）管理持久化 SAF 目录树授权（`ACTION_OPEN_DOCUMENT_TREE`）、基于 `smbj` 的 SMB2/SMB3 访问（`SmbManager.kt`）、仅绑定本地回环（`127.0.0.1`）的 HTTP Range 视频流服务（`SafStreamServer` / `SmbStreamServer`）以及 `DownloadForegroundService`（`dataSync`）。
  - `tool/build_android_aria2.sh` 基于 `aria2` 1.37.0 + 静态 OpenSSL 3.5 LTS + zlib 1.3.1 编译 PIE、**16 KB 页对齐**的 `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`）至 `android/app/src/full/jniLibs/`。`FLAVOR=full` 以 `useLegacyPackaging = true` 打包（经 `tool/check_full_has_aria2.sh` 校验，运行时自动导出系统 CA 至 `android_cacerts.pem`），`FLAVOR=store` 则彻底排除 `**/libaria2c.so`（经 `tool/check_store_no_aria2.sh` 校验）。

## 动态取色

`MyAnimeApp.build` **仅在 Android 12 及以上**应用 `dynamic_color` 提取的壁纸配色（`!kIsWeb && defaultTargetPlatform == TargetPlatform.android`）。Windows 与 macOS 被有意排除，因为该插件在桌面端返回的是系统强调色而非壁纸调色板，会抹掉应用自身的深紫色品牌种子色（`AppTheme.seedColor`）。

## 桌面本地 API 服务器、系统托盘与开机自启

`lib/shared/services/local_api_server.dart` 提供可选的**仅限桌面端** Shelf HTTP 服务（默认关闭；默认监听 `localhost:7788`）：

- **访问控制**：监听非回环地址（如 `0.0.0.0`）必须配置 Basic Auth 用户名与密码，否则拒绝启动；一旦配置了凭据，包括本地回环在内的**所有**非 `OPTIONS` 请求均强制校验 HTTP Basic Auth。
- **浏览器来源保护**：携带 `Origin` 头的请求若不是来自 `localhost` 或回环 IP 上的 `http`/`https`，一律返回 `403` 且不附带任何 CORS 头（不带 `Origin` 头的 `curl` 与脚本不受影响；合法本地来源精确回显而非返回 `*`）。

### 端点列表

| 端点 | 说明 |
| --- | --- |
| `GET /ping` | 健康检查 |
| `POST /anime/search` | 调用 `AnimeSearchService.searchAll()` 执行多源检索（`query`、可选 `language`、`limit`） |
| `POST /anime/add` | 新增一条本地番剧记录 |
| `GET /anime/list` | 返回 `{total, counts, data}`（`season` 支持 `current`、`YYYYQn`、`unassigned`、`all`） |
| `GET /anime/unwatched` | 返回已播出未看剧集（JST 播出时间序列化为带 `Z` 的 UTC 时间字符串） |
| `GET /anime/history` | 返回已完成／已看历史 `{total, counts, data}` |
| `GET /anime/ranking` | 返回已评分番剧排行 `{total, filters, sort, limit, data}`（`scoreSource=personal\|external`、可选 `externalSource`） |

### 系统托盘与开机自启

`lib/shared/services/tray_service.dart` 管理桌面系统托盘菜单（显示／退出）、最小化到托盘与关闭到托盘逻辑；`launch_at_startup` 管理当前用户的登录开机自启。

## 网络连接类型检测的固有限制

`connectivity_plus` 用于后台元数据自动更新的联网门控（移动端默认 `noCellular`）。由于该插件只能报告底层链路类型（`wifi`、`mobile`、`ethernet`、`vpn`）而不暴露系统的计费网络标记（如 Android `NET_CAPABILITY_NOT_METERED`），连接手机热点 Wi-Fi 或开启移动 VPN 时无法与普通宽带 Wi-Fi 区分——该限制已在设置界面文案与 [`features/metadata-auto-update.md`](features/metadata-auto-update.md) 中如实说明。

## 验证覆盖与真机验收边界

跨平台单元、组件、黄金样本与多视口自适应布局测试通过 `flutter test` 自动执行；GitHub Actions 覆盖 Android（`full` APK + `store` AAB 及 `aria2c` 包含／排除门禁）、Windows x64、Windows ARM64、iOS（`full` 侧载 IPA + `FoundationModels` 弱链接门禁）与 macOS（`full` DMG + `FoundationModels` 弱链接门禁）全平台编译校验。涉及端侧 AICore／Apple Intelligence 实机推理、Android 12+ 壁纸动态取色及多设备实时 SMB／WebDAV 交互的改动，仍需在对应目标硬件上执行实机验收。
