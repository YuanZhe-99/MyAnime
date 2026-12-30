# Watch, Episode Resources, and Playback

MyAnime!!!!! unifies episode resource discovery, local/SMB media playback, custom HTTP(S) watch links, native `media_kit` controls, subtitle management, and synced + portable playback resume behind a single entry point (`openAnimeWatch`). Online resource adapters and downloads run in **`full` builds only**; `store` builds open saved custom HTTP(S) links in the external browser while ignoring retired `anime1.me` hosts.

## Unified Watch screen (`ResourcePicker`)

Opening **Watch** from Home or Anime Detail launches `ResourcePicker` (splitting into two panes via `useDetailTwoPane` on unfolded foldables in landscape, tablets, and desktops; see [`../adaptive-layout.md`](../adaptive-layout.md)):

- **Local & SMB offline cards**: Episodes indexed in any enabled local, Android SAF, or SMB/NAS library display a badge on the equal-column episode grid (collapsible above 24 episodes) and a **Local Ready / SMB** card featuring a localized season+episode headline (`media_display_label.dart`) above the raw filename, plus a saved resume progress bar.
- **Pluggable episode resource discovery (Anime Garden)**:
  - Queries `api.animes.garden` via `MyApps-Resources` using confirmed bindings, Bangumi IDs, multilingual aliases, and season dates, supporting interactive `Get / Real` episode offset alignment (`EpisodeOffsetAligner` in `AnimeMatchPage`) and mixed continuous / `SxxExx` numbering while excluding `PV`/`NCOP`/`NCED` extras.
  - Recognizes both ASCII (`[...]`) and Chinese/CJK (`【...】`, `［...］`, `〖...〗`, `〔...〕`) fansub team brackets, keeps active `Team` / `Language` / `Quality` / `Codec` filters sticky across episode switches (pruning only dimensions with zero matches on the newly chosen episode), exposes clean tracker-free BEP-9 magnet links (`Release.magnetUri`) and one-tap download queueing, and persists accumulated **Load more** pages (up to **1,000 releases / 512 KiB** per anime per source) across exits and page-1 refreshes.
- **Season-aware directory mapping (`AnimeEpisodeService`)**: Retains the generic `AnimeEpisodeCatalog` / `AnimeEpisodeMapping` resolver and `AnimeEpisodeLinksPage` for public episode directories (clearing stale mappings automatically when `watchUrl` is cleared or replaced while preserving independent `resource:<key>` bindings).

## Custom player controls and subtitles

Native playback (`AnimePlayerPage`, `MediaKitAnimePlayer`, `AnimePlayerControls`) renders uniform custom controls over `media_kit` across supported platforms (falling back to embedded WebView or browser for web pages, or the system media player for local files on Windows ARM64; see [`../platform-notes.md`](../platform-notes.md)):

| Input | Action |
|---|---|
| Single tap | Show or hide controls (auto-hides after 3 s while playing; stays visible while paused) |
| Double tap | Play or pause |
| Horizontal drag | Live target timestamp preview (`12:34 / 23:40 (+15s)`), seeking on release (up to ±90 s across full width) |
| Long press | Temporary speed boost (`current + 1.0×`, capped at `3.0×`) while held; restores previous speed on release |
| `−5 s` / `+5 s` & Seek bar | Five-second step jumps and scrubbing on release (enabled once media duration is known) |
| Speed menu | `0.25×`, `0.5×`, `1.0×`, `1.5×`, `2.0×`, `3.0×` (persists across episodes within the session) |
| Subtitles menu | Switch embedded MKV/MP4 subtitle tracks or load sibling `.ass` / `.ssa` / `.srt` / `.vtt` sidecar files |
| Fullscreen & Desktop keys | Immersive mobile landscape / native desktop fullscreen; `Space` play/pause, `←` / `→` ±5 s, `F` fullscreen, `Esc` exit fullscreen |

Playback never auto-advances to the next episode without user interaction.

## Playback progress

In-app playback records resume points in `playback_progress.json` (the third synced and backed-up `DataModule`; see [`../data-formats.md`](../data-formats.md) and [`../sync.md`](../sync.md#the-playback-progress-file)) and, for local/SMB library entries, mirrors per-entry resume metadata inside `<LibraryRoot>/.myanime_index.db` ([`downloads.md`](downloads.md)):

- **Below 5%**: Ignored so brief peeks never overwrite an existing resume point (and early `0:00`–`0:05` frames are suppressed while an initial resume seek is pending).
- **Between 5% and 95%**: Saved roughly every 5 seconds of media playback, on pause, and on exit (using path-free `local://` keys for local/SMB files so local paths, SAF URIs, and session tokens never enter synced JSON).
- `PlaybackProgressStore.flushPendingWrites()` waits for already queued resume-point writes before reading files or switching directories.
- **Past 95%**: Deletes the resume entry and marks numbered episodes **Watched** in `anime_data.json` with a fresh UTC `modifiedAt` once per session.
- **Reliable resume seeking**: Passes the start offset via `Media.start`, waits for `open()` and known duration, runs bounded cooldown-gated seek verification retries (up to 5 attempts / 12 s, canceled immediately on manual seek or **Start over**), and merges synced `playback_progress.json` with portable `.myanime_index.db` resume points by newest `updatedAt`.
