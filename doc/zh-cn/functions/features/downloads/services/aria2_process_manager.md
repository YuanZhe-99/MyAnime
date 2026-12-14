# lib/features/downloads/services/aria2_process_manager.dart

Windows、macOS 与 Android `full` 构建中本机回环 `aria2c` 子进程的生命周期管理器。

## 声明

| 声明 | 种类 | 层级 | 用途 |
|---|---|---|---|
| `Aria2ProcessManager.discoverBinary` | 静态方法 | A | 查找内置、自定义配置或系统 `PATH` 中的 `aria2c` 可执行文件（store 构建与 iOS 恒为 null）。 |
| `Aria2ProcessManager.start` | 方法 | A | 严格绑定 `127.0.0.1` 随机端口启动 `aria2c`，配置每次会话随机密钥与 `aria2.session`。 |
| `Aria2ProcessManager.updateConcurrency` | 方法 | B | 运行时通过 RPC 调整 `max-concurrent-downloads`。 |
| `Aria2ProcessManager.stop` | 方法 | A | 保存 aria2 会话并安全关闭托管子进程。 |
