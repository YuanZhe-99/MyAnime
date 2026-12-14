# lib/features/downloads/views/media_library_page.dart

Dedicated multi-library browser and incremental Scan & Organize sub-page under Management (`/media-library`, gated by `DownloadCapability.isSupported`). Exposes Library (per-library filter chips, 1-tap portable `.myanime_index.json` sync, offline/SMB playback, export/reveal/delete) and Organize (per-library incremental scan, inline anime/episode override, Organize & Move vs Link in place), plus AppBar shortcuts to `DownloadTasksPage` and `DownloadSettingsPage`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MediaLibraryPage` | widget | A | Two-tab Media Library & Incremental Organize sub-page (hidden on store builds and iOS). |
| `_MediaLibraryPageState._refreshPortableIndexes` | method | B | Reload `.myanime_index.json` across online local/SMB libraries without folder scanning. |
| `_MediaLibraryPageState._runScan` / `_applySelected` | methods | A | Run incremental scan skipping unchanged files and apply Move or Link-in-place. |
| `_MediaLibraryPageState._editProposal` | method | B | Open self-contained `_EditProposalDialog` to override matched anime, episode, or extra flag. |
