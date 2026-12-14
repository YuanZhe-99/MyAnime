# lib/features/downloads/utils/media_display_label.dart

Pure localized display-formatting helpers shared by `MediaLibraryPage`, `DownloadTasksPage`, and `ResourcePicker` so long fansub release filenames never obscure which season and episode an entry or download task belongs to.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `formatSeasonTag` | function | B | Format a concise localized season tag (`第1季` / `Season 1`, preserving custom non-numeric labels and `Part N`). |
| `formatEpisodeHeadline` | function | A | Combine season and episode/extra info into a scannable headline (`第1季 第2集` / `Season 1 · Ep 2`). |
| `formatLibraryEntryDisplay` | function | A | Produce a prominent season+episode headline plus secondary raw filename for a `LocalLibraryEntry`. |
| `formatDownloadTaskDisplay` | function | A | Produce an anime+season+episode headline plus optional secondary release title for a `DownloadTask`. |
| `formatLibraryGroupTitle` | function | B | Append a non-default season tag to a Media Library anime group title when not already embedded. |
