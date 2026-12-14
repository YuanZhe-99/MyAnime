# lib/features/downloads/services/download_capability.dart

Platform and build-flavor capability gate for Phase 2 downloads and local media organization. See [`../../../../features/downloads.md`](../../../../features/downloads.md).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadCapability.isSupported` | static getter | A | Return `true` only on Windows, macOS, and Android `full` builds; `false` on `store` builds, web, and iOS. |
| `DownloadCapability.supportsLocalAria2Process` | static getter | B | Report whether a local `aria2c` subprocess may be spawned. |
| `DownloadCapability.usesAndroidSaf` | static getter | B | Report whether folder selection uses Android SAF (`ACTION_OPEN_DOCUMENT_TREE`). |
| `DownloadCapability.usesMacOsBookmarks` | static getter | B | Report whether folder persistence uses macOS security-scoped bookmarks. |
