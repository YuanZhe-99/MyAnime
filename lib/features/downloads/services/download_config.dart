import 'dart:convert';
import 'dart:io';

import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:path/path.dart' as p;

const _prettyJson = JsonEncoder.withIndent('  ');

/// Default open-source BitTorrent tracker list (ngosang/trackerslist on GitHub).
const defaultAria2TrackerListUrl =
    'https://raw.githubusercontent.com/ngosang/trackerslist/master/trackers_best.txt';

/// Minimal built-in public fallback trackers used only before the first online list refresh.
const fallbackPublicTrackers = <String>[
  'udp://tracker.opentrackr.org:1337/announce',
  'udp://open.stealth.si:80/announce',
  'udp://tracker.torrent.eu.org:451/announce',
  'udp://exodus.desync.com:6969/announce',
];

/// How aria2 is connected for magnet/torrent downloads.
enum DownloadEngineMode {
  /// App spawns and manages a local loopback-only `aria2c` process.
  managedLocal,

  /// App connects to a user-provided local/LAN/NAS aria2 JSON-RPC server.
  remoteRpc,
}

/// Sort order for anime groups on `MediaLibraryPage`.
enum MediaLibrarySortMode {
  /// Alphabetical by anime display title.
  title,

  /// Newest added episode first.
  recent,

  /// User-defined drag-and-drop custom order persisted locally.
  custom,
}

/// Strictly device-local download settings (never synced, backed up, or exported in ZIP archives).
class DownloadSettings {
  final String? rootPath;
  final String? rootLabel;
  final bool isAndroidSaf;
  final String? macBookmark;
  final LibraryLayoutConfig layout;
  final bool autoOrganize;
  final DownloadEngineMode engineMode;
  final String? customAria2Path;
  final String? remoteRpcUrl;
  final String? remoteRpcSecret;
  final int maxConcurrentDownloads;
  final int maxOverallDownloadLimitKbps;
  final int maxOverallUploadLimitKbps;
  final int seedTimeMinutes;
  final double seedRatio;
  final int btMaxPeers;
  final String trackerListUrl;
  final List<String> cachedTrackers;
  final List<String> customTrackers;
  final DateTime? trackersUpdatedAt;
  final String defaultTargetLibraryId;
  final List<MediaLibraryProfile> extraLocalLibraries;
  final Map<String, String> smbPasswords;
  final MediaLibrarySortMode librarySortMode;
  final List<String> libraryCustomOrder;

  /// Purpose: Carry device-local folder, multi-library local folders, SMB passwords, layout, library sort preferences, and aria2 tuning settings.
  /// Inputs: Primary folder path/URI, Android SAF flag, macOS bookmark, `LibraryLayoutConfig`, auto-organize flag, engine mode, paths/RPC credentials, concurrency/speed/seeding/tracker options, `defaultTargetLibraryId`, `extraLocalLibraries`, device-local `smbPasswords`, `librarySortMode`, and `libraryCustomOrder`.
  /// Returns: Immutable `DownloadSettings`.
  /// Side effects: None.
  /// Notes: Persisted strictly in device-local app-support storage; never enters WebDAV sync, backups, or ZIP exports.
  const DownloadSettings({
    this.rootPath,
    this.rootLabel,
    this.isAndroidSaf = false,
    this.macBookmark,
    this.layout = const LibraryLayoutConfig(),
    this.autoOrganize = true,
    this.engineMode = DownloadEngineMode.managedLocal,
    this.customAria2Path,
    this.remoteRpcUrl,
    this.remoteRpcSecret,
    this.maxConcurrentDownloads = 2,
    this.maxOverallDownloadLimitKbps = 0,
    this.maxOverallUploadLimitKbps = 0,
    this.seedTimeMinutes = 0,
    this.seedRatio = 0.0,
    this.btMaxPeers = 55,
    this.trackerListUrl = defaultAria2TrackerListUrl,
    this.cachedTrackers = const [],
    this.customTrackers = const [],
    this.trackersUpdatedAt,
    this.defaultTargetLibraryId = 'local_default',
    this.extraLocalLibraries = const [],
    this.smbPasswords = const {},
    this.librarySortMode = MediaLibrarySortMode.title,
    this.libraryCustomOrder = const [],
  });

  /// Effective deduplicated tracker list passed to aria2 (`customTrackers` + `cachedTrackers`, else fallback).
  List<String> get effectiveTrackers {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in [
      ...customTrackers,
      ...(cachedTrackers.isNotEmpty ? cachedTrackers : fallbackPublicTrackers),
    ]) {
      final t = raw.trim();
      if (t.isNotEmpty && seen.add(t)) out.add(t);
    }
    return out;
  }

  /// Purpose: Create an updated copy of these device-local settings.
  /// Inputs: Optional overrides and clear flags for nullable fields.
  /// Returns: Updated `DownloadSettings`.
  /// Side effects: None.
  /// Notes: Clamps `maxConcurrentDownloads`, speed limits, peer cap, and seeding parameters safely.
  DownloadSettings copyWith({
    String? rootPath,
    bool clearRootPath = false,
    String? rootLabel,
    bool clearRootLabel = false,
    bool? isAndroidSaf,
    String? macBookmark,
    bool clearMacBookmark = false,
    LibraryLayoutConfig? layout,
    bool? autoOrganize,
    DownloadEngineMode? engineMode,
    String? customAria2Path,
    bool clearCustomAria2Path = false,
    String? remoteRpcUrl,
    bool clearRemoteRpcUrl = false,
    String? remoteRpcSecret,
    bool clearRemoteRpcSecret = false,
    int? maxConcurrentDownloads,
    int? maxOverallDownloadLimitKbps,
    int? maxOverallUploadLimitKbps,
    int? seedTimeMinutes,
    double? seedRatio,
    int? btMaxPeers,
    String? trackerListUrl,
    List<String>? cachedTrackers,
    List<String>? customTrackers,
    DateTime? trackersUpdatedAt,
    String? defaultTargetLibraryId,
    List<MediaLibraryProfile>? extraLocalLibraries,
    Map<String, String>? smbPasswords,
    MediaLibrarySortMode? librarySortMode,
    List<String>? libraryCustomOrder,
  }) => DownloadSettings(
    rootPath: clearRootPath ? null : (rootPath ?? this.rootPath),
    rootLabel: clearRootLabel ? null : (rootLabel ?? this.rootLabel),
    isAndroidSaf: isAndroidSaf ?? this.isAndroidSaf,
    macBookmark: clearMacBookmark ? null : (macBookmark ?? this.macBookmark),
    layout: layout ?? this.layout,
    autoOrganize: autoOrganize ?? this.autoOrganize,
    engineMode: engineMode ?? this.engineMode,
    customAria2Path: clearCustomAria2Path
        ? null
        : (customAria2Path ?? this.customAria2Path),
    remoteRpcUrl: clearRemoteRpcUrl
        ? null
        : (remoteRpcUrl ?? this.remoteRpcUrl),
    remoteRpcSecret: clearRemoteRpcSecret
        ? null
        : (remoteRpcSecret ?? this.remoteRpcSecret),
    maxConcurrentDownloads:
        (maxConcurrentDownloads ?? this.maxConcurrentDownloads).clamp(1, 8),
    maxOverallDownloadLimitKbps:
        (maxOverallDownloadLimitKbps ?? this.maxOverallDownloadLimitKbps).clamp(
          0,
          1048576,
        ),
    maxOverallUploadLimitKbps:
        (maxOverallUploadLimitKbps ?? this.maxOverallUploadLimitKbps).clamp(
          0,
          1048576,
        ),
    seedTimeMinutes: (seedTimeMinutes ?? this.seedTimeMinutes).clamp(0, 10080),
    seedRatio: (seedRatio ?? this.seedRatio).clamp(0.0, 20.0),
    btMaxPeers: (btMaxPeers ?? this.btMaxPeers).clamp(10, 200),
    trackerListUrl: trackerListUrl ?? this.trackerListUrl,
    cachedTrackers: cachedTrackers ?? this.cachedTrackers,
    customTrackers: customTrackers ?? this.customTrackers,
    trackersUpdatedAt: trackersUpdatedAt ?? this.trackersUpdatedAt,
    defaultTargetLibraryId:
        defaultTargetLibraryId ?? this.defaultTargetLibraryId,
    extraLocalLibraries: extraLocalLibraries ?? this.extraLocalLibraries,
    smbPasswords: smbPasswords ?? this.smbPasswords,
    librarySortMode: librarySortMode ?? this.librarySortMode,
    libraryCustomOrder: libraryCustomOrder ?? this.libraryCustomOrder,
  );

  /// Purpose: Serialize settings to device-local JSON.
  /// Inputs: None.
  /// Returns: JSON map.
  /// Side effects: None.
  /// Notes: Never stored in `anime_data.json`, `media_sources.json`, or synced modules.
  Map<String, dynamic> toJson() => {
    'version': 3,
    if (rootPath != null) 'rootPath': rootPath,
    if (rootLabel != null) 'rootLabel': rootLabel,
    'isAndroidSaf': isAndroidSaf,
    if (macBookmark != null) 'macBookmark': macBookmark,
    'layout': layout.toJson(),
    'autoOrganize': autoOrganize,
    'engineMode': engineMode.name,
    if (customAria2Path != null) 'customAria2Path': customAria2Path,
    if (remoteRpcUrl != null) 'remoteRpcUrl': remoteRpcUrl,
    if (remoteRpcSecret != null) 'remoteRpcSecret': remoteRpcSecret,
    'maxConcurrentDownloads': maxConcurrentDownloads,
    'maxOverallDownloadLimitKbps': maxOverallDownloadLimitKbps,
    'maxOverallUploadLimitKbps': maxOverallUploadLimitKbps,
    'seedTimeMinutes': seedTimeMinutes,
    'seedRatio': seedRatio,
    'btMaxPeers': btMaxPeers,
    'trackerListUrl': trackerListUrl,
    if (cachedTrackers.isNotEmpty) 'cachedTrackers': cachedTrackers,
    if (customTrackers.isNotEmpty) 'customTrackers': customTrackers,
    if (trackersUpdatedAt != null)
      'trackersUpdatedAt': trackersUpdatedAt!.toUtc().toIso8601String(),
    'defaultTargetLibraryId': defaultTargetLibraryId,
    if (extraLocalLibraries.isNotEmpty)
      'extraLocalLibraries': [
        for (final lib in extraLocalLibraries) lib.toLocalJson(),
      ],
    if (smbPasswords.isNotEmpty) 'smbPasswords': smbPasswords,
    if (librarySortMode != MediaLibrarySortMode.title)
      'librarySortMode': librarySortMode.name,
    if (libraryCustomOrder.isNotEmpty) 'libraryCustomOrder': libraryCustomOrder,
  };

  /// Purpose: Parse device-local download settings from JSON.
  /// Inputs: Raw JSON value.
  /// Returns: `DownloadSettings` with safe defaults for absent or unknown values.
  /// Side effects: None.
  /// Notes: None.
  static DownloadSettings fromJson(Object? raw) {
    if (raw is! Map) return const DownloadSettings();
    final mode = DownloadEngineMode.values.firstWhere(
      (m) => m.name == raw['engineMode'],
      orElse: () => DownloadEngineMode.managedLocal,
    );
    final extras = <MediaLibraryProfile>[];
    final rawExtras = raw['extraLocalLibraries'];
    if (rawExtras is List) {
      for (final item in rawExtras) {
        final parsed = MediaLibraryProfile.fromLocalJson(item);
        if (parsed != null && parsed.kind != MediaLibraryKind.smb) {
          extras.add(parsed);
        }
      }
    }
    final pwds = <String, String>{};
    final rawPwds = raw['smbPasswords'];
    if (rawPwds is Map) {
      for (final e in rawPwds.entries) {
        if (e.value is String && (e.value as String).isNotEmpty) {
          pwds['${e.key}'] = e.value as String;
        }
      }
    }
    List<String> parseStrings(Object? v) => v is List
        ? [
            for (final x in v)
              if (x is String && x.trim().isNotEmpty) x.trim(),
          ]
        : const [];

    final defaultTarget =
        (raw['defaultTargetLibraryId'] as String?)?.trim().isNotEmpty == true
        ? (raw['defaultTargetLibraryId'] as String).trim()
        : 'local_default';
    final trackerUrl =
        (raw['trackerListUrl'] as String?)?.trim().isNotEmpty == true
        ? (raw['trackerListUrl'] as String).trim()
        : defaultAria2TrackerListUrl;
    final sortMode = MediaLibrarySortMode.values.firstWhere(
      (m) => m.name == raw['librarySortMode'],
      orElse: () => MediaLibrarySortMode.title,
    );
    return DownloadSettings(
      rootPath: (raw['rootPath'] as String?)?.trim().isNotEmpty == true
          ? (raw['rootPath'] as String).trim()
          : null,
      rootLabel: (raw['rootLabel'] as String?)?.trim().isNotEmpty == true
          ? (raw['rootLabel'] as String).trim()
          : null,
      isAndroidSaf: raw['isAndroidSaf'] == true,
      macBookmark: raw['macBookmark'] as String?,
      layout: LibraryLayoutConfig.fromJson(raw['layout']),
      autoOrganize: raw['autoOrganize'] != false,
      engineMode: mode,
      customAria2Path:
          (raw['customAria2Path'] as String?)?.trim().isNotEmpty == true
          ? (raw['customAria2Path'] as String).trim()
          : null,
      remoteRpcUrl: (raw['remoteRpcUrl'] as String?)?.trim().isNotEmpty == true
          ? (raw['remoteRpcUrl'] as String).trim()
          : null,
      remoteRpcSecret: raw['remoteRpcSecret'] as String?,
      maxConcurrentDownloads:
          ((raw['maxConcurrentDownloads'] as num?)?.toInt() ?? 2).clamp(1, 8),
      maxOverallDownloadLimitKbps:
          ((raw['maxOverallDownloadLimitKbps'] as num?)?.toInt() ?? 0).clamp(
            0,
            1048576,
          ),
      maxOverallUploadLimitKbps:
          ((raw['maxOverallUploadLimitKbps'] as num?)?.toInt() ?? 0).clamp(
            0,
            1048576,
          ),
      seedTimeMinutes: ((raw['seedTimeMinutes'] as num?)?.toInt() ?? 0).clamp(
        0,
        10080,
      ),
      seedRatio: ((raw['seedRatio'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        20.0,
      ),
      btMaxPeers: ((raw['btMaxPeers'] as num?)?.toInt() ?? 55).clamp(10, 200),
      trackerListUrl: trackerUrl,
      cachedTrackers: parseStrings(raw['cachedTrackers']),
      customTrackers: parseStrings(raw['customTrackers']),
      trackersUpdatedAt: DateTime.tryParse(
        '${raw['trackersUpdatedAt'] ?? ''}',
      )?.toUtc(),
      defaultTargetLibraryId: defaultTarget,
      extraLocalLibraries: extras,
      smbPasswords: pwds,
      librarySortMode: sortMode,
      libraryCustomOrder: parseStrings(raw['libraryCustomOrder']),
    );
  }
}

/// Atomic local-only config file storage under the private downloads state directory.
class DownloadConfigStore {
  final Directory stateDir;

  /// Purpose: Read and write `downloads_config.json` inside `stateDir`.
  /// Inputs: Private device-local `stateDir`.
  /// Returns: `DownloadConfigStore`.
  /// Side effects: None until load/save.
  /// Notes: Kept strictly outside `AnimeStorage.getAppDir()` so sync/backup/ZIP never touch it.
  const DownloadConfigStore(this.stateDir);

  File get _file => File(p.join(stateDir.path, 'downloads_config.json'));

  /// Purpose: Load persisted device-local download settings.
  /// Inputs: None.
  /// Returns: `DownloadSettings` (defaults if absent or malformed).
  /// Side effects: Reads local disk.
  /// Notes: Never throws on corrupted JSON.
  Future<DownloadSettings> load() async {
    try {
      if (!await _file.exists()) return const DownloadSettings();
      return DownloadSettings.fromJson(jsonDecode(await _file.readAsString()));
    } catch (_) {
      return const DownloadSettings();
    }
  }

  /// Purpose: Persist device-local download settings atomically.
  /// Inputs: `settings`.
  /// Returns: Completion.
  /// Side effects: Writes `downloads_config.json` via temp-then-rename.
  /// Notes: None.
  Future<void> save(DownloadSettings settings) async {
    await stateDir.create(recursive: true);
    final tmp = File(
      '${_file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await tmp.writeAsString(
      _prettyJson.convert(settings.toJson()),
      flush: true,
    );
    try {
      await tmp.rename(_file.path);
    } on FileSystemException {
      if (await _file.exists()) await _file.delete();
      await tmp.rename(_file.path);
    }
  }
}
