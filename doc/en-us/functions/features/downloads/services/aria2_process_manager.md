# lib/features/downloads/services/aria2_process_manager.dart

Lifecycle manager for an app-managed loopback-only `aria2c` subprocess on Windows, macOS, and Android `full` builds.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `Aria2ProcessManager.discoverBinary` | static method | A | Locate bundled, custom-configured, or system `PATH` `aria2c` executable (null on store builds and iOS). |
| `Aria2ProcessManager.start` | method | A | Spawn `aria2c` strictly on `127.0.0.1` with an ephemeral port, random per-session RPC secret, and `aria2.session`. |
| `Aria2ProcessManager.updateConcurrency` | method | B | Adjust `max-concurrent-downloads` at runtime via RPC. |
| `Aria2ProcessManager.stop` | method | A | Save aria2 session and terminate the managed subprocess cleanly. |
