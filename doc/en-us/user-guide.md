# User Guide

This guide walks through installing MyAnime!!!!!, customizing the interface, adding and matching anime, tracking weekly broadcasts in Japan Standard Time (JST), discovering and playing episodes, managing downloads and SMB/NAS media libraries, using optional AI features, syncing across devices via WebDAV, and querying the desktop Local HTTP API.

## 1. Installation and Build Flavors

Download the latest release package for your platform from [GitHub Releases](https://github.com/YuanZhe-99/MyAnime/releases):

| Platform | Package | Installation |
|---|---|---|
| **Windows** (x64, ARM64) | `MyAnime_<version>_Setup.exe` or `MyAnime_<version>_arm64_Setup.exe` | Run the Inno Setup installer. Registers Start Menu shortcuts and the `.myanimeitem` file association automatically. |
| **macOS** (Apple silicon, Intel) | `MyAnime.dmg` | Open the `.dmg` image and drag **MyAnime!!!!!** into `/Applications`. |
| **Android** (Android 8.0 / API 26+) | `app-release.apk` (`full`) | Open the APK on your phone, tablet, or foldable and allow installation. |
| **iOS** (iOS 13.0+) | `MyAnime_sideload.ipa` (`full`) | Install using AltStore, SideStore, or Sideloadly (or build a signed `store` IPA from source with Xcode). |

### `full` vs. `store` Builds

- **`full` builds** (distributed on GitHub Releases) include all capabilities: multi-source online anime search, background database updates, Anime Garden episode resource lookup, and (on Windows, macOS, and Android) `aria2` / HTTP(S) episode downloads and multi-library SMB/NAS management.
- **`store` builds** (compiled with `--dart-define=FLAVOR=store` for App Store and Google Play compliance) exclude online search, episode resource adapters, download management UI, and native `aria2c` binaries. All offline tracking, series organization, statistics, widgets, local backups, `.myanimeitem` import/export, optional AI, and WebDAV sync features remain available, and metadata synced from a `full` build displays normally.

## 2. Interface, Navigation, and Personalization

Open **Settings › General** to tailor how MyAnime!!!!! looks and adapts to your screen:

- **Theme & Dynamic Color**: Choose **System**, **Light**, or **Dark**. On Android 12 and newer, the palette automatically adapts to your wallpaper (**Material You**); all other platforms use the signature deep-purple Material 3 palette.
- **Interface Style**:
  - **Expressive** (default) — Rounder surfaces, morphing buttons, emphasized headings, and a compact pill-shaped floating navigation bar over scrolling content.
  - **Material 3** — Classic full-width bottom navigation bar and standard Material 3 component geometry.
- **Navigation Position**: Choose **Bottom** (default on all window sizes), **Side on wide screens** (switches to a vertical `NavigationRail` at 600 dp width and above, ideal for phones in landscape, unfolded foldables, tablets, and desktops), or **Side** (always uses a side rail, placed on the **Left** or **Right**).
- **Multi-Column & Split-Pane Views**: On wide, sufficiently square screens (such as unfolded foldables in landscape, tablets in landscape, and desktop windows), Home, Manage, and Stats automatically flow into 1–4 columns (adjustable via the column icon in the top bar), while Anime Detail, Edit/Match, Watch, and Settings split into two side-by-side panes.
- **Profile**: Tap the **Profile** card at the top of Settings (or the circular avatar on the Home bar) to set a synced display name and frame a circular avatar (drag, zoom 1×–8×, and rotate in 90° steps).
- **Language & Kana Tab**: Switch between **English**, **简体中文**, **繁體中文**, and **日本語**, and optionally enable **Kana quick reference** to add a fifth tab with hiragana/katakana tables and pronunciation rules.

### Home-Screen Widgets (Android & iOS)

Add the **MyAnime!!!!! — Up next** widget from your Android launcher or iOS home screen / lock screen (iOS 14+ for the 2×2 `systemSmall` widget; iOS 16+ for the rectangular lock-screen / StandBy strip):
- Displays today's broadcast update count, total aired unwatched episodes, and the earliest unwatched episodes in your queue (updating automatically even while the app is closed).
- Adjust text scaling independently (90%–150%) with live previews under **Settings › Home-screen widgets**.

## 3. Adding, Matching, and Organizing Anime

### Adding & Unified Cross-Source Matching (`full` Builds)
1. Tap **+** on the **Home** or **Manage** tab.
2. Type a title in any language (Japanese, Chinese, English, or Romaji) and search. MyAnime!!!!! queries `bangumi.tv`, MyAnimeList, AniList, `acgsecrets.hk`, and `filmarks.com` simultaneously, backfills zero-result sources across languages, and groups high-confidence matches into unified cards.
3. Select a candidate to enter **Step 2**:
   - Pick preferred field values where databases differ and select cover art from the cross-source gallery.
   - Bind one or more episode resource providers (such as **Anime Garden**) and verify episode numbering alignment with the interactive **Get / Real** offset slider (automatically suggesting an offset when a previous season exists in your library).
4. Tap **Save** (or choose **Manual entry** in Step 1 to enter fields offline, which is the default flow in `store` builds).

### Broadcast Schedules, Late-Night JST & Week Offsets
- **JST schedules & `25:00` slots**: Anime air times are stored in Japan Standard Time. Late-night Japanese broadcasts past midnight (such as `01:00` Thursday) are recorded on their programming day in `25:00` notation (Wednesday `25:00`), keeping calendar placement aligned with official Japanese listings. Under **Settings › General**, you can display the Home calendar grid in **Japan Time (JST)** or **Local Time**, and switch weekday headers between localized names and `日月火水木金土`.
- **Tracking episodes & delays**: Tap any episode chip on the Anime Detail page (or Home queue) to cycle **Unwatched → Watched → Skipped this week**, or adjust **Schedule week offsets** when a broadcast is delayed by a week or premieres with a double episode.
- **Daily reminders**: Enable **Settings › Notifications › Daily reminder** and pick a local time. Mobile devices schedule notifications only on days when you actually have airing or unwatched episodes; desktop builds run a lightweight check while the app is open (including minimized to the system tray).

### Quarter View, Series Linking & Local Archive
- **Quarter vs. Series view**: In **Manage**, browse anime by broadcast quarter (`2026 Q4`, etc., plus **Other** for undated titles) or switch to **View by series** using the inline switch on wide screens or the filter button next to the search bar on compact screens.
- **Series Linking**: MyAnime!!!!! automatically groups seasons, split cours, movies, and OVAs of a work using database relations and normalized titles, and highlights **missing sequels** not yet in your library. Open any anime's **Series** card menu (or the top-bar link icon) to manually link entries, reorder members by drag-and-drop, add the next season with prefilled metadata, or mark an entry standalone.
- **Local Archive & Duplicate Check**: Record personal physical/NAS archive metadata (`BD`/`DVD`/`WEB`/`TV`, `2160p`–`480p`, copy count, storage code) in the **Local Archive** section of the editor and filter by archive status in Manage. Run **Settings › Data › Check Duplicates** at any time to find and merge duplicate entries.

### Background Updates & Review Proposals (`full` Builds)
- While open, full builds periodically refresh external ratings/relations on saved URLs and search for missing metadata on incomplete entries (defaulting to **Don't use cellular data** on mobile and **Always** on desktop).
- Background updates **never overwrite your own fields silently**. Proposed changes appear under the cloud-sync icon on the **Manage** bar (**Available updates**), where you can inspect per-field `old → new` diffs, run a manual **Check for updates**, or apply updates individually or in batch.

## 4. Watching Episodes and Resource Discovery (`full` Builds)

Tap **Watch** on an anime's detail page (or its row on Home):
- **Local & SMB priority**: Episodes already downloaded or indexed in any mounted local, Android SAF, or SMB/NAS library show a badge on the episode grid and a **Local Ready / SMB** card with a saved resume bar.
- **Episode resources (Anime Garden)**: Filter releases by fansub team (supporting both ASCII `[...]` and CJK `【...】` brackets), subtitle language, resolution, or codec. Active filters stay sticky as you switch episodes, and clicking **Load more** caches up to 1,000 releases per anime for fast re-entry. You can copy clean tracker-free BEP-9 magnet links, open the release page, or enqueue a download directly.
- **In-app native player**:
  - **Touch & mouse**: Single-tap toggles controls, double-tap plays/pauses, horizontal drag previews and seeks on release (up to ±90 s), long-press boosts playback speed by `+1.0×` (up to `3.0×`) while held, and the speed menu (`0.25×`–`3.0×`) persists across episodes in the session.
  - **Desktop keyboard shortcuts**: `Space` (play/pause), `←` / `→` (±5 s), `F` (fullscreen), `Esc` (exit fullscreen).
  - **Subtitles & resume**: Switch embedded MKV/MP4 subtitle tracks or external `.ass`/`.ssa`/`.srt`/`.vtt` sidecars from the subtitle menu. Positions between 5% and 95% save automatically (syncing across devices and portable library indexes); passing **95%** clears the resume point and marks the episode **Watched**.
  - *Windows ARM64 note*: Because upstream Windows `libmpv` binaries currently ship for x64 only, Windows ARM64 opens local/SMB video files directly in your default system media player.

## 5. Downloads, Media Libraries, and SMB/NAS (`full` Builds)

Available on **Windows, macOS, and Android `full` builds** via **Manage › Download Tasks** (download icon), **Manage › Media Library** (media icon), and **Settings › Downloads & Organization**:

### Setting Up a Download Engine
- **Android (`full`)**: Ready out of the box — a 16 KB page-aligned `aria2c` engine (`libaria2c.so`) is bundled inside the APK with automatic system CA certificate export and a foreground service notification while downloads or transfers are active.
- **Windows & macOS (`full`)**: Open **Settings › Downloads & Organization** and either:
  - Tap **Install app-private `aria2c`** (downloads a SHA-256-verified standalone binary into MyAnime's private support directory with zero changes to your system `PATH`, Registry, or Homebrew, removable in one tap),
  - Use an existing system `aria2c` installed via `winget install aria2.aria2` / Scoop / Chocolatey (Windows) or `brew install aria2` (macOS),
  - Connect to a **Remote `aria2` JSON-RPC** server on your PC or NAS, or
  - Use the built-in **HTTP(S)** resumable downloader for direct media links.
- Configure global download/upload speed limits, BitTorrent seeding time/ratio presets, peer limits, and one-tap open-source tracker list updates (`ngosang/trackerslist`) in the same page.

### Two-Stage Organization & Multi-Library SMB/NAS
1. **Folder layout**: Pick your year/quarter format (`2026/Q1`, `2026Q1`, `2026/01`, or flat), optional season subfolder, and episode layout (`E03/...`, `E03 - ...`, or original filename) with a live path preview. Active downloads stay isolated in a private staging directory until verified complete, automatically pairing sidecar subtitle files.
2. **Mounting libraries**: Mount a primary local folder (native picker on desktop, security-scoped bookmark on macOS, SAF folder tree on Android), extra local drives, and multiple **SMB2/SMB3 NAS shares**.
   - Every library maintains a portable single-file SQLite index (`.myanime_index.db`) at its root so any other device mounting the same NAS share recognizes every episode, subtitle, and playback resume point immediately without re-scanning folders.
   - When an SMB share is set as your default download target, completed downloads land in your local library first for instant offline playback and automatically queue a verified background move to the SMB share.
   - Non-secret SMB server profiles sync across devices via `media_sources.json`; simply enter the SMB password once on each new device.
3. **Background copy/move & manual-copy auto-matching**:
   - Use **Copy / Move to library…** on any episode or anime group in **Media Library** to transfer media + sidecar subtitles between local storage and NAS shares in the background (tracked in the collapsible transfer tray at the top of Media Library and Download Tasks).
   - Copied video files into your library folder externally? Open **Media Library › Organize › Incremental scan** to automatically match filenames against your anime titles, aliases, and season offsets, review confidence badges, and **Organize & Move** or **Link in place**.

## 6. Statistics, Categories, Recommendations, and Optional AI

- **Statistics & Ranking (`Stats` tab)**: Switch between **Quarter**, **Year**, and **All** scopes to inspect completion counts and scrollable trend charts, or switch to **Ranking** to sort rated anime by your personal overall/sub-scores or by external database ratings (`bangumi.tv`, AniList, MyAnimeList, or their average). Tap the share button to export multi-page PNG ranking/summary cards, `.myanimeitem` bundles, or sorted TXT title lists.
- **Automatic Categories & Recommendations**: Enable **Automatic categories** and **Recommendations** under **Settings › Categories & recommendations**:
  - Records are classified into a 23-category taxonomy using your manual picks first, database genre mappings second, and (optionally) AI gap-filling third.
  - Tap the **What to watch next** button on the **Home** bar to get ranked picks from your own unwatched/backlog library plus missing-sequel cards, complete with **Pin** (survives refresh) and a synced **Trash** (**Not interested** / **Undo** / **Restore**). Each anime detail page also gains a persisted **Related** card of similar titles from your library.
- **Optional AI (`Settings › Categories & recommendations › Use AI features`)**:
  - Off by default. Choose between **System AI** (Android AICore Gemini Nano or iOS/macOS 26+ Apple Intelligence, strictly on-device), **Local models** (download quantized Qwen3.5 or Gemma 4 GGUF models from Hugging Face, or add a custom GGUF repo, executed locally via `llama.cpp` on CPU or optional GPU), or **Online AI sources** (31+ provider templates using your own endpoint and device-local API key, active only after explicit per-host consent and never used as an automatic fallback).

## 7. WebDAV Cloud Sync, Backups, and Data Transfer

### WebDAV Cloud Sync (`Settings › Data › WebDAV Sync`)

1. Back up the device with the most complete data. Pause edits and auto-sync on older clients. Choose a local filesystem and set any custom desktop storage folder before switching.
2. In **Settings → WebDAV Sync**, save the server, account and original folder. Choose **Set up v2 → Check server** and accept the privacy notice. The app uses temporary files in `/MyAnime/v2/` to check competing writes. A custom path gains `v2/` automatically. Do not append it yourself.
3. If no library is registered, choose **Use this device and skip the old cloud data** or **Preview data from the old cloud folder**. The first option never reads old modules, images or locks. The second imports read-only and stops if an old client is syncing or the source changes during reading. Check the modules and differences, then **Confirm and switch to v2**.
4. On other devices, check the same account and folder. An existing library can only be joined. Cloud values are selected by default. Select local changes to carry over individually. The original local files remain available. Repeat the check if another device registers first or the server changes during review.
5. Check the cloud revision and pending count. Use **Sync now** or enable **Auto-sync**. Auto-sync starts off after the switch. Older clients cannot see v2 edits. Finish switching all devices before resuming edits.

After a preview error, retry on the source page or choose this device. If local data changes, refresh the preview and confirm again. Wait on the review page if another operation is running. For unresolved file sync conflicts or unconfirmed uploads, use **Sync now** on the original account and folder. If publication or the local switch is interrupted, keep the folder intact and check for an existing library before continuing.

On Nextcloud, keep the original folder and retry **Check server** once other uploads finish if you see HTTP 423. The app can create missing folders within your chosen path. See [v2 synchronization and recovery](sync.md) before switching. For legacy file sync, continue with these steps.

1. Enter your WebDAV server URL (HTTPS recommended, e.g. Nextcloud, OpenList/AList, Synology, or Koofr), username, and app password, review and accept the per-device data-transfer notice, and tap **Test connection**.
2. Turn on **Auto-sync** (syncs on launch, resume, 30 s after edits, and every 15 minutes while open) or run **Sync now**.
3. **Conflict safety**: Sync merges `anime_data.json` record-by-record using three-way merge and never silently overwrites two-sided edits. If two devices edit the same anime before syncing, MyAnime!!!!! surfaces a conflict notice in Settings/WebDAV so you can compare both versions (or merge fields) manually. Secondary modules (`recommendations.json`, `playback_progress.json`, `profile.json`, `media_sources.json`) merge automatically without conflicts.

### Local Backups, ZIP/Markdown Export & `.myanimeitem` Sharing

If an incremental backup fails, turn off **Incremental backup** and choose **Create backup** to save a full copy. Check your data and referenced images before enabling incremental backups again.
- Turn on **Incremental backup** to record changes in local history. Keep the whole `backups/timeline-v3/` directory when moving the archive. Older apps can still read your existing full backups.
- **Local backups (`Settings › Data › Backup & Restore`)**: Automatic daily backups store deduplicated image blobs (`backups/blobs/`) with configurable retention (3–90 days or forever). Restoring a backup validates all JSON payloads first and **automatically turns off WebDAV auto-sync before writing** so an older backup never accidentally deletes newer records on your other devices; on legacy sync, you can then choose whether to **Force upload** the restored state to WebDAV.
- **ZIP & Markdown (`Settings › Data`)**: Export or import a full portable `.zip` archive of all synced modules and cover/avatar images, or export an LLM-friendly **Markdown** watch history sorted by premiere date.
- **Sharing anime (`.myanimeitem`)**: Tap **Share** on any anime detail page (or in Statistics) to generate a QR-coded PNG card or a `.myanimeitem` file (personal watch states, week offsets, local-archive paths, and series IDs are automatically stripped before sharing). Opening a `.myanimeitem` file on any platform imports it safely with duplicate conflict detection.

## 8. Desktop System Tray and Local HTTP API

On Windows and macOS, **Settings › Desktop** provides:
- **Minimize / Close to system tray** and **Launch at startup** so reminders, auto-sync, and the Local HTTP API remain available in the background.
- **Local HTTP API** (disabled by default; default `localhost:7788`):
  - Binding to a non-loopback address (such as `0.0.0.0` for LAN scripts) requires configuring an **API username and password** (enforcing HTTP Basic Auth on all requests, including loopback).
  - Browser `Origin` headers are restricted to `localhost` / loopback IPs (`403` otherwise); CLI tools and scripts without an `Origin` header work normally.

| Endpoint | Method & Parameters | Purpose |
|---|---|---|
| `/ping` | `GET` | Health check |
| `/anime/list` | `GET ?season=current\|YYYYQn\|unassigned\|all` | Tracked anime items and derived status counts |
| `/anime/unwatched` | `GET` | Currently aired episodes not yet marked watched |
| `/anime/history` | `GET ?season=...` | Completed and historical watch records |
| `/anime/ranking` | `GET ?scoreSource=personal\|external&externalSource=...&field=...&order=...&limit=...` | Personal or external database rankings |
| `/anime/search` | `POST {"query": "...", "language": "...", "limit": 10}` | Multi-source anime metadata search |
| `/anime/add` | `POST { ...anime fields... }` | Add a new anime record to the local library |

## 9. Troubleshooting and Storage Migration

- **Moving the desktop data folder**: Use **Settings › Data › Storage location** on desktop to migrate your entire library (`anime_data.json`, secondary modules, `images/`, `.sync_base/`, `backups/`, and `webdav_config.json`) to another drive or folder while preserving sync base snapshots.
- **Paused WebDAV sync banner**: After upgrading or configuring WebDAV on a new device, open **Settings › Data › WebDAV Sync** once to acknowledge the per-device privacy notice (or resolve a pending record conflict) to resume background auto-sync.
- **Stale NAS index lock or interrupted SMB transfer**: If an SMB connection drops mid-transfer, open **Manage › Media Library** (or **Download Tasks**) and tap **Retry** in the transfer tray after reconnecting; abandoned `.myanime_index.lock` leases automatically recover after 60 seconds.
