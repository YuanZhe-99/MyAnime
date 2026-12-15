# ResourcePicker

Clean unified Watch screen for full builds. Home and details open it through `openAnimeWatch` on the root navigator so unfolded foldables always receive full window width.

| Declaration | Input and result | Behavior |
|---|---|---|
| `ResourcePicker` | Anime, optional episode and registry → widget | Defaults to `resourceSources`. |
| `createState` | → `_PickerState` | Allocates one isolated session per page. |
| `storageKey` | Selected source key → extension name | Isolates providers under `resource:<key>`. |
| `openSource` | Registry key → void | Restores multi-bindings and full paginated fresh cache (up to 1,000 rows), refreshing stale results on top of cached pages. |
| `openConfigure` | Optional step → future | Opens `AnimeMatchPage` (Tab 2) for matching, multi-select and alignment, then reloads on return. |
| `load` | Optional quick bind / pagination → future | Fetches and deduplicates releases via `ResourceRefresh.fetchMerged`, merges page-1 refreshes over existing cached pages, and persists both initial and **Load more** pages via `_saveCache`. |
| `correct` | Release key → future | Persists or resets a per-release episode override. |
| `openPage` | Validated URI → future | Opens public web link externally. |
| `_selectEpisode` / `_pruneFiltersForEpisode` | Groups, episode → void | Switch episodes while preserving active source filters (`Team`/`Language`/`Quality`/`Codec`), dropping only the specific dimensions that would yield zero matches on the new episode; filters clear on leaving the page or switching sources. |
| `_buildEpisodeSelector` | Theme, groups, episodes, localEpisodes → widget | Renders a full-width equal-column episode grid with offline-ready dots for local episodes; collapses series over 24 episodes with an explicit expand/collapse control. |
| `_buildLocalReadyCards` | Theme, selectedEntries, allAnimeEntries → widgets | Displays offline/SMB playback cards with prominent season+episode headline, small raw filename, sidecar subtitle counts, resume bar, Copy-to-library, Reveal/Share, and Unlink/Delete actions. |
| `_buildReleaseCard` | Theme, release, key, prefs → widget | Displays full-width title, non-placeholder tags (recognizing ASCII and Chinese/CJK fansub brackets such as `【...】` and `［...］`), inline Phase 2 Download/Progress/Play button (`_buildReleaseDownloadButton`, still resolving Play by library `releaseKey` after completed tasks are cleared), Copy Magnet (`api.downloadTarget`), preference star and episode override. |
| `build` | Context → widget | Uses a compact header with source badge and optional custom HTTP(S) watch chip (ignoring retired `anime1.me`), AppBar Downloads badge when `DownloadCapability.isSupported`, offline episode grid even without online bindings, and a narrower left pane (`30%`, clamped `220..280`) when `useDetailTwoPane` holds. Store builds return `SizedBox.shrink()`. |

Configuration, multi-select bindings, custom Watch URL editing and the `Get / Real` alignment slider live in [`AnimeMatchPage`](anime_match_page.md), reached from the AppBar tune button (`⚙`), keeping the Watch surface focused on picking episodes and sources.
