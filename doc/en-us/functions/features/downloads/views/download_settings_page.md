# lib/features/downloads/views/download_settings_page.dart

Settings detail screen for configuring download folder location (desktop picker, macOS bookmark, Android SAF), directory organization templates (`Year/Quarter/Anime/Episode` with live preview), local/remote `aria2` RPC connection, concurrency, and staging maintenance.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadSettingsPage` | widget | A | Embeddable or full-screen download and organization settings screen (hidden on store builds and iOS). |
| `_DownloadSettingsPageState._pickFolder` | method | B | Launch platform folder picker and persist the selection. |
| `_DownloadSettingsPageState._testAndSaveRemoteRpc` | method | B | Validate remote aria2 JSON-RPC connectivity before saving device-local credentials. |
| `_DownloadSettingsPageState._runMaintenance` | method | B | Remove orphan staging directories and prune missing library entries. |
