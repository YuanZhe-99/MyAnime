# lib/features/downloads/services/aria2_process_manager.dart

Lifecycle manager for an app-managed loopback-only `aria2c` subprocess on Windows, macOS, and Android `full` builds.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `Aria2ProcessManager.discoverBinary` | static method | A | Locate custom-configured, app-private (`myapps_downloads/bin`), bundled, WinGet/Scoop/Chocolatey/Homebrew, or system `PATH` `aria2c` executable (null on store builds and iOS). |
| `Aria2ProcessManager.start` | method | A | Spawn `aria2c` strictly on `127.0.0.1` with an ephemeral port, random per-session RPC secret, `aria2.session`, `dht.dat`, and Android `--ca-certificate` bundle. |
| `Aria2ProcessManager.applyRuntimeOptions` | method | B | Push updated concurrency, speed limits, peer cap, and trackers to a running `aria2c` live via RPC. |
| `Aria2ProcessManager.stop` | method | A | Save aria2 session and terminate the managed subprocess cleanly. |
| `Aria2ProcessManager.extractPemCertificates` | static method | B | Extract PEM certificate blocks from an Android system CA file. |
| `Aria2ProcessManager.prepareAndroidCaBundle` | static method | A | Concatenate Android system CA certificates (`/apex/com.android.conscrypt/cacerts` or `/system/etc/security/cacerts`) into a cached PEM bundle for OpenSSL-linked `aria2c`. |
