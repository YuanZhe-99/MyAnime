// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aiLocalPrivacyPolicy =>
      'Local AI models: You can explicitly download Qwen3.5 0.8B/2B or Gemma 4 E2B (4-bit) from Hugging Face, or, after a warning, a GGUF model you choose from a Hugging Face repository. Listing a repository, reading the start of a file and downloading reveal your IP address to Hugging Face, but send no app records. Files are checked against a SHA-256 pinned to a repository commit and remain on this device, excluded from sync, backups and ZIP exports. Inference runs on your device\'s processor, on its GPU only if you turn that on, and sends no prompts to a server. Removing files keeps existing generated content. Models are never downloaded automatically.';

  @override
  String get aiOnlineSources => 'Online AI sources';

  @override
  String get aiOnlineEmpty => 'No online source configured';

  @override
  String get aiOnlineAdd => 'Add source';

  @override
  String get aiOnlineRemoveBody =>
      'Remove this source and its locally stored API key?';

  @override
  String get aiOnlineName => 'Name';

  @override
  String get aiOnlineModel => 'Model ID';

  @override
  String get aiOnlineSave => 'Save';

  @override
  String get aiOnlineInvalidEndpoint => 'Enter an absolute HTTP or HTTPS URL';

  @override
  String get aiOnlineTestSuccess => 'Connection succeeded';

  @override
  String get aiOnlineTestFailed => 'Connection failed';

  @override
  String get aiOnlinePrivacyTitle => 'Online AI privacy notice';

  @override
  String get aiOnlineRecipient => 'Recipient server';

  @override
  String get aiOnlineSentData =>
      'Category prompts may contain anime titles, tags, descriptions and your category names. Recommendations may contain the titles of anime you have watched or liked and candidate titles. The provider receives these prompts when selected.';

  @override
  String get aiOnlineKeyLocal =>
      'API keys are stored as plaintext on this device only and are excluded from WebDAV sync, backups and ZIP exports.';

  @override
  String get aiOnlineSelectedOnly =>
      'Online AI runs only when you explicitly select this source. It is never an automatic fallback. HTTP connections are not encrypted.';

  @override
  String get aiOnlineEndpoint => 'API endpoint';

  @override
  String get aiOnlineShowKey => 'Show key';

  @override
  String get aiOnlineHideKey => 'Hide key';

  @override
  String get aiOnlineSavedKey => 'Key saved on this device';

  @override
  String get aiOnlineTest => 'Test connection';

  @override
  String get webdavPrivacyTitle => 'WebDAV privacy notice';

  @override
  String get webdavPrivacyIntro =>
      'Review what will be sent before enabling synchronization.';

  @override
  String get webdavPrivacyData => 'Synchronized data';

  @override
  String get webdavPrivacyOptional => 'Referenced images';

  @override
  String get webdavPrivacyDestination => 'Your configured server';

  @override
  String get webdavPrivacyEncryption => 'Storage on the server';

  @override
  String get webdavPrivacyTransport => 'Connection security';

  @override
  String get webdavPrivacyHttps =>
      'HTTPS encrypts data in transit. Server administrators can still read stored data.';

  @override
  String get webdavPrivacyHttp =>
      'HTTP does not encrypt the connection. Data and credentials may be exposed; a private network alone does not provide encryption.';

  @override
  String get webdavPrivacyNoThirdParties =>
      'Sync sends data only to your configured WebDAV server.';

  @override
  String get webdavPrivacyConfirm => 'I understand; continue';

  @override
  String get webdavPrivacyInventory =>
      'Anime library, categories, history and profile';

  @override
  String get webdavPrivacyImages => 'Referenced photos and profile avatar';

  @override
  String get webdavPrivacyPlaintext =>
      'JSON records and images are stored without application-level encryption. Server access determines who can read them.';

  @override
  String get webdavPrivacyPaused =>
      'Sync is paused until you review the privacy notice on this device.';

  @override
  String get webdavPrivacyReview => 'Review notice';

  @override
  String get aiSourceTitle => 'AI source and model';

  @override
  String get aiSourceAuto => 'Automatic (system AI)';

  @override
  String get aiSourceSystem => 'System AI';

  @override
  String get aiSourceNeedsPreparation => 'Prepare the model before use';

  @override
  String get aiLocalModels => 'Local models';

  @override
  String get aiModelInstalled => 'Installed';

  @override
  String get aiModelDownloading => 'Downloading';

  @override
  String get aiModelVerifying => 'Verifying';

  @override
  String get aiModelFailed =>
      'Model operation failed. Check storage and connection, then retry.';

  @override
  String get aiModelNotInstalled => 'Not installed';

  @override
  String get aiModelVerify => 'Verify';

  @override
  String get aiModelRemove => 'Remove model files';

  @override
  String get aiModelRemoveBody =>
      'Only downloaded model files are removed. Model records and generated history are kept.';

  @override
  String get aiSourceClearBody =>
      'The AI source has changed. Clear content generated by the previous source? Keeping it preserves existing content.';

  @override
  String get aiSourceKeep => 'Keep existing content';

  @override
  String get aiActionCancel => 'Cancel';

  @override
  String get appTitle => 'MyAnime!!!!!';

  @override
  String get navHome => 'Home';

  @override
  String get navManage => 'Manage';

  @override
  String get navStats => 'Stats';

  @override
  String get navKana => 'Kana';

  @override
  String get navSettings => 'Settings';

  @override
  String homeAiringOn(String date) {
    return 'Airing on $date';
  }

  @override
  String homeUnwatched(int animeCount, int episodeCount) {
    return 'Unwatched: $animeCount anime, $episodeCount episode(s)';
  }

  @override
  String get homeEmpty => 'No anime yet. Add one to get started!';

  @override
  String get homeCalendarTimeNoteJst => 'Calendar dates use Japan time (UTC+9)';

  @override
  String get homeCalendarTimeNoteLocal =>
      'Calendar dates use device local time; airing times stay in Japan time';

  @override
  String get calendarFormatMonth => 'Month';

  @override
  String get calendarFormatTwoWeeks => '2 weeks';

  @override
  String get calendarFormatWeek => 'Week';

  @override
  String get animeTitle => 'Title';

  @override
  String get animeTitleJa => 'Japanese Title';

  @override
  String get animeSeason => 'Season';

  @override
  String get animeStartEp => 'Start Ep';

  @override
  String get animeEndEp => 'End Ep';

  @override
  String get animeType => 'Type';

  @override
  String get animeTypeAuto => 'Auto';

  @override
  String get animeTypeSingleCour => 'Single Cour';

  @override
  String get animeTypeHalfYear => 'Half Year';

  @override
  String get animeTypeFullYear => 'Full Year';

  @override
  String get animeTypeLongRunning => 'Long Running';

  @override
  String get animeTypeAllAtOnce => 'All at Once';

  @override
  String get animeAirDay => 'Air Day';

  @override
  String get animeAirTime => 'Air Time';

  @override
  String get animeAirTimeHelper => 'Japan time, supports 25:00 format';

  @override
  String get animeFirstAirDate => 'First Air Date';

  @override
  String get animeNotes => 'Notes';

  @override
  String get animeWatchUrl => 'Watch URL';

  @override
  String get animeInfoUrl => 'Info URL';

  @override
  String get animeOpenUrl => 'Watch';

  @override
  String get animeOpenInfoUrl => 'Info';

  @override
  String get animeRating => 'Rating';

  @override
  String get animeRatingOverall => 'Overall';

  @override
  String get animeRatingVisual => 'Visuals/Direction';

  @override
  String get animeRatingStory => 'Story';

  @override
  String get animeRatingCharacter => 'Characters';

  @override
  String get animeRatingMusic => 'Music/Sound';

  @override
  String get animeRatingEnjoyment => 'Enjoyment';

  @override
  String get animeRatingAutoHint =>
      'Optional, 0-10. Overall can be averaged from sub-scores.';

  @override
  String get animeRatingOverallHelper => 'Leave empty to average sub-scores';

  @override
  String get animeRatingInvalid => 'Enter a score from 0 to 10';

  @override
  String get animeRatingManualOverall => 'Manual overall score';

  @override
  String get animeRatingAutoOverall => 'Overall score averaged from sub-scores';

  @override
  String get animeLocalArchive => 'Local Archive';

  @override
  String get animeLocalArchiveHint =>
      'Optional. Whether you keep a downloaded copy.';

  @override
  String get animeLocalArchiveArchived => 'Downloaded locally';

  @override
  String get animeLocalArchiveNone => 'Not downloaded';

  @override
  String get animeArchiveSource => 'Source';

  @override
  String get animeArchiveResolution => 'Resolution';

  @override
  String get animeArchiveOther => 'Other';

  @override
  String get animeArchiveCopies => 'Copies';

  @override
  String get animeArchiveCopiesInvalid => 'Enter a positive whole number';

  @override
  String animeArchiveCopiesValue(int count) {
    return '×$count';
  }

  @override
  String get animeArchiveLocation => 'Repository / Location';

  @override
  String get animeArchiveLocationHint => 'e.g. NAS-01, HDD-C3';

  @override
  String get searchAnimeInfo => 'Search Anime Info';

  @override
  String get searchHint => 'Enter title to search…';

  @override
  String get searchButton => 'Search';

  @override
  String get searchNoResults => 'No results found';

  @override
  String searchCoverFetchFailed(String error) {
    return 'Failed to fetch cover: $error';
  }

  @override
  String get searchCoverImage => 'Cover Image';

  @override
  String get searchFetchCover => 'Fetch';

  @override
  String get searchCurrent => 'Current';

  @override
  String get searchFetched => 'Fetched';

  @override
  String get searchApply => 'Apply';

  @override
  String get searchSort => 'Sort';

  @override
  String get searchSortRelevance => 'Relevance';

  @override
  String get searchSortAirDate => 'First air date';

  @override
  String get searchSortEpisodes => 'Episodes';

  @override
  String get searchSortSource => 'Source';

  @override
  String get searchFilter => 'Filter';

  @override
  String get searchFilterSources => 'Sources';

  @override
  String get searchFilterWithCover => 'Only with cover image';

  @override
  String get searchFilterWithAirDate => 'Only with air date';

  @override
  String get searchFilterReset => 'Reset filters';

  @override
  String get searchGroupBySource => 'Group by source';

  @override
  String searchResultCount(int shown, int total) {
    return '$shown of $total results';
  }

  @override
  String get searchNoMatchingResults => 'No result matches the current filters';

  @override
  String get searchDetailsTitle => 'Result details';

  @override
  String get searchAllTitles => 'All titles';

  @override
  String get searchDetailsHint =>
      'Long-press a result for full titles and details';

  @override
  String get searchExternalMeta => 'Database info';

  @override
  String searchExternalMetaValue(int count, String source) {
    return '$count field(s) from $source';
  }

  @override
  String searchProgressRound1(int done, int total) {
    return 'Searching $done of $total sources…';
  }

  @override
  String searchProgressRound2(int done, int total) {
    return 'Second pass: $done of $total sources…';
  }

  @override
  String get searchSourceFailed => 'failed';

  @override
  String searchSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'no results',
    );
    return '$_temp0';
  }

  @override
  String get animeStudios => 'Studios';

  @override
  String get animeGenres => 'Genres';

  @override
  String get animeFormat => 'Format';

  @override
  String get animeStatus => 'Status';

  @override
  String get animeDuration => 'Duration';

  @override
  String animeDurationValue(int minutes) {
    return '$minutes min/ep';
  }

  @override
  String get animeEndDate => 'Last air date';

  @override
  String get animeAlternateTitles => 'Alternate titles';

  @override
  String get animeExternalMeta => 'Database Info';

  @override
  String get animeExternalRatings => 'External Ratings';

  @override
  String animeExternalVotes(int votes) {
    return '$votes votes';
  }

  @override
  String animeExternalRank(int rank) {
    return 'Rank #$rank';
  }

  @override
  String get animeRefreshMeta => 'Refresh database info';

  @override
  String get animeRefreshMetaDone => 'Database info updated';

  @override
  String animeRefreshMetaFailed(String error) {
    return 'Refresh failed: $error';
  }

  @override
  String get animeRefreshMetaNone => 'No refreshable source page saved';

  @override
  String animeRefreshedAt(String date) {
    return 'Updated $date';
  }

  @override
  String get metaUpdatesTitle => 'Available Updates';

  @override
  String get metaUpdatesTooltip => 'Available updates';

  @override
  String get metaUpdatesEmpty => 'No updates available';

  @override
  String get metaUpdatesEmptyHint =>
      'Records with missing details are checked in the background.';

  @override
  String metaUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count available',
      one: '1 available',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesApply => 'Apply';

  @override
  String get metaUpdatesDismiss => 'Ignore';

  @override
  String get metaUpdatesApplyPage => 'Update this page';

  @override
  String get metaUpdatesApplyAll => 'Update all';

  @override
  String get metaUpdatesConfirmTitle => 'Confirm update';

  @override
  String metaUpdatesConfirmPage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply $count updates on this page?',
      one: 'Apply the update on this page?',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesConfirmAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply all $count updates?',
      one: 'Apply this update?',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesConfirmAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This changes $count records at once. Apply them?',
      one: 'This changes one record. Apply it?',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records updated',
      one: '1 record updated',
      zero: 'No records updated',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesManualPick => 'Needs manual selection';

  @override
  String get metaUpdatesManualPickHint =>
      'No match was clear enough. Open the record and search manually.';

  @override
  String metaUpdatesExcludedManual(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records needing manual selection are excluded',
      one: '1 record needing manual selection is excluded',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesCurrent => 'Current';

  @override
  String get metaUpdatesProposed => 'New';

  @override
  String get metaUpdatesEmptyValue => '(empty)';

  @override
  String metaUpdatesFrom(String source) {
    return 'From $source';
  }

  @override
  String metaUpdatesMatch(int percent) {
    return '$percent% match';
  }

  @override
  String get metaUpdatesNothingSelected => 'Select at least one field';

  @override
  String get metaUpdatesScan => 'Check for updates';

  @override
  String get metaUpdatesScanStop => 'Stop checking';

  @override
  String metaUpdatesScanProgress(int done, int total) {
    return '$done of $total checked';
  }

  @override
  String metaUpdatesScanFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count found',
      one: '1 found',
      zero: 'nothing found yet',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check complete. $count updates found.',
      one: 'Check complete. 1 update found.',
      zero: 'Check complete. No updates found.',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanCancelled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check stopped. $count updates found.',
      one: 'Check stopped. 1 update found.',
      zero: 'Check stopped. Nothing found.',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesScanUpToDate => 'Everything is already up to date';

  @override
  String get metaUpdatesScanOffline => 'No network connection';

  @override
  String get metaUpdatesManualSearch => 'Search manually';

  @override
  String get settingsMetaAutoUpdate => 'Background database updates';

  @override
  String get settingsMetaAutoUpdateDesc =>
      'Refreshes saved database info and looks up records with missing details while the app is open.';

  @override
  String get settingsMetaPolicyOff => 'Off';

  @override
  String get settingsMetaPolicyNoCellular => 'Don\'t use cellular data';

  @override
  String get settingsMetaPolicyAlways => 'Any connection';

  @override
  String get settingsMetaPolicyHint =>
      'Connection type is detected, not whether it is metered — a phone hotspot still reports Wi-Fi.';

  @override
  String get settingsMetaPrefetchCovers => 'Pre-download cover images';

  @override
  String get settingsMetaPrefetchCoversDesc =>
      'Off by default. Covers are the only large data cached; everything else is plain text.';

  @override
  String get copyAction => 'Copy';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get animeEpisodes => 'episodes';

  @override
  String get animeEpisodeList => 'Episodes';

  @override
  String animeEpisodeShort(int ep) {
    return 'EP $ep';
  }

  @override
  String get animeAdd => 'Add Anime';

  @override
  String get animeEdit => 'Edit Anime';

  @override
  String get animeSearchHint => 'Search anime…';

  @override
  String get animeNoResults => 'No anime in this season';

  @override
  String get animeFieldRequired => 'Required';

  @override
  String animeMissingFields(String fields) {
    return 'Please fill in the following fields: $fields';
  }

  @override
  String get animeWatched => 'Watched';

  @override
  String get animeUnwatched => 'Unwatched';

  @override
  String get animeSkipped => 'Skipped';

  @override
  String get animeShiftForward => 'Move forward 1 week (this ep and after)';

  @override
  String get animeShiftBackward => 'Move backward 1 week (this ep and after)';

  @override
  String get animeMarkAllWatched => 'All Watched';

  @override
  String get animeMarkAllUnwatched => 'Unmark All';

  @override
  String get animeResetSchedule => 'Reset Schedule';

  @override
  String get animeResetScheduleConfirm =>
      'Reset all episode date adjustments to the original schedule based on the first air date?';

  @override
  String get animeAbandon => 'Drop';

  @override
  String get animeResume => 'Resume';

  @override
  String get animePrevSeason => 'Prev Season';

  @override
  String get animeNextSeason => 'Next Season';

  @override
  String get seriesTitle => 'Series';

  @override
  String get seriesAuto => 'Grouped automatically';

  @override
  String get seriesCurated => 'Linked by you';

  @override
  String get seriesManage => 'Manage series…';

  @override
  String get seriesLinkTo => 'Link to series…';

  @override
  String get seriesAddNext => 'Add next season';

  @override
  String get seriesRemove => 'Remove from series';

  @override
  String get seriesLetAppDecide => 'Let the app decide';

  @override
  String get seriesSearchHint => 'Search your library';

  @override
  String get seriesSuggestions => 'Suggestions';

  @override
  String get seriesMembers => 'In this series';

  @override
  String get seriesNoMatches => 'No matching anime';

  @override
  String get seriesSaveOrder => 'Save order';

  @override
  String get syncSeriesLinked => 'Series: linked by you';

  @override
  String get syncSeriesStandalone => 'Series: not in any series';

  @override
  String get syncSeriesAuto => 'Series: automatic';

  @override
  String get recommendationsTitle => 'What to watch next';

  @override
  String get recommendationsEmpty =>
      'Nothing to recommend yet. Add anime you have not started, or finish a season to get the next one suggested.';

  @override
  String get recommendationsNotInterested => 'Not interested';

  @override
  String get recommendationsNotInLibrary => 'Not in your library yet';

  @override
  String reasonNextAfter(String title) {
    return 'Next after $title';
  }

  @override
  String reasonLikeCategories(String categories) {
    return 'Like titles you rated highly: $categories';
  }

  @override
  String reasonSameStudio(String title) {
    return 'Same studio as $title';
  }

  @override
  String get reasonCatchUp => 'New episodes to catch up on';

  @override
  String get settingsRecommendations => 'Recommendations';

  @override
  String get settingsRecommendationsDesc =>
      'Suggest what to watch next from your own library. \"Not interested\" hides a suggestion on this device only.';

  @override
  String syncCategories(String list) {
    return 'Categories: $list';
  }

  @override
  String get syncCategoriesAuto => 'Categories: automatic';

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Adventure';

  @override
  String get categoryComedy => 'Comedy';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryRomance => 'Romance';

  @override
  String get categorySliceOfLife => 'Slice of life';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryIsekai => 'Isekai';

  @override
  String get categorySciFi => 'Sci-fi';

  @override
  String get categoryMecha => 'Mecha';

  @override
  String get categoryMystery => 'Mystery';

  @override
  String get categorySuspense => 'Suspense';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryPsychological => 'Psychological';

  @override
  String get categorySupernatural => 'Supernatural';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryMusic => 'Music';

  @override
  String get categorySchool => 'School';

  @override
  String get categoryHistorical => 'Historical';

  @override
  String get categoryMilitary => 'Military';

  @override
  String get categoryGourmet => 'Gourmet';

  @override
  String get categoryHealing => 'Healing';

  @override
  String get categoryMagicalGirl => 'Magical girl';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesEdit => 'Edit categories';

  @override
  String get categoriesReset => 'Reset to automatic';

  @override
  String get categoriesNone => 'No categories';

  @override
  String get categoriesYours => 'Chosen by you';

  @override
  String get settingsAutoCategories => 'Automatic categories';

  @override
  String get settingsAutoCategoriesDesc =>
      'Sort each anime into categories from the genres the databases report. Your own choices always win.';

  @override
  String get aiCategorizeNow => 'Categorise now';

  @override
  String aiCategorizeProgress(int pending, int total) {
    return '$pending of $total still to categorise';
  }

  @override
  String get manageFilterCategory => 'Category';

  @override
  String get manageFilterAllCategories => 'All categories';

  @override
  String seriesMissingSequel(String title, String source) {
    return 'Next: $title ($source)';
  }

  @override
  String get seriesMissingSequelHint =>
      'Listed by the database but not in your library. Tap to add it.';

  @override
  String get seriesSuggestionSpinOff => 'Spin-off';

  @override
  String get seriesSuggestionAlternative => 'Alternative version';

  @override
  String get aiSectionTitle => 'Categories & recommendations';

  @override
  String get aiUseOnDevice => 'Use AI features';

  @override
  String get aiUseOnDeviceDesc =>
      'Off by default. Fills in categories the databases did not provide, writes short reasons for recommendations and short summaries on the Statistics page, with the AI source chosen below. On-device sources keep everything on this device; an online source sends the request to that provider.';

  @override
  String get aiNeedsFeature =>
      'Turn on automatic categories or recommendations first.';

  @override
  String get aiStatusAvailable => 'Ready';

  @override
  String get aiStatusUnavailable => 'Not available on this device';

  @override
  String get aiStatusUnreachable => 'The AI source could not be reached';

  @override
  String get aiStatusUnknown =>
      'The device reported a status this version does not recognise';

  @override
  String get aiStatusDownloadable => 'Needs a one-time download';

  @override
  String get aiStatusDownloading => 'Preparing the model…';

  @override
  String get aiStatusNotEnabled => 'Apple Intelligence is turned off';

  @override
  String get aiStatusUnsupportedApple =>
      'Needs iOS 26 or macOS 26 with Apple Intelligence';

  @override
  String get aiTurnOnAppleIntelligence =>
      'Turn on Apple Intelligence in the Settings app, then check again.';

  @override
  String get aiCheckAgain => 'Check again';

  @override
  String get aiDownload => 'Download';

  @override
  String aiDownloadedBytes(String megabytes) {
    return '$megabytes MB so far';
  }

  @override
  String get aiDownloadNote =>
      'Android downloads the model, not this app, and only when you tap Download.';

  @override
  String get aiPreferFast => 'Use the faster model';

  @override
  String get aiPreferFastBody =>
      'Answers come sooner, and are usually shorter.';

  @override
  String get aiModelStorageNote =>
      'The model belongs to Android and is shared with other apps that use it, so it cannot be removed from here.';

  @override
  String get aiModelAppleNote =>
      'The model is part of Apple Intelligence and is managed by the system.';

  @override
  String get aiTechnicalDetails => 'Technical details';

  @override
  String aiCoreVersion(String version) {
    return 'AICore $version';
  }

  @override
  String get aiCoreMissing => 'AICore is not installed on this device.';

  @override
  String get aiGeneratedLabel => 'Generated on this device — may be wrong';

  @override
  String get aiInsightTitle => 'AI insight';

  @override
  String get aiRegenerate => 'Regenerate';

  @override
  String get aiInsightSkipped => 'The model declined to comment on this data.';

  @override
  String get aiGenerating => 'Thinking…';

  @override
  String get aiQuotaHint =>
      'This device\'s daily limit for the model has been reached. Try again tomorrow.';

  @override
  String get aiForegroundHint =>
      'Keep the app open while the model is working.';

  @override
  String get aiInsightFailed => 'The model could not answer this time.';

  @override
  String aiGeneratedAt(String time) {
    return 'Generated at $time';
  }

  @override
  String get aiOpenSettings => 'Settings';

  @override
  String get aiLanguageUnsupported =>
      'The on-device model cannot write in this language.';

  @override
  String get aiGeneratedOnlineUnknownLabel => 'Generated online — may be wrong';

  @override
  String aiGeneratedOnlineLabel(String provider) {
    return 'Generated online by $provider — may be wrong';
  }

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get commonDelete => 'Confirm Delete';

  @override
  String commonDeleteConfirm(String item) {
    return 'Delete \"$item\"?';
  }

  @override
  String get commonDontAskMinutes => 'Don\'t ask for 5 minutes';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get listColumns => 'Columns';

  @override
  String get listColumnsAuto => 'Auto';

  @override
  String listColumnsCount(int count) {
    return '$count columns';
  }

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsHomeCalendarLayout => 'Home Calendar Style';

  @override
  String get settingsHomeCalendarLayoutLocal => 'Local';

  @override
  String get settingsHomeCalendarLayoutJapanese => 'Japanese (日月火水木金土)';

  @override
  String get settingsWeekStartDay => 'Week Starts On';

  @override
  String get settingsWeekStartLockedJapanese =>
      'Japanese calendar always starts on Sunday';

  @override
  String get settingsHomeCalendarTimeBasis => 'Home Calendar Time';

  @override
  String get settingsHomeCalendarTimeBasisJst => 'Japan Time';

  @override
  String get settingsHomeCalendarTimeBasisLocal => 'Local Time';

  @override
  String get settingsHomeCalendarTimeBasisDesc =>
      'Anime airing times are still calculated in Japan time.';

  @override
  String get settingsReminder => 'Daily Reminder';

  @override
  String get settingsReminderOff => 'Off';

  @override
  String get settingsReminderTime => 'Reminder Time';

  @override
  String get settingsKanaTab => 'Kana quick reference';

  @override
  String get settingsKanaTabDesc =>
      'Show the Kana tab. For kana practice and more, see MyNihongo!!!!!, a separate app.';

  @override
  String get settingsUiStyle => 'Interface style';

  @override
  String get settingsUiStyleDesc =>
      'Expressive uses rounder shapes, bolder titles and a floating navigation bar. Material 3 is the standard look with a full-width bar.';

  @override
  String get settingsUiStyleMaterial3 => 'Material 3';

  @override
  String get settingsUiStyleExpressive => 'Expressive';

  @override
  String get settingsNavPlacement => 'Navigation position';

  @override
  String get settingsNavPlacementDesc =>
      'Bottom everywhere, at the side on wide screens such as unfolded foldables, tablets and desktop, or at the side everywhere (not recommended on phones).';

  @override
  String get settingsNavPlacementBottom => 'Bottom';

  @override
  String get settingsNavPlacementSideOnWide => 'Side on wide';

  @override
  String get settingsNavPlacementSide => 'Side';

  @override
  String get settingsRailSide => 'Side navigation position';

  @override
  String get settingsRailSideDesc =>
      'Which side of the window the navigation rail sits on.';

  @override
  String get settingsRailSideLeft => 'Left';

  @override
  String get settingsRailSideRight => 'Right';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsSelectItem => 'Select an item from the list';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsPrivacyPolicy => 'Privacy Policy';

  @override
  String get settingsLicense => 'License (GPLv3)';

  @override
  String get settingsLicenses => 'Open Source Licenses';

  @override
  String get settingsConfirm => 'Confirm';

  @override
  String get settingsWebDAVSync => 'WebDAV Sync';

  @override
  String get settingsWebDAVServerURL => 'Server URL';

  @override
  String get settingsWebDAVUsername => 'Username';

  @override
  String get settingsWebDAVPassword => 'Password';

  @override
  String get settingsWebDAVRemotePath => 'Remote Path';

  @override
  String get settingsWebDAVNextcloud => 'Nextcloud Preset';

  @override
  String get settingsWebDAVTestConnection => 'Test Connection';

  @override
  String get settingsWebDAVAutoSync => 'Auto-sync';

  @override
  String get settingsWebDAVAutoSyncDesc =>
      'Automatically sync after editing and when the app resumes';

  @override
  String get settingsWebDAVSyncNow => 'Sync Now';

  @override
  String get settingsWebDAVSyncing => 'Syncing…';

  @override
  String get settingsWebDAVDisconnect => 'Disconnect';

  @override
  String get settingsWebDAVConfigSaved => 'Configuration saved';

  @override
  String get settingsWebDAVConfigRemoved => 'Configuration removed';

  @override
  String get settingsWebDAVConnectionSuccess => 'Connection successful';

  @override
  String get settingsWebDAVConnectionFailed => 'Connection failed';

  @override
  String get settingsWebDAVSyncSuccess => 'Sync completed';

  @override
  String get settingsWebDAVSyncFailed => 'Sync failed';

  @override
  String get settingsWebDAVAutoSyncFailed => 'Auto-sync failed';

  @override
  String get settingsWebDAVAutoSyncConflict => 'Auto-sync found conflicts';

  @override
  String get settingsWebDAVLastSuccess => 'Last successful sync';

  @override
  String settingsWebDAVSyncImageWarnings(int count) {
    return 'Sync completed, but $count image(s) failed to transfer';
  }

  @override
  String get settingsWebDAVForceUpload => 'Force Upload';

  @override
  String get settingsWebDAVForceDownload => 'Force Download';

  @override
  String get settingsWebDAVForceUploadConfirmTitle => 'Force upload?';

  @override
  String get settingsWebDAVForceUploadConfirmBody =>
      'This will overwrite all remote data and images with your local copies. Remote changes since the last sync will be lost.';

  @override
  String get settingsWebDAVForceDownloadConfirmTitle => 'Force download?';

  @override
  String get settingsWebDAVForceDownloadConfirmBody =>
      'This will replace all local data and images with the remote copies. Local changes since the last sync will be lost.';

  @override
  String get syncPhaseConnecting => 'Connecting…';

  @override
  String syncPhaseDownloadingData(String file, int current, int total) {
    return 'Downloading $file ($current/$total)';
  }

  @override
  String syncPhaseMerging(String file) {
    return 'Merging $file…';
  }

  @override
  String syncPhaseUploadingData(String file) {
    return 'Uploading $file…';
  }

  @override
  String syncPhaseUploadingImages(int current, int total) {
    return 'Uploading images ($current/$total)';
  }

  @override
  String syncPhaseDownloadingImages(int current, int total) {
    return 'Downloading images ($current/$total)';
  }

  @override
  String get commonOk => 'OK';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupSubtitle => 'Local backups and recovery points';

  @override
  String get backupIncremental => 'Incremental backup';

  @override
  String get backupIncrementalHelp =>
      'Save changes and referenced images. Keep the entire timeline-v3 folder together. Older versions cannot open these recovery points.';

  @override
  String get backupCreate => 'Create Backup';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupAutoBackup => 'Auto Backup';

  @override
  String get backupRetention => 'Retention Period';

  @override
  String get backupKeepForever => 'Keep forever';

  @override
  String backupKeepDays(int days) {
    return '$days days';
  }

  @override
  String backupHistory(int count) {
    return 'History ($count)';
  }

  @override
  String get backupNoBackups => 'No backups yet';

  @override
  String get backupRestore => 'Restore';

  @override
  String get backupRestoreConfirm =>
      'This will overwrite the selected data with the backup. Continue?';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String get backupRestoreFailed => 'Restore failed';

  @override
  String backupRestoreMissingImages(int count) {
    return 'Restored, but $count image(s) were missing from the backup image store';
  }

  @override
  String get backupDeleteConfirm =>
      'Delete this backup? This cannot be undone.';

  @override
  String get backupRestoreModules => 'Select Modules to Restore';

  @override
  String get backupSelectAll => 'Select All';

  @override
  String get backupFailed => 'Backup failed';

  @override
  String get backupAutoBackupDesc => 'Automatically creates one backup per day';

  @override
  String get backupLocalOnlyNote =>
      'Recovery points stay on this device. WebDAV sync only transfers current data.';

  @override
  String get backupLatest => 'Latest backup';

  @override
  String get backupFull => 'Full backup';

  @override
  String get backupProtection => 'Before restore';

  @override
  String backupChangeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '1 change',
    );
    return '$_temp0';
  }

  @override
  String get backupUnchanged => 'No changes since your last backup';

  @override
  String get backupRestoreWarning =>
      'Restoring pauses automatic sync. Check the result before turning it back on.';

  @override
  String get replicaTitle => 'WebDAV v2 · Incremental sync';

  @override
  String get replicaIntro =>
      'Sync only changed records and images. Check the server before switching this device.';

  @override
  String get replicaConfigure =>
      'Save your WebDAV connection first. Keep the original folder path.';

  @override
  String get replicaStart => 'Set up v2';

  @override
  String get replicaCheck => 'Check server';

  @override
  String get replicaDisclosure =>
      'Check this location with temporary test files. After you confirm, this device will use SQLite. Its old local files stay in place. Older apps cannot see new edits. The server can read synced data. Use HTTPS.';

  @override
  String get replicaLocalSource =>
      'Use this device and skip the old cloud data';

  @override
  String get replicaLegacySource => 'Preview data from the old cloud folder';

  @override
  String get replicaChoose =>
      'This folder has no v2 library. Choose the initial data once. Pause editing on older devices before importing old cloud data.';

  @override
  String get replicaJoin => 'Join the existing v2 library';

  @override
  String get replicaInitialize => 'Create the first v2 library here';

  @override
  String get replicaReview => 'Review differences';

  @override
  String get replicaReviewHint =>
      'Expand a row to compare. When joining or importing, cloud values are selected by default. Choose any local changes to keep. Original files stay on this device. Automatic sync starts off.';

  @override
  String get replicaActivate => 'Confirm and switch to v2';

  @override
  String get replicaReady =>
      'This device uses v2. Keep the current server, account and folder.';

  @override
  String get replicaPending => 'Pending changes';

  @override
  String get replicaRevision => 'Cloud revision';

  @override
  String get replicaConflicts => 'Conflicts to review';

  @override
  String get replicaLocal => 'This device';

  @override
  String get replicaCloud => 'Cloud';

  @override
  String get replicaAbsent => 'Absent';

  @override
  String get replicaApply => 'Apply choices';

  @override
  String get replicaPaused =>
      'Publishing is paused after a restore. Check the restored data first. Approving allows the next sync to publish changes, including deletions. Automatic sync stays off.';

  @override
  String get replicaApprove => 'Allow sync after restore';

  @override
  String get replicaFailure =>
      'Could not finish. Check connectivity and available storage, then try again.';

  @override
  String get replicaAddress =>
      'Check the WebDAV address and folder. For Nextcloud, copy the WebDAV address from Files settings.';

  @override
  String get replicaLocked =>
      'The server has locked the file. Let other uploads finish, then try again in the same folder.';

  @override
  String get replicaLimited =>
      'The server is limiting requests. Wait a few minutes and try again.';

  @override
  String get replicaQuota =>
      'The server is out of space. Check your account quota before trying again.';

  @override
  String get replicaServer =>
      'The WebDAV request failed. Check the server and proxy settings, then try again.';

  @override
  String get replicaNetwork =>
      'Could not reach the server. Check your network, the WebDAV address and the HTTPS certificate.';

  @override
  String get replicaUnsupported =>
      'The server failed the concurrent write test. Use a WebDAV server that supports exclusive creation and strong ETags.';

  @override
  String get replicaChanged =>
      'Data changed or another operation is running. Finish any earlier sync or conflict review, then reopen setup.';

  @override
  String get replicaDenied =>
      'Check account credentials and folder permissions.';

  @override
  String get replicaInvalid =>
      'Check the app folder, data format and referenced images. Invalid data cannot be activated.';

  @override
  String get replicaReconnect =>
      'Reconnect to the original server, account and folder. Local v2 data stays on this device.';

  @override
  String get replicaWorking => 'Processing data…';

  @override
  String get replicaVerify => 'Checking local data';

  @override
  String get replicaPublish => 'Uploading and verifying the library';

  @override
  String get replicaInstall => 'Switching local storage';

  @override
  String get replicaRefresh => 'Refresh preview';

  @override
  String get replicaRecheck => 'Check for an existing library';

  @override
  String get replicaBusy =>
      'Another operation is running. Your preview and choices are saved here. Try again when it finishes.';

  @override
  String get replicaLegacyConflict =>
      'There are unresolved changes from file sync. Close setup, choose Sync now and review each conflict.';

  @override
  String get replicaLegacyUncertain =>
      'A previous upload is unconfirmed. Close setup and use Sync now on the original account and folder to check it.';

  @override
  String get replicaLocalChanged =>
      'Local data changed after the preview. Refresh the preview and review the updated data before confirming.';

  @override
  String get replicaRemoteChanged =>
      'The cloud library changed. Check the same folder again and review the latest version.';

  @override
  String get replicaLegacyBusy =>
      'The old cloud folder is locked. Let the old client finish syncing, then preview it again.';

  @override
  String get replicaLegacyEmpty =>
      'No old data was found here. Check the folder, or use this device if it has everything you need.';

  @override
  String get replicaReconcile =>
      'The server may already have registered the library. Keep the folder intact. Check again to join it if present.';

  @override
  String get replicaLocalReview =>
      'Confirm to upload these records and images to the folder shown above and switch this device to SQLite. The original files stay on this device. Auto-sync starts off.';

  @override
  String get replicaSource => 'Choose initial data';

  @override
  String get backupIncrementalFailed =>
      'Incremental backup failed. Turn off Incremental backup and create a full backup first. Then check the data and linked images.';

  @override
  String get replicaImages => 'Images';

  @override
  String get syncPending => 'Local changes waiting to sync';

  @override
  String get syncUncertain =>
      'Upload unconfirmed. The next sync will check the server.';

  @override
  String get syncRetry => 'Next retry';

  @override
  String get backupActionFailed =>
      'Could not finish the backup operation. Check available storage and try again.';

  @override
  String get backupModuleAnime => 'Anime Data';

  @override
  String get backupCorrupt => 'Corrupted';

  @override
  String get backupRestoredSyncDisabled =>
      'Backup restored. Auto-sync has been disabled to protect the restored data.';

  @override
  String get backupForceUploadPrompt =>
      'Upload the restored data to WebDAV now? The remote data will be overwritten with the restored local data.';

  @override
  String get backupForceUploadSkip => 'Not now';

  @override
  String get backupForceUploadDone => 'Force upload completed';

  @override
  String get backupForceUploadFailed => 'Force upload failed';

  @override
  String get exportData => 'Export Data';

  @override
  String get importData => 'Import Data';

  @override
  String get exportSuccess => 'Data exported successfully';

  @override
  String get importSuccess => 'Data imported successfully';

  @override
  String get importFailed => 'Import failed';

  @override
  String get importConfirm =>
      'This will overwrite your current data. Continue?';

  @override
  String get settingsStorageLocation => 'Storage Location';

  @override
  String get settingsStoragePathHint =>
      'Enter a custom directory path for data storage. Leave empty to use default.';

  @override
  String get settingsDirectoryPath => 'Directory Path';

  @override
  String get settingsResetDefault => 'Reset Default';

  @override
  String get settingsResetDefaultLocation =>
      'Storage location reset to default';

  @override
  String get settingsStoragePathUpdated => 'Storage location updated';

  @override
  String get dataMigration => 'Open Data Folder';

  @override
  String get dataMigrationDesc => 'Open the application data directory';

  @override
  String get homeCalendarJst => 'Calendar dates in JST (UTC+9)';

  @override
  String get animeShare => 'Share';

  @override
  String get shareCopied => 'Image copied to clipboard';

  @override
  String get shareCopy => 'Copy';

  @override
  String get shareSaveAs => 'Save As';

  @override
  String get shareSaveAll => 'Save All';

  @override
  String sharePagesLabel(int count) {
    return '$count page(s)';
  }

  @override
  String get shareSaved => 'Image saved';

  @override
  String get shareFailed => 'Share failed';

  @override
  String get shareUrlOptions => 'Include URLs';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsQuarter => 'Quarter';

  @override
  String get statsYear => 'Year';

  @override
  String get statsAll => 'All';

  @override
  String get statsTracked => 'Tracked';

  @override
  String get statsCompleted => 'Completed';

  @override
  String get statsDropped => 'Dropped';

  @override
  String get statsWatching => 'Watching';

  @override
  String get statsNotStarted => 'Not Started';

  @override
  String get statsTrend => 'Trend';

  @override
  String get statsRanking => 'Ranking';

  @override
  String get statsRankingFilters => 'Filters';

  @override
  String get statsRankingTimeFilter => 'Time';

  @override
  String get statsRankingTypeFilter => 'Type';

  @override
  String get statsRankingAllTypes => 'All types';

  @override
  String get statsRankingSortBy => 'Sort by';

  @override
  String get statsRankingScoreSource => 'Score source';

  @override
  String get statsRankingScoreSourcePersonal => 'My rating';

  @override
  String get statsRankingScoreSourceExternal => 'Database';

  @override
  String get statsRankingExternalSource => 'Database source';

  @override
  String get statsRankingExternalAverage => 'Average of all sources';

  @override
  String get statsRankingDescending => 'High to low';

  @override
  String get statsRankingAscending => 'Low to high';

  @override
  String get statsRankingDescShort => 'Desc';

  @override
  String get statsRankingAscShort => 'Asc';

  @override
  String get statsRankingCustomRange => 'Custom range';

  @override
  String get statsRankingSelectYear => 'Select Year';

  @override
  String get statsRankingStartQuarter => 'Start quarter';

  @override
  String get statsRankingEndQuarter => 'End quarter';

  @override
  String get statsRankingEmpty => 'No rated anime matches these filters';

  @override
  String statsRankingCount(int count) {
    return '$count rated anime';
  }

  @override
  String get manageJumpToQuarter => 'Jump to Quarter';

  @override
  String get manageNoSearchResults => 'No matching anime found';

  @override
  String get manageFilterArchive => 'Local archive';

  @override
  String get manageFilterAll => 'All';

  @override
  String get manageFilterArchived => 'Archived';

  @override
  String get manageFilterNotArchived => 'Not archived';

  @override
  String get manageOther => 'Other';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get seasonWinter => 'Winter';

  @override
  String get seasonSpring => 'Spring';

  @override
  String get seasonSummer => 'Summer';

  @override
  String get seasonFall => 'Fall';

  @override
  String reminderAiringToday(int animeCount, int episodeCount) {
    return 'Today: $animeCount anime airing, $episodeCount episode(s)';
  }

  @override
  String reminderUnwatched(int animeCount, int episodeCount) {
    return 'To watch: $animeCount anime, $episodeCount episode(s)';
  }

  @override
  String syncConflictTitle(String name) {
    return 'Sync Conflict: $name';
  }

  @override
  String get syncConflictDesc =>
      'This anime was modified on both devices since last sync.';

  @override
  String get syncLocalVersion => 'Local version:';

  @override
  String get syncRemoteVersion => 'Remote version:';

  @override
  String syncModifiedAt(String time) {
    return 'Modified: $time';
  }

  @override
  String syncEpisodeRange(int start, int end) {
    return 'Episodes: $start–$end';
  }

  @override
  String syncWatched(int count) {
    return 'Watched: $count';
  }

  @override
  String get syncKeepLocal => 'Keep Local';

  @override
  String get syncKeepRemote => 'Keep Remote';

  @override
  String searchEpisodesCount(int count) {
    return '$count eps';
  }

  @override
  String get animeSeasonHint => 'Season 1';

  @override
  String get shareTypeTitle => 'Share Type';

  @override
  String get shareAsImage => 'Share as Image';

  @override
  String get shareAsData => 'Share as Data File';

  @override
  String get shareAsTxt => 'Share as TXT (names only)';

  @override
  String get statsShareTxtEmpty => 'No anime to export';

  @override
  String get importAnimeSuccess => 'Anime imported successfully';

  @override
  String get importAnimeFailed => 'Failed to import anime';

  @override
  String get statsShare => 'Share Statistics';

  @override
  String statsShareSummary(String scope, int count) {
    return '$scope · $count anime';
  }

  @override
  String get importBundleTitle => 'Import Anime';

  @override
  String importBundleCount(int count) {
    return '$count anime found in file';
  }

  @override
  String importBundleConflictTitle(String name) {
    return 'Import Conflict: $name';
  }

  @override
  String get importBundleConflictDesc =>
      'This anime already exists in your library.';

  @override
  String get importBundleLocalVersion => 'Local version:';

  @override
  String get importBundleImportedVersion => 'Imported version:';

  @override
  String get importBundleKeepLocal => 'Keep Local';

  @override
  String get importBundleKeepImport => 'Use Imported';

  @override
  String get importBundleMerge => 'Merge';

  @override
  String importBundleSuccess(int count) {
    return '$count anime imported successfully';
  }

  @override
  String get importBundleNoConflicts => 'No conflicts found, importing all…';

  @override
  String get settingsDuplicateCheck => 'Check Duplicates';

  @override
  String get settingsDuplicateCheckDesc =>
      'Find and merge duplicate anime records';

  @override
  String get duplicateCheckTitle => 'Duplicate Check';

  @override
  String get duplicateCheckEmpty => 'No duplicates found';

  @override
  String duplicateCheckFound(int count) {
    return 'Found $count duplicate group(s)';
  }

  @override
  String get duplicateReasonSameId => 'Same ID';

  @override
  String get duplicateReasonSameUrl => 'Same URL';

  @override
  String get duplicateReasonSameTitleSeason => 'Same title/season';

  @override
  String duplicateGroupLabel(int index, int total, String reason) {
    return 'Group $index/$total: $reason';
  }

  @override
  String get duplicateKeepFirst => 'Keep This';

  @override
  String get duplicateMergeAll => 'Merge All Into This';

  @override
  String get duplicateDeleteOthers => 'Delete Others';

  @override
  String get duplicateResolved => 'Duplicates resolved successfully';

  @override
  String get duplicateResolveConfirm => 'Resolve this duplicate group?';

  @override
  String get addAnimeCreate => 'Create New';

  @override
  String get addAnimeImport => 'Import from File';

  @override
  String get exportAsZip => 'Export as ZIP';

  @override
  String get exportAsZipDesc =>
      'Full data archive (anime data + cover images) for backup or migration';

  @override
  String get exportAsMarkdown => 'Export as Markdown';

  @override
  String get exportAsMarkdownDesc =>
      'Anime list sorted by air date with viewing status, for LLM personalization';

  @override
  String get trayShow => 'Show';

  @override
  String get trayQuit => 'Quit';

  @override
  String get settingsMinimizeToTray => 'Minimize to Tray';

  @override
  String get settingsCloseToTray => 'Close to Tray';

  @override
  String get settingsAutoStart => 'Launch at Startup';

  @override
  String get settingsApiServer => 'API Server Settings';

  @override
  String get settingsApiEnabled => 'Local API Server';

  @override
  String get settingsApiListenAddress => 'Listen Address';

  @override
  String get settingsApiPort => 'Port';

  @override
  String get settingsApiUsername => 'Username';

  @override
  String get settingsApiPassword => 'Password';

  @override
  String settingsApiRunning(int port) {
    return 'Running on port $port';
  }

  @override
  String get settingsApiStopped => 'Stopped';

  @override
  String get settingsApiNeedCredentials =>
      'Set username and password before listening on non-localhost';

  @override
  String get settingsApiRestart => 'Restart Server';

  @override
  String settingsApiRestarted(int port) {
    return 'API server restarted on port $port';
  }

  @override
  String get kanaTitle => 'Kana';

  @override
  String get kanaScriptHiragana => 'Hiragana';

  @override
  String get kanaScriptKatakana => 'Katakana';

  @override
  String get kanaSearchHint => 'Search kana or romaji…';

  @override
  String kanaSearchResults(int count) {
    return 'Matches ($count)';
  }

  @override
  String get kanaNoMatches => 'No matching kana';

  @override
  String get kanaBasicSection => 'Gojūon';

  @override
  String get kanaVoicedSection => 'Dakuten';

  @override
  String get kanaYoonSection => 'Yōon';

  @override
  String get kanaRulesSection => 'Pronunciation';

  @override
  String get kanaRuleMoraTitle => 'One kana, one beat';

  @override
  String get kanaRuleMoraBody =>
      'Each kana is one mora. Keep the rhythm even, like ka-ki-ku-ke-ko.';

  @override
  String get kanaRuleVowelsTitle => 'Stable vowels';

  @override
  String get kanaRuleVowelsBody =>
      'a, i, u, e, o stay short and clean. Do not reduce them like unstressed English vowels.';

  @override
  String get kanaRuleDakutenTitle => 'Dakuten and handakuten';

  @override
  String get kanaRuleDakutenBody =>
      '゛voices consonants: k to g, s to z, t to d, h to b. ゜changes h to p.';

  @override
  String get kanaRuleYoonTitle => 'Yōon combinations';

  @override
  String get kanaRuleYoonBody =>
      'Small ゃ/ゅ/ょ merges with an i-row kana: き + ゃ becomes きゃ kya.';

  @override
  String get kanaRuleSokuonTitle => 'Small tsu';

  @override
  String get kanaRuleSokuonBody =>
      'Small っ/ッ doubles the next consonant with a brief stop, as in まって matte.';

  @override
  String get kanaRuleLongVowelsTitle => 'Long vowels';

  @override
  String get kanaRuleLongVowelsBody =>
      'ー lengthens katakana sounds. In hiragana, おう often sounds like long o, and えい like long e.';

  @override
  String get kanaRuleNTitle => 'ん / ン';

  @override
  String get kanaRuleNBody =>
      'Usually n, but it becomes m before m, b, or p, and a soft nasal before k or g.';

  @override
  String get statsShareStatusTitle => 'Included Statuses';

  @override
  String get statsShareStatusHint => 'Select which viewing statuses to include';

  @override
  String get statsShareLimitTitle => 'Large Image Share';

  @override
  String statsShareLimitWarning(int count) {
    return 'You have $count anime. Generating may take a while.';
  }

  @override
  String get statsShareLimitEnable => 'Set entry limit';

  @override
  String get statsShareLimitCount => 'Limit';

  @override
  String get statsShareLimitPriority => 'Priority order';

  @override
  String get statsSharePriorityRecent => 'Recent (first air date)';

  @override
  String get statsSharePriorityOldest => 'Oldest (first air date)';

  @override
  String get statsShareGenerating => 'Generating image, this may take a while…';

  @override
  String statsShareGeneratingProgress(int done, int total) {
    return 'Loading covers: $done/$total';
  }

  @override
  String statsShareTruncated(int shown, int total) {
    return '$shown of $total anime';
  }

  @override
  String get settingsDesktop => 'Desktop';

  @override
  String get undo => 'Undo';

  @override
  String get backupModuleRecommendations => 'Recommendations';

  @override
  String get recommendationsRefresh => 'Show another batch';

  @override
  String recommendationsRefreshed(int count) {
    return 'Moved $count to the trash';
  }

  @override
  String get recommendationsTrash => 'Trash';

  @override
  String get recommendationsTrashEmpty =>
      'The trash is empty. Anything you mark Not interested, or pass over with a refresh, lands here.';

  @override
  String get recommendationsRestore => 'Restore';

  @override
  String get recommendationsRestoreAll => 'Restore all';

  @override
  String recommendationsTrashedOn(String date) {
    return 'Trashed $date';
  }

  @override
  String get recommendationsTrashSequels => 'Sequels not in your library';

  @override
  String get recommendationsPin => 'Pin';

  @override
  String get recommendationsUnpin => 'Unpin';

  @override
  String get relatedTitle => 'Related';

  @override
  String get relatedEmpty => 'Nothing in your library looks related yet.';

  @override
  String get relatedRefresh => 'Show others';

  @override
  String relatedTrashTitle(String title) {
    return 'Trash · $title';
  }

  @override
  String reasonSharedCategories(String categories) {
    return 'Also $categories';
  }

  @override
  String reasonSharedStudio(String studio) {
    return 'Also by $studio';
  }

  @override
  String get reasonRelatedByDatabase => 'Related in the databases';

  @override
  String get reasonSharedTitle => 'Similar title';

  @override
  String get manageViewQuarter => 'View by quarter';

  @override
  String get manageViewSeries => 'View by series';

  @override
  String get manageSeriesSort => 'Sort series';

  @override
  String get manageSeriesSortLatest => 'Newest premiere first';

  @override
  String get manageSeriesSortTitle => 'Title';

  @override
  String get manageSeriesSortModified => 'Recently edited';

  @override
  String manageSeriesMembers(int count, int completed) {
    return '$count entries · $completed completed';
  }

  @override
  String get episodeMappingHelp =>
      'Confirm this season and its true starting episode. Missing episodes must remain gaps.';

  @override
  String get episodeSourceChanged =>
      'The viewing source changed. Reopen this page.';

  @override
  String episodeMappedLabel(Object local, Object site) {
    return 'Local $local / Site $site';
  }

  @override
  String get episodeUncertain =>
      'Season or starting episode needs confirmation';

  @override
  String get episodeChoose => 'Choose episode page';

  @override
  String get episodeBrowser => 'Open in browser';

  @override
  String get episodeLeaveUnmapped => 'Leave unmapped';

  @override
  String get episodeWebPlayer => 'Website player';

  @override
  String get episodeSpecials => 'Specials and other pages';

  @override
  String get episodeFirst => 'First site episode of this season';

  @override
  String get episodePlaybackFailed =>
      'Playback unavailable. Try the website player or open this episode in your browser.';

  @override
  String get episodeIncomplete =>
      'Directory incomplete. Refresh to retry; the smallest available number is not necessarily the first episode.';

  @override
  String get episodeAuto => 'Automatic';

  @override
  String get episodeMissing => 'No matching episode';

  @override
  String get episodeMappingTitle => 'Episode links';

  @override
  String get episodeDirectoryFailed =>
      'Could not refresh the episode directory. Saved links are still available.';

  @override
  String get episodeGroup => 'Season / title';

  @override
  String get episodeInvalidRange =>
      'Enter a positive starting number and an ending number no smaller than it.';

  @override
  String get episodeCollection => 'Open collection';

  @override
  String get episodeReset => 'Reset to automatic';

  @override
  String get episodeLast => 'Last site episode (optional)';

  @override
  String get episodeNoOverride => 'Use automatic match';

  @override
  String get episodeRefresh => 'Refresh episode directory';

  @override
  String episodeResume(String time) {
    return 'Resume at $time';
  }

  @override
  String episodeResumedFrom(String time) {
    return 'Continuing from $time';
  }

  @override
  String get episodeStartOver => 'Start over';

  @override
  String get episodePlay => 'Play';

  @override
  String get episodePause => 'Pause';

  @override
  String get episodeSeekBack => 'Back 5 seconds';

  @override
  String get episodeSeekForward => 'Forward 5 seconds';

  @override
  String get episodeSpeed => 'Playback speed';

  @override
  String get episodeFullscreen => 'Full screen';

  @override
  String get episodeExitFullscreen => 'Exit full screen';

  @override
  String get backupModulePlayback => 'Playback progress';

  @override
  String get backupModuleProfile => 'Profile';

  @override
  String get backupModuleMediaSources => 'Media sources';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileName => 'Name';

  @override
  String get profileNamePlaceholder => 'Set your name';

  @override
  String get profileEditHint => 'Name and avatar sync across your devices';

  @override
  String get profileChangeAvatar => 'Choose avatar';

  @override
  String get profileRemoveAvatar => 'Remove';

  @override
  String get profileAvatarError => 'This image could not be used';

  @override
  String get profileOpenSettings => 'Profile and settings';

  @override
  String get profileAdjustAvatar => 'Adjust avatar';

  @override
  String get profileAvatarRotate => 'Rotate';

  @override
  String get profileAvatarReset => 'Reset';

  @override
  String get profileAvatarEditorHint =>
      'Drag to move. Pinch or scroll to zoom.';

  @override
  String get aiGpuTitle => 'Use the GPU for local models';

  @override
  String get aiGpuDescription =>
      'Faster where supported. If the GPU fails to load or run a model, the CPU takes over and the app remembers it.';

  @override
  String get aiGpuUnavailable =>
      'No verified GPU support on this device. Local models run on the CPU.';

  @override
  String get aiDiagnosticsCopy => 'Copy';

  @override
  String get aiDiagnosticsCopied => 'Technical details copied';

  @override
  String get aiDiagnosticsNotIncluded => 'Not included in this version';

  @override
  String get aiCustomModelAdd => 'Add a custom model';

  @override
  String get aiCustomModelRepository => 'Hugging Face repository';

  @override
  String get aiCustomModelRepositoryHint =>
      'owner/name or a huggingface.co link';

  @override
  String get aiCustomModelList => 'List files';

  @override
  String get aiCustomModelNoFiles => 'This repository has no GGUF files.';

  @override
  String get aiCustomModelSplit => 'Split into several files — not supported';

  @override
  String aiCustomModelListFailed(String reason) {
    return 'Could not list the repository ($reason)';
  }

  @override
  String get aiCustomModelWarningTitle => 'Unverified model';

  @override
  String get aiCustomModelWarningBody =>
      'This model has not been tested with this app. It may not load, may be slow or run out of memory, and may give poor or wrong answers.';

  @override
  String aiCustomModelArchSupported(String architecture) {
    return 'Architecture: $architecture — supported by the built-in llama.cpp';
  }

  @override
  String aiCustomModelArchUnsupported(String architecture) {
    return 'Architecture: $architecture — not supported by the built-in llama.cpp; it will probably not load';
  }

  @override
  String get aiCustomModelArchUnknown =>
      'Architecture: unknown — the file header could not be read';

  @override
  String aiCustomModelStorage(String size) {
    return 'Needs about $size of storage, and about as much free memory to run';
  }

  @override
  String aiCustomModelLicense(String license) {
    return 'License: $license. Following it is your responsibility.';
  }

  @override
  String get aiCustomModelLicenseUnknown =>
      'License: not stated. Checking it is your responsibility.';

  @override
  String get aiCustomModelAccept => 'I understand this model is not supported';

  @override
  String get aiCustomModelBadge => 'Unverified';

  @override
  String get aiCustomModelRemove => 'Remove from list';

  @override
  String get aiModelRename => 'Rename';

  @override
  String get aiModelAliasHint => 'Leave empty to use the generated name';

  @override
  String get aiModelSave => 'Save';

  @override
  String get aiOnlineAddTitle => 'Add an online source';

  @override
  String get aiOnlineSearch => 'Search';

  @override
  String get aiOnlineEndpointChoice => 'Service endpoint';

  @override
  String get aiOnlineCustomEndpoint => 'Other address';

  @override
  String get aiOnlineDocs => 'Documentation';

  @override
  String get aiOnlineModels => 'Models';

  @override
  String get aiOnlineNoModels =>
      'No models yet. Fetch the source\'s models or add a model ID.';

  @override
  String get aiOnlineFetchModels => 'Fetch models';

  @override
  String aiOnlineFetchFailed(String detail) {
    return 'Could not list the source\'s models ($detail)';
  }

  @override
  String get aiOnlineFromCatalog =>
      'Showing models from the built-in catalog instead. The source may not offer all of them.';

  @override
  String get aiOnlineAddModelId => 'Add model ID';

  @override
  String get aiOnlineModelIdHint => 'For example gpt-4o-mini';

  @override
  String get aiOnlineAlias => 'Name';

  @override
  String get aiOnlineAliasHint => 'Leave empty to use the generated name';

  @override
  String aiOnlineOriginalId(String id) {
    return 'Model ID: $id';
  }

  @override
  String get aiOnlineShowAll => 'Also show non-chat models';

  @override
  String aiOnlineContext(String size) {
    return '$size context';
  }

  @override
  String get aiOnlineSelectModels => 'Choose models';

  @override
  String get aiOnlineDone => 'Done';

  @override
  String get aiOnlineRemoveModel => 'Remove model';

  @override
  String get aiOnlineLocalServer => 'On your own machine';

  @override
  String get widgetToWatch => 'to watch';

  @override
  String get widgetToday => 'Today';

  @override
  String get widgetCaughtUp => 'All caught up';

  @override
  String get widgetNoUpdatesToday => 'Nothing airs today';

  @override
  String get widgetNext => 'Next';

  @override
  String widgetEpisode(String number) {
    return 'EP $number';
  }

  @override
  String widgetSeriesCount(String count) {
    return '$count series';
  }

  @override
  String get settingsWidgets => 'Home-screen widgets';

  @override
  String get settingsWidgetTextSize => 'Widget text size';

  @override
  String get settingsWidgetTextSizeDesc =>
      'Preview below; widgets on your home screen update within a few seconds.';

  @override
  String get settingsWidgetsDesc => 'Text size of each widget, with a preview';

  @override
  String get settingsWidgetLarge => 'Large widget';

  @override
  String get settingsWidgetStrip => 'Strip widget';

  @override
  String get aiSettingsEntryDesc => 'AI source, models and technical details';

  @override
  String get episodeOpenExternal => 'Open in external player';

  @override
  String get manageDownloadsTooltip => 'Downloads';

  @override
  String get manageMediaLibraryTooltip => 'Media library & organize';

  @override
  String get manageViewAndFilters => 'View & filters';

  @override
  String get manageFilters => 'Filters';

  @override
  String get manageFiltersAndSort => 'Filters & sort';

  @override
  String get manageViewMode => 'View';

  @override
  String get manageViewQuarterShort => 'Quarter';

  @override
  String get manageViewSeriesShort => 'Series';

  @override
  String get manageClearFilters => 'Clear filters';

  @override
  String get manageClearSearch => 'Clear search';

  @override
  String get manageDone => 'Done';
}
