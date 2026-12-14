# lib/features/downloads/services/desktop_aria2_installer.dart

Desktop-only installer for `aria2c` on Windows and macOS `full` builds, offering both isolated app-private installation inside `<ApplicationSupportDirectory>/myapps_downloads/bin/` (zero system environment changes) and system package manager installation (`winget` on Windows; `brew` Terminal command guidance inside macOS App Sandbox).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DesktopAria2Artifact` | class | B | Pinned standalone `motrixapp/aria2` release descriptor (`abi`, URL, SHA-256, archive format, executable name). |
| `DesktopAria2Installer.artifactForAbi` | static method | B | Resolve the pinned standalone `aria2c` artifact for `windowsX64`, `windowsArm64`, `macosArm64`, or `macosX64` (null on other ABIs). |
| `DesktopAria2Installer.privateBinaryFile` | static method | B | Return `<binDir>/aria2c.exe` (Windows) or `<binDir>/aria2c` (macOS). |
| `DesktopAria2Installer.packageManagerCommand` | static method | B | Return `winget install aria2.aria2` (Windows) or `brew install aria2` (macOS). |
| `DesktopAria2Installer.installAppPrivate` | static method | A | Download, SHA-256-verify, and extract standalone `aria2c` atomically into MyAnime's app-private `bin` directory (`chmod 755` on macOS). |
| `DesktopAria2Installer.uninstallAppPrivate` | static method | A | Remove the app-private `aria2c` binary from `binDir` without affecting any system installation. |
| `DesktopAria2Installer.installViaPackageManager` | static method | A | Run Windows `winget install aria2.aria2` directly, or return macOS App Sandbox guidance for `brew`. |
