# Privacy Policy

Thank you for using MyAnime!!!!!. We take your privacy seriously. This privacy policy explains how the app handles your data.

## Data Collection

MyAnime!!!!! contains no analytics or advertising trackers. User-configured WebDAV sync and an explicitly selected online AI source send the data described below to the server you chose.

## Data Storage

All data you enter in the app — anime information, watch history, cover images, and settings — is stored locally on your device. You may change this to a custom path at any time (Desktop Version Only).

## Network Access

MyAnime!!!!! accesses the internet only in the following situations:

- **Searching for and refreshing anime information** *(full flavor only)*: When you actively search for anime, or refresh the database info on an anime you have already saved, the app sends requests to bangumi.tv, MyAnimeList (Jikan API), AniList (anilist.co), acgsecrets.hk, and filmarks.com to retrieve publicly available anime information such as titles and alternate titles, summaries, cover art, episode counts, broadcast schedules, studios, genres, and those sites' public ratings. Only the search text or the saved source-page address is sent; none of your personal viewing data is included. **This feature is not included in versions distributed through the App Store or Google Play.**
- **Background database updates** *(full flavor only, since 1.5.0)*: While the app is open, it can also perform the requests described above **automatically**, without you pressing anything — refreshing the saved database info on anime you have already added, and looking up anime whose details are incomplete. The same sites, the same request contents, and the same limits apply: only a title or a saved source-page address is ever sent, and none of your personal viewing data is included. Any information found this way that would change one of your own fields is only *proposed*; nothing is written to your records until you confirm it.
- **Covers and summaries of missing sequels** *(full flavor only, since 1.6.3)*: When the databases list a sequel you have not added yet, the app fetches that sequel's public page from the same database (AniList, MyAnimeList or bangumi.tv) and downloads its cover art, to show a small cover and a short summary on the "Not in your library yet" card. Only the sequel's public page address is sent. The small cover and summary are stored in your recommendations file, which syncs to your own WebDAV server if you set one up, and are deleted when you mark the card *Not interested*.
- **Manual update checks** *(full flavor only, since 1.5.1)*: The "Available updates" screen has a **Check for updates** button that performs the same requests immediately, for as many of your anime as need checking. Because you asked for it explicitly, this one button works **even when background updates are switched off**, and it does not consult the Wi-Fi/cellular setting — it is the only way to check when background updates are off. It still refuses to run with no network connection, it shows its progress while it works, and you can stop it at any time. Nothing it finds is written to your records until you confirm it.
  - **On desktop this is on by default. On Android and iOS it defaults to "don't use cellular data"**, so a phone only does this work on Wi-Fi or a wired connection. Note that the app can only detect the *type* of connection, not whether it is billed — a phone hotspot, for example, still appears as Wi-Fi.
  - You can change this at any time, including turning it off entirely, in **Settings → Data → Background database updates**. A separate switch controls whether cover images are downloaded ahead of time; it is off by default.
- **Episode resource lookup** *(full flavor only, since 2.0.0)*: When you open Watch, search/match episode resources, or explicitly turn on automatic resource updates (`autoFetchResources`, off by default), the app queries Anime Garden (`api.animes.garden`) for publicly available episode release metadata. Only titles, Bangumi IDs, or your confirmed resource binding are sent; none of your personal watch history or notes is included. **Not included in store builds.**
- **Episode downloads, optional desktop `aria2c`, tracker lists & SMB/NAS** *(Windows, macOS, and Android full flavor only, since 2.1.0; iOS deferred)*:
  - Downloading an episode via a magnet or HTTP(S) target connects directly to BitTorrent peers/trackers or the media host you chose.
  - Refreshing the BitTorrent tracker list downloads a public open-source tracker list (defaulting to GitHub `ngosang/trackerslist`, or a URL you specify) only when you tap update.
  - On Windows and macOS, tapping one-tap app-private `aria2c` installation downloads a SHA-256-verified standalone binary from GitHub (`motrixapp/aria2`) into the app's own data directory without sending any app data.
  - Adding an SMB/NAS media library or remote `aria2` RPC endpoint connects directly to the server address you configure.
  - Download tasks, local folder paths, SMB passwords, remote `aria2` RPC credentials, staging files, and portable `.myanime_index.db` SQLite library databases stay strictly on your device and are excluded from WebDAV sync, backups, and ZIP exports. When you configure SMB libraries, password-free server coordinates (`media_sources.json`) sync through your own WebDAV server and enter backups/ZIP exports; synced playback progress uses path-free `local://` identifiers. **All download features and native `aria2c` binaries are excluded from store builds.**
- **WebDAV sync**: If you enable WebDAV cloud sync, the app sends your data to a WebDAV server that you configure yourself. The app does not send data to any other server.
- **AI features** *(optional)*: downloading a local model, and requests to an online AI source you selected, as described under AI Features below.

No other network communication takes place.

## Third-Party Services

The full-featured version of the app uses the following third-party data sources for anime search and optional episode resource lookup:

- bangumi.tv
- MyAnimeList (via Jikan API)
- AniList (anilist.co)
- acgsecrets.hk
- filmarks.com
- Anime Garden (`api.animes.garden`, episode resource metadata)

Optional user-initiated downloads in full builds may also fetch public open-source files from GitHub (`ngosang/trackerslist` for tracker lists, `motrixapp/aria2` for desktop app-private `aria2c` binaries).

These services have their own privacy policies, which we encourage you to review. Metadata and resource requests retrieve public anime information; personal library fields are not uploaded.

**Note:** Versions distributed through the App Store and Google Play (store flavor) do not include online search, episode resource lookup, or download features and do not connect to these third-party services.

## AI Features (optional, since 1.6.0)

Automatic categories and short reasons for recommendations can optionally be written by an AI source. This is off by default and runs only after you turn on "Use AI features" in Settings and choose a source under "AI source and model". The app never switches to an online source by itself: "Automatic (system AI)" uses only the AI built into your system. Since 1.9.1 the same source can also write short summaries on the Statistics page.

**What a source is given.** For categories: an anime's titles, format, year, type, episode count, studios and genres. For recommendation reasons, also the suggested titles, your ratings of a few recently finished anime, and which studios and categories you tend to like. Your notes and watch history are never given to it. For the Statistics summaries: counts by viewing status for the period shown and the one before, your most frequent categories and studios, and up to two titles from your backlog; on the ranking view, your ratings and sub-scores and a few titles with their external scores.

**The three kinds of source:**

- **System AI** (since 1.6.0): Gemini Nano through Android AICore, or the model that is part of Apple Intelligence on iOS 26 and macOS 26 or later. It runs on your device. On Android, AICore downloads the model from Google, and only when you tap Download in Settings; on Apple devices the model is managed by the system. Apple's Private Cloud Compute is never used.
- **Local models** (since 1.8.11): Qwen3.5 0.8B or 2B, or Gemma 4 E2B (4-bit), downloaded from Hugging Face only when you tap Download; since 1.9.0 also a GGUF model you choose from a Hugging Face repository, after a warning that it is unverified. Listing a repository, reading the start of a file and downloading reveal your IP address to Hugging Face but send none of your app data. The files are checked against a pinned SHA-256, stay on this device, and are excluded from sync, backups and ZIP exports. They run on your device's processor, on its GPU only if you turn that on; no prompt leaves the device.
- **Online sources** (since 1.8.11): providers you add yourself, with a server address and API key you enter. Only while you have selected one, and only after you accept its privacy notice for that server on this device, the prompts described above are sent to that provider, which handles them under its own privacy policy. An online source is never used as a fallback. API keys are stored as plaintext on this device only and are excluded from sync, backups and ZIP exports. Connections to an `http://` address are not encrypted.

**Where results are kept.** AI categories are cached on this device only; they are neither synced nor backed up. Reasons on the Recommendations page are kept in memory only. Reasons on a detail page's Related list are saved with that list in your recommendations file, which syncs to your own WebDAV server if you set one up and is included in backups. Each result is labelled with where it was generated: on this device, or online with the provider's name. Statistics summaries are cached on this device only and are neither synced nor backed up.

## Data Backup

The app provides a local backup feature. Backup files are stored on your device and include all your anime data and cover images. The storage and management of backup files is entirely under your control.

## Changes to This Policy

This privacy policy may be updated from time to time. Updated versions will be published within the app or on the relevant distribution channels.
