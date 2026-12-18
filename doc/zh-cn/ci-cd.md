# CI/CD 与构建命令

P2 使用公共导航和实际内容约束，见 [shared-ui.md](shared-ui.md)。

公共实现归属及全新克隆的接入说明见 [shared-ui.md](shared-ui.md)。

## 工作流

`.github/workflows/build.yml` 在 `v*` 标签推送和 `workflow_dispatch` 时运行。

每个检出步骤都传 `submodules: recursive`。没有它，`flutter pub get` 会因缺失的同级子模块路径依赖（`packages/myapps_data`、`myapps_ui`、`myapps_ai`、`myapps_widget`、`myapps_resources`、`myapps_downloads`）而失败。相对子模块 URL 在 CI 中解析到公共 GitHub 副本，因此默认的 `GITHUB_TOKEN` 就足够了。

## 任务

- Android full 风味的 APK 和 store 风味的 AAB。构建前先通过 `actions/cache@v6` 恢复（未命中时运行
  `tool/build_android_aria2.sh` 编译）置于 `android/app/src/full/jniLibs/` 的 16 KB 页对齐 `libaria2c.so`
  （`arm64-v8a`、`armeabi-v7a`、`x86_64`）。APK 与 AAB 都是 release 构建，因此会带着 `android/app/proguard-rules.pro`
  中的 ML Kit 与 SMB（`smbj`/`mbassador`）保留规则运行 R8。随后 `tool/check_full_has_aria2.sh` 校验 full APK，
  `tool/check_store_no_aria2.sh` 校验 store AAB。
- 在 `windows-latest` 上构建 Windows x64 full 安装包。
- 在 `windows-11-arm` 上构建 Windows ARM64 full 安装包，使用从 git 克隆的 Flutter stable 标签。
- 不带签名的 iOS full 侧载 IPA。`flutter build ios` 之后，步骤「Check FoundationModels is weakly linked (iOS)」
  对 `build/ios/iphoneos/Runner.app` 运行 `tool/check_weak_link.sh`。
- 通过 `create-dmg` 构建 macOS full DMG。`flutter build macos` 之后，步骤「Check FoundationModels is weakly
  linked (macOS)」在 `build/macos/Build/Products/Release` 下查找 `.app`（其名称含 `!!!!!`，因此靠查找而不是手写，
  并且始终加引号），再运行同一个脚本。
- 标签推送时上传 GitHub Release 工件。

## 工作流注意事项

- 让工作流 Flutter 版本与 Dart SDK 约束保持一致。
- GitHub `secrets` 不能直接在步骤的 `if` 表达式中使用；要通过任务级 `env` 路由。
- Windows ARM64 输出由 `iscc /DARM64 installer.iss` 控制。
- Windows ARM64 用 git 克隆 Flutter stable 标签 `FLUTTER_VERSION`，而不是使用 `subosito/flutter-action`：官方发布的 Windows
  压缩包只有 x64，会构建出 x64 应用；git 检出则会下载与 Arm runner 匹配的引擎（stable 引擎提供 `windows-arm64` 产物）。固定的标签让
  DLL 哈希保持稳定，便于累积 Windows Defender 信誉。不要克隆 Flutter master：2026-10-29 时其最新提交无法编译 `flutter_tools`，
  `flutter doctor` 一直重试直到任务超时。`flutter doctor` 现设有 15 分钟超时。
- 依赖链不再包含 `<experimental/coroutine>` 后，移除 `CL=/D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` 兼容宏。
- Action 版本：`actions/checkout@v7`、`actions/setup-java@v5`、`actions/upload-artifact@v7`、`actions/download-artifact@v8`、`actions/cache@v6`、`softprops/action-gh-release@v3`（从 GitHub 废弃的基于 Node 20 的 majors 升级）。在下次标签发布前用一次 `workflow_dispatch` 运行验证工作流变更。
- 共享 runner 上的 Maven Central 限流：Android 任务会向 `~/.gradle/init.d/maven-central-mirror.init.gradle`
  写入 Gradle 初始化脚本，在根构建、插件子项目及包含构建（例如 `packages/flutter_tools/gradle`，其默认将
  `pluginManagement` 设为 `gradlePluginPortal()`，并将 Maven Central 工件重定向到 `repo.maven.apache.org`）
  中将 `repo.maven.apache.org` 与 `repo1.maven.org` 重写为 Google 的 Maven Central 镜像
  （`https://maven-central.storage-download.googleapis.com/maven2/`）。同时通过 `actions/cache@v6` 缓存
  `~/.gradle/caches` 与 `~/.gradle/wrapper`（在 `master` 上运行一次 `workflow_dispatch` 可写入默认分支缓存，
  供后续标签构建复用）。
- 已知的剩余警告：Android 任务仍会为 `flutter_timezone`、`package_info_plus`、`share_plus`、`shared_preferences_android`、`wakelock_plus` 和 `file_picker` 打印 Flutter 的"应用 KGP 的插件"警告。应用侧已迁移（AGP 9.1.1，无应用级 `kotlin-android`）；剩余警告只在插件侧，且截至 2026-07，即使这些插件的最新版本仍应用 KGP。彻底消除需要在每个插件都提供 Built-in Kotlin 支持后翻转为 `android.builtInKotlin=true`；尝试时要用真实的 APK/AAB 构建验证。

## 命令

```powershell
flutter pub get
flutter analyze
flutter test
flutter test test/anime_json_test.dart
flutter gen-l10n
flutter build apk --release --dart-define=FLAVOR=full
flutter build appbundle --release --dart-define=FLAVOR=store
flutter build windows --release --dart-define=FLAVOR=full
iscc installer.iss
iscc /DARM64 installer.iss
```

使用最窄的相关命令集做校验。模型或同步变更时，包含 `flutter test test/anime_json_test.dart`。

自 1.7.0 起 `flutter analyze` 报告**没有任何问题**（原有的 25 条 info 已清除），因此它输出的任何条目都是本次变更引入的回归。pub advisory 的 decode 警告若出现，则是无关的噪声。

## 全新克隆

`packages/myapps_*` 下的六个共享包都是 git 子模块，因此普通 `git clone` 会留下空目录并导致 `flutter pub get` 失败：

```bash
git clone --recurse-submodules <app-url>
# or, after a plain clone:
git submodule update --init --recursive
```

## `tool/` 脚本

`tool/` 目录包含临时脚本，如图标生成和搜索源校验。`tool/generate_ios_icons.dart` 从 `assets/icon/app_icon.png` 派生出带内边距的 iOS 默认、深色和着色图标来源，并把预览 PNG 写到 `/tmp` 下；更改 iOS 图标来源后，用 `flutter_launcher_icons` 重新生成 `ios/Runner/Assets.xcassets/AppIcon.appiconset/`。

`tool/gen_chinese_convert.dart` 从保留在 `tool/data/opencc/` 中的 OpenCC 字符字典加上 `tool/data/legacy_st_pairs.txt`
中的旧手打表重新生成 `lib/shared/utils/chinese_convert_data.dart`；它离线且确定，因此输入不变时重新运行不产生
任何差异。只在升级 OpenCC 时重新生成——从 `https://raw.githubusercontent.com/BYVoid/OpenCC/<commit>/data/dictionary/`
刷新两个字典文件，然后运行 `dart run tool/gen_chinese_convert.dart --commit <sha>`——并提交数据文件。

`tool/check_weak_link.sh <path/to/App.app>`（1.6.0）在 Apple CI 任务中运行。它用 `otool -l` 遍历应用包中的每个
Mach-O 文件，只要有任何二进制以 `LC_LOAD_DYLIB` 而不是 `LC_LOAD_WEAK_DYLIB` 链接 FoundationModels，或者没有
任何二进制链接它（`myapps_ai_platform` 插件没有进入构建），就失败。强链接会让应用无法在 iOS 18 和 macOS 15
及更早版本上启动。它需要 macOS（`otool`）；路径要加引号。见 [`on-device-ai.md`](on-device-ai.md)。

`tool/build_android_aria2.sh` 从官方 `aria2` 1.37.0、OpenSSL 3.5 LTS（`no-shared no-module`）与 zlib 1.3.1
源码包（均做 SHA-256 校验）交叉编译 PIE 且 16 KB 页对齐的 Android `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、
`x86_64`，API 26）到 `android/app/src/full/jniLibs/`。Android CI 随后由 `tool/check_full_has_aria2.sh`
校验 `full` APK 包含全部三个 ABI 且 64 位满足 16 KB LOAD 对齐，由 `tool/check_store_no_aria2.sh` 校验
`store` AAB 不含任何 aria2 二进制。

生产行为优先用聚焦测试，除非用户要求，否则把工具脚本留在发布关键路径之外。


## 播放验证（1.6.4）

运行 flutter analyze 及 anime_episode、anime_episode_storage、anime_player_ui、anime_player_progress_ui、anime_json、bundle_import 与详情页头部测试。在对应平台构建 full/store 变体，缺少宿主的验证必须明确说明。Windows ARM64 不得打包 x64 媒体 DLL。

Windows ARM64 实施验证：Android full 调试 APK 与 Windows ARM64 full release 构建已通过。聚焦回归、原生播放器生命周期及 store 路由网络门控测试通过；真实公开目录／媒体字节验证单独通过。静态检查仅报告现有 info 级提示。首次 v1.6.4 CI 已通过 Windows x64/ARM64 安装器、iOS 侧载 IPA 及 Android full APK/store AAB。macOS 因平台说明中记录的 WebView 协议可用性错误失败；修复后的提交随后在手动触发的 Build All Platforms 中通过全部五个平台（含 macOS 构建及 FoundationModels 弱链接检查），之后才将标签移至该提交。设备画面／声音／全屏验收仍未验证。当前 ARM64 Flutter SDK 按 Windows 宿主架构构建，不提供跨架构目标选项；Apple 构建需要 Apple 宿主。构建通过不等于设备播放验收通过。
