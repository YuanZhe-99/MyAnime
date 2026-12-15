# lib/features/downloads/views/media_library_page.dart

Dedicated multi-library browser and incremental Scan & Organize sub-page under Management (`/media-library`, gated by `DownloadCapability.isSupported`). Exposes Library (per-library filter chips, sort menu supporting Title / Recently added / drag-and-drop Custom order, 1-tap portable SQLite `.myanime_index.db` sync, default-collapsed anime group cards, collapsible background copy/move progress tray, prominent season+episode headlines with small raw filenames underneath, saved playback resume progress bars, per-episode/group Copy-to-library actions, offline/SMB playback, cancelable share/export progress, and delete) and Organize (per-library incremental scan, inline anime/episode override, Organize & Move vs Link in place), plus AppBar shortcuts to `DownloadTasksPage` and `DownloadSettingsPage`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `MediaLibraryPage` | widget | A | Two-tab Media Library & Incremental Organize sub-page (hidden on store builds and iOS) with default-collapsed anime groups and customizable ordering. |
| `reorderCustomLibraryKeys` | function | B | Reorder visible anime group keys inside the full persisted custom order without losing hidden/filtered libraries' positions. |
| `showCopyToLibraryPickerDialog` | function | A | Open the non-blocking target-library picker (Copy or Move after verified copy) shared by `MediaLibraryPage` and `ResourcePicker`. |
| `_MediaLibraryPageState._buildTransferProgressTray` | method | A | Render the collapsible background transfer tray at the top of the Library tab with live progress, speed, cancel, retry, and clear controls. |
| `_MediaLibraryPageState._showCopyToLibraryDialog` | method | B | Enqueue single or batch background library copy/move tasks and expand the transfer tray immediately. |
| `_MediaLibraryPageState._refreshPortableIndexes` | method | B | Reload `.myanime_index.db` (auto-migrating legacy `.myanime_index.json`) across online local/SMB libraries without folder scanning. |
| `_MediaLibraryPageState._runScan` / `_applySelected` | methods | A | Run incremental scan skipping unchanged files and apply Move or Link-in-place. |
| `_MediaLibraryPageState._editProposal` | method | B | Open self-contained `_EditProposalDialog` to override matched anime, episode, or extra flag. |
