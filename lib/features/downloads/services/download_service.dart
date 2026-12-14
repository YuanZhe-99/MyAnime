import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:myapps_resources/myapps_resources.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/services/auto_sync_service.dart';
import '../../../shared/utils/season_label.dart';
import '../../anime/models/anime.dart';
import '../../anime/models/anime_episode.dart';
import '../../anime/services/anime_media_service.dart';
import '../../anime/services/anime_storage.dart';
import '../../anime/views/anime_player_page.dart';
import '../models/synced_media_sources.dart';
import 'android_saf_filesystem.dart';
import 'android_smb_filesystem.dart';
import 'aria2_process_manager.dart';
import 'desktop_aria2_installer.dart';
import 'desktop_smb_connector.dart';
import 'download_capability.dart';
import 'download_config.dart';
import 'macos_downloads_bridge.dart';
import 'media_sources_store.dart';

/// App-level singleton bridging `MyApps-Downloads` to platform storage, aria2 lifecycle,
/// Android SAF/foreground service, macOS bookmarks, and native offline playback.
class MyAnimeDownloadService extends ChangeNotifier {
  MyAnimeDownloadService._();

  static final MyAnimeDownloadService instance = MyAnimeDownloadService._();

  final Aria2ProcessManager _aria2Process = Aria2ProcessManager();
  Aria2RpcClient? _remoteClient;
  DownloadConfigStore? _configStore;
  DownloadManager? _manager;
  MediaLibraryHub? _hub;
  StreamSubscription<DownloadManagerState>? _sub;
  bool _syncListenerAttached = false;

  DownloadSettings _settings = const DownloadSettings();
  DownloadManagerState _state = const DownloadManagerState();
  DownloadEngineStatus _engineStatus = const DownloadEngineStatus(
    mode: 'idle',
    available: false,
  );
  Directory? _stateDir;
  Directory? _stagingDir;
  Directory? _indexCacheDir;
  Directory? _privateBinDir;
  String? _effectiveRootDisplay;
  bool _initialized = false;
  Future<void>? _initializing;
  bool _installingAria2 = false;
  double? _aria2InstallProgress;
  int _lastNotifiedActive = -1;
  int _lastNotifiedProgress = -2;

  /// Current immutable snapshot of all tasks and default manager entries.
  DownloadManagerState get state => _state;

  /// Current device-local download settings.
  DownloadSettings get settings => _settings;

  /// Current aria2 / HTTP engine availability status.
  DownloadEngineStatus get engineStatus => _engineStatus;

  /// Whether an app-private or package-manager desktop aria2c installation is currently running.
  bool get isInstallingAria2 => _installingAria2;

  /// Current download fraction (`0.0..1.0`, or null if indeterminate) while installing app-private aria2c.
  double? get aria2InstallProgress => _aria2InstallProgress;

  /// Path to the app-private desktop `aria2c` executable if installed inside MyAnime's directory.
  String? get appPrivateAria2Path {
    final binDir = _privateBinDir;
    if (binDir == null || (!Platform.isWindows && !Platform.isMacOS)) {
      return null;
    }
    final file = DesktopAria2Installer.privateBinaryFile(binDir);
    return file.existsSync() ? file.path : null;
  }

  /// Whether an app-private `aria2c` executable is currently installed inside MyAnime's directory.
  bool get hasAppPrivateAria2 => appPrivateAria2Path != null;

  /// Human-readable active storage root displayed in Settings and Downloads UI.
  String get effectiveRootDisplay => _effectiveRootDisplay ?? '';

  /// Whether the service finished initializing.
  bool get isInitialized => _initialized;

  /// Expose underlying `DownloadManager` once initialized (null on unsupported builds).
  DownloadManager? get manager => _manager;

  /// Expose multi-library hub managing local + SMB libraries and portable per-library DBs.
  MediaLibraryHub? get hub => _hub;

  /// All currently mounted libraries (primary local, extra local folders, and synced SMB shares).
  List<MountedMediaLibrary> get libraries => _hub?.libraries ?? const [];

  /// Purpose: Return all indexed entries across enabled libraries (or one specific `libraryId`).
  /// Inputs: Optional `libraryId` filter.
  /// Returns: Deduplicated list of `LocalLibraryEntry` items.
  /// Side effects: None.
  /// Notes: Merges multi-library hub entries with any standalone manager entries for test compatibility.
  List<LocalLibraryEntry> allLibraryEntries({String? libraryId}) {
    final hubEntries = _hub?.allEntries(libraryId: libraryId) ?? const [];
    if (libraryId != null) return hubEntries;
    if (hubEntries.isEmpty) return _state.library;
    final seen = {
      for (final e in hubEntries)
        '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
    };
    return [
      ...hubEntries,
      for (final e in _state.library)
        if (!seen.contains(
          '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
        ))
          e,
    ];
  }

  /// Purpose: Query all indexed copies of `animeId` across enabled local and SMB libraries in O(1) per library.
  /// Inputs: `animeId`.
  /// Returns: Entries ordered with local offline copies first, then SMB shares.
  /// Side effects: None.
  /// Notes: Zero disk or network I/O.
  List<LocalLibraryEntry> entriesForAnime(String animeId) {
    final hubItems = _hub?.entriesForAnime(animeId) ?? const [];
    if (hubItems.isEmpty) return _state.entriesForAnime(animeId);
    final seen = {
      for (final e in hubItems)
        '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
    };
    return [
      ...hubItems,
      for (final e in _state.entriesForAnime(animeId))
        if (!seen.contains(
          '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
        ))
          e,
    ];
  }

  /// Purpose: Query all indexed copies of `(animeId, episode)` across enabled local and SMB libraries.
  /// Inputs: `animeId` and local `episode` (`0` selects extras).
  /// Returns: Entries ordered with local copies ahead of SMB shares.
  /// Side effects: None.
  /// Notes: Zero disk or network I/O.
  List<LocalLibraryEntry> entriesForEpisode(String animeId, int episode) {
    final hubItems = _hub?.entriesForEpisode(animeId, episode) ?? const [];
    if (hubItems.isEmpty) return _state.entriesForEpisode(animeId, episode);
    final seen = {
      for (final e in hubItems)
        '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
    };
    return [
      ...hubItems,
      for (final e in _state.entriesForEpisode(animeId, episode))
        if (!seen.contains(
          '${e.libraryId}::${e.media.relativePath.toLowerCase()}',
        ))
          e,
    ];
  }

  /// Purpose: Inject a prebuilt `DownloadManager`, optional `MediaLibraryHub`, and `DownloadSettings` for deterministic tests.
  /// Inputs: Test `manager`, optional `hub`, optional `settings`, optional `engineStatus` and `rootDisplay`.
  /// Returns: None.
  /// Side effects: Replaces internal state and subscribes to `manager.updates`.
  /// Notes: Call `debugResetForTesting()` in test tearDown.
  @visibleForTesting
  void debugConfigureForTesting({
    required DownloadManager manager,
    MediaLibraryHub? hub,
    Directory? privateBinDir,
    DownloadSettings settings = const DownloadSettings(),
    DownloadEngineStatus engineStatus = const DownloadEngineStatus(
      mode: 'test-aria2',
      available: true,
      version: '1.37.0',
    ),
    String rootDisplay = '/test/downloads',
  }) {
    _sub?.cancel();
    _manager = manager;
    _hub = hub;
    _privateBinDir = privateBinDir;
    _settings = settings;
    _state = manager.snapshot;
    _engineStatus = engineStatus;
    _effectiveRootDisplay = rootDisplay;
    _initialized = true;
    _sub = manager.updates.listen((next) {
      _state = next;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Purpose: Reset singleton test state between test cases.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Cancels listeners and clears cached handles.
  /// Notes: Test-only helper.
  @visibleForTesting
  Future<void> debugResetForTesting() async {
    await _sub?.cancel();
    _sub = null;
    _manager = null;
    _hub = null;
    _configStore = null;
    _privateBinDir = null;
    _settings = const DownloadSettings();
    _state = const DownloadManagerState();
    _engineStatus = const DownloadEngineStatus(mode: 'idle', available: false);
    _effectiveRootDisplay = null;
    _initialized = false;
    _initializing = null;
    _installingAria2 = false;
    _aria2InstallProgress = null;
    _lastNotifiedActive = -1;
    _lastNotifiedProgress = -2;
  }

  /// Purpose: Lazily initialize device-local download state, storage filesystem, and aria2 engine.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Creates private app-support state/staging dirs, restores bookmarks/SAF, starts aria2 if configured, recovers tasks.
  /// Notes: Safe no-op on `store` builds and iOS.
  Future<void> ensureInitialized() {
    if (!DownloadCapability.isSupported) return Future<void>.value();
    if (_initialized) return Future<void>.value();
    return _initializing ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    try {
      final supportDir = await getApplicationSupportDirectory();
      final base = Directory(p.join(supportDir.path, 'myapps_downloads'));
      final stateDir = Directory(p.join(base.path, 'state'));
      final stagingDir = Directory(p.join(base.path, 'staging'));
      final indexCacheDir = Directory(p.join(base.path, 'index_cache'));
      final privateBinDir = Directory(p.join(base.path, 'bin'));
      await stateDir.create(recursive: true);
      await stagingDir.create(recursive: true);
      await indexCacheDir.create(recursive: true);

      _stateDir = stateDir;
      _stagingDir = stagingDir;
      _indexCacheDir = indexCacheDir;
      _privateBinDir = privateBinDir;
      _configStore = DownloadConfigStore(stateDir);
      _settings = await _configStore!.load();

      _hub = MediaLibraryHub(mirrorCacheDir: indexCacheDir);
      await _mountAllLibraries();

      final targetLib = _resolveDownloadTargetLibrary();
      final targetFs =
          targetLib?.filesystem ?? await _resolveFilesystem(_settings);
      final targetLayout = targetLib?.profile.layout ?? _settings.layout;

      final manager = DownloadManager(
        stateDir: stateDir,
        stagingRoot: stagingDir,
        filesystem: targetFs,
        layout: targetLayout,
        isRemoteAria2: _settings.engineMode == DownloadEngineMode.remoteRpc,
        autoOrganize: _settings.autoOrganize,
        onEntryOrganized: (entry) async {
          final targetId =
              _resolveDownloadTargetLibrary()?.profile.id ?? 'local_default';
          await _hub?.recordEntry(targetId, entry);
          notifyListeners();
        },
      );
      _manager = manager;
      await manager.initialize();
      _state = manager.snapshot;

      // Migrate any legacy manager entries into the primary local library's portable DB once.
      if (_state.library.isNotEmpty) {
        final primaryDb = _hub?.libraryById('local_default')?.indexDb;
        if (primaryDb != null && primaryDb.entries.isEmpty) {
          for (final legacy in _state.library) {
            primaryDb.upsert(legacy);
          }
          await primaryDb.save(_hub?.libraryById('local_default')?.filesystem);
        }
      }

      if (!_syncListenerAttached) {
        _syncListenerAttached = true;
        AutoSyncService.instance.addOnLocalDataChanged(_onSyncedDataChanged);
      }

      // Only spawn local aria2c eagerly on startup if unfinished magnet/aria2 tasks need recovery;
      // otherwise probe binary availability cheaply and launch lazily on first download.
      final hasPendingAria2 = _state.tasks.any(
        (t) =>
            !t.isTerminal &&
            (t.kind != DownloadTargetKind.http || t.gid != null),
      );
      if (hasPendingAria2 ||
          _settings.engineMode == DownloadEngineMode.remoteRpc) {
        final rpc = await _connectEngine(_settings);
        if (rpc != null) {
          manager.configure(
            aria2: rpc,
            isRemoteAria2: _settings.engineMode == DownloadEngineMode.remoteRpc,
          );
          await manager.reconcile();
          _state = manager.snapshot;
        }
      } else {
        await _probeLocalAria2Availability(_settings);
      }

      _sub = manager.updates.listen(_onManagerStateChanged);
      _initialized = true;
      _syncAndroidForegroundService(_state);
      notifyListeners();
    } finally {
      _initializing = null;
    }
  }

  void _onManagerStateChanged(DownloadManagerState next) {
    _state = next;
    _syncAndroidForegroundService(next);
    notifyListeners();
  }

  void _onSyncedDataChanged() {
    if (!_initialized || !DownloadCapability.isSupported) return;
    unawaited(reloadLibraries());
  }

  /// Purpose: Mount the primary local folder, any extra local folders, and all synced SMB shares into `_hub`.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Loads each library's portable `.myanime_index.json` (or local mirror cache if offline).
  /// Notes: Never throws if an SMB share is unreachable; mounts offline shares using their cached mirror index.
  Future<void> _mountAllLibraries() async {
    final hub = _hub;
    if (hub == null) return;
    hub.clear();

    // 1. Primary local library (`local_default`).
    final primaryFs = await _resolveFilesystem(_settings);
    final primaryProfile = MediaLibraryProfile(
      id: 'local_default',
      name: _settings.rootLabel?.isNotEmpty == true
          ? _settings.rootLabel!
          : 'Local',
      kind: _settings.isAndroidSaf
          ? MediaLibraryKind.androidSaf
          : MediaLibraryKind.local,
      localPath: _settings.rootPath ?? _effectiveRootDisplay,
      localLabel: _settings.rootLabel ?? _effectiveRootDisplay,
      macBookmark: _settings.macBookmark,
      layout: _settings.layout,
      updatedAt: DateTime.now().toUtc(),
    );
    await hub.mount(
      profile: primaryProfile,
      filesystem: primaryFs,
      online: true,
    );

    // 2. Extra device-local folders (additional drives, SD cards, SAF folders).
    for (final extra in _settings.extraLocalLibraries) {
      if (extra.deleted) continue;
      DownloadFilesystem? extraFs;
      var online = false;
      String? msg;
      try {
        if (Platform.isAndroid &&
            extra.kind == MediaLibraryKind.androidSaf &&
            extra.localPath != null) {
          final ok = await AndroidDownloadsBridge.hasPersistedPermission(
            extra.localPath!,
          );
          if (ok) {
            extraFs = AndroidSafFilesystem(extra.localPath!);
            online = true;
          } else {
            msg = 'SAF permission revoked';
          }
        } else if (Platform.isMacOS && extra.macBookmark != null) {
          final restored = await MacOsDownloadsBridge.restoreBookmark(
            extra.macBookmark!,
          );
          if (restored != null && restored.granted) {
            extraFs = LocalDirectoryFilesystem(Directory(restored.path));
            online = true;
          } else {
            msg = 'Bookmark unavailable';
          }
        } else if (extra.localPath != null) {
          final d = Directory(extra.localPath!);
          if (await d.exists()) {
            extraFs = LocalDirectoryFilesystem(d);
            online = true;
          } else {
            msg = 'Folder unavailable';
          }
        }
      } catch (e) {
        msg = '$e';
      }
      await hub.mount(
        profile: extra,
        filesystem: extraFs,
        online: online,
        statusMessage: msg,
      );
    }

    // 3. Synced SMB shares (`media_sources.json`), paired with device-local passwords.
    final synced = await MediaSourcesStore.load();
    for (final src in synced.sources.values) {
      final profile = src.toLibraryProfile();
      final pwd = _settings.smbPasswords[src.id];
      DownloadFilesystem? smbFs;
      var online = false;
      String? msg;
      if (profile.enabled) {
        final needsPwd =
            profile.smb?.username != null &&
            profile.smb!.username!.isNotEmpty &&
            (pwd == null || pwd.isEmpty);
        if (needsPwd) {
          msg = 'Password needed on this device';
        } else {
          try {
            smbFs = await SmbConnector.connect(profile.smb!, password: pwd);
            online = true;
          } catch (e) {
            msg = '$e';
          }
        }
      }
      await hub.mount(
        profile: profile,
        filesystem: smbFs,
        online: online,
        statusMessage: msg,
      );
    }
  }

  MountedMediaLibrary? _resolveDownloadTargetLibrary() {
    final hub = _hub;
    if (hub == null) return null;
    final preferred = hub.libraryById(_settings.defaultTargetLibraryId);
    if (preferred != null &&
        preferred.online &&
        !preferred.profile.readOnly &&
        preferred.filesystem != null) {
      return preferred;
    }
    return hub.libraryById('local_default');
  }

  /// Purpose: Reload all mounted local and synced SMB libraries (e.g. after WebDAV sync or credential change).
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Remounts libraries, reads `.myanime_index.json`, and updates `DownloadManager`'s target filesystem.
  /// Notes: Safe to call when offline.
  Future<void> reloadLibraries() async {
    if (!DownloadCapability.isSupported) return;
    await ensureInitialized();
    await _mountAllLibraries();
    final target = _resolveDownloadTargetLibrary();
    if (target?.filesystem != null) {
      _manager?.configure(
        filesystem: target!.filesystem,
        layout: target.profile.layout,
      );
    }
    notifyListeners();
  }

  /// Purpose: Fast 1-file sync of `.myanime_index.json` across every online library without scanning folders.
  /// Inputs: None.
  /// Returns: Count of libraries updated from their portable sidecar DB.
  /// Side effects: Reads `.myanime_index.json` per online library and notifies UI.
  /// Notes: Picks up episodes organized by other devices on shared SMB/NAS drives instantaneously.
  Future<int> refreshPortableIndexes() async {
    await ensureInitialized();
    final count = await _hub?.refreshAllPortableIndexes() ?? 0;
    notifyListeners();
    return count;
  }

  /// Purpose: Add an extra local folder (secondary drive / SD card / SAF folder) as an additional media library.
  /// Inputs: Optional custom display `name`.
  /// Returns: Added `MediaLibraryProfile` or null if canceled.
  /// Side effects: Persists in device-local `downloads_config.json` and mounts into `_hub`.
  /// Notes: Extra local folders are never synced across devices.
  Future<MediaLibraryProfile?> addExtraLocalLibrary({String? name}) async {
    if (!DownloadCapability.isSupported) return null;
    await ensureInitialized();

    String? path;
    String? label;
    String? bookmark;
    var kind = MediaLibraryKind.local;

    if (Platform.isAndroid) {
      final sel = await AndroidDownloadsBridge.pickDirectory();
      if (sel == null) return null;
      path = sel.treeUri;
      label = sel.label;
      kind = MediaLibraryKind.androidSaf;
    } else if (Platform.isMacOS) {
      final sel = await MacOsDownloadsBridge.pickDirectoryWithBookmark();
      if (sel == null) return null;
      path = sel.path;
      label = p.basename(sel.path);
      bookmark = sel.bookmark;
    } else {
      final picked = await FilePicker.platform.getDirectoryPath();
      if (picked == null || picked.trim().isEmpty) return null;
      path = picked.trim();
      label = p.basename(path);
    }

    final profile = MediaLibraryProfile(
      id: 'local_${const Uuid().v4().substring(0, 8)}',
      name: (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : (label.isNotEmpty ? label : path),
      kind: kind,
      localPath: path,
      localLabel: label,
      macBookmark: bookmark,
      layout: _settings.layout,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateSettings(
      _settings.copyWith(
        extraLocalLibraries: [..._settings.extraLocalLibraries, profile],
      ),
    );
    await reloadLibraries();
    return profile;
  }

  /// Purpose: Create or update a synced SMB media library (non-secret config synced via `media_sources.json`; password stored strictly locally).
  /// Inputs: `profile` (must be `MediaLibraryKind.smb`), optional device-local `password`, optional `clearPassword`.
  /// Returns: Completion.
  /// Side effects: Writes `media_sources.json` (triggering auto-sync), saves password locally in `downloads_config.json`, and mounts the SMB library.
  /// Notes: Never writes passwords to `media_sources.json`.
  Future<void> saveSmbLibrary(
    MediaLibraryProfile profile, {
    String? password,
    bool clearPassword = false,
  }) async {
    if (!DownloadCapability.isSupported) return;
    await ensureInitialized();
    final updatedProfile = profile.copyWith(updatedAt: DateTime.now().toUtc());
    await MediaSourcesStore.upsert(
      SyncedSmbSource.fromLibraryProfile(updatedProfile),
    );

    final nextPwds = Map<String, String>.of(_settings.smbPasswords);
    if (clearPassword) {
      nextPwds.remove(updatedProfile.id);
    } else if (password != null && password.isNotEmpty) {
      nextPwds[updatedProfile.id] = password;
    }
    await updateSettings(_settings.copyWith(smbPasswords: nextPwds));
    await reloadLibraries();
  }

  /// Purpose: Update ONLY this device's local password for an existing synced SMB library without modifying synced config.
  /// Inputs: `libraryId` and `password`.
  /// Returns: Completion.
  /// Side effects: Updates `downloads_config.json` and remounts libraries.
  /// Notes: Used when another device synced an SMB share profile and this device prompts once for its password.
  Future<void> setLocalSmbPassword(String libraryId, String password) async {
    if (!DownloadCapability.isSupported) return;
    await ensureInitialized();
    final nextPwds = Map<String, String>.of(_settings.smbPasswords);
    if (password.isEmpty) {
      nextPwds.remove(libraryId);
    } else {
      nextPwds[libraryId] = password;
    }
    await updateSettings(_settings.copyWith(smbPasswords: nextPwds));
    await reloadLibraries();
  }

  /// Purpose: Remove an extra local library or a synced SMB library.
  /// Inputs: `libraryId` (cannot remove `'local_default'`).
  /// Returns: Completion.
  /// Side effects: Updates `downloads_config.json` or `media_sources.json`, clears local password, unmounts library.
  /// Notes: Never deletes any media files or `.myanime_index.json` inside the removed folder/share.
  Future<void> removeLibrary(String libraryId) async {
    if (libraryId == 'local_default' || !DownloadCapability.isSupported) return;
    await ensureInitialized();
    final lib = _hub?.libraryById(libraryId);
    if (lib?.profile.kind == MediaLibraryKind.smb) {
      await MediaSourcesStore.remove(libraryId);
    }
    final nextExtras = _settings.extraLocalLibraries
        .where((e) => e.id != libraryId)
        .toList();
    final nextPwds = Map<String, String>.of(_settings.smbPasswords)
      ..remove(libraryId);
    final nextDefault = _settings.defaultTargetLibraryId == libraryId
        ? 'local_default'
        : _settings.defaultTargetLibraryId;
    await updateSettings(
      _settings.copyWith(
        extraLocalLibraries: nextExtras,
        smbPasswords: nextPwds,
        defaultTargetLibraryId: nextDefault,
      ),
    );
    await reloadLibraries();
  }

  /// Purpose: Select which writable library receives newly completed downloads by default.
  /// Inputs: `libraryId`.
  /// Returns: Completion.
  /// Side effects: Updates `downloads_config.json` and rebinds `DownloadManager`.
  /// Notes: Supports both local folders and writable SMB shares.
  Future<void> setDefaultTargetLibrary(String libraryId) async {
    if (!DownloadCapability.isSupported) return;
    await ensureInitialized();
    await updateSettings(_settings.copyWith(defaultTargetLibraryId: libraryId));
    await reloadLibraries();
  }

  /// Purpose: Run an incremental scan on one mounted library (`local` or `smb`) skipping unchanged indexed files.
  /// Inputs: `libraryId`, optional `fullRescan` and test `animesOverride`.
  /// Returns: `{report, catalog}`.
  /// Side effects: Pulls `.myanime_index.json`, prunes deleted files, matches only new/changed videos.
  /// Notes: Dramatically reduces scanning work on large local drives and SMB NAS shares.
  Future<({IncrementalScanReport report, List<AnimeMatchCandidate> catalog})>
  scanLibraryIncremental(
    String libraryId, {
    bool fullRescan = false,
    List<Anime>? animesOverride,
  }) async {
    await ensureInitialized();
    final hub = _hub;
    final animes = animesOverride ?? (await AnimeStorage.load()).animes;
    final catalog = [for (final a in animes) candidateFromAnime(a)];
    if (hub != null && hub.libraryById(libraryId) != null) {
      final report = await hub.scanLibraryIncremental(
        libraryId: libraryId,
        catalog: catalog,
        fullRescan: fullRescan,
      );
      notifyListeners();
      return (report: report, catalog: catalog);
    }
    // Fallback when running under test harness without a hub.
    final fallback = await scanForLocalMedia(animesOverride: animes);
    return (
      report: IncrementalScanReport(
        libraryId: libraryId,
        libraryName: effectiveRootDisplay,
        skippedUnchangedCount: 0,
        removedMissingCount: 0,
        proposals: fallback.proposals,
      ),
      catalog: fallback.catalog,
    );
  }

  /// Purpose: Apply confirmed proposals inside one specific library and persist its portable `.myanime_index.json`.
  /// Inputs: `libraryId`, `proposals`, `catalog`, `moveFiles`.
  /// Returns: Created/updated `LocalLibraryEntry` list.
  /// Side effects: Moves files (if writable & requested) and updates `<LibraryRoot>/.myanime_index.json` + mirror cache.
  /// Notes: Falls back to `DownloadManager` if running under unit tests without `_hub`.
  Future<List<LocalLibraryEntry>> applyLibraryProposals({
    required String libraryId,
    required List<OrganizedMatchProposal> proposals,
    required List<AnimeMatchCandidate> catalog,
    required bool moveFiles,
  }) async {
    await ensureInitialized();
    final hub = _hub;
    if (hub != null && hub.libraryById(libraryId) != null) {
      final res = await hub.applyProposals(
        libraryId: libraryId,
        proposals: proposals,
        catalog: catalog,
        moveFiles: moveFiles,
      );
      notifyListeners();
      return res;
    }
    return applyOrganizeProposals(
      proposals: proposals,
      catalog: catalog,
      moveFiles: moveFiles,
    );
  }

  void _syncAndroidForegroundService(DownloadManagerState s) {
    if (!DownloadCapability.usesAndroidSaf) return;
    final active = s.tasks.where((t) => t.isActive).toList();
    final activeCount = active.length;
    final top = active.isEmpty ? null : active.first;
    final progress = top?.progress != null
        ? (top!.progress! * 100).round().clamp(0, 100)
        : -1;
    if (activeCount == _lastNotifiedActive &&
        (activeCount == 0 || (progress - _lastNotifiedProgress).abs() < 3)) {
      return;
    }
    _lastNotifiedActive = activeCount;
    _lastNotifiedProgress = progress;
    unawaited(
      AndroidDownloadsBridge.updateForegroundService(
        activeCount: activeCount,
        title: top?.title ?? '',
        progress: progress,
      ),
    );
  }

  Future<DownloadFilesystem> _resolveFilesystem(DownloadSettings cfg) async {
    if (Platform.isAndroid && cfg.isAndroidSaf && cfg.rootPath != null) {
      final hasPerm = await AndroidDownloadsBridge.hasPersistedPermission(
        cfg.rootPath!,
      );
      if (hasPerm) {
        _effectiveRootDisplay = cfg.rootLabel ?? cfg.rootPath;
        return AndroidSafFilesystem(cfg.rootPath!);
      }
    }

    if (Platform.isMacOS && cfg.macBookmark != null) {
      final restored = await MacOsDownloadsBridge.restoreBookmark(
        cfg.macBookmark!,
      );
      if (restored != null && restored.granted) {
        if (restored.refreshedBookmark != null) {
          _settings = _settings.copyWith(
            rootPath: restored.path,
            macBookmark: restored.refreshedBookmark,
          );
          await _configStore?.save(_settings);
        }
        _effectiveRootDisplay = restored.path;
        return LocalDirectoryFilesystem(Directory(restored.path));
      }
    }

    if (!Platform.isAndroid && cfg.rootPath != null) {
      final dir = Directory(cfg.rootPath!);
      try {
        await dir.create(recursive: true);
        _effectiveRootDisplay = dir.path;
        return LocalDirectoryFilesystem(dir);
      } catch (_) {}
    }

    final fallback = await _resolveDefaultDirectory();
    await fallback.create(recursive: true);
    _effectiveRootDisplay = fallback.path;
    return LocalDirectoryFilesystem(fallback);
  }

  Future<Directory> _resolveDefaultDirectory() async {
    if (Platform.isAndroid) {
      final movieDirs = await getExternalStorageDirectories(
        type: StorageDirectory.movies,
      );
      if (movieDirs != null && movieDirs.isNotEmpty) {
        return Directory(p.join(movieDirs.first.path, 'MyAnime'));
      }
      final ext = await getExternalStorageDirectory();
      if (ext != null) return Directory(p.join(ext.path, 'Movies', 'MyAnime'));
    }
    if (Platform.isWindows) {
      final dl = await getDownloadsDirectory();
      if (dl != null) return Directory(p.join(dl.path, 'MyAnime'));
    }
    final support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'myapps_downloads', 'library'));
  }

  Future<Aria2RpcClient?> _connectEngine(DownloadSettings cfg) async {
    _remoteClient?.close();
    _remoteClient = null;
    await _aria2Process.stop();

    if (cfg.engineMode == DownloadEngineMode.remoteRpc) {
      final rawUrl = cfg.remoteRpcUrl?.trim();
      final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
      if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
        _engineStatus = const DownloadEngineStatus(
          mode: 'remoteRpc',
          available: false,
          detail: 'Remote aria2 RPC URL is not configured',
        );
        return null;
      }
      final client = Aria2RpcClient(
        endpoint: uri,
        secret: cfg.remoteRpcSecret,
        timeout: const Duration(seconds: 6),
      );
      try {
        final version = await client.getVersion();
        _remoteClient = client;
        _engineStatus = DownloadEngineStatus(
          mode: 'remoteRpc',
          available: true,
          version: version,
          detail: uri.host,
        );
        return client;
      } catch (e) {
        client.close();
        _engineStatus = DownloadEngineStatus(
          mode: 'remoteRpc',
          available: false,
          detail: '$e',
        );
        return null;
      }
    }

    // Managed local aria2c mode.
    final client = await _aria2Process.start(
      stateDir: _stateDir!,
      stagingDir: _stagingDir!,
      appPrivateBinDir: _privateBinDir,
      maxConcurrentDownloads: cfg.maxConcurrentDownloads,
      maxOverallDownloadLimitKbps: cfg.maxOverallDownloadLimitKbps,
      maxOverallUploadLimitKbps: cfg.maxOverallUploadLimitKbps,
      seedTimeMinutes: cfg.seedTimeMinutes,
      seedRatio: cfg.seedRatio,
      btMaxPeers: cfg.btMaxPeers,
      trackers: cfg.effectiveTrackers,
      customBinaryPath: cfg.customAria2Path,
    );
    if (client != null) {
      _engineStatus = DownloadEngineStatus(
        mode: 'managedLocal',
        available: true,
        version: _aria2Process.version,
        detail: _aria2Process.binaryPath,
      );
      return client;
    }

    _engineStatus = const DownloadEngineStatus(
      mode: 'httpOnly',
      available: false,
      detail: 'aria2c not found (HTTP direct downloads still work)',
    );
    return null;
  }

  Future<void> _probeLocalAria2Availability(DownloadSettings cfg) async {
    final binary = await Aria2ProcessManager.discoverBinary(
      customPath: cfg.customAria2Path,
      appPrivateBinDir: _privateBinDir,
    );
    if (binary != null) {
      _engineStatus = DownloadEngineStatus(
        mode: 'managedLocal',
        available: true,
        detail: binary,
      );
    } else {
      _engineStatus = const DownloadEngineStatus(
        mode: 'httpOnly',
        available: false,
        detail: 'aria2c not found (HTTP direct downloads still work)',
      );
    }
  }

  /// Purpose: Download and install a standalone SHA-256-verified `aria2c` binary inside MyAnime's app-private directory without altering the system environment.
  /// Inputs: None.
  /// Returns: Installed executable file path.
  /// Side effects: Downloads archive into `<ApplicationSupportDirectory>/myapps_downloads/bin/`, connects local `aria2c`, and notifies listeners.
  /// Notes: Windows and macOS `full` builds only; never modifies `PATH`, registry, or Homebrew.
  Future<String> installAppPrivateAria2() async {
    await ensureInitialized();
    final binDir = _privateBinDir;
    if (binDir == null) {
      throw StateError('Download service is not initialized.');
    }
    if (_installingAria2) {
      throw StateError('aria2c installation is already in progress.');
    }
    _installingAria2 = true;
    _aria2InstallProgress = 0.0;
    notifyListeners();
    try {
      await _aria2Process.stop();
      final installed = await DesktopAria2Installer.installAppPrivate(
        binDir: binDir,
        onProgress: (fraction, _, _) {
          _aria2InstallProgress = fraction;
          notifyListeners();
        },
      );
      // Clear stale custom path if it no longer exists so the new private binary is picked immediately.
      var nextSettings = _settings.copyWith(
        engineMode: DownloadEngineMode.managedLocal,
      );
      if (nextSettings.customAria2Path != null &&
          !await File(nextSettings.customAria2Path!).exists()) {
        nextSettings = nextSettings.copyWith(clearCustomAria2Path: true);
      }
      await updateSettings(nextSettings, reconnectEngine: true);
      return installed.path;
    } finally {
      _installingAria2 = false;
      _aria2InstallProgress = null;
      notifyListeners();
    }
  }

  /// Purpose: Remove the app-private desktop `aria2c` executable installed inside MyAnime's directory.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Stops managed `aria2c`, deletes binary in `<ApplicationSupportDirectory>/myapps_downloads/bin/`, and re-probes availability.
  /// Notes: Does not touch any system-installed `aria2c`.
  Future<void> removeAppPrivateAria2() async {
    await ensureInitialized();
    final binDir = _privateBinDir;
    if (binDir == null) return;
    await _aria2Process.stop();
    await DesktopAria2Installer.uninstallAppPrivate(binDir);
    _manager?.configure(aria2: null, isRemoteAria2: false);
    if (_settings.engineMode == DownloadEngineMode.managedLocal) {
      await _probeLocalAria2Availability(_settings);
    }
    notifyListeners();
  }

  /// Purpose: Run Windows `winget` directly to install `aria2.aria2` and immediately re-detect it.
  /// Inputs: None.
  /// Returns: Outcome record `({bool ok, String message})`.
  /// Side effects: Runs `winget install` on Windows and reconnects local `aria2c` if installation succeeds.
  /// Notes: On macOS sandbox, returns guidance to run `brew install aria2` in Terminal or use app-private install.
  Future<({bool ok, String message})> installAria2ViaPackageManager() async {
    await ensureInitialized();
    if (_installingAria2) {
      return (ok: false, message: 'aria2c installation is already in progress.');
    }
    _installingAria2 = true;
    _aria2InstallProgress = null;
    notifyListeners();
    try {
      final result = await DesktopAria2Installer.installViaPackageManager();
      if (result.ok) {
        await updateSettings(
          _settings.copyWith(engineMode: DownloadEngineMode.managedLocal),
          reconnectEngine: true,
        );
      }
      return result;
    } finally {
      _installingAria2 = false;
      _aria2InstallProgress = null;
      notifyListeners();
    }
  }

  /// Purpose: Lazily start local aria2c (or connect remote RPC) right before enqueueing/resuming a magnet task.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Starts `aria2c` if configured and not yet attached to `_manager`.
  /// Notes: Keeps idle devices free of background `aria2c` processes until needed.
  Future<void> _ensureAria2AttachedForMagnet() async {
    final mgr = _manager;
    if (mgr == null || mgr.aria2 != null) return;
    if (_stateDir == null || _stagingDir == null) return;
    final rpc = await _connectEngine(_settings);
    if (rpc != null) {
      mgr.configure(
        aria2: rpc,
        isRemoteAria2: _settings.engineMode == DownloadEngineMode.remoteRpc,
      );
      notifyListeners();
    }
  }

  /// Purpose: Test a remote aria2 RPC endpoint before saving settings.
  /// Inputs: `url` and optional `secret`.
  /// Returns: `DownloadEngineStatus` with version or error detail.
  /// Side effects: Performs one `aria2.getVersion` RPC call.
  /// Notes: Never stores credentials or logs `secret`.
  Future<DownloadEngineStatus> testRemoteAria2(
    String url, {
    String? secret,
  }) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return const DownloadEngineStatus(
        mode: 'remoteRpc',
        available: false,
        detail: 'Invalid HTTP(S) URL',
      );
    }
    final client = Aria2RpcClient(
      endpoint: uri,
      secret: secret?.trim().isEmpty == true ? null : secret?.trim(),
      timeout: const Duration(seconds: 5),
    );
    try {
      final ver = await client.getVersion();
      return DownloadEngineStatus(
        mode: 'remoteRpc',
        available: true,
        version: ver,
      );
    } catch (e) {
      return DownloadEngineStatus(
        mode: 'remoteRpc',
        available: false,
        detail: '$e',
      );
    } finally {
      client.close();
    }
  }

  /// Purpose: Update and persist device-local download settings, reconfiguring storage and aria2 as needed.
  /// Inputs: New `DownloadSettings` and optional `reconnectEngine` flag.
  /// Returns: Completion.
  /// Side effects: Writes `downloads_config.json` and rebinds `DownloadManager`.
  /// Notes: Reconciles active tasks if the engine changed.
  Future<void> updateSettings(
    DownloadSettings next, {
    bool reconnectEngine = false,
  }) async {
    if (!DownloadCapability.isSupported) return;
    await ensureInitialized();

    final prev = _settings;
    _settings = next;
    await _configStore?.save(next);

    final fsChanged =
        prev.rootPath != next.rootPath ||
        prev.isAndroidSaf != next.isAndroidSaf ||
        prev.macBookmark != next.macBookmark;
    final engineChanged =
        reconnectEngine ||
        prev.engineMode != next.engineMode ||
        prev.customAria2Path != next.customAria2Path ||
        prev.remoteRpcUrl != next.remoteRpcUrl ||
        prev.remoteRpcSecret != next.remoteRpcSecret;

    DownloadFilesystem? newFs;
    if (fsChanged) {
      newFs = await _resolveFilesystem(next);
      if (_hub != null && _indexCacheDir != null) {
        await _mountAllLibraries();
        newFs = _resolveDownloadTargetLibrary()?.filesystem ?? newFs;
      }
    }
    final seedChanged =
        prev.seedTimeMinutes != next.seedTimeMinutes ||
        prev.seedRatio != next.seedRatio;
    final runtimeTuningChanged =
        prev.maxConcurrentDownloads != next.maxConcurrentDownloads ||
        prev.maxOverallDownloadLimitKbps != next.maxOverallDownloadLimitKbps ||
        prev.maxOverallUploadLimitKbps != next.maxOverallUploadLimitKbps ||
        prev.btMaxPeers != next.btMaxPeers ||
        prev.cachedTrackers.length != next.cachedTrackers.length ||
        prev.customTrackers.length != next.customTrackers.length;

    Aria2RpcClient? newRpc;
    if (engineChanged || (seedChanged && _aria2Process.isRunning)) {
      newRpc = await _connectEngine(next);
    } else if (runtimeTuningChanged) {
      await _aria2Process.applyRuntimeOptions(
        maxConcurrentDownloads: next.maxConcurrentDownloads,
        maxOverallDownloadLimitKbps: next.maxOverallDownloadLimitKbps,
        maxOverallUploadLimitKbps: next.maxOverallUploadLimitKbps,
        btMaxPeers: next.btMaxPeers,
        trackers: next.effectiveTrackers,
      );
    }

    _manager?.configure(
      filesystem: newFs,
      layout: next.layout,
      aria2: newRpc,
      clearAria2: engineChanged && newRpc == null,
      isRemoteAria2: next.engineMode == DownloadEngineMode.remoteRpc,
      autoOrganize: next.autoOrganize,
    );
    if ((engineChanged || seedChanged) && newRpc != null) {
      await _manager?.reconcile();
    }
    notifyListeners();
  }

  /// Purpose: Fetch and cache public BitTorrent trackers from a plain-text tracker list URL (defaulting to GitHub `ngosang/trackerslist`).
  /// Inputs: Optional override `listUrl` and injectable `client` for tests.
  /// Returns: Count of valid trackers saved.
  /// Side effects: Downloads tracker list over HTTPS, persists in device-local `downloads_config.json`, and applies live to running `aria2c`.
  /// Notes: Trackers stay strictly device-local and never enter synced files.
  Future<int> refreshTrackers({String? listUrl, http.Client? client}) async {
    await ensureInitialized();
    final targetUrl = (listUrl ?? _settings.trackerListUrl).trim();
    final uri = Uri.tryParse(targetUrl);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw ArgumentError('Invalid tracker list URL');
    }
    final ownsClient = client == null;
    final c = client ?? http.Client();
    try {
      final resp = await c.get(uri).timeout(const Duration(seconds: 15));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException('HTTP ${resp.statusCode}', uri: uri);
      }
      final parsed = parseTrackerListText(resp.body);
      if (parsed.isEmpty) {
        throw const FormatException('No valid trackers found in list');
      }
      await updateSettings(
        _settings.copyWith(
          trackerListUrl: targetUrl,
          cachedTrackers: parsed,
          trackersUpdatedAt: DateTime.now().toUtc(),
        ),
      );
      return parsed.length;
    } finally {
      if (ownsClient) c.close();
    }
  }

  /// Purpose: Extract validated BitTorrent tracker URIs (`udp://`, `http://`, `https://`, `ws://`, `wss://`) from plain text.
  /// Inputs: Raw tracker list text (one URI per line or comma-separated).
  /// Returns: Deduplicated list of clean tracker URIs.
  /// Side effects: None.
  /// Notes: Ignores blank lines and `#` comments.
  static List<String> parseTrackerListText(String raw) {
    final seen = <String>{};
    final out = <String>[];
    for (final line in raw.split(RegExp(r'[\r\n,]+'))) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      final u = Uri.tryParse(t);
      if (u == null || u.host.isEmpty) continue;
      final scheme = u.scheme.toLowerCase();
      if (scheme != 'udp' &&
          scheme != 'http' &&
          scheme != 'https' &&
          scheme != 'ws' &&
          scheme != 'wss') {
        continue;
      }
      if (seen.add(t)) out.add(t);
    }
    return out;
  }

  /// Purpose: Open the platform-appropriate folder picker (Windows picker, macOS Bookmark picker, or Android SAF picker).
  /// Inputs: None.
  /// Returns: `true` if a new folder was selected and saved.
  /// Side effects: Persists folder choice, SAF URI permission or macOS bookmark, and updates `DownloadManager`.
  /// Notes: On Android, hints toward `Movies/` via `ACTION_OPEN_DOCUMENT_TREE`.
  Future<bool> pickDownloadDirectory() async {
    if (!DownloadCapability.isSupported) return false;
    await ensureInitialized();

    if (Platform.isAndroid) {
      final sel = await AndroidDownloadsBridge.pickDirectory();
      if (sel == null) return false;
      await updateSettings(
        _settings.copyWith(
          rootPath: sel.treeUri,
          rootLabel: sel.label,
          isAndroidSaf: true,
          clearMacBookmark: true,
        ),
      );
      return true;
    }

    if (Platform.isMacOS) {
      final sel = await MacOsDownloadsBridge.pickDirectoryWithBookmark();
      if (sel == null) return false;
      await updateSettings(
        _settings.copyWith(
          rootPath: sel.path,
          rootLabel: sel.path,
          isAndroidSaf: false,
          macBookmark: sel.bookmark,
        ),
      );
      return true;
    }

    final picked = await FilePicker.platform.getDirectoryPath();
    if (picked == null || picked.trim().isEmpty) return false;
    await updateSettings(
      _settings.copyWith(
        rootPath: picked.trim(),
        rootLabel: picked.trim(),
        isAndroidSaf: false,
        clearMacBookmark: true,
      ),
    );
    return true;
  }

  /// Purpose: Clear any custom folder selection and return to the platform default directory.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Updates `downloads_config.json` and rebinds `DownloadManager`.
  /// Notes: Existing files in the previous folder are left untouched.
  Future<void> resetDownloadDirectory() async {
    if (!DownloadCapability.isSupported) return;
    await updateSettings(
      _settings.copyWith(
        clearRootPath: true,
        clearRootLabel: true,
        isAndroidSaf: false,
        clearMacBookmark: true,
      ),
    );
  }

  /// Purpose: Build a `DownloadAnimeHint` snapshot from a MyAnime `Anime` record.
  /// Inputs: `anime` record and optional `episode` number.
  /// Returns: `DownloadAnimeHint`.
  /// Side effects: None.
  /// Notes: Uses `anime.startQuarter` for year/quarter placement.
  static DownloadAnimeHint hintFromAnime(Anime anime, {int? episode}) {
    final sq = anime.startQuarter;
    return DownloadAnimeHint(
      animeId: anime.id,
      title: anime.displayTitle,
      seasonLabel: anime.season,
      seasonOrdinal: seasonOrdinal(anime.season) ?? 1,
      year: sq?.$1,
      quarter: sq?.$2,
      episode: episode,
    );
  }

  /// Purpose: Convert a MyAnime `Anime` record into an `AnimeMatchCandidate` for local file scanning.
  /// Inputs: `anime` record.
  /// Returns: `AnimeMatchCandidate` carrying all known multilingual aliases, season ordinal and saved offset.
  /// Side effects: None.
  /// Notes: Extracts `externalMeta` titles/synonyms and any saved `resource:*` offset.
  static AnimeMatchCandidate candidateFromAnime(Anime anime) {
    final sq = anime.startQuarter;
    final meta = anime.externalMeta;
    final aliases = <String>[
      if (meta?.titleEn != null && meta!.titleEn!.trim().isNotEmpty)
        meta.titleEn!.trim(),
      if (meta?.titleRomaji != null && meta!.titleRomaji!.trim().isNotEmpty)
        meta.titleRomaji!.trim(),
      ...?meta?.synonyms,
    ];
    var savedOffset = 0;
    for (final entry in anime.extraJson.entries) {
      if (!entry.key.startsWith('resource:')) continue;
      final v = entry.value;
      if (v is Map && v['offset'] is int) {
        savedOffset = v['offset'] as int;
        break;
      }
    }
    return AnimeMatchCandidate(
      animeId: anime.id,
      title: anime.displayTitle,
      titleJa: anime.titleJa,
      aliases: aliases,
      seasonLabel: anime.season,
      seasonOrdinal: seasonOrdinal(anime.season) ?? 1,
      year: sq?.$1,
      quarter: sq?.$2,
      startEpisode: anime.startEpisode,
      endEpisode: anime.endEpisode,
      resourceOffset: savedOffset,
    );
  }

  /// Purpose: Enqueue a download directly from a Watch `Release` and its `ResourceTarget`.
  /// Inputs: `anime`, `release`, `target`, optional `episode`, optional `releaseKey` and `provider`.
  /// Returns: Created or deduplicated `DownloadTask`.
  /// Side effects: Starts download via aria2 or HTTP backend.
  /// Notes: Rejects `ResourceTargetKind.webPage`.
  Future<DownloadTask> enqueueRelease({
    required Anime anime,
    required Release release,
    required ResourceTarget target,
    int? episode,
    String? releaseKey,
    String? provider,
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) {
      throw StateError('Downloads are not supported on this platform/build');
    }
    final kind = switch (target.kind) {
      ResourceTargetKind.magnet => DownloadTargetKind.magnet,
      ResourceTargetKind.httpMedia => DownloadTargetKind.http,
      ResourceTargetKind.webPage => throw ArgumentError(
        'Cannot download a webPage target directly',
      ),
    };
    if (kind != DownloadTargetKind.http) {
      await _ensureAria2AttachedForMagnet();
    }
    return mgr.enqueue(
      DownloadEnqueueRequest(
        uri: target.uri.toString(),
        kind: kind,
        title: release.title,
        anime: hintFromAnime(anime, episode: episode),
        releaseKey: releaseKey,
        provider: provider ?? release.provider,
      ),
    );
  }

  /// Purpose: Enqueue a manually entered magnet or HTTP(S) media URI.
  /// Inputs: Raw `uri`, optional `title`, optional `anime` and `episode`.
  /// Returns: Created `DownloadTask`.
  /// Side effects: Starts download task.
  /// Notes: Infers `magnet` vs `http` from URI scheme.
  Future<DownloadTask> enqueueManualUri({
    required String uri,
    String? title,
    Anime? anime,
    int? episode,
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) {
      throw StateError('Downloads are not supported on this platform/build');
    }
    final trimmed = uri.trim();
    final kind = trimmed.toLowerCase().startsWith('magnet:')
        ? DownloadTargetKind.magnet
        : DownloadTargetKind.http;
    if (kind != DownloadTargetKind.http) {
      await _ensureAria2AttachedForMagnet();
    }
    return mgr.enqueue(
      DownloadEnqueueRequest(
        uri: trimmed,
        kind: kind,
        title: (title != null && title.trim().isNotEmpty)
            ? title.trim()
            : trimmed,
        anime: anime == null ? null : hintFromAnime(anime, episode: episode),
      ),
    );
  }

  /// Purpose: Pause a task by id.
  Future<void> pause(String taskId) async {
    await ensureInitialized();
    await _manager?.pause(taskId);
  }

  /// Purpose: Resume a paused or failed task by id.
  Future<void> resume(String taskId) async {
    await ensureInitialized();
    final task = _state.tasks.where((t) => t.id == taskId).firstOrNull;
    if (task != null && task.kind != DownloadTargetKind.http) {
      await _ensureAria2AttachedForMagnet();
    }
    await _manager?.resume(taskId);
  }

  /// Purpose: Cancel an active or paused task by id.
  Future<void> cancel(String taskId) async {
    await ensureInitialized();
    await _manager?.cancel(taskId);
  }

  /// Purpose: Remove a task from history and optionally delete managed media files.
  Future<void> removeTask(
    String taskId, {
    bool deleteMediaFiles = false,
  }) async {
    await ensureInitialized();
    await _manager?.removeTask(taskId, deleteMediaFiles: deleteMediaFiles);
  }

  /// Purpose: Scan the configured download folder (or a chosen external folder) for manually copied anime files.
  /// Inputs: Optional `externalDirectory` to scan instead of the library root; optional `animes` list override.
  /// Returns: Match proposals + the catalog snapshot used so UI can apply overrides cleanly.
  /// Side effects: Reads directory entries; moves nothing.
  /// Notes: Automatically discovers sidecar subtitles next to each video.
  Future<
    ({
      List<OrganizedMatchProposal> proposals,
      List<AnimeMatchCandidate> catalog,
    })
  >
  scanForLocalMedia({
    Directory? externalDirectory,
    List<Anime>? animesOverride,
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) {
      return (
        proposals: const <OrganizedMatchProposal>[],
        catalog: const <AnimeMatchCandidate>[],
      );
    }
    final animes = animesOverride ?? (await AnimeStorage.load()).animes;
    final catalog = [for (final a in animes) candidateFromAnime(a)];
    final externalFs = externalDirectory == null
        ? null
        : LocalDirectoryFilesystem(externalDirectory);
    final proposals = await mgr.scanForMatches(
      catalog,
      externalSourceFs: externalFs,
    );
    return (proposals: proposals, catalog: catalog);
  }

  /// Purpose: Organize/move or link-in-place confirmed scan proposals.
  /// Inputs: Selected `proposals`, `catalog`, `moveFiles` flag and optional `externalDirectory`.
  /// Returns: Created `LocalLibraryEntry` list.
  /// Side effects: Moves/imports video + sidecar subtitles when `moveFiles` is true and updates library index.
  /// Notes: None.
  Future<List<LocalLibraryEntry>> applyOrganizeProposals({
    required List<OrganizedMatchProposal> proposals,
    required List<AnimeMatchCandidate> catalog,
    required bool moveFiles,
    Directory? externalDirectory,
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) return const [];
    final externalFs = externalDirectory == null
        ? null
        : LocalDirectoryFilesystem(externalDirectory);
    return mgr.applyOrganizeProposals(
      proposals,
      catalog: catalog,
      moveFiles: moveFiles,
      externalSourceFs: externalFs,
    );
  }

  /// Purpose: Import one user-picked local video file directly into an anime episode.
  /// Inputs: `anime`, local POSIX `filePath`, optional `episode`, `isExtra` and `moveSource`.
  /// Returns: Created `LocalLibraryEntry`.
  /// Side effects: Copies/moves file and sibling subtitles into the organized library.
  /// Notes: None.
  Future<LocalLibraryEntry?> importLocalFileForAnime({
    required Anime anime,
    required String filePath,
    int? episode,
    bool isExtra = false,
    bool moveSource = false,
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) return null;
    return mgr.importSingleExternalFile(
      sourceFilePath: filePath,
      anime: candidateFromAnime(anime),
      episode: episode,
      isExtra: isExtra,
      moveSource: moveSource,
    );
  }

  /// Purpose: Delete or unlink a local or SMB library entry.
  /// Inputs: `entryId` (or optional `entry`) and `deleteFiles` flag.
  /// Returns: `true` if removed.
  /// Side effects: Deletes files when writable and `deleteFiles` is true; updates `.myanime_index.json`.
  /// Notes: Checks both `_hub` (multi-library) and `_manager` (legacy).
  Future<bool> deleteLibraryEntry(
    String entryId, {
    LocalLibraryEntry? entry,
    bool deleteFiles = true,
  }) async {
    await ensureInitialized();
    var removed = false;
    final target =
        entry ?? allLibraryEntries().where((e) => e.id == entryId).firstOrNull;
    if (target != null && _hub != null) {
      removed = await _hub!.deleteEntry(target, deleteFiles: deleteFiles);
    }
    final mgrRemoved =
        await _manager?.deleteEntry(entryId, deleteFiles: deleteFiles) ?? false;
    if (removed || mgrRemoved) notifyListeners();
    return removed || mgrRemoved;
  }

  /// Purpose: Export a local or SMB library entry (and sidecar subtitles) to a destination folder.
  /// Inputs: `entryId` and `destinationDir`.
  /// Returns: Exported video `File` or null.
  /// Side effects: Copies video and subtitles out of the library.
  /// Notes: Leaves managed library copy untouched.
  Future<File?> exportLibraryEntry(
    String entryId,
    String destinationDir, {
    LocalLibraryEntry? entry,
  }) async {
    await ensureInitialized();
    final target =
        entry ?? allLibraryEntries().where((e) => e.id == entryId).firstOrNull;
    if (target != null) {
      final fs = _filesystemForEntry(target);
      if (fs != null) {
        final destVideo = p.join(destinationDir, target.media.fileName);
        await fs.copyOut(target.media.relativePath, destVideo);
        for (final sub in target.media.subtitles) {
          if (await fs.exists(sub.relativePath)) {
            await fs.copyOut(
              sub.relativePath,
              p.join(destinationDir, sub.fileName),
            );
          }
        }
        return File(destVideo);
      }
    }
    final mgr = _manager;
    if (mgr == null) return null;
    return mgr.exportEntryToDirectory(entryId, destinationDir);
  }

  DownloadFilesystem? _filesystemForEntry(LocalLibraryEntry entry) {
    final libFs = _hub?.libraryById(entry.libraryId)?.filesystem;
    if (libFs != null) return libFs;
    return _manager?.filesystem;
  }

  /// Purpose: Clean up stale staging folders and missing library entries.
  /// Inputs: None.
  /// Returns: Counts of cleaned staging dirs and pruned missing entries.
  /// Side effects: Removes orphaned temp dirs and stale index records.
  /// Notes: Safe maintenance action exposed in Settings.
  Future<({int stagingRemoved, int missingPruned})> runMaintenance() async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) return (stagingRemoved: 0, missingPruned: 0);
    final staging = await mgr.cleanupOrphanStaging();
    final pruned = await mgr.pruneMissingEntries();
    return (stagingRemoved: staging, missingPruned: pruned);
  }

  /// Purpose: Reveal a local file in Windows Explorer / macOS Finder, or share/export on Android.
  /// Inputs: `entry`.
  /// Returns: Completion.
  /// Side effects: Launches OS file manager or Android share sheet.
  /// Notes: Copies SAF file to temp before Android share if needed.
  Future<void> revealOrShareEntry(LocalLibraryEntry entry) async {
    await ensureInitialized();
    final fs = _filesystemForEntry(entry);
    if (fs == null) return;
    final directPath = fs.resolveDirectLocalPath(entry.media.relativePath);

    if (Platform.isWindows && directPath != null) {
      await Process.start('explorer.exe', ['/select,', directPath]);
      return;
    }
    if (Platform.isMacOS && directPath != null) {
      await MacOsDownloadsBridge.revealInFinder(directPath);
      return;
    }
    if (directPath != null) {
      await Share.shareXFiles([XFile(directPath)], text: entry.media.fileName);
      return;
    }
    // Android SAF or SMB: export a copy to temp cache for sharing.
    final tmpDir = await getTemporaryDirectory();
    final shareDir = Directory(p.join(tmpDir.path, 'myanime_share_media'));
    final exported = await exportLibraryEntry(
      entry.id,
      shareDir.path,
      entry: entry,
    );
    if (exported != null) {
      await Share.shareXFiles([
        XFile(exported.path),
      ], text: entry.media.fileName);
    }
  }

  /// Purpose: Build a session-only `AnimeMediaSource` with freshly discovered sidecar subtitles for local or SMB playback.
  /// Inputs: `entry`.
  /// Returns: `AnimeMediaSource` pointing to a direct file path, Android SAF loopback stream, or Android SMB loopback stream, plus `externalSubtitles`.
  /// Side effects: Refreshes sidecar subtitles; on virtual filesystems registers a loopback Range stream token and caches tiny subtitle files in temp.
  /// Notes: Returned URLs/paths live strictly in memory and are never persisted.
  Future<AnimeMediaSource?> buildPlayableMediaSource(
    LocalLibraryEntry entry,
  ) async {
    await ensureInitialized();
    final fs = _filesystemForEntry(entry);
    if (fs == null) return null;

    LocalLibraryEntry refreshed = entry;
    if (_hub?.libraryById(entry.libraryId) != null) {
      refreshed = await _hub!.refreshEntrySubtitles(entry);
    } else if (_manager != null) {
      refreshed = await _manager!.refreshEntrySubtitles(entry.id) ?? entry;
    }

    final directVideo = fs.resolveDirectLocalPath(refreshed.media.relativePath);
    if (directVideo != null) {
      if (!await File(directVideo).exists()) return null;
      final extSubs = <AnimeExternalSubtitle>[];
      for (final sub in refreshed.media.subtitles) {
        final subPath = fs.resolveDirectLocalPath(sub.relativePath);
        if (subPath != null && await File(subPath).exists()) {
          extSubs.add(
            AnimeExternalSubtitle(
              subPath,
              title: sub.label,
              language: sub.language,
            ),
          );
        }
      }
      return AnimeMediaSource(
        directVideo,
        const {},
        externalSubtitles: extSubs,
      );
    }

    String? streamUrl;
    if (fs is AndroidSafFilesystem) {
      streamUrl = await AndroidDownloadsBridge.registerStream(
        fs.treeUri,
        refreshed.media.relativePath,
      );
    } else if (fs is AndroidSmbFilesystem) {
      streamUrl = await fs.registerStream(refreshed.media.relativePath);
    }
    if (streamUrl == null) return null;

    final extSubs = <AnimeExternalSubtitle>[];
    if (refreshed.media.subtitles.isNotEmpty) {
      final tmp = await getTemporaryDirectory();
      final subCacheDir = Directory(
        p.join(tmp.path, 'myanime_stream_subs', refreshed.id),
      );
      await subCacheDir.create(recursive: true);
      for (final sub in refreshed.media.subtitles) {
        final dest = p.join(subCacheDir.path, sub.fileName);
        try {
          await fs.copyOut(sub.relativePath, dest);
          extSubs.add(
            AnimeExternalSubtitle(
              dest,
              title: sub.label,
              language: sub.language,
            ),
          );
        } catch (_) {}
      }
    }
    return AnimeMediaSource(streamUrl, const {}, externalSubtitles: extSubs);
  }

  /// Purpose: Construct a path-free logical identifier for `AnimePlayerPage` / `PlaybackProgressService`.
  /// Inputs: `animeId` and `entry`.
  /// Returns: Synthetic `local://...` URI containing zero filesystem paths.
  /// Side effects: None.
  /// Notes: Guarantees local download paths never leak into synced `playback_progress.json`.
  static String logicalUrlFor(String? animeId, LocalLibraryEntry entry) {
    if (animeId != null && entry.episode != null && !entry.isExtra) {
      return 'local://episode/$animeId/${entry.episode}';
    }
    return 'local://entry/${entry.id}';
  }

  /// Purpose: Open a local downloaded/imported episode in `AnimePlayerPage` (or external player on Windows ARM64).
  /// Inputs: `context`, `entry`, optional `anime` and optional `playlistEntries`.
  /// Returns: Completion when player closes or external launch finishes.
  /// Side effects: Navigates to `AnimePlayerPage` on root navigator, or opens external player on Windows ARM64.
  /// Notes: Windows ARM64 lacks upstream libmpv, so local videos open cleanly via the OS media player instead of WebView.
  Future<void> openLocalEntryInPlayer(
    BuildContext context, {
    required LocalLibraryEntry entry,
    Anime? anime,
    List<LocalLibraryEntry> playlistEntries = const [],
  }) async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) return;

    // Windows ARM64 uses the upstream no-library media_kit stub; open locally in system player cleanly.
    if (Platform.isWindows && Abi.current() == Abi.windowsArm64) {
      final direct = _filesystemForEntry(
        entry,
      )?.resolveDirectLocalPath(entry.media.relativePath);
      if (direct != null && await File(direct).exists()) {
        await launchUrl(Uri.file(direct), mode: LaunchMode.externalApplication);
        if (context.mounted) {
          final zh = Localizations.localeOf(context).languageCode == 'zh';
          ScaffoldMessenger.maybeOf(context)
            ?..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  zh
                      ? 'Windows ARM64 已调用系统播放器打开本地视频'
                      : 'Opened local video in system player (Windows ARM64)',
                ),
                action: SnackBarAction(
                  label: zh ? '打开目录' : 'Reveal',
                  onPressed: () => unawaited(revealOrShareEntry(entry)),
                ),
              ),
            );
        }
        return;
      }
    }

    final items = playlistEntries.isNotEmpty ? playlistEntries : [entry];
    final byLogicalUrl = <String, LocalLibraryEntry>{};
    final playlist = <AnimePlaylistEntry>[];
    for (final item in items) {
      final logicalUrl = logicalUrlFor(anime?.id ?? item.animeId, item);
      byLogicalUrl[logicalUrl] = item;
      final epLabel = item.episode != null && !item.isExtra
          ? '${item.episode}'
          : 'SP';
      final titleText = item.episode != null && !item.isExtra
          ? '${item.animeTitle} · E${item.episode.toString().padLeft(2, '0')}'
          : item.media.fileName;
      playlist.add(
        AnimePlaylistEntry(
          AnimeEpisodePage(
            url: logicalUrl,
            title: titleText,
            label: epLabel,
            group: item.animeTitle,
          ),
          episode: item.isExtra ? null : item.episode,
        ),
      );
    }

    final initialUrl = logicalUrlFor(anime?.id ?? entry.animeId, entry);
    byLogicalUrl[initialUrl] = entry;
    final initialEpLabel = entry.episode != null && !entry.isExtra
        ? '${entry.episode}'
        : 'SP';
    final initialTitle = entry.episode != null && !entry.isExtra
        ? '${entry.animeTitle} · E${entry.episode.toString().padLeft(2, '0')}'
        : entry.media.fileName;

    if (!context.mounted) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AnimePlayerPage(
          page: AnimeEpisodePage(
            url: initialUrl,
            title: initialTitle,
            label: initialEpLabel,
            group: entry.animeTitle,
          ),
          playlist: playlist,
          animeId: anime?.id ?? entry.animeId,
          episode: entry.isExtra ? null : entry.episode,
          resolveMedia: (url) async {
            final target = byLogicalUrl[url];
            if (target == null) return null;
            return buildPlayableMediaSource(target);
          },
          onOpenExternal: (url) async {
            final target = byLogicalUrl[url];
            if (target == null) return;
            final direct = _filesystemForEntry(
              target,
            )?.resolveDirectLocalPath(target.media.relativePath);
            if (direct != null && await File(direct).exists()) {
              await launchUrl(
                Uri.file(direct),
                mode: LaunchMode.externalApplication,
              );
            } else {
              await revealOrShareEntry(target);
            }
          },
        ),
      ),
    );
  }

  /// Purpose: Reconcile downloads after returning from mobile background suspension.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Re-queries aria2 and resumes interrupted tasks.
  /// Notes: Wired into app lifecycle observer.
  Future<void> onAppResumed() async {
    if (!DownloadCapability.isSupported || !_initialized) return;
    await _manager?.reconcile();
    await _manager?.pollOnce();
  }

  /// Purpose: Save session and shut down the managed local `aria2c` process cleanly on app exit.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Stops foreground service, persists state and terminates local `aria2c`.
  /// Notes: Remote aria2 daemons are never shut down.
  Future<void> shutdown() async {
    if (!_initialized) return;
    await _sub?.cancel();
    _sub = null;
    if (DownloadCapability.usesAndroidSaf) {
      await AndroidDownloadsBridge.updateForegroundService(activeCount: 0);
    }
    await _manager?.dispose();
    _manager = null;
    await _aria2Process.stop();
    _remoteClient?.close();
    _remoteClient = null;
    _initialized = false;
  }
}
