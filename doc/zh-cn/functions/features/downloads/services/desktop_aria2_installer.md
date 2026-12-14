# lib/features/downloads/services/desktop_aria2_installer.dart

Windows 与 macOS `full` 构建专用的桌面端 `aria2c` 安装器，同时支持独立存放于 `<ApplicationSupportDirectory>/myapps_downloads/bin/` 的程序内部安装（不改变系统环境）以及系统包管理器安装（Windows 直接调用 `winget`，macOS 沙盒下提供 `brew` 终端命令指引）。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `DesktopAria2Artifact` | 类 | B | 固定版本的独立 `motrixapp/aria2` 发布包描述（`abi`、URL、SHA-256、归档格式与可执行文件名）。 |
| `DesktopAria2Installer.artifactForAbi` | 静态方法 | B | 解析 `windowsX64`、`windowsArm64`、`macosArm64` 或 `macosX64` 对应的固定版本独立 `aria2c` 发布包（其他 ABI 返回 null）。 |
| `DesktopAria2Installer.privateBinaryFile` | 静态方法 | B | 返回 `<binDir>/aria2c.exe`（Windows）或 `<binDir>/aria2c`（macOS）。 |
| `DesktopAria2Installer.packageManagerCommand` | 静态方法 | B | 返回 `winget install aria2.aria2`（Windows）或 `brew install aria2`（macOS）。 |
| `DesktopAria2Installer.installAppPrivate` | 静态方法 | A | 下载并做 SHA-256 校验，将独立 `aria2c` 原子解压到 MyAnime 程序内部 `bin` 目录（macOS 自动 `chmod 755`）。 |
| `DesktopAria2Installer.uninstallAppPrivate` | 静态方法 | A | 移除程序内部 `aria2c` 二进制，不影响任何系统级安装。 |
| `DesktopAria2Installer.installViaPackageManager` | 静态方法 | A | 在 Windows 上直接执行 `winget install aria2.aria2`，在 macOS 沙盒中返回终端运行 `brew` 的指引说明。 |
