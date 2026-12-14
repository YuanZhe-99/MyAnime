# lib/features/downloads/services/desktop_smb_connector.dart

Cross-platform SMB connector returning `AndroidSmbFilesystem` on Android, authenticated UNC `LocalDirectoryFilesystem` on Windows, and NetFS-mounted `LocalDirectoryFilesystem` on macOS.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `SmbConnector.connect` | static method | A | Connect/mount an SMB share on Android, Windows, or macOS and return a `DownloadFilesystem`. |
| `SmbConnector.testConnection` | static method | B | Verify SMB reachability and return a short file/item count summary. |
