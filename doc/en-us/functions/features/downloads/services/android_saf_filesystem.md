# lib/features/downloads/services/android_saf_filesystem.dart

Android MethodChannel bridge (`AndroidDownloadsBridge`) and `DownloadFilesystem` implementation (`AndroidSafFilesystem`) backed by persisted SAF `content://` directory trees (`com.yuanzhe.my_anime/downloads`).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `AndroidDownloadsBridge.pickDirectory` | static method | A | Launch `ACTION_OPEN_DOCUMENT_TREE` (hinting `Movies/`) and persist read/write URI permission. |
| `AndroidDownloadsBridge.hasPersistedPermission` | static method | B | Check whether persisted SAF read/write access is still active. |
| `AndroidDownloadsBridge.getNativeAria2Path` | static method | B | Query full-flavor `nativeLibraryDir/libaria2c.so` (always null on store builds). |
| `AndroidDownloadsBridge.registerTransferProgress` / `unregisterTransferProgress` / `cancelTransfer` | static methods | A | Route native Kotlin `onTransferProgress` byte updates to Dart callbacks and abort in-flight SAF/SMB transfers cleanly. |
| `AndroidDownloadsBridge.updateForegroundService` | static method | B | Start/update or stop `DownloadForegroundService` (`dataSync`) based on active downloads/transfers, supporting custom `contentTitle`. |
| `AndroidDownloadsBridge.registerStream` | static method | A | Register a SAF video with Kotlin `SafStreamServer` for loopback HTTP Range playback. |
| `AndroidSafFilesystem` | class | A | Implement `DownloadFilesystem` (`listFilesRecursive`, binary/text sidecar read/write/delete for `.myanime_index.db` and legacy migration, progress/cancel-aware `importLocalFile` and `copyOut`, `moveFile`, `deleteFile`) over SAF. |
