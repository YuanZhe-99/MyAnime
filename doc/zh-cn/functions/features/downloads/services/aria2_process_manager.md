# lib/features/downloads/services/aria2_process_manager.dart

Windows、macOS 与 Android `full` 构建中本机回环 `aria2c` 子进程的生命周期管理器。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `Aria2ProcessManager.discoverBinary` | 静态方法 | A | 查找自定义配置、程序内部目录（`myapps_downloads/bin`）、随包内置、WinGet/Scoop/Chocolatey/Homebrew 或系统 `PATH` 中的 `aria2c` 可执行文件（store 构建与 iOS 恒为 null）。 |
| `Aria2ProcessManager.start` | 方法 | A | 严格绑定 `127.0.0.1` 随机端口启动 `aria2c`，配置每次会话随机密钥、`aria2.session`、`dht.dat` 及 Android `--ca-certificate` 证书包。 |
| `Aria2ProcessManager.applyRuntimeOptions` | 方法 | B | 运行时通过 RPC 动态推送并发数、限速、节点上限与 Tracker 列表。 |
| `Aria2ProcessManager.stop` | 方法 | A | 保存 aria2 会话并安全关闭托管子进程。 |
| `Aria2ProcessManager.extractPemCertificates` | 静态方法 | B | 从 Android 系统 CA 证书文件中提取 PEM 证书块。 |
| `Aria2ProcessManager.prepareAndroidCaBundle` | 静态方法 | A | 将 Android 系统 CA 证书（`/apex/com.android.conscrypt/cacerts` 或 `/system/etc/security/cacerts`）拼接并缓存为供 OpenSSL 链接 `aria2c` 使用的 PEM 证书包。 |
