# Episode Playback and Mapping

> **1.9.9 update:** The `anime1.me` watch-URL lookup (`Anime1Service`), site-progress labels
> (`anime1_labels.dart`, `AnimeWatchProgress`), WordPress directory crawler, and `v.anime1.me`
> media resolver were removed after Anime1.me shut down. The generic episode-directory and
> season-mapping layer, native `media_kit` + WebView player, custom controls, and synced
> `playback_progress.json` module remain intact for future sources. While no online provider is
> configured (`AnimeEpisodeService.isPageUrl` returns `false`), Watch actions open `watchUrl` in
> the external browser.

## Season-aware episode playback (1.6.4)

The episode-mapping layer (`anime_episode.dart`, `AnimeEpisodeService.resolve`,
`AnimeEpisodeLinksPage`) maps a cached `AnimeEpisodeCatalog` and user-owned
`AnimeEpisodeMapping` onto local episodes. Directory refreshes preserve `modifiedAt`, while
user-confirmed season scope, starting number, and individual overrides are separate user data;
changing `watchUrl` invalidates both. Incomplete directories never replace a complete directory.
Titles, explicit season markers, and the collection's own names identify the season while keeping
every season guard intact (explicit season numbers must agree, an unmarked group cannot map a
sequel, and a sibling on the same URL keeps an unmarked group ambiguous). A matching index range or
an unambiguous episode 1 establishes its start; the smallest available number greater than 1 does
not. Gaps remain gaps, duplicate numbers need selection, and fractional episodes, OVA, and SP
remain separate extras.

The mapping screen previews local episodes and provides season scope, starting number,
individual page choices, and reset to automatic. Manual choices survive refreshes. Home and
detail share the same mapping. Native playback falls back once to the embedded episode page
on failure. External opening is explicit. Playback never auto-advances. Since 1.6.5 passing 95% of
a numbered episode marks it watched (below).

## Player controls (1.6.5)

Native playback draws the app's own controls (`anime_player_controls.dart`) instead of media_kit's
stock ones, identically on every platform. The website fallback keeps the site's own player.

| Input | Effect |
|---|---|
| Tap | Show or hide the controls; they hide after 3 s while playing and stay while paused |
| Double tap | Play or pause |
| Horizontal swipe | Preview the target (`12:34 / 23:40 (+15s)`), seek once on release; a full-width swipe covers at most 90 s |
| Long press | While held, play one step faster — current speed + 1.0, at most 3.0 (1.0 → 2.0, 1.5 → 2.5, 2.0 → 3.0); release restores it |
| −5 s / +5 s buttons | Jump back or forward five seconds, clamped to the episode |
| Speed menu | 0.25, 0.5, 1.0, 1.5, 2.0, 3.0; the choice carries to the next episode of the session |
| Seek bar | Drag to scrub; seeks on release |
| Fullscreen button | media_kit fullscreen: on phones the system bars hide and the screen turns landscape; on desktop native fullscreen. A title row with a back button replaces the app bar there |
| Keyboard (desktop) | Space play/pause, ← / → five seconds, F fullscreen, Esc leave fullscreen |

The seek bar, the jump buttons and the swipe are disabled until the media duration is known.

## Playback progress (1.6.5)

Native playback records where each episode stopped in `playback_progress.json`, a synced and
backed-up data module (schema in [`../data-formats.md`](../data-formats.md), merge in
[`../sync.md`](../sync.md#the-playback-progress-file)).

- **Under 5%** of the episode nothing is written, and an existing resume point is left alone, so
  opening an episode and leaving at once does not erase where it stopped.
- **Between 5% and 95%** the position is written about every five seconds of media, on pause, and
  when playback stops — leaving the player, switching episodes from its menu, or falling back to
  the website player.
- **Past 95%** the resume point is deleted and, for a numbered episode, the episode is marked
  watched in the record with a fresh `modifiedAt`, once per session. Extras only lose their resume
  point.
- **Resuming.** When an episode with a resume point starts, the player seeks there once the duration
  is known and shows a snackbar with **Start over**. The episode screen shows each resume point as
  a bar and “Resume at m:ss”, and its automatic first playback continues the most recently
  stopped unwatched episode before the first unwatched one.
- The website player exposes no position, so it records nothing. No media address or credential is
  ever stored.

Temporary media URLs and credentials are session-only, never synced, backed up or logged.
## 2.0.1 · Watch

Home and details share `openAnimeWatch`. Full builds show saved HTTP(S) pages and episode releases together, preserving the requested episode. Store builds only open valid custom links. Retired `anime1.me` hosts and subdomains are ignored. Clearing or replacing the URL invalidates its mapping while retaining independent bindings. Future playback and downloads extend the same entry point.

## 2.1.0–2.1.3 · Offline Playback, Subtitles & Resource Picker UX

- **Local & SMB offline playback:** Episodes available in any enabled local, Android SAF, or SMB/NAS library display an indicator badge on the `ResourcePicker` episode grid and a **Local Ready / SMB** card leading with a localized season+episode headline above the smaller raw filename (`media_display_label.dart`), alongside a resume progress bar and timestamp.
- **Embedded & external subtitles:** Native playback (`AnimePlayerPage`, `MediaKitAnimePlayer`, `AnimePlayerControls`) supports switching embedded MKV/MP4 subtitle tracks and auto-loading sibling `.ass`/`.ssa`/`.srt`/`.vtt` sidecar files refreshed by `MyAnimeDownloadService.buildPlayableMediaSource`.
- **Portable + synced resume:** Local/SMB playback records path-free `local://` keys in `playback_progress.json` and mirrors resume metadata inside each library's portable SQLite `.myanime_index.db` (merged by newest `updatedAt`; cleared past 95%), with one-shot live-frame seek verification in `AnimePlayerPage` for HTTP/SMB streams.
- **Fansub parsing, sticky filters & multi-page cache persistence:** `MyApps-Resources v1.1.1` recognizes ASCII and Chinese/CJK fansub brackets (`[...]`, `【...】`, `［...］`, `〖...〗`, `〔...〕`), `ResourcePicker` preserves active source filters across episode switches—pruning only dimensions that yield zero matches on the newly selected episode—and persists accumulated paginated **Load more** pages (up to 1,000 releases / 512 KiB) into the anime cache while merging fresh page-1 refreshes on top of previously loaded pages so exiting/re-entering Watch or refreshing never drops older episodes. See [`downloads.md`](downloads.md).
