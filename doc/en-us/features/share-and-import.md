# Share and File Import

`lib/shared/services/share_service.dart` and `file_open_service.dart` implement outbound sharing (PNG image cards, `.myanimeitem` data files, and TXT title lists) and inbound `.myanimeitem` file import. For the JSON schema see [`../data-formats.md`](../data-formats.md), and for duplicate conflict handling see [`duplicate-detection.md`](duplicate-detection.md).

## Outbound sharing (`share_service.dart`)

- **Single-anime image cards**: Render cover art, titles, season/type/schedule, broadcast progress, notes, optional QR codes for `infoUrl` / `watchUrl`, app logo, and watermark using a fixed light seed palette so shared cards look consistent across devices. `localArchive` and `seriesLink` are never drawn.
- **Ranking & Statistics summary PNG exports**:
  - *Ranking*: Renders active filters, sort order, cover thumbnails, and scores (image-only; warns above 50 rows with an optional top-N row cap).
  - *Statistics summary*: Renders a horizontal bar chart (tracked, completed, dropped) above status-filtered anime rows (selectable derived statuses, progress dialog while covers decode, optional row limit with newest/oldest premiere priority).
  - *Multi-page texture splitting*: Tall exports automatically split across multiple PNG pages before hitting platform GPU texture caps (`_maxImageDimension = 16000`), repeating headers per page and placing the watermark on the final page (shared via Android `ACTION_SEND_MULTIPLE`, iOS `Share.shareXFiles`, or a desktop scrollable multi-page preview with **Save all**).
- **Statistics `.myanimeitem` v2 & TXT exports**: Exports either a personal-data-stripped multi-anime `.myanimeitem` v2 bundle or a dictionary-sorted plain-text title list (`one display title per line`).
- **Platform dispatch**: Android uses `com.yuanzhe.my_anime/share` with `FLAG_ACTIVITY_NEW_TASK`; iOS uses the native share sheet; desktop opens an in-app preview with Copy and Save actions.

## `.myanimeitem` export and import (`file_open_service.dart`)

- **Personal-data stripping on export (`stripPersonalData`)**: Strips `episodeStatuses`, `episodeWeekOffsets`, `localArchive` (personal storage paths), and `seriesLink` (library-local UUID), while retaining `externalMeta`, user `categories` (including `[]`), and public episode-directory mappings (never session cookies or media tokens). Synced secondary files (`recommendations.json`, `playback_progress.json`, `profile.json`, `media_sources.json`; see [`categories-and-recommendations.md`](categories-and-recommendations.md#the-trash)) never enter `.myanimeitem` files.
- **Safe import (`importedCopy`)**:
  - Assigns a fresh UUID and timestamps to every imported anime without overwriting existing records in place, and always drops any incoming `seriesLink` (even from hand-crafted files) so imported titles participate in automatic series grouping.
  - Validates `coverImageExt` (`\.[A-Za-z0-9]{1,5}`, fallback `.jpg`) and `images/<plain name>` paths so crafted files cannot write or reference paths outside `images/`, deleting temporary covers for skipped items.
  - Runs transitive conflict detection ([`duplicate-detection.md`](duplicate-detection.md)) on v2 multi-anime bundles (`showImportBundleFlow`), offering **Keep local**, **Use imported**, or **Merge** per collision.
- **OS file associations**: Registered for `.myanimeitem` across Windows (`installer.iss`), macOS/iOS (`com.yuanzhe.my-anime.myanimeitem` UTI), and Android (`AndroidManifest.xml` intent filters; see [`../platform-notes.md`](../platform-notes.md)).
