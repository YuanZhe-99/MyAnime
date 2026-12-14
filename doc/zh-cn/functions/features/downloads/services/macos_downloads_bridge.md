# lib/features/downloads/services/macos_downloads_bridge.dart

macOS MethodChannel 桥接（`com.yuanzhe.my_anime/downloads_macos`），负责 App Sandbox 安全作用域目录书签管理与在访达（Finder）中显示。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `MacOsDownloadsBridge.pickDirectoryWithBookmark` | 静态方法 | A | 打开 `NSOpenPanel` 并为所选目录生成安全作用域书签。 |
| `MacOsDownloadsBridge.restoreBookmark` | 静态方法 | A | 启动时恢复持久化书签、重新开启沙盒访问并在过期时刷新书签。 |
| `MacOsDownloadsBridge.revealInFinder` | 静态方法 | B | 在 macOS 访达（Finder）中定位并选中本地媒体文件或目录。 |
