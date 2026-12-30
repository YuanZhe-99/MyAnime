import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @aiLocalPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Local AI models: You can explicitly download Qwen3.5 0.8B/2B or Gemma 4 E2B (4-bit) from Hugging Face, or, after a warning, a GGUF model you choose from a Hugging Face repository. Listing a repository, reading the start of a file and downloading reveal your IP address to Hugging Face, but send no app records. Files are checked against a SHA-256 pinned to a repository commit and remain on this device, excluded from sync, backups and ZIP exports. Inference runs on your device\'s processor, on its GPU only if you turn that on, and sends no prompts to a server. Removing files keeps existing generated content. Models are never downloaded automatically.'**
  String get aiLocalPrivacyPolicy;

  /// No description provided for @aiOnlineSources.
  ///
  /// In en, this message translates to:
  /// **'Online AI sources'**
  String get aiOnlineSources;

  /// No description provided for @aiOnlineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No online source configured'**
  String get aiOnlineEmpty;

  /// No description provided for @aiOnlineAdd.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get aiOnlineAdd;

  /// No description provided for @aiOnlineRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Remove this source and its locally stored API key?'**
  String get aiOnlineRemoveBody;

  /// No description provided for @aiOnlineName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get aiOnlineName;

  /// No description provided for @aiOnlineModel.
  ///
  /// In en, this message translates to:
  /// **'Model ID'**
  String get aiOnlineModel;

  /// No description provided for @aiOnlineSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiOnlineSave;

  /// No description provided for @aiOnlineInvalidEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Enter an absolute HTTP or HTTPS URL'**
  String get aiOnlineInvalidEndpoint;

  /// No description provided for @aiOnlineTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connection succeeded'**
  String get aiOnlineTestSuccess;

  /// No description provided for @aiOnlineTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get aiOnlineTestFailed;

  /// No description provided for @aiOnlinePrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Online AI privacy notice'**
  String get aiOnlinePrivacyTitle;

  /// No description provided for @aiOnlineRecipient.
  ///
  /// In en, this message translates to:
  /// **'Recipient server'**
  String get aiOnlineRecipient;

  /// No description provided for @aiOnlineSentData.
  ///
  /// In en, this message translates to:
  /// **'Category prompts may contain anime titles, tags, descriptions and your category names. Recommendations may contain the titles of anime you have watched or liked and candidate titles. The provider receives these prompts when selected.'**
  String get aiOnlineSentData;

  /// No description provided for @aiOnlineKeyLocal.
  ///
  /// In en, this message translates to:
  /// **'API keys are stored as plaintext on this device only and are excluded from WebDAV sync, backups and ZIP exports.'**
  String get aiOnlineKeyLocal;

  /// No description provided for @aiOnlineSelectedOnly.
  ///
  /// In en, this message translates to:
  /// **'Online AI runs only when you explicitly select this source. It is never an automatic fallback. HTTP connections are not encrypted.'**
  String get aiOnlineSelectedOnly;

  /// No description provided for @aiOnlineEndpoint.
  ///
  /// In en, this message translates to:
  /// **'API endpoint'**
  String get aiOnlineEndpoint;

  /// No description provided for @aiOnlineShowKey.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get aiOnlineShowKey;

  /// No description provided for @aiOnlineHideKey.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get aiOnlineHideKey;

  /// No description provided for @aiOnlineSavedKey.
  ///
  /// In en, this message translates to:
  /// **'Key saved on this device'**
  String get aiOnlineSavedKey;

  /// No description provided for @aiOnlineTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get aiOnlineTest;

  /// No description provided for @webdavPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV privacy notice'**
  String get webdavPrivacyTitle;

  /// No description provided for @webdavPrivacyIntro.
  ///
  /// In en, this message translates to:
  /// **'Review what will be sent before enabling synchronization.'**
  String get webdavPrivacyIntro;

  /// No description provided for @webdavPrivacyData.
  ///
  /// In en, this message translates to:
  /// **'Synchronized data'**
  String get webdavPrivacyData;

  /// No description provided for @webdavPrivacyOptional.
  ///
  /// In en, this message translates to:
  /// **'Referenced images'**
  String get webdavPrivacyOptional;

  /// No description provided for @webdavPrivacyDestination.
  ///
  /// In en, this message translates to:
  /// **'Your configured server'**
  String get webdavPrivacyDestination;

  /// No description provided for @webdavPrivacyEncryption.
  ///
  /// In en, this message translates to:
  /// **'Storage on the server'**
  String get webdavPrivacyEncryption;

  /// No description provided for @webdavPrivacyTransport.
  ///
  /// In en, this message translates to:
  /// **'Connection security'**
  String get webdavPrivacyTransport;

  /// No description provided for @webdavPrivacyHttps.
  ///
  /// In en, this message translates to:
  /// **'HTTPS encrypts data in transit. Server administrators can still read stored data.'**
  String get webdavPrivacyHttps;

  /// No description provided for @webdavPrivacyHttp.
  ///
  /// In en, this message translates to:
  /// **'HTTP does not encrypt the connection. Data and credentials may be exposed; a private network alone does not provide encryption.'**
  String get webdavPrivacyHttp;

  /// No description provided for @webdavPrivacyNoThirdParties.
  ///
  /// In en, this message translates to:
  /// **'Sync sends data only to your configured WebDAV server.'**
  String get webdavPrivacyNoThirdParties;

  /// No description provided for @webdavPrivacyConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand; continue'**
  String get webdavPrivacyConfirm;

  /// No description provided for @webdavPrivacyInventory.
  ///
  /// In en, this message translates to:
  /// **'Anime library, categories, history and profile'**
  String get webdavPrivacyInventory;

  /// No description provided for @webdavPrivacyImages.
  ///
  /// In en, this message translates to:
  /// **'Referenced photos and profile avatar'**
  String get webdavPrivacyImages;

  /// No description provided for @webdavPrivacyPlaintext.
  ///
  /// In en, this message translates to:
  /// **'JSON records and images are stored without application-level encryption. Server access determines who can read them.'**
  String get webdavPrivacyPlaintext;

  /// No description provided for @webdavPrivacyPaused.
  ///
  /// In en, this message translates to:
  /// **'Sync is paused until you review the privacy notice on this device.'**
  String get webdavPrivacyPaused;

  /// No description provided for @webdavPrivacyReview.
  ///
  /// In en, this message translates to:
  /// **'Review notice'**
  String get webdavPrivacyReview;

  /// No description provided for @aiSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'AI source and model'**
  String get aiSourceTitle;

  /// No description provided for @aiSourceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (system AI)'**
  String get aiSourceAuto;

  /// No description provided for @aiSourceSystem.
  ///
  /// In en, this message translates to:
  /// **'System AI'**
  String get aiSourceSystem;

  /// No description provided for @aiSourceNeedsPreparation.
  ///
  /// In en, this message translates to:
  /// **'Prepare the model before use'**
  String get aiSourceNeedsPreparation;

  /// No description provided for @aiLocalModels.
  ///
  /// In en, this message translates to:
  /// **'Local models'**
  String get aiLocalModels;

  /// No description provided for @aiModelInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get aiModelInstalled;

  /// No description provided for @aiModelDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get aiModelDownloading;

  /// No description provided for @aiModelVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get aiModelVerifying;

  /// No description provided for @aiModelFailed.
  ///
  /// In en, this message translates to:
  /// **'Model operation failed. Check storage and connection, then retry.'**
  String get aiModelFailed;

  /// No description provided for @aiModelNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get aiModelNotInstalled;

  /// No description provided for @aiModelVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get aiModelVerify;

  /// No description provided for @aiModelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove model files'**
  String get aiModelRemove;

  /// No description provided for @aiModelRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Only downloaded model files are removed. Model records and generated history are kept.'**
  String get aiModelRemoveBody;

  /// No description provided for @aiSourceClearBody.
  ///
  /// In en, this message translates to:
  /// **'The AI source has changed. Clear content generated by the previous source? Keeping it preserves existing content.'**
  String get aiSourceClearBody;

  /// No description provided for @aiSourceKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep existing content'**
  String get aiSourceKeep;

  /// No description provided for @aiActionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get aiActionCancel;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MyAnime!!!!!'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get navManage;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @navKana.
  ///
  /// In en, this message translates to:
  /// **'Kana'**
  String get navKana;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @homeAiringOn.
  ///
  /// In en, this message translates to:
  /// **'Airing on {date}'**
  String homeAiringOn(String date);

  /// No description provided for @homeUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Unwatched: {animeCount} anime, {episodeCount} episode(s)'**
  String homeUnwatched(int animeCount, int episodeCount);

  /// No description provided for @homeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No anime yet. Add one to get started!'**
  String get homeEmpty;

  /// No description provided for @homeCalendarTimeNoteJst.
  ///
  /// In en, this message translates to:
  /// **'Calendar dates use Japan time (UTC+9)'**
  String get homeCalendarTimeNoteJst;

  /// No description provided for @homeCalendarTimeNoteLocal.
  ///
  /// In en, this message translates to:
  /// **'Calendar dates use device local time; airing times stay in Japan time'**
  String get homeCalendarTimeNoteLocal;

  /// No description provided for @calendarFormatMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarFormatMonth;

  /// No description provided for @calendarFormatTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get calendarFormatTwoWeeks;

  /// No description provided for @calendarFormatWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calendarFormatWeek;

  /// No description provided for @animeTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get animeTitle;

  /// No description provided for @animeTitleJa.
  ///
  /// In en, this message translates to:
  /// **'Japanese Title'**
  String get animeTitleJa;

  /// No description provided for @animeSeason.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get animeSeason;

  /// No description provided for @animeStartEp.
  ///
  /// In en, this message translates to:
  /// **'Start Ep'**
  String get animeStartEp;

  /// No description provided for @animeEndEp.
  ///
  /// In en, this message translates to:
  /// **'End Ep'**
  String get animeEndEp;

  /// No description provided for @animeType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get animeType;

  /// No description provided for @animeTypeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get animeTypeAuto;

  /// No description provided for @animeTypeSingleCour.
  ///
  /// In en, this message translates to:
  /// **'Single Cour'**
  String get animeTypeSingleCour;

  /// No description provided for @animeTypeHalfYear.
  ///
  /// In en, this message translates to:
  /// **'Half Year'**
  String get animeTypeHalfYear;

  /// No description provided for @animeTypeFullYear.
  ///
  /// In en, this message translates to:
  /// **'Full Year'**
  String get animeTypeFullYear;

  /// No description provided for @animeTypeLongRunning.
  ///
  /// In en, this message translates to:
  /// **'Long Running'**
  String get animeTypeLongRunning;

  /// No description provided for @animeTypeAllAtOnce.
  ///
  /// In en, this message translates to:
  /// **'All at Once'**
  String get animeTypeAllAtOnce;

  /// No description provided for @animeAirDay.
  ///
  /// In en, this message translates to:
  /// **'Air Day'**
  String get animeAirDay;

  /// No description provided for @animeAirTime.
  ///
  /// In en, this message translates to:
  /// **'Air Time'**
  String get animeAirTime;

  /// No description provided for @animeAirTimeHelper.
  ///
  /// In en, this message translates to:
  /// **'Japan time, supports 25:00 format'**
  String get animeAirTimeHelper;

  /// No description provided for @animeFirstAirDate.
  ///
  /// In en, this message translates to:
  /// **'First Air Date'**
  String get animeFirstAirDate;

  /// No description provided for @animeNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get animeNotes;

  /// No description provided for @animeWatchUrl.
  ///
  /// In en, this message translates to:
  /// **'Watch URL'**
  String get animeWatchUrl;

  /// No description provided for @animeInfoUrl.
  ///
  /// In en, this message translates to:
  /// **'Info URL'**
  String get animeInfoUrl;

  /// No description provided for @animeOpenUrl.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get animeOpenUrl;

  /// No description provided for @animeOpenInfoUrl.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get animeOpenInfoUrl;

  /// No description provided for @animeRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get animeRating;

  /// No description provided for @animeRatingOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get animeRatingOverall;

  /// No description provided for @animeRatingVisual.
  ///
  /// In en, this message translates to:
  /// **'Visuals/Direction'**
  String get animeRatingVisual;

  /// No description provided for @animeRatingStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get animeRatingStory;

  /// No description provided for @animeRatingCharacter.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get animeRatingCharacter;

  /// No description provided for @animeRatingMusic.
  ///
  /// In en, this message translates to:
  /// **'Music/Sound'**
  String get animeRatingMusic;

  /// No description provided for @animeRatingEnjoyment.
  ///
  /// In en, this message translates to:
  /// **'Enjoyment'**
  String get animeRatingEnjoyment;

  /// No description provided for @animeRatingAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, 0-10. Overall can be averaged from sub-scores.'**
  String get animeRatingAutoHint;

  /// No description provided for @animeRatingOverallHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to average sub-scores'**
  String get animeRatingOverallHelper;

  /// No description provided for @animeRatingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a score from 0 to 10'**
  String get animeRatingInvalid;

  /// No description provided for @animeRatingManualOverall.
  ///
  /// In en, this message translates to:
  /// **'Manual overall score'**
  String get animeRatingManualOverall;

  /// No description provided for @animeRatingAutoOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall score averaged from sub-scores'**
  String get animeRatingAutoOverall;

  /// No description provided for @animeLocalArchive.
  ///
  /// In en, this message translates to:
  /// **'Local Archive'**
  String get animeLocalArchive;

  /// No description provided for @animeLocalArchiveHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Whether you keep a downloaded copy.'**
  String get animeLocalArchiveHint;

  /// No description provided for @animeLocalArchiveArchived.
  ///
  /// In en, this message translates to:
  /// **'Downloaded locally'**
  String get animeLocalArchiveArchived;

  /// No description provided for @animeLocalArchiveNone.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get animeLocalArchiveNone;

  /// No description provided for @animeArchiveSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get animeArchiveSource;

  /// No description provided for @animeArchiveResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get animeArchiveResolution;

  /// No description provided for @animeArchiveOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get animeArchiveOther;

  /// No description provided for @animeArchiveCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get animeArchiveCopies;

  /// No description provided for @animeArchiveCopiesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number'**
  String get animeArchiveCopiesInvalid;

  /// No description provided for @animeArchiveCopiesValue.
  ///
  /// In en, this message translates to:
  /// **'×{count}'**
  String animeArchiveCopiesValue(int count);

  /// No description provided for @animeArchiveLocation.
  ///
  /// In en, this message translates to:
  /// **'Repository / Location'**
  String get animeArchiveLocation;

  /// No description provided for @animeArchiveLocationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. NAS-01, HDD-C3'**
  String get animeArchiveLocationHint;

  /// No description provided for @searchAnimeInfo.
  ///
  /// In en, this message translates to:
  /// **'Search Anime Info'**
  String get searchAnimeInfo;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Enter title to search…'**
  String get searchHint;

  /// No description provided for @searchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchButton;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get searchNoResults;

  /// No description provided for @searchCoverFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to fetch cover: {error}'**
  String searchCoverFetchFailed(String error);

  /// No description provided for @searchCoverImage.
  ///
  /// In en, this message translates to:
  /// **'Cover Image'**
  String get searchCoverImage;

  /// No description provided for @searchFetchCover.
  ///
  /// In en, this message translates to:
  /// **'Fetch'**
  String get searchFetchCover;

  /// No description provided for @searchCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get searchCurrent;

  /// No description provided for @searchFetched.
  ///
  /// In en, this message translates to:
  /// **'Fetched'**
  String get searchFetched;

  /// No description provided for @searchApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get searchApply;

  /// No description provided for @searchSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get searchSort;

  /// No description provided for @searchSortRelevance.
  ///
  /// In en, this message translates to:
  /// **'Relevance'**
  String get searchSortRelevance;

  /// No description provided for @searchSortAirDate.
  ///
  /// In en, this message translates to:
  /// **'First air date'**
  String get searchSortAirDate;

  /// No description provided for @searchSortEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get searchSortEpisodes;

  /// No description provided for @searchSortSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get searchSortSource;

  /// No description provided for @searchFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get searchFilter;

  /// No description provided for @searchFilterSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get searchFilterSources;

  /// No description provided for @searchFilterWithCover.
  ///
  /// In en, this message translates to:
  /// **'Only with cover image'**
  String get searchFilterWithCover;

  /// No description provided for @searchFilterWithAirDate.
  ///
  /// In en, this message translates to:
  /// **'Only with air date'**
  String get searchFilterWithAirDate;

  /// No description provided for @searchFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get searchFilterReset;

  /// No description provided for @searchGroupBySource.
  ///
  /// In en, this message translates to:
  /// **'Group by source'**
  String get searchGroupBySource;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} results'**
  String searchResultCount(int shown, int total);

  /// No description provided for @searchNoMatchingResults.
  ///
  /// In en, this message translates to:
  /// **'No result matches the current filters'**
  String get searchNoMatchingResults;

  /// No description provided for @searchDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Result details'**
  String get searchDetailsTitle;

  /// No description provided for @searchAllTitles.
  ///
  /// In en, this message translates to:
  /// **'All titles'**
  String get searchAllTitles;

  /// No description provided for @searchDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a result for full titles and details'**
  String get searchDetailsHint;

  /// No description provided for @searchExternalMeta.
  ///
  /// In en, this message translates to:
  /// **'Database info'**
  String get searchExternalMeta;

  /// No description provided for @searchExternalMetaValue.
  ///
  /// In en, this message translates to:
  /// **'{count} field(s) from {source}'**
  String searchExternalMetaValue(int count, String source);

  /// No description provided for @searchProgressRound1.
  ///
  /// In en, this message translates to:
  /// **'Searching {done} of {total} sources…'**
  String searchProgressRound1(int done, int total);

  /// No description provided for @searchProgressRound2.
  ///
  /// In en, this message translates to:
  /// **'Second pass: {done} of {total} sources…'**
  String searchProgressRound2(int done, int total);

  /// No description provided for @searchSourceFailed.
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get searchSourceFailed;

  /// No description provided for @searchSourceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no results} =1{1 result} other{{count} results}}'**
  String searchSourceCount(int count);

  /// No description provided for @animeStudios.
  ///
  /// In en, this message translates to:
  /// **'Studios'**
  String get animeStudios;

  /// No description provided for @animeGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get animeGenres;

  /// No description provided for @animeFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get animeFormat;

  /// No description provided for @animeStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get animeStatus;

  /// No description provided for @animeDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get animeDuration;

  /// No description provided for @animeDurationValue.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min/ep'**
  String animeDurationValue(int minutes);

  /// No description provided for @animeEndDate.
  ///
  /// In en, this message translates to:
  /// **'Last air date'**
  String get animeEndDate;

  /// No description provided for @animeAlternateTitles.
  ///
  /// In en, this message translates to:
  /// **'Alternate titles'**
  String get animeAlternateTitles;

  /// No description provided for @animeExternalMeta.
  ///
  /// In en, this message translates to:
  /// **'Database Info'**
  String get animeExternalMeta;

  /// No description provided for @animeExternalRatings.
  ///
  /// In en, this message translates to:
  /// **'External Ratings'**
  String get animeExternalRatings;

  /// No description provided for @animeExternalVotes.
  ///
  /// In en, this message translates to:
  /// **'{votes} votes'**
  String animeExternalVotes(int votes);

  /// No description provided for @animeExternalRank.
  ///
  /// In en, this message translates to:
  /// **'Rank #{rank}'**
  String animeExternalRank(int rank);

  /// No description provided for @animeRefreshMeta.
  ///
  /// In en, this message translates to:
  /// **'Refresh database info'**
  String get animeRefreshMeta;

  /// No description provided for @animeRefreshMetaDone.
  ///
  /// In en, this message translates to:
  /// **'Database info updated'**
  String get animeRefreshMetaDone;

  /// No description provided for @animeRefreshMetaFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed: {error}'**
  String animeRefreshMetaFailed(String error);

  /// No description provided for @animeRefreshMetaNone.
  ///
  /// In en, this message translates to:
  /// **'No refreshable source page saved'**
  String get animeRefreshMetaNone;

  /// No description provided for @animeRefreshedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String animeRefreshedAt(String date);

  /// No description provided for @metaUpdatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Available Updates'**
  String get metaUpdatesTitle;

  /// No description provided for @metaUpdatesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Available updates'**
  String get metaUpdatesTooltip;

  /// No description provided for @metaUpdatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No updates available'**
  String get metaUpdatesEmpty;

  /// No description provided for @metaUpdatesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Records with missing details are checked in the background.'**
  String get metaUpdatesEmptyHint;

  /// No description provided for @metaUpdatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 available} other{{count} available}}'**
  String metaUpdatesCount(int count);

  /// No description provided for @metaUpdatesApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get metaUpdatesApply;

  /// No description provided for @metaUpdatesDismiss.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get metaUpdatesDismiss;

  /// No description provided for @metaUpdatesApplyPage.
  ///
  /// In en, this message translates to:
  /// **'Update this page'**
  String get metaUpdatesApplyPage;

  /// No description provided for @metaUpdatesApplyAll.
  ///
  /// In en, this message translates to:
  /// **'Update all'**
  String get metaUpdatesApplyAll;

  /// No description provided for @metaUpdatesConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm update'**
  String get metaUpdatesConfirmTitle;

  /// No description provided for @metaUpdatesConfirmPage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Apply the update on this page?} other{Apply {count} updates on this page?}}'**
  String metaUpdatesConfirmPage(int count);

  /// No description provided for @metaUpdatesConfirmAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Apply this update?} other{Apply all {count} updates?}}'**
  String metaUpdatesConfirmAll(int count);

  /// No description provided for @metaUpdatesConfirmAgain.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This changes one record. Apply it?} other{This changes {count} records at once. Apply them?}}'**
  String metaUpdatesConfirmAgain(int count);

  /// No description provided for @metaUpdatesApplied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No records updated} =1{1 record updated} other{{count} records updated}}'**
  String metaUpdatesApplied(int count);

  /// No description provided for @metaUpdatesManualPick.
  ///
  /// In en, this message translates to:
  /// **'Needs manual selection'**
  String get metaUpdatesManualPick;

  /// No description provided for @metaUpdatesManualPickHint.
  ///
  /// In en, this message translates to:
  /// **'No match was clear enough. Open the record and search manually.'**
  String get metaUpdatesManualPickHint;

  /// No description provided for @metaUpdatesExcludedManual.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record needing manual selection is excluded} other{{count} records needing manual selection are excluded}}'**
  String metaUpdatesExcludedManual(int count);

  /// No description provided for @metaUpdatesCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get metaUpdatesCurrent;

  /// No description provided for @metaUpdatesProposed.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get metaUpdatesProposed;

  /// No description provided for @metaUpdatesEmptyValue.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get metaUpdatesEmptyValue;

  /// No description provided for @metaUpdatesFrom.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String metaUpdatesFrom(String source);

  /// No description provided for @metaUpdatesMatch.
  ///
  /// In en, this message translates to:
  /// **'{percent}% match'**
  String metaUpdatesMatch(int percent);

  /// No description provided for @metaUpdatesNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Select at least one field'**
  String get metaUpdatesNothingSelected;

  /// No description provided for @metaUpdatesScan.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get metaUpdatesScan;

  /// No description provided for @metaUpdatesScanStop.
  ///
  /// In en, this message translates to:
  /// **'Stop checking'**
  String get metaUpdatesScanStop;

  /// No description provided for @metaUpdatesScanProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} checked'**
  String metaUpdatesScanProgress(int done, int total);

  /// No description provided for @metaUpdatesScanFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nothing found yet} =1{1 found} other{{count} found}}'**
  String metaUpdatesScanFound(int count);

  /// No description provided for @metaUpdatesScanDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Check complete. No updates found.} =1{Check complete. 1 update found.} other{Check complete. {count} updates found.}}'**
  String metaUpdatesScanDone(int count);

  /// No description provided for @metaUpdatesScanCancelled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Check stopped. Nothing found.} =1{Check stopped. 1 update found.} other{Check stopped. {count} updates found.}}'**
  String metaUpdatesScanCancelled(int count);

  /// No description provided for @metaUpdatesScanUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Everything is already up to date'**
  String get metaUpdatesScanUpToDate;

  /// No description provided for @metaUpdatesScanOffline.
  ///
  /// In en, this message translates to:
  /// **'No network connection'**
  String get metaUpdatesScanOffline;

  /// No description provided for @metaUpdatesManualSearch.
  ///
  /// In en, this message translates to:
  /// **'Search manually'**
  String get metaUpdatesManualSearch;

  /// No description provided for @settingsMetaAutoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Background database updates'**
  String get settingsMetaAutoUpdate;

  /// No description provided for @settingsMetaAutoUpdateDesc.
  ///
  /// In en, this message translates to:
  /// **'Refreshes saved database info and looks up records with missing details while the app is open.'**
  String get settingsMetaAutoUpdateDesc;

  /// No description provided for @settingsMetaPolicyOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsMetaPolicyOff;

  /// No description provided for @settingsMetaPolicyNoCellular.
  ///
  /// In en, this message translates to:
  /// **'Don\'t use cellular data'**
  String get settingsMetaPolicyNoCellular;

  /// No description provided for @settingsMetaPolicyAlways.
  ///
  /// In en, this message translates to:
  /// **'Any connection'**
  String get settingsMetaPolicyAlways;

  /// No description provided for @settingsMetaPolicyHint.
  ///
  /// In en, this message translates to:
  /// **'Connection type is detected, not whether it is metered — a phone hotspot still reports Wi-Fi.'**
  String get settingsMetaPolicyHint;

  /// No description provided for @settingsMetaPrefetchCovers.
  ///
  /// In en, this message translates to:
  /// **'Pre-download cover images'**
  String get settingsMetaPrefetchCovers;

  /// No description provided for @settingsMetaPrefetchCoversDesc.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Covers are the only large data cached; everything else is plain text.'**
  String get settingsMetaPrefetchCoversDesc;

  /// No description provided for @copyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyAction;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @animeEpisodes.
  ///
  /// In en, this message translates to:
  /// **'episodes'**
  String get animeEpisodes;

  /// No description provided for @animeEpisodeList.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get animeEpisodeList;

  /// No description provided for @animeEpisodeShort.
  ///
  /// In en, this message translates to:
  /// **'EP {ep}'**
  String animeEpisodeShort(int ep);

  /// No description provided for @animeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Anime'**
  String get animeAdd;

  /// No description provided for @animeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Anime'**
  String get animeEdit;

  /// No description provided for @animeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search anime…'**
  String get animeSearchHint;

  /// No description provided for @animeNoResults.
  ///
  /// In en, this message translates to:
  /// **'No anime in this season'**
  String get animeNoResults;

  /// No description provided for @animeFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get animeFieldRequired;

  /// No description provided for @animeMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill in the following fields: {fields}'**
  String animeMissingFields(String fields);

  /// No description provided for @animeWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get animeWatched;

  /// No description provided for @animeUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Unwatched'**
  String get animeUnwatched;

  /// No description provided for @animeSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get animeSkipped;

  /// No description provided for @animeShiftForward.
  ///
  /// In en, this message translates to:
  /// **'Move forward 1 week (this ep and after)'**
  String get animeShiftForward;

  /// No description provided for @animeShiftBackward.
  ///
  /// In en, this message translates to:
  /// **'Move backward 1 week (this ep and after)'**
  String get animeShiftBackward;

  /// No description provided for @animeMarkAllWatched.
  ///
  /// In en, this message translates to:
  /// **'All Watched'**
  String get animeMarkAllWatched;

  /// No description provided for @animeMarkAllUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Unmark All'**
  String get animeMarkAllUnwatched;

  /// No description provided for @animeResetSchedule.
  ///
  /// In en, this message translates to:
  /// **'Reset Schedule'**
  String get animeResetSchedule;

  /// No description provided for @animeResetScheduleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all episode date adjustments to the original schedule based on the first air date?'**
  String get animeResetScheduleConfirm;

  /// No description provided for @animeAbandon.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get animeAbandon;

  /// No description provided for @animeResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get animeResume;

  /// No description provided for @animePrevSeason.
  ///
  /// In en, this message translates to:
  /// **'Prev Season'**
  String get animePrevSeason;

  /// No description provided for @animeNextSeason.
  ///
  /// In en, this message translates to:
  /// **'Next Season'**
  String get animeNextSeason;

  /// No description provided for @seriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get seriesTitle;

  /// No description provided for @seriesAuto.
  ///
  /// In en, this message translates to:
  /// **'Grouped automatically'**
  String get seriesAuto;

  /// No description provided for @seriesCurated.
  ///
  /// In en, this message translates to:
  /// **'Linked by you'**
  String get seriesCurated;

  /// No description provided for @seriesManage.
  ///
  /// In en, this message translates to:
  /// **'Manage series…'**
  String get seriesManage;

  /// No description provided for @seriesLinkTo.
  ///
  /// In en, this message translates to:
  /// **'Link to series…'**
  String get seriesLinkTo;

  /// No description provided for @seriesAddNext.
  ///
  /// In en, this message translates to:
  /// **'Add next season'**
  String get seriesAddNext;

  /// No description provided for @seriesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from series'**
  String get seriesRemove;

  /// No description provided for @seriesLetAppDecide.
  ///
  /// In en, this message translates to:
  /// **'Let the app decide'**
  String get seriesLetAppDecide;

  /// No description provided for @seriesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get seriesSearchHint;

  /// No description provided for @seriesSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get seriesSuggestions;

  /// No description provided for @seriesMembers.
  ///
  /// In en, this message translates to:
  /// **'In this series'**
  String get seriesMembers;

  /// No description provided for @seriesNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching anime'**
  String get seriesNoMatches;

  /// No description provided for @seriesSaveOrder.
  ///
  /// In en, this message translates to:
  /// **'Save order'**
  String get seriesSaveOrder;

  /// No description provided for @syncSeriesLinked.
  ///
  /// In en, this message translates to:
  /// **'Series: linked by you'**
  String get syncSeriesLinked;

  /// No description provided for @syncSeriesStandalone.
  ///
  /// In en, this message translates to:
  /// **'Series: not in any series'**
  String get syncSeriesStandalone;

  /// No description provided for @syncSeriesAuto.
  ///
  /// In en, this message translates to:
  /// **'Series: automatic'**
  String get syncSeriesAuto;

  /// No description provided for @recommendationsTitle.
  ///
  /// In en, this message translates to:
  /// **'What to watch next'**
  String get recommendationsTitle;

  /// No description provided for @recommendationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to recommend yet. Add anime you have not started, or finish a season to get the next one suggested.'**
  String get recommendationsEmpty;

  /// No description provided for @recommendationsNotInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get recommendationsNotInterested;

  /// No description provided for @recommendationsNotInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Not in your library yet'**
  String get recommendationsNotInLibrary;

  /// No description provided for @reasonNextAfter.
  ///
  /// In en, this message translates to:
  /// **'Next after {title}'**
  String reasonNextAfter(String title);

  /// No description provided for @reasonLikeCategories.
  ///
  /// In en, this message translates to:
  /// **'Like titles you rated highly: {categories}'**
  String reasonLikeCategories(String categories);

  /// No description provided for @reasonSameStudio.
  ///
  /// In en, this message translates to:
  /// **'Same studio as {title}'**
  String reasonSameStudio(String title);

  /// No description provided for @reasonCatchUp.
  ///
  /// In en, this message translates to:
  /// **'New episodes to catch up on'**
  String get reasonCatchUp;

  /// No description provided for @settingsRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get settingsRecommendations;

  /// No description provided for @settingsRecommendationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Suggest what to watch next from your own library. \"Not interested\" hides a suggestion on this device only.'**
  String get settingsRecommendationsDesc;

  /// No description provided for @syncCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories: {list}'**
  String syncCategories(String list);

  /// No description provided for @syncCategoriesAuto.
  ///
  /// In en, this message translates to:
  /// **'Categories: automatic'**
  String get syncCategoriesAuto;

  /// No description provided for @categoryAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get categoryAction;

  /// No description provided for @categoryAdventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get categoryAdventure;

  /// No description provided for @categoryComedy.
  ///
  /// In en, this message translates to:
  /// **'Comedy'**
  String get categoryComedy;

  /// No description provided for @categoryDrama.
  ///
  /// In en, this message translates to:
  /// **'Drama'**
  String get categoryDrama;

  /// No description provided for @categoryRomance.
  ///
  /// In en, this message translates to:
  /// **'Romance'**
  String get categoryRomance;

  /// No description provided for @categorySliceOfLife.
  ///
  /// In en, this message translates to:
  /// **'Slice of life'**
  String get categorySliceOfLife;

  /// No description provided for @categoryFantasy.
  ///
  /// In en, this message translates to:
  /// **'Fantasy'**
  String get categoryFantasy;

  /// No description provided for @categoryIsekai.
  ///
  /// In en, this message translates to:
  /// **'Isekai'**
  String get categoryIsekai;

  /// No description provided for @categorySciFi.
  ///
  /// In en, this message translates to:
  /// **'Sci-fi'**
  String get categorySciFi;

  /// No description provided for @categoryMecha.
  ///
  /// In en, this message translates to:
  /// **'Mecha'**
  String get categoryMecha;

  /// No description provided for @categoryMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery'**
  String get categoryMystery;

  /// No description provided for @categorySuspense.
  ///
  /// In en, this message translates to:
  /// **'Suspense'**
  String get categorySuspense;

  /// No description provided for @categoryHorror.
  ///
  /// In en, this message translates to:
  /// **'Horror'**
  String get categoryHorror;

  /// No description provided for @categoryPsychological.
  ///
  /// In en, this message translates to:
  /// **'Psychological'**
  String get categoryPsychological;

  /// No description provided for @categorySupernatural.
  ///
  /// In en, this message translates to:
  /// **'Supernatural'**
  String get categorySupernatural;

  /// No description provided for @categorySports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get categorySports;

  /// No description provided for @categoryMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get categoryMusic;

  /// No description provided for @categorySchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get categorySchool;

  /// No description provided for @categoryHistorical.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get categoryHistorical;

  /// No description provided for @categoryMilitary.
  ///
  /// In en, this message translates to:
  /// **'Military'**
  String get categoryMilitary;

  /// No description provided for @categoryGourmet.
  ///
  /// In en, this message translates to:
  /// **'Gourmet'**
  String get categoryGourmet;

  /// No description provided for @categoryHealing.
  ///
  /// In en, this message translates to:
  /// **'Healing'**
  String get categoryHealing;

  /// No description provided for @categoryMagicalGirl.
  ///
  /// In en, this message translates to:
  /// **'Magical girl'**
  String get categoryMagicalGirl;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit categories'**
  String get categoriesEdit;

  /// No description provided for @categoriesReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to automatic'**
  String get categoriesReset;

  /// No description provided for @categoriesNone.
  ///
  /// In en, this message translates to:
  /// **'No categories'**
  String get categoriesNone;

  /// No description provided for @categoriesYours.
  ///
  /// In en, this message translates to:
  /// **'Chosen by you'**
  String get categoriesYours;

  /// No description provided for @settingsAutoCategories.
  ///
  /// In en, this message translates to:
  /// **'Automatic categories'**
  String get settingsAutoCategories;

  /// No description provided for @settingsAutoCategoriesDesc.
  ///
  /// In en, this message translates to:
  /// **'Sort each anime into categories from the genres the databases report. Your own choices always win.'**
  String get settingsAutoCategoriesDesc;

  /// No description provided for @aiCategorizeNow.
  ///
  /// In en, this message translates to:
  /// **'Categorise now'**
  String get aiCategorizeNow;

  /// No description provided for @aiCategorizeProgress.
  ///
  /// In en, this message translates to:
  /// **'{pending} of {total} still to categorise'**
  String aiCategorizeProgress(int pending, int total);

  /// No description provided for @manageFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get manageFilterCategory;

  /// No description provided for @manageFilterAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get manageFilterAllCategories;

  /// No description provided for @seriesMissingSequel.
  ///
  /// In en, this message translates to:
  /// **'Next: {title} ({source})'**
  String seriesMissingSequel(String title, String source);

  /// No description provided for @seriesMissingSequelHint.
  ///
  /// In en, this message translates to:
  /// **'Listed by the database but not in your library. Tap to add it.'**
  String get seriesMissingSequelHint;

  /// No description provided for @seriesSuggestionSpinOff.
  ///
  /// In en, this message translates to:
  /// **'Spin-off'**
  String get seriesSuggestionSpinOff;

  /// No description provided for @seriesSuggestionAlternative.
  ///
  /// In en, this message translates to:
  /// **'Alternative version'**
  String get seriesSuggestionAlternative;

  /// No description provided for @aiSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories & recommendations'**
  String get aiSectionTitle;

  /// No description provided for @aiUseOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Use AI features'**
  String get aiUseOnDevice;

  /// No description provided for @aiUseOnDeviceDesc.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Fills in categories the databases did not provide, writes short reasons for recommendations and short summaries on the Statistics page, with the AI source chosen below. On-device sources keep everything on this device; an online source sends the request to that provider.'**
  String get aiUseOnDeviceDesc;

  /// No description provided for @aiNeedsFeature.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic categories or recommendations first.'**
  String get aiNeedsFeature;

  /// No description provided for @aiStatusAvailable.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get aiStatusAvailable;

  /// No description provided for @aiStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get aiStatusUnavailable;

  /// No description provided for @aiStatusUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The AI source could not be reached'**
  String get aiStatusUnreachable;

  /// No description provided for @aiStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'The device reported a status this version does not recognise'**
  String get aiStatusUnknown;

  /// No description provided for @aiStatusDownloadable.
  ///
  /// In en, this message translates to:
  /// **'Needs a one-time download'**
  String get aiStatusDownloadable;

  /// No description provided for @aiStatusDownloading.
  ///
  /// In en, this message translates to:
  /// **'Preparing the model…'**
  String get aiStatusDownloading;

  /// No description provided for @aiStatusNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Apple Intelligence is turned off'**
  String get aiStatusNotEnabled;

  /// No description provided for @aiStatusUnsupportedApple.
  ///
  /// In en, this message translates to:
  /// **'Needs iOS 26 or macOS 26 with Apple Intelligence'**
  String get aiStatusUnsupportedApple;

  /// No description provided for @aiTurnOnAppleIntelligence.
  ///
  /// In en, this message translates to:
  /// **'Turn on Apple Intelligence in the Settings app, then check again.'**
  String get aiTurnOnAppleIntelligence;

  /// No description provided for @aiCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get aiCheckAgain;

  /// No description provided for @aiDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get aiDownload;

  /// No description provided for @aiDownloadedBytes.
  ///
  /// In en, this message translates to:
  /// **'{megabytes} MB so far'**
  String aiDownloadedBytes(String megabytes);

  /// No description provided for @aiDownloadNote.
  ///
  /// In en, this message translates to:
  /// **'Android downloads the model, not this app, and only when you tap Download.'**
  String get aiDownloadNote;

  /// No description provided for @aiPreferFast.
  ///
  /// In en, this message translates to:
  /// **'Use the faster model'**
  String get aiPreferFast;

  /// No description provided for @aiPreferFastBody.
  ///
  /// In en, this message translates to:
  /// **'Answers come sooner, and are usually shorter.'**
  String get aiPreferFastBody;

  /// No description provided for @aiModelStorageNote.
  ///
  /// In en, this message translates to:
  /// **'The model belongs to Android and is shared with other apps that use it, so it cannot be removed from here.'**
  String get aiModelStorageNote;

  /// No description provided for @aiModelAppleNote.
  ///
  /// In en, this message translates to:
  /// **'The model is part of Apple Intelligence and is managed by the system.'**
  String get aiModelAppleNote;

  /// No description provided for @aiTechnicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get aiTechnicalDetails;

  /// No description provided for @aiCoreVersion.
  ///
  /// In en, this message translates to:
  /// **'AICore {version}'**
  String aiCoreVersion(String version);

  /// No description provided for @aiCoreMissing.
  ///
  /// In en, this message translates to:
  /// **'AICore is not installed on this device.'**
  String get aiCoreMissing;

  /// No description provided for @aiGeneratedLabel.
  ///
  /// In en, this message translates to:
  /// **'Generated on this device — may be wrong'**
  String get aiGeneratedLabel;

  /// No description provided for @aiInsightTitle.
  ///
  /// In en, this message translates to:
  /// **'AI insight'**
  String get aiInsightTitle;

  /// No description provided for @aiRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiRegenerate;

  /// No description provided for @aiInsightSkipped.
  ///
  /// In en, this message translates to:
  /// **'The model declined to comment on this data.'**
  String get aiInsightSkipped;

  /// No description provided for @aiGenerating.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiGenerating;

  /// No description provided for @aiQuotaHint.
  ///
  /// In en, this message translates to:
  /// **'This device\'s daily limit for the model has been reached. Try again tomorrow.'**
  String get aiQuotaHint;

  /// No description provided for @aiForegroundHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open while the model is working.'**
  String get aiForegroundHint;

  /// No description provided for @aiInsightFailed.
  ///
  /// In en, this message translates to:
  /// **'The model could not answer this time.'**
  String get aiInsightFailed;

  /// No description provided for @aiGeneratedAt.
  ///
  /// In en, this message translates to:
  /// **'Generated at {time}'**
  String aiGeneratedAt(String time);

  /// No description provided for @aiOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get aiOpenSettings;

  /// No description provided for @aiLanguageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The on-device model cannot write in this language.'**
  String get aiLanguageUnsupported;

  /// No description provided for @aiGeneratedOnlineUnknownLabel.
  ///
  /// In en, this message translates to:
  /// **'Generated online — may be wrong'**
  String get aiGeneratedOnlineUnknownLabel;

  /// No description provided for @aiGeneratedOnlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Generated online by {provider} — may be wrong'**
  String aiGeneratedOnlineLabel(String provider);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete'**
  String get commonDelete;

  /// No description provided for @commonDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{item}\"?'**
  String commonDeleteConfirm(String item);

  /// No description provided for @commonDontAskMinutes.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for 5 minutes'**
  String get commonDontAskMinutes;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @listColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get listColumns;

  /// No description provided for @listColumnsAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get listColumnsAuto;

  /// No description provided for @listColumnsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} columns'**
  String listColumnsCount(int count);

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsHomeCalendarLayout.
  ///
  /// In en, this message translates to:
  /// **'Home Calendar Style'**
  String get settingsHomeCalendarLayout;

  /// No description provided for @settingsHomeCalendarLayoutLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get settingsHomeCalendarLayoutLocal;

  /// No description provided for @settingsHomeCalendarLayoutJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese (日月火水木金土)'**
  String get settingsHomeCalendarLayoutJapanese;

  /// No description provided for @settingsWeekStartDay.
  ///
  /// In en, this message translates to:
  /// **'Week Starts On'**
  String get settingsWeekStartDay;

  /// No description provided for @settingsWeekStartLockedJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese calendar always starts on Sunday'**
  String get settingsWeekStartLockedJapanese;

  /// No description provided for @settingsHomeCalendarTimeBasis.
  ///
  /// In en, this message translates to:
  /// **'Home Calendar Time'**
  String get settingsHomeCalendarTimeBasis;

  /// No description provided for @settingsHomeCalendarTimeBasisJst.
  ///
  /// In en, this message translates to:
  /// **'Japan Time'**
  String get settingsHomeCalendarTimeBasisJst;

  /// No description provided for @settingsHomeCalendarTimeBasisLocal.
  ///
  /// In en, this message translates to:
  /// **'Local Time'**
  String get settingsHomeCalendarTimeBasisLocal;

  /// No description provided for @settingsHomeCalendarTimeBasisDesc.
  ///
  /// In en, this message translates to:
  /// **'Anime airing times are still calculated in Japan time.'**
  String get settingsHomeCalendarTimeBasisDesc;

  /// No description provided for @settingsReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily Reminder'**
  String get settingsReminder;

  /// No description provided for @settingsReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsReminderOff;

  /// No description provided for @settingsReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get settingsReminderTime;

  /// No description provided for @settingsKanaTab.
  ///
  /// In en, this message translates to:
  /// **'Kana quick reference'**
  String get settingsKanaTab;

  /// No description provided for @settingsKanaTabDesc.
  ///
  /// In en, this message translates to:
  /// **'Show the Kana tab. For kana practice and more, see MyNihongo!!!!!, a separate app.'**
  String get settingsKanaTabDesc;

  /// No description provided for @settingsUiStyle.
  ///
  /// In en, this message translates to:
  /// **'Interface style'**
  String get settingsUiStyle;

  /// No description provided for @settingsUiStyleDesc.
  ///
  /// In en, this message translates to:
  /// **'Expressive uses rounder shapes, bolder titles and a floating navigation bar. Material 3 is the standard look with a full-width bar.'**
  String get settingsUiStyleDesc;

  /// No description provided for @settingsUiStyleMaterial3.
  ///
  /// In en, this message translates to:
  /// **'Material 3'**
  String get settingsUiStyleMaterial3;

  /// No description provided for @settingsUiStyleExpressive.
  ///
  /// In en, this message translates to:
  /// **'Expressive'**
  String get settingsUiStyleExpressive;

  /// No description provided for @settingsNavPlacement.
  ///
  /// In en, this message translates to:
  /// **'Navigation position'**
  String get settingsNavPlacement;

  /// No description provided for @settingsNavPlacementDesc.
  ///
  /// In en, this message translates to:
  /// **'Bottom everywhere, at the side on wide screens such as unfolded foldables, tablets and desktop, or at the side everywhere (not recommended on phones).'**
  String get settingsNavPlacementDesc;

  /// No description provided for @settingsNavPlacementBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get settingsNavPlacementBottom;

  /// No description provided for @settingsNavPlacementSideOnWide.
  ///
  /// In en, this message translates to:
  /// **'Side on wide'**
  String get settingsNavPlacementSideOnWide;

  /// No description provided for @settingsNavPlacementSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get settingsNavPlacementSide;

  /// No description provided for @settingsRailSide.
  ///
  /// In en, this message translates to:
  /// **'Side navigation position'**
  String get settingsRailSide;

  /// No description provided for @settingsRailSideDesc.
  ///
  /// In en, this message translates to:
  /// **'Which side of the window the navigation rail sits on.'**
  String get settingsRailSideDesc;

  /// No description provided for @settingsRailSideLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get settingsRailSideLeft;

  /// No description provided for @settingsRailSideRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get settingsRailSideRight;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsSelectItem.
  ///
  /// In en, this message translates to:
  /// **'Select an item from the list'**
  String get settingsSelectItem;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsLicense.
  ///
  /// In en, this message translates to:
  /// **'License (GPLv3)'**
  String get settingsLicense;

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get settingsLicenses;

  /// No description provided for @settingsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get settingsConfirm;

  /// No description provided for @settingsWebDAVSync.
  ///
  /// In en, this message translates to:
  /// **'WebDAV Sync'**
  String get settingsWebDAVSync;

  /// No description provided for @settingsWebDAVServerURL.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get settingsWebDAVServerURL;

  /// No description provided for @settingsWebDAVUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get settingsWebDAVUsername;

  /// No description provided for @settingsWebDAVPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsWebDAVPassword;

  /// No description provided for @settingsWebDAVRemotePath.
  ///
  /// In en, this message translates to:
  /// **'Remote Path'**
  String get settingsWebDAVRemotePath;

  /// No description provided for @settingsWebDAVNextcloud.
  ///
  /// In en, this message translates to:
  /// **'Nextcloud Preset'**
  String get settingsWebDAVNextcloud;

  /// No description provided for @settingsWebDAVTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get settingsWebDAVTestConnection;

  /// No description provided for @settingsWebDAVAutoSync.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync'**
  String get settingsWebDAVAutoSync;

  /// No description provided for @settingsWebDAVAutoSyncDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically sync after editing and when the app resumes'**
  String get settingsWebDAVAutoSyncDesc;

  /// No description provided for @settingsWebDAVSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get settingsWebDAVSyncNow;

  /// No description provided for @settingsWebDAVSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get settingsWebDAVSyncing;

  /// No description provided for @settingsWebDAVDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get settingsWebDAVDisconnect;

  /// No description provided for @settingsWebDAVConfigSaved.
  ///
  /// In en, this message translates to:
  /// **'Configuration saved'**
  String get settingsWebDAVConfigSaved;

  /// No description provided for @settingsWebDAVConfigRemoved.
  ///
  /// In en, this message translates to:
  /// **'Configuration removed'**
  String get settingsWebDAVConfigRemoved;

  /// No description provided for @settingsWebDAVConnectionSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connection successful'**
  String get settingsWebDAVConnectionSuccess;

  /// No description provided for @settingsWebDAVConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get settingsWebDAVConnectionFailed;

  /// No description provided for @settingsWebDAVSyncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sync completed'**
  String get settingsWebDAVSyncSuccess;

  /// No description provided for @settingsWebDAVSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get settingsWebDAVSyncFailed;

  /// No description provided for @settingsWebDAVAutoSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync failed'**
  String get settingsWebDAVAutoSyncFailed;

  /// No description provided for @settingsWebDAVAutoSyncConflict.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync found conflicts'**
  String get settingsWebDAVAutoSyncConflict;

  /// No description provided for @settingsWebDAVLastSuccess.
  ///
  /// In en, this message translates to:
  /// **'Last successful sync'**
  String get settingsWebDAVLastSuccess;

  /// No description provided for @settingsWebDAVSyncImageWarnings.
  ///
  /// In en, this message translates to:
  /// **'Sync completed, but {count} image(s) failed to transfer'**
  String settingsWebDAVSyncImageWarnings(int count);

  /// No description provided for @settingsWebDAVForceUpload.
  ///
  /// In en, this message translates to:
  /// **'Force Upload'**
  String get settingsWebDAVForceUpload;

  /// No description provided for @settingsWebDAVForceDownload.
  ///
  /// In en, this message translates to:
  /// **'Force Download'**
  String get settingsWebDAVForceDownload;

  /// No description provided for @settingsWebDAVForceUploadConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Force upload?'**
  String get settingsWebDAVForceUploadConfirmTitle;

  /// No description provided for @settingsWebDAVForceUploadConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will overwrite all remote data and images with your local copies. Remote changes since the last sync will be lost.'**
  String get settingsWebDAVForceUploadConfirmBody;

  /// No description provided for @settingsWebDAVForceDownloadConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Force download?'**
  String get settingsWebDAVForceDownloadConfirmTitle;

  /// No description provided for @settingsWebDAVForceDownloadConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will replace all local data and images with the remote copies. Local changes since the last sync will be lost.'**
  String get settingsWebDAVForceDownloadConfirmBody;

  /// No description provided for @syncPhaseConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get syncPhaseConnecting;

  /// No description provided for @syncPhaseDownloadingData.
  ///
  /// In en, this message translates to:
  /// **'Downloading {file} ({current}/{total})'**
  String syncPhaseDownloadingData(String file, int current, int total);

  /// No description provided for @syncPhaseMerging.
  ///
  /// In en, this message translates to:
  /// **'Merging {file}…'**
  String syncPhaseMerging(String file);

  /// No description provided for @syncPhaseUploadingData.
  ///
  /// In en, this message translates to:
  /// **'Uploading {file}…'**
  String syncPhaseUploadingData(String file);

  /// No description provided for @syncPhaseUploadingImages.
  ///
  /// In en, this message translates to:
  /// **'Uploading images ({current}/{total})'**
  String syncPhaseUploadingImages(int current, int total);

  /// No description provided for @syncPhaseDownloadingImages.
  ///
  /// In en, this message translates to:
  /// **'Downloading images ({current}/{total})'**
  String syncPhaseDownloadingImages(int current, int total);

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local backups and recovery points'**
  String get backupSubtitle;

  /// No description provided for @backupIncremental.
  ///
  /// In en, this message translates to:
  /// **'Incremental backup'**
  String get backupIncremental;

  /// No description provided for @backupIncrementalHelp.
  ///
  /// In en, this message translates to:
  /// **'Save changes and referenced images. Keep the entire timeline-v3 folder together. Older versions cannot open these recovery points.'**
  String get backupIncrementalHelp;

  /// No description provided for @backupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create Backup'**
  String get backupCreate;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupCreated;

  /// No description provided for @backupAutoBackup.
  ///
  /// In en, this message translates to:
  /// **'Auto Backup'**
  String get backupAutoBackup;

  /// No description provided for @backupRetention.
  ///
  /// In en, this message translates to:
  /// **'Retention Period'**
  String get backupRetention;

  /// No description provided for @backupKeepForever.
  ///
  /// In en, this message translates to:
  /// **'Keep forever'**
  String get backupKeepForever;

  /// No description provided for @backupKeepDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String backupKeepDays(int days);

  /// No description provided for @backupHistory.
  ///
  /// In en, this message translates to:
  /// **'History ({count})'**
  String backupHistory(int count);

  /// No description provided for @backupNoBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get backupNoBackups;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestore;

  /// No description provided for @backupRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will overwrite the selected data with the backup. Continue?'**
  String get backupRestoreConfirm;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get backupRestoreFailed;

  /// No description provided for @backupRestoreMissingImages.
  ///
  /// In en, this message translates to:
  /// **'Restored, but {count} image(s) were missing from the backup image store'**
  String backupRestoreMissingImages(int count);

  /// No description provided for @backupDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this backup? This cannot be undone.'**
  String get backupDeleteConfirm;

  /// No description provided for @backupRestoreModules.
  ///
  /// In en, this message translates to:
  /// **'Select Modules to Restore'**
  String get backupRestoreModules;

  /// No description provided for @backupSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get backupSelectAll;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get backupFailed;

  /// No description provided for @backupAutoBackupDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically creates one backup per day'**
  String get backupAutoBackupDesc;

  /// No description provided for @backupLocalOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Recovery points stay on this device. WebDAV sync only transfers current data.'**
  String get backupLocalOnlyNote;

  /// No description provided for @backupLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest backup'**
  String get backupLatest;

  /// No description provided for @backupFull.
  ///
  /// In en, this message translates to:
  /// **'Full backup'**
  String get backupFull;

  /// No description provided for @backupProtection.
  ///
  /// In en, this message translates to:
  /// **'Before restore'**
  String get backupProtection;

  /// No description provided for @backupChangeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change} other{{count} changes}}'**
  String backupChangeCount(int count);

  /// No description provided for @backupUnchanged.
  ///
  /// In en, this message translates to:
  /// **'No changes since your last backup'**
  String get backupUnchanged;

  /// No description provided for @backupRestoreWarning.
  ///
  /// In en, this message translates to:
  /// **'Restoring pauses automatic sync. Check the result before turning it back on.'**
  String get backupRestoreWarning;

  /// No description provided for @replicaTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV v2 · Incremental sync'**
  String get replicaTitle;

  /// No description provided for @replicaIntro.
  ///
  /// In en, this message translates to:
  /// **'Sync only changed records and images. Check the server before switching this device.'**
  String get replicaIntro;

  /// No description provided for @replicaConfigure.
  ///
  /// In en, this message translates to:
  /// **'Save your WebDAV connection first. Keep the original folder path.'**
  String get replicaConfigure;

  /// No description provided for @replicaStart.
  ///
  /// In en, this message translates to:
  /// **'Set up v2'**
  String get replicaStart;

  /// No description provided for @replicaCheck.
  ///
  /// In en, this message translates to:
  /// **'Check server'**
  String get replicaCheck;

  /// No description provided for @replicaDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Check this location with temporary test files. After you confirm, this device will use SQLite. Its old local files stay in place. Older apps cannot see new edits. The server can read synced data. Use HTTPS.'**
  String get replicaDisclosure;

  /// No description provided for @replicaLocalSource.
  ///
  /// In en, this message translates to:
  /// **'Use this device and skip the old cloud data'**
  String get replicaLocalSource;

  /// No description provided for @replicaLegacySource.
  ///
  /// In en, this message translates to:
  /// **'Preview data from the old cloud folder'**
  String get replicaLegacySource;

  /// No description provided for @replicaChoose.
  ///
  /// In en, this message translates to:
  /// **'This folder has no v2 library. Choose the initial data once. Pause editing on older devices before importing old cloud data.'**
  String get replicaChoose;

  /// No description provided for @replicaJoin.
  ///
  /// In en, this message translates to:
  /// **'Join the existing v2 library'**
  String get replicaJoin;

  /// No description provided for @replicaInitialize.
  ///
  /// In en, this message translates to:
  /// **'Create the first v2 library here'**
  String get replicaInitialize;

  /// No description provided for @replicaReview.
  ///
  /// In en, this message translates to:
  /// **'Review differences'**
  String get replicaReview;

  /// No description provided for @replicaReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Expand a row to compare. When joining or importing, cloud values are selected by default. Choose any local changes to keep. Original files stay on this device. Automatic sync starts off.'**
  String get replicaReviewHint;

  /// No description provided for @replicaActivate.
  ///
  /// In en, this message translates to:
  /// **'Confirm and switch to v2'**
  String get replicaActivate;

  /// No description provided for @replicaReady.
  ///
  /// In en, this message translates to:
  /// **'This device uses v2. Keep the current server, account and folder.'**
  String get replicaReady;

  /// No description provided for @replicaPending.
  ///
  /// In en, this message translates to:
  /// **'Pending changes'**
  String get replicaPending;

  /// No description provided for @replicaRevision.
  ///
  /// In en, this message translates to:
  /// **'Cloud revision'**
  String get replicaRevision;

  /// No description provided for @replicaConflicts.
  ///
  /// In en, this message translates to:
  /// **'Conflicts to review'**
  String get replicaConflicts;

  /// No description provided for @replicaLocal.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get replicaLocal;

  /// No description provided for @replicaCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get replicaCloud;

  /// No description provided for @replicaAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get replicaAbsent;

  /// No description provided for @replicaApply.
  ///
  /// In en, this message translates to:
  /// **'Apply choices'**
  String get replicaApply;

  /// No description provided for @replicaPaused.
  ///
  /// In en, this message translates to:
  /// **'Publishing is paused after a restore. Check the restored data first. Approving allows the next sync to publish changes, including deletions. Automatic sync stays off.'**
  String get replicaPaused;

  /// No description provided for @replicaApprove.
  ///
  /// In en, this message translates to:
  /// **'Allow sync after restore'**
  String get replicaApprove;

  /// No description provided for @replicaFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not finish. Check connectivity and available storage, then try again.'**
  String get replicaFailure;

  /// No description provided for @replicaAddress.
  ///
  /// In en, this message translates to:
  /// **'Check the WebDAV address and folder. For Nextcloud, copy the WebDAV address from Files settings.'**
  String get replicaAddress;

  /// No description provided for @replicaLocked.
  ///
  /// In en, this message translates to:
  /// **'The server has locked the file. Let other uploads finish, then try again in the same folder.'**
  String get replicaLocked;

  /// No description provided for @replicaLimited.
  ///
  /// In en, this message translates to:
  /// **'The server is limiting requests. Wait a few minutes and try again.'**
  String get replicaLimited;

  /// No description provided for @replicaQuota.
  ///
  /// In en, this message translates to:
  /// **'The server is out of space. Check your account quota before trying again.'**
  String get replicaQuota;

  /// No description provided for @replicaServer.
  ///
  /// In en, this message translates to:
  /// **'The WebDAV request failed. Check the server and proxy settings, then try again.'**
  String get replicaServer;

  /// No description provided for @replicaNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your network, the WebDAV address and the HTTPS certificate.'**
  String get replicaNetwork;

  /// No description provided for @replicaUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The server failed the concurrent write test. Use a WebDAV server that supports exclusive creation and strong ETags.'**
  String get replicaUnsupported;

  /// No description provided for @replicaChanged.
  ///
  /// In en, this message translates to:
  /// **'Data changed or another operation is running. Finish any earlier sync or conflict review, then reopen setup.'**
  String get replicaChanged;

  /// No description provided for @replicaDenied.
  ///
  /// In en, this message translates to:
  /// **'Check account credentials and folder permissions.'**
  String get replicaDenied;

  /// No description provided for @replicaInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the app folder, data format and referenced images. Invalid data cannot be activated.'**
  String get replicaInvalid;

  /// No description provided for @replicaReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect to the original server, account and folder. Local v2 data stays on this device.'**
  String get replicaReconnect;

  /// No description provided for @replicaWorking.
  ///
  /// In en, this message translates to:
  /// **'Processing data…'**
  String get replicaWorking;

  /// No description provided for @replicaVerify.
  ///
  /// In en, this message translates to:
  /// **'Checking local data'**
  String get replicaVerify;

  /// No description provided for @replicaPublish.
  ///
  /// In en, this message translates to:
  /// **'Uploading and verifying the library'**
  String get replicaPublish;

  /// No description provided for @replicaInstall.
  ///
  /// In en, this message translates to:
  /// **'Switching local storage'**
  String get replicaInstall;

  /// No description provided for @replicaRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh preview'**
  String get replicaRefresh;

  /// No description provided for @replicaRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check for an existing library'**
  String get replicaRecheck;

  /// No description provided for @replicaBusy.
  ///
  /// In en, this message translates to:
  /// **'Another operation is running. Your preview and choices are saved here. Try again when it finishes.'**
  String get replicaBusy;

  /// No description provided for @replicaLegacyConflict.
  ///
  /// In en, this message translates to:
  /// **'There are unresolved changes from file sync. Close setup, choose Sync now and review each conflict.'**
  String get replicaLegacyConflict;

  /// No description provided for @replicaLegacyUncertain.
  ///
  /// In en, this message translates to:
  /// **'A previous upload is unconfirmed. Close setup and use Sync now on the original account and folder to check it.'**
  String get replicaLegacyUncertain;

  /// No description provided for @replicaLocalChanged.
  ///
  /// In en, this message translates to:
  /// **'Local data changed after the preview. Refresh the preview and review the updated data before confirming.'**
  String get replicaLocalChanged;

  /// No description provided for @replicaRemoteChanged.
  ///
  /// In en, this message translates to:
  /// **'The cloud library changed. Check the same folder again and review the latest version.'**
  String get replicaRemoteChanged;

  /// No description provided for @replicaLegacyBusy.
  ///
  /// In en, this message translates to:
  /// **'The old cloud folder is locked. Let the old client finish syncing, then preview it again.'**
  String get replicaLegacyBusy;

  /// No description provided for @replicaLegacyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No old data was found here. Check the folder, or use this device if it has everything you need.'**
  String get replicaLegacyEmpty;

  /// No description provided for @replicaReconcile.
  ///
  /// In en, this message translates to:
  /// **'The server may already have registered the library. Keep the folder intact. Check again to join it if present.'**
  String get replicaReconcile;

  /// No description provided for @replicaLocalReview.
  ///
  /// In en, this message translates to:
  /// **'Confirm to upload these records and images to the folder shown above and switch this device to SQLite. The original files stay on this device. Auto-sync starts off.'**
  String get replicaLocalReview;

  /// No description provided for @replicaSource.
  ///
  /// In en, this message translates to:
  /// **'Choose initial data'**
  String get replicaSource;

  /// No description provided for @backupIncrementalFailed.
  ///
  /// In en, this message translates to:
  /// **'Incremental backup failed. Turn off Incremental backup and create a full backup first. Then check the data and linked images.'**
  String get backupIncrementalFailed;

  /// No description provided for @replicaImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get replicaImages;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'Local changes waiting to sync'**
  String get syncPending;

  /// No description provided for @syncUncertain.
  ///
  /// In en, this message translates to:
  /// **'Upload unconfirmed. The next sync will check the server.'**
  String get syncUncertain;

  /// No description provided for @syncRetry.
  ///
  /// In en, this message translates to:
  /// **'Next retry'**
  String get syncRetry;

  /// No description provided for @backupActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not finish the backup operation. Check available storage and try again.'**
  String get backupActionFailed;

  /// No description provided for @backupModuleAnime.
  ///
  /// In en, this message translates to:
  /// **'Anime Data'**
  String get backupModuleAnime;

  /// No description provided for @backupCorrupt.
  ///
  /// In en, this message translates to:
  /// **'Corrupted'**
  String get backupCorrupt;

  /// No description provided for @backupRestoredSyncDisabled.
  ///
  /// In en, this message translates to:
  /// **'Backup restored. Auto-sync has been disabled to protect the restored data.'**
  String get backupRestoredSyncDisabled;

  /// No description provided for @backupForceUploadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Upload the restored data to WebDAV now? The remote data will be overwritten with the restored local data.'**
  String get backupForceUploadPrompt;

  /// No description provided for @backupForceUploadSkip.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get backupForceUploadSkip;

  /// No description provided for @backupForceUploadDone.
  ///
  /// In en, this message translates to:
  /// **'Force upload completed'**
  String get backupForceUploadDone;

  /// No description provided for @backupForceUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Force upload failed'**
  String get backupForceUploadFailed;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export Data'**
  String get exportData;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import Data'**
  String get importData;

  /// No description provided for @exportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data exported successfully'**
  String get exportSuccess;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data imported successfully'**
  String get importSuccess;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will overwrite your current data. Continue?'**
  String get importConfirm;

  /// No description provided for @settingsStorageLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage Location'**
  String get settingsStorageLocation;

  /// No description provided for @settingsStoragePathHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a custom directory path for data storage. Leave empty to use default.'**
  String get settingsStoragePathHint;

  /// No description provided for @settingsDirectoryPath.
  ///
  /// In en, this message translates to:
  /// **'Directory Path'**
  String get settingsDirectoryPath;

  /// No description provided for @settingsResetDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset Default'**
  String get settingsResetDefault;

  /// No description provided for @settingsResetDefaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage location reset to default'**
  String get settingsResetDefaultLocation;

  /// No description provided for @settingsStoragePathUpdated.
  ///
  /// In en, this message translates to:
  /// **'Storage location updated'**
  String get settingsStoragePathUpdated;

  /// No description provided for @dataMigration.
  ///
  /// In en, this message translates to:
  /// **'Open Data Folder'**
  String get dataMigration;

  /// No description provided for @dataMigrationDesc.
  ///
  /// In en, this message translates to:
  /// **'Open the application data directory'**
  String get dataMigrationDesc;

  /// No description provided for @homeCalendarJst.
  ///
  /// In en, this message translates to:
  /// **'Calendar dates in JST (UTC+9)'**
  String get homeCalendarJst;

  /// No description provided for @animeShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get animeShare;

  /// No description provided for @shareCopied.
  ///
  /// In en, this message translates to:
  /// **'Image copied to clipboard'**
  String get shareCopied;

  /// No description provided for @shareCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get shareCopy;

  /// No description provided for @shareSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save As'**
  String get shareSaveAs;

  /// No description provided for @shareSaveAll.
  ///
  /// In en, this message translates to:
  /// **'Save All'**
  String get shareSaveAll;

  /// No description provided for @sharePagesLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} page(s)'**
  String sharePagesLabel(int count);

  /// No description provided for @shareSaved.
  ///
  /// In en, this message translates to:
  /// **'Image saved'**
  String get shareSaved;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Share failed'**
  String get shareFailed;

  /// No description provided for @shareUrlOptions.
  ///
  /// In en, this message translates to:
  /// **'Include URLs'**
  String get shareUrlOptions;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get statsQuarter;

  /// No description provided for @statsYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statsYear;

  /// No description provided for @statsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statsAll;

  /// No description provided for @statsTracked.
  ///
  /// In en, this message translates to:
  /// **'Tracked'**
  String get statsTracked;

  /// No description provided for @statsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statsCompleted;

  /// No description provided for @statsDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get statsDropped;

  /// No description provided for @statsWatching.
  ///
  /// In en, this message translates to:
  /// **'Watching'**
  String get statsWatching;

  /// No description provided for @statsNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not Started'**
  String get statsNotStarted;

  /// No description provided for @statsTrend.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get statsTrend;

  /// No description provided for @statsRanking.
  ///
  /// In en, this message translates to:
  /// **'Ranking'**
  String get statsRanking;

  /// No description provided for @statsRankingFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get statsRankingFilters;

  /// No description provided for @statsRankingTimeFilter.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get statsRankingTimeFilter;

  /// No description provided for @statsRankingTypeFilter.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get statsRankingTypeFilter;

  /// No description provided for @statsRankingAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get statsRankingAllTypes;

  /// No description provided for @statsRankingSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get statsRankingSortBy;

  /// No description provided for @statsRankingScoreSource.
  ///
  /// In en, this message translates to:
  /// **'Score source'**
  String get statsRankingScoreSource;

  /// No description provided for @statsRankingScoreSourcePersonal.
  ///
  /// In en, this message translates to:
  /// **'My rating'**
  String get statsRankingScoreSourcePersonal;

  /// No description provided for @statsRankingScoreSourceExternal.
  ///
  /// In en, this message translates to:
  /// **'Database'**
  String get statsRankingScoreSourceExternal;

  /// No description provided for @statsRankingExternalSource.
  ///
  /// In en, this message translates to:
  /// **'Database source'**
  String get statsRankingExternalSource;

  /// No description provided for @statsRankingExternalAverage.
  ///
  /// In en, this message translates to:
  /// **'Average of all sources'**
  String get statsRankingExternalAverage;

  /// No description provided for @statsRankingDescending.
  ///
  /// In en, this message translates to:
  /// **'High to low'**
  String get statsRankingDescending;

  /// No description provided for @statsRankingAscending.
  ///
  /// In en, this message translates to:
  /// **'Low to high'**
  String get statsRankingAscending;

  /// No description provided for @statsRankingDescShort.
  ///
  /// In en, this message translates to:
  /// **'Desc'**
  String get statsRankingDescShort;

  /// No description provided for @statsRankingAscShort.
  ///
  /// In en, this message translates to:
  /// **'Asc'**
  String get statsRankingAscShort;

  /// No description provided for @statsRankingCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get statsRankingCustomRange;

  /// No description provided for @statsRankingSelectYear.
  ///
  /// In en, this message translates to:
  /// **'Select Year'**
  String get statsRankingSelectYear;

  /// No description provided for @statsRankingStartQuarter.
  ///
  /// In en, this message translates to:
  /// **'Start quarter'**
  String get statsRankingStartQuarter;

  /// No description provided for @statsRankingEndQuarter.
  ///
  /// In en, this message translates to:
  /// **'End quarter'**
  String get statsRankingEndQuarter;

  /// No description provided for @statsRankingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rated anime matches these filters'**
  String get statsRankingEmpty;

  /// No description provided for @statsRankingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rated anime'**
  String statsRankingCount(int count);

  /// No description provided for @manageJumpToQuarter.
  ///
  /// In en, this message translates to:
  /// **'Jump to Quarter'**
  String get manageJumpToQuarter;

  /// No description provided for @manageNoSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching anime found'**
  String get manageNoSearchResults;

  /// No description provided for @manageFilterArchive.
  ///
  /// In en, this message translates to:
  /// **'Local archive'**
  String get manageFilterArchive;

  /// No description provided for @manageFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get manageFilterAll;

  /// No description provided for @manageFilterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get manageFilterArchived;

  /// No description provided for @manageFilterNotArchived.
  ///
  /// In en, this message translates to:
  /// **'Not archived'**
  String get manageFilterNotArchived;

  /// No description provided for @manageOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get manageOther;

  /// No description provided for @dayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get daySun;

  /// No description provided for @seasonWinter.
  ///
  /// In en, this message translates to:
  /// **'Winter'**
  String get seasonWinter;

  /// No description provided for @seasonSpring.
  ///
  /// In en, this message translates to:
  /// **'Spring'**
  String get seasonSpring;

  /// No description provided for @seasonSummer.
  ///
  /// In en, this message translates to:
  /// **'Summer'**
  String get seasonSummer;

  /// No description provided for @seasonFall.
  ///
  /// In en, this message translates to:
  /// **'Fall'**
  String get seasonFall;

  /// No description provided for @reminderAiringToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {animeCount} anime airing, {episodeCount} episode(s)'**
  String reminderAiringToday(int animeCount, int episodeCount);

  /// No description provided for @reminderUnwatched.
  ///
  /// In en, this message translates to:
  /// **'To watch: {animeCount} anime, {episodeCount} episode(s)'**
  String reminderUnwatched(int animeCount, int episodeCount);

  /// No description provided for @syncConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Conflict: {name}'**
  String syncConflictTitle(String name);

  /// No description provided for @syncConflictDesc.
  ///
  /// In en, this message translates to:
  /// **'This anime was modified on both devices since last sync.'**
  String get syncConflictDesc;

  /// No description provided for @syncLocalVersion.
  ///
  /// In en, this message translates to:
  /// **'Local version:'**
  String get syncLocalVersion;

  /// No description provided for @syncRemoteVersion.
  ///
  /// In en, this message translates to:
  /// **'Remote version:'**
  String get syncRemoteVersion;

  /// No description provided for @syncModifiedAt.
  ///
  /// In en, this message translates to:
  /// **'Modified: {time}'**
  String syncModifiedAt(String time);

  /// No description provided for @syncEpisodeRange.
  ///
  /// In en, this message translates to:
  /// **'Episodes: {start}–{end}'**
  String syncEpisodeRange(int start, int end);

  /// No description provided for @syncWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched: {count}'**
  String syncWatched(int count);

  /// No description provided for @syncKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep Local'**
  String get syncKeepLocal;

  /// No description provided for @syncKeepRemote.
  ///
  /// In en, this message translates to:
  /// **'Keep Remote'**
  String get syncKeepRemote;

  /// No description provided for @searchEpisodesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} eps'**
  String searchEpisodesCount(int count);

  /// No description provided for @animeSeasonHint.
  ///
  /// In en, this message translates to:
  /// **'Season 1'**
  String get animeSeasonHint;

  /// No description provided for @shareTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Type'**
  String get shareTypeTitle;

  /// No description provided for @shareAsImage.
  ///
  /// In en, this message translates to:
  /// **'Share as Image'**
  String get shareAsImage;

  /// No description provided for @shareAsData.
  ///
  /// In en, this message translates to:
  /// **'Share as Data File'**
  String get shareAsData;

  /// No description provided for @shareAsTxt.
  ///
  /// In en, this message translates to:
  /// **'Share as TXT (names only)'**
  String get shareAsTxt;

  /// No description provided for @statsShareTxtEmpty.
  ///
  /// In en, this message translates to:
  /// **'No anime to export'**
  String get statsShareTxtEmpty;

  /// No description provided for @importAnimeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Anime imported successfully'**
  String get importAnimeSuccess;

  /// No description provided for @importAnimeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import anime'**
  String get importAnimeFailed;

  /// No description provided for @statsShare.
  ///
  /// In en, this message translates to:
  /// **'Share Statistics'**
  String get statsShare;

  /// No description provided for @statsShareSummary.
  ///
  /// In en, this message translates to:
  /// **'{scope} · {count} anime'**
  String statsShareSummary(String scope, int count);

  /// No description provided for @importBundleTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Anime'**
  String get importBundleTitle;

  /// No description provided for @importBundleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} anime found in file'**
  String importBundleCount(int count);

  /// No description provided for @importBundleConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Conflict: {name}'**
  String importBundleConflictTitle(String name);

  /// No description provided for @importBundleConflictDesc.
  ///
  /// In en, this message translates to:
  /// **'This anime already exists in your library.'**
  String get importBundleConflictDesc;

  /// No description provided for @importBundleLocalVersion.
  ///
  /// In en, this message translates to:
  /// **'Local version:'**
  String get importBundleLocalVersion;

  /// No description provided for @importBundleImportedVersion.
  ///
  /// In en, this message translates to:
  /// **'Imported version:'**
  String get importBundleImportedVersion;

  /// No description provided for @importBundleKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep Local'**
  String get importBundleKeepLocal;

  /// No description provided for @importBundleKeepImport.
  ///
  /// In en, this message translates to:
  /// **'Use Imported'**
  String get importBundleKeepImport;

  /// No description provided for @importBundleMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get importBundleMerge;

  /// No description provided for @importBundleSuccess.
  ///
  /// In en, this message translates to:
  /// **'{count} anime imported successfully'**
  String importBundleSuccess(int count);

  /// No description provided for @importBundleNoConflicts.
  ///
  /// In en, this message translates to:
  /// **'No conflicts found, importing all…'**
  String get importBundleNoConflicts;

  /// No description provided for @settingsDuplicateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check Duplicates'**
  String get settingsDuplicateCheck;

  /// No description provided for @settingsDuplicateCheckDesc.
  ///
  /// In en, this message translates to:
  /// **'Find and merge duplicate anime records'**
  String get settingsDuplicateCheckDesc;

  /// No description provided for @duplicateCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Check'**
  String get duplicateCheckTitle;

  /// No description provided for @duplicateCheckEmpty.
  ///
  /// In en, this message translates to:
  /// **'No duplicates found'**
  String get duplicateCheckEmpty;

  /// No description provided for @duplicateCheckFound.
  ///
  /// In en, this message translates to:
  /// **'Found {count} duplicate group(s)'**
  String duplicateCheckFound(int count);

  /// No description provided for @duplicateReasonSameId.
  ///
  /// In en, this message translates to:
  /// **'Same ID'**
  String get duplicateReasonSameId;

  /// No description provided for @duplicateReasonSameUrl.
  ///
  /// In en, this message translates to:
  /// **'Same URL'**
  String get duplicateReasonSameUrl;

  /// No description provided for @duplicateReasonSameTitleSeason.
  ///
  /// In en, this message translates to:
  /// **'Same title/season'**
  String get duplicateReasonSameTitleSeason;

  /// No description provided for @duplicateGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group {index}/{total}: {reason}'**
  String duplicateGroupLabel(int index, int total, String reason);

  /// No description provided for @duplicateKeepFirst.
  ///
  /// In en, this message translates to:
  /// **'Keep This'**
  String get duplicateKeepFirst;

  /// No description provided for @duplicateMergeAll.
  ///
  /// In en, this message translates to:
  /// **'Merge All Into This'**
  String get duplicateMergeAll;

  /// No description provided for @duplicateDeleteOthers.
  ///
  /// In en, this message translates to:
  /// **'Delete Others'**
  String get duplicateDeleteOthers;

  /// No description provided for @duplicateResolved.
  ///
  /// In en, this message translates to:
  /// **'Duplicates resolved successfully'**
  String get duplicateResolved;

  /// No description provided for @duplicateResolveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Resolve this duplicate group?'**
  String get duplicateResolveConfirm;

  /// No description provided for @addAnimeCreate.
  ///
  /// In en, this message translates to:
  /// **'Create New'**
  String get addAnimeCreate;

  /// No description provided for @addAnimeImport.
  ///
  /// In en, this message translates to:
  /// **'Import from File'**
  String get addAnimeImport;

  /// No description provided for @exportAsZip.
  ///
  /// In en, this message translates to:
  /// **'Export as ZIP'**
  String get exportAsZip;

  /// No description provided for @exportAsZipDesc.
  ///
  /// In en, this message translates to:
  /// **'Full data archive (anime data + cover images) for backup or migration'**
  String get exportAsZipDesc;

  /// No description provided for @exportAsMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Export as Markdown'**
  String get exportAsMarkdown;

  /// No description provided for @exportAsMarkdownDesc.
  ///
  /// In en, this message translates to:
  /// **'Anime list sorted by air date with viewing status, for LLM personalization'**
  String get exportAsMarkdownDesc;

  /// No description provided for @trayShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get trayShow;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @settingsMinimizeToTray.
  ///
  /// In en, this message translates to:
  /// **'Minimize to Tray'**
  String get settingsMinimizeToTray;

  /// No description provided for @settingsCloseToTray.
  ///
  /// In en, this message translates to:
  /// **'Close to Tray'**
  String get settingsCloseToTray;

  /// No description provided for @settingsAutoStart.
  ///
  /// In en, this message translates to:
  /// **'Launch at Startup'**
  String get settingsAutoStart;

  /// No description provided for @settingsApiServer.
  ///
  /// In en, this message translates to:
  /// **'API Server Settings'**
  String get settingsApiServer;

  /// No description provided for @settingsApiEnabled.
  ///
  /// In en, this message translates to:
  /// **'Local API Server'**
  String get settingsApiEnabled;

  /// No description provided for @settingsApiListenAddress.
  ///
  /// In en, this message translates to:
  /// **'Listen Address'**
  String get settingsApiListenAddress;

  /// No description provided for @settingsApiPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get settingsApiPort;

  /// No description provided for @settingsApiUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get settingsApiUsername;

  /// No description provided for @settingsApiPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsApiPassword;

  /// No description provided for @settingsApiRunning.
  ///
  /// In en, this message translates to:
  /// **'Running on port {port}'**
  String settingsApiRunning(int port);

  /// No description provided for @settingsApiStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get settingsApiStopped;

  /// No description provided for @settingsApiNeedCredentials.
  ///
  /// In en, this message translates to:
  /// **'Set username and password before listening on non-localhost'**
  String get settingsApiNeedCredentials;

  /// No description provided for @settingsApiRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart Server'**
  String get settingsApiRestart;

  /// No description provided for @settingsApiRestarted.
  ///
  /// In en, this message translates to:
  /// **'API server restarted on port {port}'**
  String settingsApiRestarted(int port);

  /// No description provided for @kanaTitle.
  ///
  /// In en, this message translates to:
  /// **'Kana'**
  String get kanaTitle;

  /// No description provided for @kanaScriptHiragana.
  ///
  /// In en, this message translates to:
  /// **'Hiragana'**
  String get kanaScriptHiragana;

  /// No description provided for @kanaScriptKatakana.
  ///
  /// In en, this message translates to:
  /// **'Katakana'**
  String get kanaScriptKatakana;

  /// No description provided for @kanaSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search kana or romaji…'**
  String get kanaSearchHint;

  /// No description provided for @kanaSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Matches ({count})'**
  String kanaSearchResults(int count);

  /// No description provided for @kanaNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching kana'**
  String get kanaNoMatches;

  /// No description provided for @kanaBasicSection.
  ///
  /// In en, this message translates to:
  /// **'Gojūon'**
  String get kanaBasicSection;

  /// No description provided for @kanaVoicedSection.
  ///
  /// In en, this message translates to:
  /// **'Dakuten'**
  String get kanaVoicedSection;

  /// No description provided for @kanaYoonSection.
  ///
  /// In en, this message translates to:
  /// **'Yōon'**
  String get kanaYoonSection;

  /// No description provided for @kanaRulesSection.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation'**
  String get kanaRulesSection;

  /// No description provided for @kanaRuleMoraTitle.
  ///
  /// In en, this message translates to:
  /// **'One kana, one beat'**
  String get kanaRuleMoraTitle;

  /// No description provided for @kanaRuleMoraBody.
  ///
  /// In en, this message translates to:
  /// **'Each kana is one mora. Keep the rhythm even, like ka-ki-ku-ke-ko.'**
  String get kanaRuleMoraBody;

  /// No description provided for @kanaRuleVowelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stable vowels'**
  String get kanaRuleVowelsTitle;

  /// No description provided for @kanaRuleVowelsBody.
  ///
  /// In en, this message translates to:
  /// **'a, i, u, e, o stay short and clean. Do not reduce them like unstressed English vowels.'**
  String get kanaRuleVowelsBody;

  /// No description provided for @kanaRuleDakutenTitle.
  ///
  /// In en, this message translates to:
  /// **'Dakuten and handakuten'**
  String get kanaRuleDakutenTitle;

  /// No description provided for @kanaRuleDakutenBody.
  ///
  /// In en, this message translates to:
  /// **'゛voices consonants: k to g, s to z, t to d, h to b. ゜changes h to p.'**
  String get kanaRuleDakutenBody;

  /// No description provided for @kanaRuleYoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Yōon combinations'**
  String get kanaRuleYoonTitle;

  /// No description provided for @kanaRuleYoonBody.
  ///
  /// In en, this message translates to:
  /// **'Small ゃ/ゅ/ょ merges with an i-row kana: き + ゃ becomes きゃ kya.'**
  String get kanaRuleYoonBody;

  /// No description provided for @kanaRuleSokuonTitle.
  ///
  /// In en, this message translates to:
  /// **'Small tsu'**
  String get kanaRuleSokuonTitle;

  /// No description provided for @kanaRuleSokuonBody.
  ///
  /// In en, this message translates to:
  /// **'Small っ/ッ doubles the next consonant with a brief stop, as in まって matte.'**
  String get kanaRuleSokuonBody;

  /// No description provided for @kanaRuleLongVowelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Long vowels'**
  String get kanaRuleLongVowelsTitle;

  /// No description provided for @kanaRuleLongVowelsBody.
  ///
  /// In en, this message translates to:
  /// **'ー lengthens katakana sounds. In hiragana, おう often sounds like long o, and えい like long e.'**
  String get kanaRuleLongVowelsBody;

  /// No description provided for @kanaRuleNTitle.
  ///
  /// In en, this message translates to:
  /// **'ん / ン'**
  String get kanaRuleNTitle;

  /// No description provided for @kanaRuleNBody.
  ///
  /// In en, this message translates to:
  /// **'Usually n, but it becomes m before m, b, or p, and a soft nasal before k or g.'**
  String get kanaRuleNBody;

  /// No description provided for @statsShareStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Included Statuses'**
  String get statsShareStatusTitle;

  /// No description provided for @statsShareStatusHint.
  ///
  /// In en, this message translates to:
  /// **'Select which viewing statuses to include'**
  String get statsShareStatusHint;

  /// No description provided for @statsShareLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Large Image Share'**
  String get statsShareLimitTitle;

  /// No description provided for @statsShareLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'You have {count} anime. Generating may take a while.'**
  String statsShareLimitWarning(int count);

  /// No description provided for @statsShareLimitEnable.
  ///
  /// In en, this message translates to:
  /// **'Set entry limit'**
  String get statsShareLimitEnable;

  /// No description provided for @statsShareLimitCount.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get statsShareLimitCount;

  /// No description provided for @statsShareLimitPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority order'**
  String get statsShareLimitPriority;

  /// No description provided for @statsSharePriorityRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent (first air date)'**
  String get statsSharePriorityRecent;

  /// No description provided for @statsSharePriorityOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest (first air date)'**
  String get statsSharePriorityOldest;

  /// No description provided for @statsShareGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating image, this may take a while…'**
  String get statsShareGenerating;

  /// No description provided for @statsShareGeneratingProgress.
  ///
  /// In en, this message translates to:
  /// **'Loading covers: {done}/{total}'**
  String statsShareGeneratingProgress(int done, int total);

  /// No description provided for @statsShareTruncated.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} anime'**
  String statsShareTruncated(int shown, int total);

  /// No description provided for @settingsDesktop.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get settingsDesktop;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @backupModuleRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get backupModuleRecommendations;

  /// No description provided for @recommendationsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Show another batch'**
  String get recommendationsRefresh;

  /// No description provided for @recommendationsRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} to the trash'**
  String recommendationsRefreshed(int count);

  /// No description provided for @recommendationsTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get recommendationsTrash;

  /// No description provided for @recommendationsTrashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty. Anything you mark Not interested, or pass over with a refresh, lands here.'**
  String get recommendationsTrashEmpty;

  /// No description provided for @recommendationsRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get recommendationsRestore;

  /// No description provided for @recommendationsRestoreAll.
  ///
  /// In en, this message translates to:
  /// **'Restore all'**
  String get recommendationsRestoreAll;

  /// No description provided for @recommendationsTrashedOn.
  ///
  /// In en, this message translates to:
  /// **'Trashed {date}'**
  String recommendationsTrashedOn(String date);

  /// No description provided for @recommendationsTrashSequels.
  ///
  /// In en, this message translates to:
  /// **'Sequels not in your library'**
  String get recommendationsTrashSequels;

  /// No description provided for @recommendationsPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get recommendationsPin;

  /// No description provided for @recommendationsUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get recommendationsUnpin;

  /// No description provided for @relatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get relatedTitle;

  /// No description provided for @relatedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your library looks related yet.'**
  String get relatedEmpty;

  /// No description provided for @relatedRefresh.
  ///
  /// In en, this message translates to:
  /// **'Show others'**
  String get relatedRefresh;

  /// No description provided for @relatedTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash · {title}'**
  String relatedTrashTitle(String title);

  /// No description provided for @reasonSharedCategories.
  ///
  /// In en, this message translates to:
  /// **'Also {categories}'**
  String reasonSharedCategories(String categories);

  /// No description provided for @reasonSharedStudio.
  ///
  /// In en, this message translates to:
  /// **'Also by {studio}'**
  String reasonSharedStudio(String studio);

  /// No description provided for @reasonRelatedByDatabase.
  ///
  /// In en, this message translates to:
  /// **'Related in the databases'**
  String get reasonRelatedByDatabase;

  /// No description provided for @reasonSharedTitle.
  ///
  /// In en, this message translates to:
  /// **'Similar title'**
  String get reasonSharedTitle;

  /// No description provided for @manageViewQuarter.
  ///
  /// In en, this message translates to:
  /// **'View by quarter'**
  String get manageViewQuarter;

  /// No description provided for @manageViewSeries.
  ///
  /// In en, this message translates to:
  /// **'View by series'**
  String get manageViewSeries;

  /// No description provided for @manageSeriesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort series'**
  String get manageSeriesSort;

  /// No description provided for @manageSeriesSortLatest.
  ///
  /// In en, this message translates to:
  /// **'Newest premiere first'**
  String get manageSeriesSortLatest;

  /// No description provided for @manageSeriesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get manageSeriesSortTitle;

  /// No description provided for @manageSeriesSortModified.
  ///
  /// In en, this message translates to:
  /// **'Recently edited'**
  String get manageSeriesSortModified;

  /// No description provided for @manageSeriesMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} entries · {completed} completed'**
  String manageSeriesMembers(int count, int completed);

  /// No description provided for @episodeMappingHelp.
  ///
  /// In en, this message translates to:
  /// **'Confirm this season and its true starting episode. Missing episodes must remain gaps.'**
  String get episodeMappingHelp;

  /// No description provided for @episodeSourceChanged.
  ///
  /// In en, this message translates to:
  /// **'The viewing source changed. Reopen this page.'**
  String get episodeSourceChanged;

  /// No description provided for @episodeMappedLabel.
  ///
  /// In en, this message translates to:
  /// **'Local {local} / Site {site}'**
  String episodeMappedLabel(Object local, Object site);

  /// No description provided for @episodeUncertain.
  ///
  /// In en, this message translates to:
  /// **'Season or starting episode needs confirmation'**
  String get episodeUncertain;

  /// No description provided for @episodeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose episode page'**
  String get episodeChoose;

  /// No description provided for @episodeBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get episodeBrowser;

  /// No description provided for @episodeLeaveUnmapped.
  ///
  /// In en, this message translates to:
  /// **'Leave unmapped'**
  String get episodeLeaveUnmapped;

  /// No description provided for @episodeWebPlayer.
  ///
  /// In en, this message translates to:
  /// **'Website player'**
  String get episodeWebPlayer;

  /// No description provided for @episodeSpecials.
  ///
  /// In en, this message translates to:
  /// **'Specials and other pages'**
  String get episodeSpecials;

  /// No description provided for @episodeFirst.
  ///
  /// In en, this message translates to:
  /// **'First site episode of this season'**
  String get episodeFirst;

  /// No description provided for @episodePlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Playback unavailable. Try the website player or open this episode in your browser.'**
  String get episodePlaybackFailed;

  /// No description provided for @episodeIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Directory incomplete. Refresh to retry; the smallest available number is not necessarily the first episode.'**
  String get episodeIncomplete;

  /// No description provided for @episodeAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get episodeAuto;

  /// No description provided for @episodeMissing.
  ///
  /// In en, this message translates to:
  /// **'No matching episode'**
  String get episodeMissing;

  /// No description provided for @episodeMappingTitle.
  ///
  /// In en, this message translates to:
  /// **'Episode links'**
  String get episodeMappingTitle;

  /// No description provided for @episodeDirectoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh the episode directory. Saved links are still available.'**
  String get episodeDirectoryFailed;

  /// No description provided for @episodeGroup.
  ///
  /// In en, this message translates to:
  /// **'Season / title'**
  String get episodeGroup;

  /// No description provided for @episodeInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive starting number and an ending number no smaller than it.'**
  String get episodeInvalidRange;

  /// No description provided for @episodeCollection.
  ///
  /// In en, this message translates to:
  /// **'Open collection'**
  String get episodeCollection;

  /// No description provided for @episodeReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to automatic'**
  String get episodeReset;

  /// No description provided for @episodeLast.
  ///
  /// In en, this message translates to:
  /// **'Last site episode (optional)'**
  String get episodeLast;

  /// No description provided for @episodeNoOverride.
  ///
  /// In en, this message translates to:
  /// **'Use automatic match'**
  String get episodeNoOverride;

  /// No description provided for @episodeRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh episode directory'**
  String get episodeRefresh;

  /// No description provided for @episodeResume.
  ///
  /// In en, this message translates to:
  /// **'Resume at {time}'**
  String episodeResume(String time);

  /// No description provided for @episodeResumedFrom.
  ///
  /// In en, this message translates to:
  /// **'Continuing from {time}'**
  String episodeResumedFrom(String time);

  /// No description provided for @episodeStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get episodeStartOver;

  /// No description provided for @episodePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get episodePlay;

  /// No description provided for @episodePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get episodePause;

  /// No description provided for @episodeSeekBack.
  ///
  /// In en, this message translates to:
  /// **'Back 5 seconds'**
  String get episodeSeekBack;

  /// No description provided for @episodeSeekForward.
  ///
  /// In en, this message translates to:
  /// **'Forward 5 seconds'**
  String get episodeSeekForward;

  /// No description provided for @episodeSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get episodeSpeed;

  /// No description provided for @episodeFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get episodeFullscreen;

  /// No description provided for @episodeExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get episodeExitFullscreen;

  /// No description provided for @backupModulePlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback progress'**
  String get backupModulePlayback;

  /// No description provided for @backupModuleProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get backupModuleProfile;

  /// No description provided for @backupModuleMediaSources.
  ///
  /// In en, this message translates to:
  /// **'Media sources'**
  String get backupModuleMediaSources;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Set your name'**
  String get profileNamePlaceholder;

  /// No description provided for @profileEditHint.
  ///
  /// In en, this message translates to:
  /// **'Name and avatar sync across your devices'**
  String get profileEditHint;

  /// No description provided for @profileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Choose avatar'**
  String get profileChangeAvatar;

  /// No description provided for @profileRemoveAvatar.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get profileRemoveAvatar;

  /// No description provided for @profileAvatarError.
  ///
  /// In en, this message translates to:
  /// **'This image could not be used'**
  String get profileAvatarError;

  /// No description provided for @profileOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get profileOpenSettings;

  /// No description provided for @profileAdjustAvatar.
  ///
  /// In en, this message translates to:
  /// **'Adjust avatar'**
  String get profileAdjustAvatar;

  /// No description provided for @profileAvatarRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get profileAvatarRotate;

  /// No description provided for @profileAvatarReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get profileAvatarReset;

  /// No description provided for @profileAvatarEditorHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to move. Pinch or scroll to zoom.'**
  String get profileAvatarEditorHint;

  /// No description provided for @aiGpuTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the GPU for local models'**
  String get aiGpuTitle;

  /// No description provided for @aiGpuDescription.
  ///
  /// In en, this message translates to:
  /// **'Faster where supported. If the GPU fails to load or run a model, the CPU takes over and the app remembers it.'**
  String get aiGpuDescription;

  /// No description provided for @aiGpuUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No verified GPU support on this device. Local models run on the CPU.'**
  String get aiGpuUnavailable;

  /// No description provided for @aiDiagnosticsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiDiagnosticsCopy;

  /// No description provided for @aiDiagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Technical details copied'**
  String get aiDiagnosticsCopied;

  /// No description provided for @aiDiagnosticsNotIncluded.
  ///
  /// In en, this message translates to:
  /// **'Not included in this version'**
  String get aiDiagnosticsNotIncluded;

  /// No description provided for @aiCustomModelAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a custom model'**
  String get aiCustomModelAdd;

  /// No description provided for @aiCustomModelRepository.
  ///
  /// In en, this message translates to:
  /// **'Hugging Face repository'**
  String get aiCustomModelRepository;

  /// No description provided for @aiCustomModelRepositoryHint.
  ///
  /// In en, this message translates to:
  /// **'owner/name or a huggingface.co link'**
  String get aiCustomModelRepositoryHint;

  /// No description provided for @aiCustomModelList.
  ///
  /// In en, this message translates to:
  /// **'List files'**
  String get aiCustomModelList;

  /// No description provided for @aiCustomModelNoFiles.
  ///
  /// In en, this message translates to:
  /// **'This repository has no GGUF files.'**
  String get aiCustomModelNoFiles;

  /// No description provided for @aiCustomModelSplit.
  ///
  /// In en, this message translates to:
  /// **'Split into several files — not supported'**
  String get aiCustomModelSplit;

  /// No description provided for @aiCustomModelListFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not list the repository ({reason})'**
  String aiCustomModelListFailed(String reason);

  /// No description provided for @aiCustomModelWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Unverified model'**
  String get aiCustomModelWarningTitle;

  /// No description provided for @aiCustomModelWarningBody.
  ///
  /// In en, this message translates to:
  /// **'This model has not been tested with this app. It may not load, may be slow or run out of memory, and may give poor or wrong answers.'**
  String get aiCustomModelWarningBody;

  /// No description provided for @aiCustomModelArchSupported.
  ///
  /// In en, this message translates to:
  /// **'Architecture: {architecture} — supported by the built-in llama.cpp'**
  String aiCustomModelArchSupported(String architecture);

  /// No description provided for @aiCustomModelArchUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Architecture: {architecture} — not supported by the built-in llama.cpp; it will probably not load'**
  String aiCustomModelArchUnsupported(String architecture);

  /// No description provided for @aiCustomModelArchUnknown.
  ///
  /// In en, this message translates to:
  /// **'Architecture: unknown — the file header could not be read'**
  String get aiCustomModelArchUnknown;

  /// No description provided for @aiCustomModelStorage.
  ///
  /// In en, this message translates to:
  /// **'Needs about {size} of storage, and about as much free memory to run'**
  String aiCustomModelStorage(String size);

  /// No description provided for @aiCustomModelLicense.
  ///
  /// In en, this message translates to:
  /// **'License: {license}. Following it is your responsibility.'**
  String aiCustomModelLicense(String license);

  /// No description provided for @aiCustomModelLicenseUnknown.
  ///
  /// In en, this message translates to:
  /// **'License: not stated. Checking it is your responsibility.'**
  String get aiCustomModelLicenseUnknown;

  /// No description provided for @aiCustomModelAccept.
  ///
  /// In en, this message translates to:
  /// **'I understand this model is not supported'**
  String get aiCustomModelAccept;

  /// No description provided for @aiCustomModelBadge.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get aiCustomModelBadge;

  /// No description provided for @aiCustomModelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get aiCustomModelRemove;

  /// No description provided for @aiModelRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get aiModelRename;

  /// No description provided for @aiModelAliasHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the generated name'**
  String get aiModelAliasHint;

  /// No description provided for @aiModelSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiModelSave;

  /// No description provided for @aiOnlineAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an online source'**
  String get aiOnlineAddTitle;

  /// No description provided for @aiOnlineSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get aiOnlineSearch;

  /// No description provided for @aiOnlineEndpointChoice.
  ///
  /// In en, this message translates to:
  /// **'Service endpoint'**
  String get aiOnlineEndpointChoice;

  /// No description provided for @aiOnlineCustomEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Other address'**
  String get aiOnlineCustomEndpoint;

  /// No description provided for @aiOnlineDocs.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get aiOnlineDocs;

  /// No description provided for @aiOnlineModels.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get aiOnlineModels;

  /// No description provided for @aiOnlineNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models yet. Fetch the source\'s models or add a model ID.'**
  String get aiOnlineNoModels;

  /// No description provided for @aiOnlineFetchModels.
  ///
  /// In en, this message translates to:
  /// **'Fetch models'**
  String get aiOnlineFetchModels;

  /// No description provided for @aiOnlineFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not list the source\'s models ({detail})'**
  String aiOnlineFetchFailed(String detail);

  /// No description provided for @aiOnlineFromCatalog.
  ///
  /// In en, this message translates to:
  /// **'Showing models from the built-in catalog instead. The source may not offer all of them.'**
  String get aiOnlineFromCatalog;

  /// No description provided for @aiOnlineAddModelId.
  ///
  /// In en, this message translates to:
  /// **'Add model ID'**
  String get aiOnlineAddModelId;

  /// No description provided for @aiOnlineModelIdHint.
  ///
  /// In en, this message translates to:
  /// **'For example gpt-4o-mini'**
  String get aiOnlineModelIdHint;

  /// No description provided for @aiOnlineAlias.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get aiOnlineAlias;

  /// No description provided for @aiOnlineAliasHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the generated name'**
  String get aiOnlineAliasHint;

  /// No description provided for @aiOnlineOriginalId.
  ///
  /// In en, this message translates to:
  /// **'Model ID: {id}'**
  String aiOnlineOriginalId(String id);

  /// No description provided for @aiOnlineShowAll.
  ///
  /// In en, this message translates to:
  /// **'Also show non-chat models'**
  String get aiOnlineShowAll;

  /// No description provided for @aiOnlineContext.
  ///
  /// In en, this message translates to:
  /// **'{size} context'**
  String aiOnlineContext(String size);

  /// No description provided for @aiOnlineSelectModels.
  ///
  /// In en, this message translates to:
  /// **'Choose models'**
  String get aiOnlineSelectModels;

  /// No description provided for @aiOnlineDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get aiOnlineDone;

  /// No description provided for @aiOnlineRemoveModel.
  ///
  /// In en, this message translates to:
  /// **'Remove model'**
  String get aiOnlineRemoveModel;

  /// No description provided for @aiOnlineLocalServer.
  ///
  /// In en, this message translates to:
  /// **'On your own machine'**
  String get aiOnlineLocalServer;

  /// Home-screen widget: label under the count of aired, unwatched episodes.
  ///
  /// In en, this message translates to:
  /// **'to watch'**
  String get widgetToWatch;

  /// No description provided for @widgetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get widgetToday;

  /// No description provided for @widgetCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get widgetCaughtUp;

  /// No description provided for @widgetNoUpdatesToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing airs today'**
  String get widgetNoUpdatesToday;

  /// No description provided for @widgetNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get widgetNext;

  /// No description provided for @widgetEpisode.
  ///
  /// In en, this message translates to:
  /// **'EP {number}'**
  String widgetEpisode(String number);

  /// No description provided for @widgetSeriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} series'**
  String widgetSeriesCount(String count);

  /// No description provided for @settingsWidgets.
  ///
  /// In en, this message translates to:
  /// **'Home-screen widgets'**
  String get settingsWidgets;

  /// Settings: slider that scales the text of the home-screen widgets.
  ///
  /// In en, this message translates to:
  /// **'Widget text size'**
  String get settingsWidgetTextSize;

  /// No description provided for @settingsWidgetTextSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'Preview below; widgets on your home screen update within a few seconds.'**
  String get settingsWidgetTextSizeDesc;

  /// Settings: subtitle of the row that opens the home-screen widget page.
  ///
  /// In en, this message translates to:
  /// **'Text size of each widget, with a preview'**
  String get settingsWidgetsDesc;

  /// Widget settings page: section for the 2×2 Up next widget.
  ///
  /// In en, this message translates to:
  /// **'Large widget'**
  String get settingsWidgetLarge;

  /// Widget settings page: section for the 2×1 strip widget.
  ///
  /// In en, this message translates to:
  /// **'Strip widget'**
  String get settingsWidgetStrip;

  /// Settings: subtitle of the row that opens the AI settings page.
  ///
  /// In en, this message translates to:
  /// **'AI source, models and technical details'**
  String get aiSettingsEntryDesc;

  /// Player action opening a local video file in the operating system's default media player.
  ///
  /// In en, this message translates to:
  /// **'Open in external player'**
  String get episodeOpenExternal;

  /// No description provided for @manageDownloadsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get manageDownloadsTooltip;

  /// No description provided for @manageMediaLibraryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Media library & organize'**
  String get manageMediaLibraryTooltip;

  /// No description provided for @manageViewAndFilters.
  ///
  /// In en, this message translates to:
  /// **'View & filters'**
  String get manageViewAndFilters;

  /// No description provided for @manageFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get manageFilters;

  /// No description provided for @manageFiltersAndSort.
  ///
  /// In en, this message translates to:
  /// **'Filters & sort'**
  String get manageFiltersAndSort;

  /// No description provided for @manageViewMode.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get manageViewMode;

  /// No description provided for @manageViewQuarterShort.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get manageViewQuarterShort;

  /// No description provided for @manageViewSeriesShort.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get manageViewSeriesShort;

  /// No description provided for @manageClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get manageClearFilters;

  /// No description provided for @manageClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get manageClearSearch;

  /// No description provided for @manageDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get manageDone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
