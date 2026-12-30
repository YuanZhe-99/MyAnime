# Privacy Policy

Thank you for using MyAnime!!!!!. We take your privacy seriously. This privacy policy explains how the app stores and handles your data.

## Data Collection

MyAnime!!!!! contains no analytics, telemetry, or advertising trackers. User-configured WebDAV sync and any online AI provider you explicitly select communicate solely with the servers you choose.

## Data Storage

All data you enter in the app — anime records, watch history, ratings, cover images, and preferences — is stored locally on your device. On desktop platforms, choose a custom local data folder before switching to WebDAV v2.

## Network Access

MyAnime!!!!! accesses the network only in the following situations:

- **Searching for and refreshing anime information** *(full flavor only)*: When you search for anime or refresh database metadata on a saved record, the app queries `bangumi.tv`, MyAnimeList (Jikan API), AniList (`anilist.co`), `acgsecrets.hk`, and `filmarks.com` for publicly available metadata (titles, aliases, summaries, cover art, episode counts, broadcast schedules, studios, genres, related works, and public ratings). Only the search query or the saved source URL is sent; personal viewing data is never uploaded. **Not included in App Store or Google Play (`store`) builds.**
- **Background database updates** *(full flavor only)*: While open, the app can automatically refresh saved database URLs and look up incomplete records under the same request limits. Any difference affecting user-owned fields is saved strictly as a local review proposal and never overwrites your record without confirmation. On Android and iOS, background updates default to **Don't use cellular data** (note that link-type detection cannot distinguish a metered Wi-Fi hotspot from fixed Wi-Fi); on desktop they default to **Always**, and you can disable them at any time in **Settings › Data › Background database updates**.
- **Manual update checks** *(full flavor only)*: Tapping **Check for updates** on the **Available updates** page checks eligible records immediately even when background updates are turned off, displaying live progress with instant cancellation.
- **Covers and summaries of missing sequels** *(full flavor only)*: When external database relation metadata lists an unadded sequel for a completed series, the app fetches that sequel's public page and cover thumbnail from AniList, MyAnimeList, or `bangumi.tv`. The small thumbnail and short synopsis are stored in `recommendations.json` (which syncs via your own WebDAV server if configured) and deleted when you dismiss the card.
- **Episode resource lookup** *(full flavor only)*: When you open Watch, bind episode sources, or enable optional automatic resource updates (off by default), the app queries Anime Garden (`api.animes.garden`) using only titles, Bangumi IDs, or confirmed bindings — never watch history or personal notes. **Not included in `store` builds.**
- **Episode downloads, optional desktop `aria2c`, tracker lists & SMB/NAS** *(Windows, macOS, and Android `full` flavor only)*:
  - Downloading an episode via a magnet or HTTP(S) link connects directly to BitTorrent peers/trackers or the target media host.
  - Refreshing the BitTorrent tracker list fetches a public tracker list (defaulting to GitHub `ngosang/trackerslist`, or a custom URL) only when you trigger an update.
  - Tapping one-tap app-private `aria2c` installation on Windows or macOS downloads a SHA-256-verified standalone binary from GitHub (`motrixapp/aria2`) into the app's private support directory without sending any app data.
  - Mounting an SMB/NAS media library or remote `aria2` RPC server connects directly to the server address you configure.
  - Download tasks, local folder paths, SMB passwords, remote `aria2` RPC secrets, staging files, and portable `.myanime_index.db` SQLite databases stay strictly device-local and are excluded from WebDAV sync, backups, and ZIP exports. Non-secret SMB share coordinates (`media_sources.json`) sync via your WebDAV server when configured, and synced playback progress uses path-free `local://` identifiers. **All download features and native `aria2c` binaries are excluded from `store` builds.**
- **WebDAV sync**: When enabled and acknowledged on the device, the app synchronizes registered data modules and referenced images exclusively with the WebDAV server you configure. JSON files and images have no application-layer encryption; use HTTPS endpoints to protect data in transit. The optional v2 check can create missing folders along the path you select and retry a temporary test file if locked. After confirmation, SQLite keeps the current records and history on this device. The server receives record changes and referenced images under v2/. These objects are readable by the server. Use HTTPS. Older local and remote data are retained.
- **AI features** *(optional)*: Model downloads from Hugging Face or requests to an explicitly selected online AI provider, as detailed below.

No other network communication takes place.

## Third-Party Services

Full-flavor builds may query the following public services when you use search, metadata updates, episode resources, or optional download tools:

- `bangumi.tv`
- MyAnimeList (via Jikan API)
- AniList (`anilist.co`)
- `acgsecrets.hk`
- `filmarks.com`
- Anime Garden (`api.animes.garden`)
- GitHub (`ngosang/trackerslist` and `motrixapp/aria2`, on explicit user action only)

Each service operates under its own privacy policy. Versions distributed through the App Store and Google Play (`store` flavor) exclude online search, resource adapters, and download engines and do not contact these services.

## AI Features (Optional)

Automatic categories, short recommendation reasons, and Statistics page insight cards can optionally use an AI model. AI features are **off by default** and run only after you enable **Use AI features** in Settings and choose a source under **AI source and model**. The app never falls back to an online provider automatically.

**What inputs are sent to the model:**
- *Categories*: an anime's titles, release format, year, length type, episode count, studios, and genres.
- *Recommendation reasons*: candidate titles, length, external score average, genres, your top categories/studios, and ratings of up to three recently completed titles.
- *Statistics summaries*: viewing-status counts for the selected and previous period, top categories and studios, up to two backlog titles, and (in Ranking view) personal scores/sub-scores alongside external score comparisons.
- Your personal notes and episode-by-episode watch timestamps are **never** included in AI prompts.

**Available AI source types:**
- **System AI**: Gemini Nano via Android AICore, or Apple Intelligence Foundation Models on iOS 26+ and macOS 26+. Runs strictly on-device (Apple Private Cloud Compute is never used). On Android, AICore downloads the model from Google only when you tap **Download** in Settings.
- **Local models**: Quantized GGUF models (such as Qwen3.5 0.8B/2B or Gemma 4 E2B, or a custom Hugging Face GGUF repository you add after an explicit warning), downloaded from Hugging Face only on user request, verified by SHA-256 for catalog models, and executed locally via `llama.cpp` on CPU (or GPU when explicitly enabled). Model files stay on the device and are excluded from sync, backups, and ZIP exports.
- **Online sources**: Endpoints and API keys you configure yourself. Prompts are sent to an online provider only while that provider's model is explicitly selected and its host-specific privacy notice has been accepted on the current device. API keys are stored only on the device and never enter sync, backups, or ZIP exports.

**Where AI outputs are stored:** AI category caches (`ai_insights.json`) and Statistics insight caches (`ai_insight_cards.json`) are device-local and excluded from sync and backups. Recommendations-page reasons stay in memory only; detail-page Related card reasons are saved inside `recommendations.json` (synced and backed up). Every generated item is labeled with whether it was produced on the device or by a named online provider.

## Data Backup

Local backups are stored in your app data directory and remain under your control. Optional incremental backups keep earlier versions of changed records and referenced images in `backups/timeline-v3/`. They remain on the device and are excluded from WebDAV sync. Keep this folder together when moving recovery points.

## Changes to This Policy

This privacy policy may be updated as features evolve. Updated versions are published in the repository and inside the app under **Settings › About › Privacy Policy**.
