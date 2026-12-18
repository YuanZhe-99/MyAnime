# lib/features/downloads/services/android_smb_filesystem.dart

Android `DownloadFilesystem` backed by Kotlin `SmbManager.kt` (`smbj` SMB2/SMB3) and `SmbStreamServer.kt` (loopback `127.0.0.1` HTTP Range streaming for `media_kit`).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `AndroidSmbFilesystem.tryLockIndex` | method | A | Request exclusive SMB file creation through `DownloadsChannel` and `SmbManager` before publishing a library snapshot. |
| `AndroidSmbFilesystem` | class | A | Implement `DownloadFilesystem` (`listFilesRecursive`, binary/text sidecar read/write/delete for `.myanime_index.db` and legacy migration, 256 KB streaming progress/cancel-aware `importLocalFile` — which cleans stale `.importing` remnants, writes via a hidden `.<name>.<ts>.importing` temp file, renames, and verifies remote `endOfFile` before deleting `localSourcePath` — and `copyOut`, `moveFile`, `deleteFile`) over Android `smbj`. |
| `AndroidSmbFilesystem.testConnection` | method | B | Verify SMB share authentication and folder reachability. |
| `AndroidSmbFilesystem.registerStream` | method | A | Obtain an ephemeral loopback HTTP Range URL streaming an SMB video to `media_kit`. |
