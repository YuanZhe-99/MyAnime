# lib/features/downloads/services/desktop_smb_connector.dart

跨平台 SMB 连接器：Android 返回 `AndroidSmbFilesystem`，Windows 返回已认证 UNC 的 `LocalDirectoryFilesystem`，macOS 通过 NetFS 挂载后返回 `LocalDirectoryFilesystem`。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `SmbConnector.connect` | 静态方法 | A | 在 Android、Windows 或 macOS 连接/挂载 SMB 共享并返回 `DownloadFilesystem`。 |
| `SmbConnector.testConnection` | 静态方法 | B | 测试 SMB 连通性并返回简短文件数摘要。 |
