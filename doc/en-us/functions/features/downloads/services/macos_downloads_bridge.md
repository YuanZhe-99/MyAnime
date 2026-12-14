# lib/features/downloads/services/macos_downloads_bridge.dart

macOS MethodChannel bridge (`com.yuanzhe.my_anime/downloads_macos`) managing App Sandbox security-scoped folder bookmarks and Finder reveal.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MacOsDownloadsBridge.pickDirectoryWithBookmark` | static method | A | Open `NSOpenPanel` and persist a security-scoped bookmark for the selected directory. |
| `MacOsDownloadsBridge.restoreBookmark` | static method | A | Resolve a persisted bookmark on startup, resume access, and refresh stale bookmarks. |
| `MacOsDownloadsBridge.revealInFinder` | static method | B | Highlight a local media file or directory in macOS Finder. |
