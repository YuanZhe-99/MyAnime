# lib/features/downloads/views/download_settings_page.dart

Settings detail screen for configuring download folder location (desktop picker, macOS bookmark, Android SAF), directory organization templates (`Year/Quarter/Anime/Episode` with live preview), local/remote `aria2` RPC connection, concurrency, and staging maintenance.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `DownloadSettingsPage` | widget | A | Embeddable or full-screen download and organization settings screen (hidden on store builds and iOS). |
| `_DownloadSettingsPageState._pickFolder` | method | B | Launch platform folder picker and persist the selection. |
| `_DownloadSettingsPageState._testAndSaveRemoteRpc` | method | B | Validate remote aria2 JSON-RPC connectivity before saving device-local credentials. |
| `_DownloadSettingsPageState._runMaintenance` | method | B | Remove orphan staging directories and prune missing library entries. |
| `_DownloadSettingsPageState._buildDesktopAria2Guide` | method | B | Render the inline Windows/macOS installer card offering both app-private isolated install (`myapps_downloads/bin`) and `winget` / `brew` + GitHub download options when local `aria2c` is missing. |
| `_DownloadSettingsPageState._installAppPrivateAria2` / `_removeAppPrivateAria2` / `_installAria2ViaWinget` | methods | B | Trigger isolated app-private `aria2c` download/removal or Windows `winget` installation with snackbar feedback. |
| `_DownloadSettingsPageState._copyAria2Command` | method | B | Copy the OS-specific `winget` or `brew` aria2 install command to clipboard. |
| `_DownloadSettingsPageState._openAria2DownloadPage` | method | B | Launch the `motrixapp/aria2` GitHub Releases page in the external browser. |
