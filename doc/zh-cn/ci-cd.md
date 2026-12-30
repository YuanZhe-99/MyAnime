# CI/CD 与构建命令

本文档说明 GitHub Actions 发布流水线（`.github/workflows/build.yml`）、子模块初始化流程、本地验证门禁命令以及 `tool/` 维护脚本。

## 全新克隆与子模块初始化

`packages/` 下的六个 `MyApps-*` 共享库均为采用相对同级路径（`../MyApps-*.git`）的 Git 子模块。若仅执行普通 `git clone`，这些目录将为空并导致 `flutter pub get` 失败：

```bash
git clone --recurse-submodules https://github.com/YuanZhe-99/MyAnime.git
# Or after a plain clone:
git submodule update --init --recursive
flutter pub get
```

## GitHub Actions 流水线（`.github/workflows/build.yml`）

在向 `github` 远端推送 `v*` 标签或手动触发 `workflow_dispatch` 时运行（`FLUTTER_VERSION: '3.50.4'`）。此工具链为 `material_ui` 生成本地化委托。每个检出步骤均传入 `submodules: recursive`，相对子模块地址自动使用默认 `GITHUB_TOKEN` 解析到 `YuanZhe-99` 公开 GitHub 仓库。

### 构建任务说明

- **`android`（`ubuntu-latest`）**：
  - 恢复缓存或通过 `tool/build_android_aria2.sh` 编译 PIE、16 KB 页对齐的 `libaria2c.so` 二进制文件（`arm64-v8a`、`armeabi-v7a`、`x86_64`，`actions/cache@v6`）。
  - 写入 `~/.gradle/init.d/maven-central-mirror.init.gradle` 初始化脚本，将根工程、插件子工程与 `flutter_tools` 包含构建中的 Maven Central 地址统一改写为 Google Maven Central 镜像（`https://maven-central.storage-download.googleapis.com/maven2/`），规避共享运行器上的 HTTP 429 限流，并缓存 `~/.gradle/caches` 与 `~/.gradle/wrapper`。
  - 解码可选发布签名密钥（`KEYSTORE_BASE64`、`STORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`，经任务级 `env` 中转）。
  - 构建 `full` 发布版 APK（`--dart-define=FLAVOR=full`），由 `tool/check_full_has_aria2.sh` 校验 `libaria2c.so` 内嵌与 16 KB 对齐；构建 `store` 发布版 AAB（`--dart-define=FLAVOR=store`），由 `tool/check_store_no_aria2.sh` 校验完全不含 `aria2c`。
- **`windows-x64`（`windows-latest`）**：设置 `CL=/D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS`，编译 `--dart-define=FLAVOR=full` 并调用 Inno Setup（`iscc installer.iss`）打包 x64 安装程序。
- **`windows-arm64`（`windows-11-arm`）**：通过 Git 浅克隆精确的 Flutter stable 标签（`--branch $env:FLUTTER_VERSION --depth 1` —— 绝不克隆 `master` 且不使用 x64 压缩包），使工具拉取原生 `windows-arm64` 引擎产物并保持 DLL 哈希稳定，编译 `--dart-define=FLAVOR=full` 后以 `iscc /DARM64 installer.iss` 打包 ARM64 安装程序。
- **`ios`（`macos-latest`）**：执行 `flutter build ios --release --no-codesign --dart-define=FLAVOR=full`，调用 `tool/check_weak_link.sh build/ios/iphoneos/Runner.app` 校验 `FoundationModels` 弱链接，并打包侧载包 `MyAnime_sideload.ipa`。
- **`macos`（`macos-latest`）**：执行 `flutter build macos --release --dart-define=FLAVOR=full`，在 `build/macos/Build/Products/Release` 下查找 `"MyAnime!!!!!.app"`（因名称含 `!!!!!`，始终加双引号引用），运行 `tool/check_weak_link.sh` 并调用 `create-dmg` 生成 `MyAnime.dmg`。
- **`release`（`ubuntu-latest`，仅标签推送触发）**：汇总五大构建任务产物（`.apk`、`.aab`、x64 `.exe`、ARM64 `.exe`、`.ipa`、`.dmg`），通过 `softprops/action-gh-release@v3` 发布 GitHub Release。

### 流水线维护注意事项

- 保持 `FLUTTER_VERSION` 与 `pubspec.yaml` 的 Dart SDK 版本约束同步；修改工作流后应在下一个版本标签前先用 `workflow_dispatch` 验证。
- GitHub `secrets` 不能直接写在步骤的 `if:` 表达式内，必须先映射为任务级 `env` 环境变量。
- 在上游所有 Android 插件尚未全部迁移完 Built-in Kotlin 之前，保留 `android/gradle.properties` 中的 `android.builtInKotlin=false` 与 `android.newDsl=false`（见 [`platform-notes.md`](platform-notes.md#android)）。

## 本地验证与构建命令

```powershell
# Documentation parity & link verification, static analysis, and automated tests
dart run tool/check_docs.dart
flutter pub get
flutter analyze
flutter test
flutter test test/anime_json_test.dart
flutter gen-l10n

# Release packaging examples
flutter build apk --release --dart-define=FLAVOR=full
flutter build appbundle --release --dart-define=FLAVOR=store
flutter build windows --release --dart-define=FLAVOR=full
iscc installer.iss
iscc /DARM64 installer.iss
```

凡修改文档必须运行 `dart run tool/check_docs.dart`；凡修改数据模型或同步逻辑必须包含 `flutter test test/anime_json_test.dart`。在新版 MSVC 下本地构建 Windows 时，先设置 `$env:CL = '/FS /D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS'`。

## `tool/` 脚本说明

| 脚本 | 用途 |
|---|---|
| `tool/check_docs.dart` | 校验 `doc/en-us/` 与 `doc/zh-cn/` 的文件集合、标题层级、表格行数、围栏代码块逐字节一致性、`functions/INDEX.md` 单文件单模块唯一性、私有远端主机掩码，以及全部相对链接与标题锚点。 |
| `tool/gen_chinese_convert.dart` | 基于 `tool/data/opencc/`（`STCharacters.txt`、`TSCharacters.txt`）与 `tool/data/legacy_st_pairs.txt` 离线确定性生成 `lib/shared/utils/chinese_convert_data.dart`（`dart run tool/gen_chinese_convert.dart --commit <sha>`）。 |
| `tool/generate_ios_icons.dart` | 从 `assets/icon/app_icon.png` 派生带边距的 iOS 默认、深色与着色图标源图（生成后配合 `dart run flutter_launcher_icons` 更新资产）。 |
| `tool/gen_ico.dart` | 生成多尺寸 Windows `.ico` 图标文件。 |
| `tool/check_weak_link.sh` | macOS／iOS CI 脚本，使用 `otool -l` 遍历包内 Mach-O 文件，确保 `FoundationModels` 采用 `LC_LOAD_WEAK_DYLIB` 弱链接（绝非 `LC_LOAD_DYLIB` 强链接或未链接）。 |
| `tool/build_android_aria2.sh` | 从经 SHA-256 校验的官方 `aria2` 1.37.0、静态 OpenSSL 3.5 LTS 与 zlib 1.3.1 交叉编译 PIE、16 KB 页对齐的 Android `libaria2c.so`（`arm64-v8a`、`armeabi-v7a`、`x86_64`，API 26）至 `android/app/src/full/jniLibs/`。 |
| `tool/check_full_has_aria2.sh` | 校验 `full` 版 Android APK 已内嵌全部三个 ABI 的 `libaria2c.so`，且 64 位架构具备 16 KB ELF `LOAD` 对齐。 |
| `tool/check_store_no_aria2.sh` | 校验 `store` 版 Android AAB 完全不含任何 `aria2` 原生二进制文件。 |
| `tool/test_acgsecrets.dart` | 用于验证 `acgsecrets.hk` 季度页面 JSON-LD 解析的独立诊断脚本。 |
