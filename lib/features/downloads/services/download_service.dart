import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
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
import '../../anime/models/playback_progress.dart';
import '../../anime/services/anime_media_service.dart';
import '../../anime/services/anime_storage.dart';
import '../../anime/services/playback_progress_service.dart';
import '../../anime/views/anime_player_page.dart';
import '../models/library_transfer_task.dart';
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
  LibraryTransferStore? _transferStore;
  Future<void> _transferPersistChain = Future<void>.value();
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
  bool _primaryRootFallback = false;
  bool _initialized = false;
  Future<void>? _initializing;
  bool _installingAria2 = false;
  double? _aria2InstallProgress;
  int _lastNotifiedActive = -1;
  int _lastNotifiedProgress = -2;
  String _lastNotifiedContentTitle = '';
  final List<LibraryTransferTask> _libraryTransfers = [];
  final _pendingIndexes = <String, (MountedMediaLibrary, LocalLibraryEntry)>{};
  final Set<String> _canceledTransferIds = {};
  final Map<String, String> _activeNativeTransferIds = {};
  bool _pumpingLibraryTransfers = false;
  int _transferSeq = 0;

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

  /// All active and recent background library-to-library copy/move tasks (unfinished and failed items persist locally).
  List<LibraryTransferTask> get libraryTransfers =>
      List.unmodifiable(_libraryTransfers);

  /// Count of currently queued or running background library-to-library transfers.
  int get activeLibraryTransferCount =>
      _libraryTransfers.where((t) => t.isActive).length;

  /// Purpose: Return all enabled, online, writable mounted libraries eligible as copy/move targets.
  /// Inputs: Optional `excludeLibraryId` to omit the source library.
  /// Returns: Ordered list of writable `MountedMediaLibrary` instances.
  /// Side effects: None.
  /// Notes: Excludes offline or read-only libraries.
  List<MountedMediaLibrary> writableTargetLibraries({
    String? excludeLibraryId,
  }) => [
    for (final lib in libraries)
      if (lib.profile.enabled &&
          lib.online &&
          !lib.profile.readOnly &&
          lib.filesystem != null &&
          lib.profile.id != excludeLibraryId)
        lib,
  ];

  /// Purpose: Return all indexed entries across enabled libraries (or one specific `libraryId`).
  /// Inputs: Optional `libraryId` filter.
  /// Returns: List of `LocalLibraryEntry` items.
  /// Side effects: None.
  /// Notes: Uses `_hub` as the sole source of truth when mounted; falls back to `_state.library` only in hubless test setups.
  List<LocalLibraryEntry> allLibraryEntries({String? libraryId}) {
    final hub = _hub;
    if (hub != null) return hub.allEntries(libraryId: libraryId);
    if (libraryId != null) {
      return _state.library.where((e) => e.libraryId == libraryId).toList();
    }
    return _state.library;
  }

  /// Purpose: Query all indexed copies of `animeId` across enabled local and SMB libraries in O(1) per library.
  /// Inputs: `animeId`.
  /// Returns: Entries ordered with local offline copies first, then SMB shares.
  /// Side effects: None.
  /// Notes: Zero disk or network I/O.
  List<LocalLibraryEntry> entriesForAnime(String animeId) {
    final hub = _hub;
    if (hub != null) return hub.entriesForAnime(animeId);
    return _state.entriesForAnime(animeId);
  }

  /// Purpose: Query all indexed copies of `(animeId, episode)` across enabled local and SMB libraries.
  /// Inputs: `animeId` and local `episode` (`0` selects extras).
  /// Returns: Entries ordered with local copies ahead of SMB shares.
  /// Side effects: None.
  /// Notes: Zero disk or network I/O.
  List<LocalLibraryEntry> entriesForEpisode(String animeId, int episode) {
    final hub = _hub;
    if (hub != null) return hub.entriesForEpisode(animeId, episode);
    return _state.entriesForEpisode(animeId, episode);
  }

  /// Purpose: Inject a prebuilt `DownloadManager`, optional `MediaLibraryHub`, and `DownloadSettings` for deterministic tests.
  /// Inputs: Test `manager`, optional `hub`, optional `stateDir` (enables `library_transfers.json` persistence when provided), optional `stagingDir`, `privateBinDir`, `settings`, `engineStatus` and `rootDisplay`.
  /// Returns: None.
  /// Side effects: Replaces internal state and subscribes to `manager.updates`.
  /// Notes: Call `debugResetForTesting()` in test tearDown.
  @visibleForTesting
  void debugConfigureForTesting({
    required DownloadManager manager,
    MediaLibraryHub? hub,
    Directory? stateDir,
    Directory? stagingDir,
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
    _stateDir = stateDir;
    _transferStore = stateDir != null ? LibraryTransferStore(stateDir) : null;
    _transferPersistChain = Future<void>.value();
    _stagingDir = stagingDir ?? manager.stagingRoot;
    _privateBinDir = privateBinDir;
    _settings = settings;
    _state = manager.snapshot;
    _engineStatus = engineStatus;
    _effectiveRootDisplay = rootDisplay;
    _primaryRootFallback = false;
    _libraryTransfers.clear();
    _pendingIndexes.clear();
    _canceledTransferIds.clear();
    _activeNativeTransferIds.clear();
    _pumpingLibraryTransfers = false;
    _initialized = true;
    _sub = manager.updates.listen((next) {
      _state = next;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Purpose: Load persisted `library_transfers.json` into memory during tests.
  /// Inputs: None.
  /// Returns: Completion after restoration.
  /// Side effects: Populates `_libraryTransfers` (marking interrupted active items as `failed`) and notifies listeners.
  /// Notes: Test-only helper.
  @visibleForTesting
  Future<void> debugLoadPersistedTransfers() => _loadPersistedLibraryTransfers();

  /// Purpose: Wait for any queued `library_transfers.json` writes to finish during tests.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: None beyond awaiting pending disk writes.
  /// Notes: Test-only helper.
  @visibleForTesting
  Future<void> debugFlushPersistedTransfers() => _transferPersistChain;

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
    _transferStore = null;
    _transferPersistChain = Future<void>.value();
    _stateDir = null;
    _stagingDir = null;
    _privateBinDir = null;
    _settings = const DownloadSettings();
    _state = const DownloadManagerState();
    _engineStatus = const DownloadEngineStatus(mode: 'idle', available: false);
    _effectiveRootDisplay = null;
    _primaryRootFallback = false;
    _initialized = false;
    _initializing = null;
    _installingAria2 = false;
    _aria2InstallProgress = null;
    _lastNotifiedActive = -1;
    _lastNotifiedProgress = -2;
    _lastNotifiedContentTitle = '';
    _libraryTransfers.clear();
    _pendingIndexes.clear();
    _canceledTransferIds.clear();
    _activeNativeTransferIds.clear();
    _pumpingLibraryTransfers = false;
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
      _transferStore = LibraryTransferStore(stateDir);
      _settings = await _configStore!.load();

      _hub = MediaLibraryHub(mirrorCacheDir: indexCacheDir);
      await _mountAllLibraries();
      await _loadPersistedLibraryTransfers();

      final targetLib = _resolveDownloadTargetLibrary();
      final targetFs =
          targetLib?.filesystem ?? await _resolveFilesystem(_settings);
      final targetLayout = targetLib?.profile.layout ?? _settings.layout;
      final targetId = targetLib?.profile.id ?? 'local_default';
      final targetName = targetLib?.profile.name ?? 'Local';

      final manager = DownloadManager(
        stateDir: stateDir,
        stagingRoot: stagingDir,
        filesystem: targetFs,
        layout: targetLayout,
        targetLibraryId: targetId,
        targetLibraryName: targetName,
        manageInternalLibrary: false,
        isRemoteAria2: _settings.engineMode == DownloadEngineMode.remoteRpc,
        autoOrganize: _settings.autoOrganize,
        onEntryOrganized: handleOrganizedEntry,
      );
      _manager = manager;
      await manager.initialize();
      _state = manager.snapshot;

      // Migrate truly local legacy manager entries into `local_default` once,
      // skipping any phantom SMB entries that do not exist in local storage,
      // then clear legacy `downloads_library.json` so `_hub` stays sole owner.
      await _migrateAndSelfHealLocalLibrary(manager);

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

  Future<void> _migrateAndSelfHealLocalLibrary(DownloadManager manager) async {
    final primaryLib = _hub?.libraryById('local_default');
    final primaryFs = primaryLib?.filesystem;
    if (_state.library.isNotEmpty) {
      if (primaryLib != null && primaryFs != null && !_primaryRootFallback) {
        var migrated = false;
        for (final legacy in _state.library) {
          if (legacy.libraryId != 'local_default') continue;
          if (primaryLib.indexDb.byPath(legacy.media.relativePath) != null) {
            continue;
          }
          var existsLocally = false;
          try {
            existsLocally = await primaryFs.exists(legacy.media.relativePath);
          } catch (_) {}
          if (existsLocally) {
            primaryLib.indexDb.upsert(legacy);
            migrated = true;
          }
        }
        if (migrated) {
          await primaryLib.indexDb.save(primaryFs);
        }
      }
      await manager.clearInternalLibrary();
      _state = manager.snapshot;
    }

    // Self-heal stale phantom `local_default` entries (e.g. from pre-2.1.2 SMB downloads)
    // whenever the primary local root itself is genuinely mounted and not in fallback mode.
    if (primaryLib != null &&
        primaryLib.online &&
        primaryFs != null &&
        !_primaryRootFallback &&
        primaryLib.indexDb.entries.isNotEmpty) {
      await _hub?.pruneMissingEntries(libraryId: 'local_default');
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
  /// Side effects: Loads each library's portable `.myanime_index.db` (or local mirror cache if offline).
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
      await _connectAndMountSmbLibrary(src.toLibraryProfile());
    }
  }

  Future<void> _connectAndMountSmbLibrary(MediaLibraryProfile profile) async {
    final hub = _hub;
    if (hub == null) return;
    final pwd = _settings.smbPasswords[profile.id];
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
      } else if (profile.smb != null) {
        try {
          smbFs = await SmbConnector.connect(profile.smb!, password: pwd);
          online = true;
        } catch (e) {
          msg = '$e';
        }
      }
    }
    try {
      await hub.mount(
        profile: profile,
        filesystem: smbFs,
        online: online,
        statusMessage: msg,
      );
    } catch (error) {
      await hub.mount(
        profile: profile,
        filesystem: null,
        online: false,
        statusMessage: '$error',
      );
    }
  }

  Future<void> _remountSmbLibraryIfOffline(String libraryId) async {
    final hub = _hub;
    if (hub == null) return;
    final existing = hub.libraryById(libraryId);
    if (existing == null ||
        existing.online ||
        !existing.profile.enabled ||
        existing.profile.readOnly ||
        existing.profile.kind != MediaLibraryKind.smb) {
      return;
    }
    await _connectAndMountSmbLibrary(existing.profile);
    notifyListeners();
  }

  /// Purpose: Resolve the local landing library used by `DownloadManager` for newly finished downloads.
  /// Inputs: None.
  /// Returns: Writable online non-SMB preferred library, or `local_default` when the preferred target is SMB or unavailable.
  /// Side effects: None.
  /// Notes: SMB targets always land in `local_default` first and then move asynchronously via `LibraryTransferTask` so a failed/interrupted upload can never lose a finished download.
  MountedMediaLibrary? _resolveDownloadTargetLibrary() {
    final hub = _hub;
    if (hub == null) return null;
    final preferred = hub.libraryById(_settings.defaultTargetLibraryId);
    if (preferred != null &&
        preferred.profile.kind != MediaLibraryKind.smb &&
        preferred.online &&
        !preferred.profile.readOnly &&
        preferred.filesystem != null) {
      return preferred;
    }
    return hub.libraryById('local_default');
  }

  /// Purpose: Return the configured SMB default target library for post-download background transfer, even when currently offline.
  /// Inputs: None.
  /// Returns: Enabled writable SMB `MountedMediaLibrary`, or null when the default target is local.
  /// Side effects: None.
  /// Notes: Returning offline SMB profiles lets finished downloads record a retryable failed transfer after landing safely in `local_default`.
  MountedMediaLibrary? _resolveRemotePostTransferTarget() {
    final hub = _hub;
    if (hub == null) return null;
    final preferred = hub.libraryById(_settings.defaultTargetLibraryId);
    if (preferred != null &&
        preferred.profile.kind == MediaLibraryKind.smb &&
        preferred.profile.enabled &&
        !preferred.profile.readOnly) {
      return preferred;
    }
    return null;
  }

  /// Purpose: Record a newly organized entry into its hub library and, when a downloaded entry landed in `local_default` while the default target is SMB, queue a verified move to SMB.
  /// Inputs: Organized `LocalLibraryEntry`.
  /// Returns: Completion after recording (and best-effort queuing any follow-up SMB move).
  /// Side effects: Persists target library's `.myanime_index.db`, may append a persisted `LibraryTransferTask`, and notifies listeners.
  /// Notes: Throws if `hub.recordEntry` fails so `DownloadManager` retains staging files; follow-up SMB queue errors are caught so the already-saved local copy is never rolled back or reported failed.
  @visibleForTesting
  Future<void> handleOrganizedEntry(LocalLibraryEntry entry) async {
    final destId = entry.libraryId.isNotEmpty
        ? entry.libraryId
        : (_resolveDownloadTargetLibrary()?.profile.id ?? 'local_default');
    await _hub?.recordEntry(destId, entry);
    if (entry.origin == LocalMediaOrigin.downloaded &&
        destId == 'local_default') {
      final remoteTarget = _resolveRemotePostTransferTarget();
      if (remoteTarget != null && remoteTarget.profile.id != destId) {
        try {
          await _enqueueOrRecordDownloadTransfer(
            entry: entry,
            targetLib: remoteTarget,
          );
        } catch (e) {
          _recordFailedDownloadTransfer(
            entry: entry,
            targetLib: remoteTarget,
            error: '$e',
          );
        }
      }
    }
    notifyListeners();
  }

  /// Purpose: Reload all mounted local and synced SMB libraries (e.g. after WebDAV sync or credential change).
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Remounts libraries, reads `.myanime_index.db`, and updates `DownloadManager`'s target filesystem.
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
        targetLibraryId: target.profile.id,
        targetLibraryName: target.profile.name,
      );
    }
    notifyListeners();
  }

  /// Purpose: Fast 1-file sync of `.myanime_index.db` across every online library without scanning folders.
  /// Inputs: None.
  /// Returns: Count of libraries updated from their portable sidecar DB.
  /// Side effects: Reads `.myanime_index.db` per online library and notifies UI.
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
  /// Notes: Never deletes any media files or `.myanime_index.db` inside the removed folder/share.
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

  /// Purpose: Update and persist the anime-group sort mode used by `MediaLibraryPage`.
  /// Inputs: Target `mode` and optional seed `customOrder` when switching to `custom`.
  /// Returns: Completion.
  /// Side effects: Persists `downloads_config.json` locally (when initialized) and notifies listeners without remounting libraries.
  /// Notes: Strictly device-local; never enters WebDAV sync, backups, or ZIP exports.
  Future<void> setLibrarySortMode(
    MediaLibrarySortMode mode, {
    List<String>? customOrder,
  }) async {
    if (!DownloadCapability.isSupported) return;
    _settings = _settings.copyWith(
      librarySortMode: mode,
      libraryCustomOrder: customOrder ?? _settings.libraryCustomOrder,
    );
    notifyListeners();
    await _configStore?.save(_settings);
  }

  /// Purpose: Persist a user-defined anime-group display order for `MediaLibraryPage`.
  /// Inputs: Ordered list of anime group keys (`order`) and whether to activate `MediaLibrarySortMode.custom`.
  /// Returns: Completion.
  /// Side effects: Persists `downloads_config.json` locally and notifies listeners without remounting libraries.
  /// Notes: Pass an empty list to reset custom ordering.
  Future<void> setLibraryCustomOrder(
    List<String> order, {
    bool switchToCustom = true,
  }) async {
    if (!DownloadCapability.isSupported) return;
    _settings = _settings.copyWith(
      librarySortMode: switchToCustom
          ? MediaLibrarySortMode.custom
          : _settings.librarySortMode,
      libraryCustomOrder: List<String>.unmodifiable(order),
    );
    notifyListeners();
    await _configStore?.save(_settings);
  }

  /// Purpose: Run an incremental scan on one mounted library (`local` or `smb`) skipping unchanged indexed files.
  /// Inputs: `libraryId`, optional `fullRescan` and test `animesOverride`.
  /// Returns: `{report, catalog}`.
  /// Side effects: Pulls `.myanime_index.db`, prunes deleted files, matches only new/changed videos.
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

  /// Purpose: Apply confirmed proposals inside one specific library and persist its portable `.myanime_index.db`.
  /// Inputs: `libraryId`, `proposals`, `catalog`, `moveFiles`.
  /// Returns: Created/updated `LocalLibraryEntry` list.
  /// Side effects: Moves files (if writable & requested) and updates `<LibraryRoot>/.myanime_index.db` + mirror cache.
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
    final activeDownloads = s.tasks.where((t) => t.isActive).toList();
    final activeTransfers = _libraryTransfers.where((t) => t.isActive).toList();
    final activeCount = activeDownloads.length + activeTransfers.length;

    String title = '';
    String? contentTitle;
    var progress = -1;
    if (activeDownloads.isNotEmpty) {
      final top = activeDownloads.first;
      title = top.title;
      progress = top.progress != null
          ? (top.progress! * 100).round().clamp(0, 100)
          : -1;
      if (top.status == DownloadTaskStatus.organizing &&
          top.targetLibraryName != null &&
          top.targetLibraryName!.isNotEmpty) {
        contentTitle = 'Transferring to ${top.targetLibraryName}';
      }
    } else if (activeTransfers.isNotEmpty) {
      final top = activeTransfers.first;
      title = '${top.displayLabel} → ${top.targetLibraryName}';
      progress = top.progress != null
          ? (top.progress! * 100).round().clamp(0, 100)
          : -1;
      contentTitle = activeTransfers.length == 1
          ? 'Copying to ${top.targetLibraryName}'
          : 'Copying ${activeTransfers.length} items';
    }

    final titleKey = contentTitle ?? '';
    if (activeCount == _lastNotifiedActive &&
        titleKey == _lastNotifiedContentTitle &&
        (activeCount == 0 || (progress - _lastNotifiedProgress).abs() < 3)) {
      return;
    }
    _lastNotifiedActive = activeCount;
    _lastNotifiedProgress = progress;
    _lastNotifiedContentTitle = titleKey;
    unawaited(
      AndroidDownloadsBridge.updateForegroundService(
        activeCount: activeCount,
        title: title,
        progress: progress,
        contentTitle: contentTitle,
      ),
    );
  }

  Future<DownloadFilesystem> _resolveFilesystem(DownloadSettings cfg) async {
    _primaryRootFallback = false;
    if (Platform.isAndroid && cfg.isAndroidSaf && cfg.rootPath != null) {
      final hasPerm = await AndroidDownloadsBridge.hasPersistedPermission(
        cfg.rootPath!,
      );
      if (hasPerm) {
        _effectiveRootDisplay = cfg.rootLabel ?? cfg.rootPath;
        return AndroidSafFilesystem(cfg.rootPath!);
      }
      _primaryRootFallback = true;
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
      _primaryRootFallback = true;
    }

    if (!Platform.isAndroid && cfg.rootPath != null) {
      final dir = Directory(cfg.rootPath!);
      try {
        await dir.create(recursive: true);
        _effectiveRootDisplay = dir.path;
        return LocalDirectoryFilesystem(dir);
      } catch (_) {
        _primaryRootFallback = true;
      }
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
      return (
        ok: false,
        message: 'aria2c installation is already in progress.',
      );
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

    final targetLib = _resolveDownloadTargetLibrary();
    _manager?.configure(
      filesystem: newFs,
      layout: next.layout,
      targetLibraryId: targetLib?.profile.id,
      targetLibraryName: targetLib?.profile.name,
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

  /// Purpose: Remove a task from history and optionally delete managed media files across all mounted libraries.
  Future<void> removeTask(
    String taskId, {
    bool deleteMediaFiles = false,
  }) async {
    await ensureInitialized();
    if (deleteMediaFiles && _hub != null) {
      final linked = _hub!
          .allEntries()
          .where((e) => e.taskId == taskId && e.managedCopy)
          .toList();
      for (final entry in linked) {
        await _hub!.deleteEntry(entry, deleteFiles: true);
      }
    }
    await _manager?.removeTask(taskId, deleteMediaFiles: deleteMediaFiles);
    notifyListeners();
  }

  /// Purpose: Clear all completed task records from the download queue list without deleting any media files or library entries.
  /// Inputs: None.
  /// Returns: Number of completed task records removed.
  /// Side effects: Updates `downloads_state.json` and notifies listeners when at least one task was cleared.
  /// Notes: Active, paused, failed, and canceled tasks remain untouched.
  Future<int> clearCompletedTasks() async {
    await ensureInitialized();
    final removed = await _manager?.clearCompletedTasks() ?? 0;
    if (removed > 0) {
      notifyListeners();
    }
    return removed;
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
  /// Side effects: Deletes files when writable and `deleteFiles` is true; updates `.myanime_index.db`.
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

  /// Purpose: Export a local or SMB library entry (and sidecar subtitles) to a destination folder with optional byte progress.
  /// Inputs: `entryId`, `destinationDir`, optional `entry`, `onProgress`, and `transferId` (for native cancellation).
  /// Returns: Exported video `File` or null.
  /// Side effects: Copies video and subtitles out of the library.
  /// Notes: Leaves managed library copy untouched.
  Future<File?> exportLibraryEntry(
    String entryId,
    String destinationDir, {
    LocalLibraryEntry? entry,
    TransferProgressCallback? onProgress,
    String? transferId,
  }) async {
    await ensureInitialized();
    final target =
        entry ?? allLibraryEntries().where((e) => e.id == entryId).firstOrNull;
    if (target != null) {
      final fs = _filesystemForEntry(target);
      if (fs != null) {
        final destVideo = p.join(destinationDir, target.media.fileName);
        if (fs is AndroidSmbFilesystem) {
          await fs.copyOut(
            target.media.relativePath,
            destVideo,
            onProgress: onProgress,
            transferId: transferId,
          );
        } else if (fs is AndroidSafFilesystem) {
          await fs.copyOut(
            target.media.relativePath,
            destVideo,
            onProgress: onProgress,
            transferId: transferId,
          );
        } else {
          await fs.copyOut(
            target.media.relativePath,
            destVideo,
            onProgress: onProgress,
          );
        }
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

  /// Purpose: Resolve files strictly against their own library.
  /// Inputs: Indexed entry.
  /// Returns: Mounted filesystem or null when offline.
  /// Side effects: None.
  /// Notes: Only hubless managers own a fallback filesystem.
  DownloadFilesystem? _filesystemForEntry(LocalLibraryEntry entry) {
    final hub = _hub;
    if (hub == null) return _manager?.filesystem;
    final lib = hub.libraryById(entry.libraryId);
    return lib?.online == true ? lib?.filesystem : null;
  }

  /// Purpose: Clean up stale staging folders and missing library entries across all online mounted libraries.
  /// Inputs: None.
  /// Returns: Counts of cleaned staging dirs and pruned missing entries.
  /// Side effects: Removes orphaned temp dirs and stale index records.
  /// Notes: Safe maintenance action exposed in Settings.
  Future<({int stagingRemoved, int missingPruned})> runMaintenance() async {
    await ensureInitialized();
    final mgr = _manager;
    if (mgr == null) return (stagingRemoved: 0, missingPruned: 0);
    final preserveDirs = {
      for (final t in _libraryTransfers)
        if (t.isActive) 'transfer_${t.id}',
    };
    final staging = await mgr.cleanupOrphanStaging(
      preserveDirectoryNames: preserveDirs,
    );
    var pruned = 0;
    if (_hub != null) {
      pruned += await _hub!.pruneMissingEntries();
    } else {
      pruned += await mgr.pruneMissingEntries();
    }
    notifyListeners();
    return (stagingRemoved: staging, missingPruned: pruned);
  }

  /// Purpose: Report whether sharing or exporting `entry` requires copying from a virtual filesystem (Android SMB/SAF) first.
  /// Inputs: `entry`.
  /// Returns: `true` if `resolveDirectLocalPath` is null and a local cache copy is required before sharing.
  /// Side effects: None.
  /// Notes: Used by UI to display clear caching progress and cancel controls before invoking the OS share sheet.
  bool requiresTempCopyToShare(LocalLibraryEntry entry) {
    final fs = _filesystemForEntry(entry);
    if (fs == null) return false;
    return fs.resolveDirectLocalPath(entry.media.relativePath) == null;
  }

  /// Purpose: Copy a virtual (Android SMB/SAF) entry into a temporary share cache with live byte progress and cancellation.
  /// Inputs: `entry`, optional `onProgress`, and optional `transferId`.
  /// Returns: Cached local `File` ready for `Share.shareXFiles`, or null if unavailable.
  /// Side effects: Downloads the video into `<temp>/myanime_share_media/`.
  /// Notes: Throws `TransferCanceledException` when canceled.
  Future<File?> prepareEntryForShare(
    LocalLibraryEntry entry, {
    TransferProgressCallback? onProgress,
    String? transferId,
  }) async {
    await ensureInitialized();
    final tmpDir = await getTemporaryDirectory();
    final shareDir = Directory(p.join(tmpDir.path, 'myanime_share_media'));
    return exportLibraryEntry(
      entry.id,
      shareDir.path,
      entry: entry,
      onProgress: onProgress,
      transferId: transferId,
    );
  }

  /// Purpose: Reveal a local file in Windows Explorer / macOS Finder, or share/export on Android (with progress dialog for SMB/SAF).
  /// Inputs: `entry` and optional `context` for showing caching progress & error feedback when a temporary copy is needed.
  /// Returns: Completion.
  /// Side effects: Launches OS file manager or Android share sheet; shows cancelable progress dialog while caching SMB/SAF media.
  /// Notes: On SMB/Android SAF, explains clearly that remote/virtual media is being cached before invoking the share sheet.
  Future<void> revealOrShareEntry(
    LocalLibraryEntry entry, {
    BuildContext? context,
  }) async {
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

    // Android SAF or SMB: export a copy to temp cache for sharing, showing live progress if `context` is available.
    if (context == null || !context.mounted) {
      final exported = await prepareEntryForShare(entry);
      if (exported != null) {
        await Share.shareXFiles([
          XFile(exported.path),
        ], text: entry.media.fileName);
      }
      return;
    }

    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final lib = _hub?.libraryById(entry.libraryId);
    final isSmb = lib?.profile.kind == MediaLibraryKind.smb;
    final sourceName = entry.libraryName.isNotEmpty
        ? entry.libraryName
        : (isSmb ? 'SMB' : 'Local');
    final nativeId = 'share_${DateTime.now().microsecondsSinceEpoch}';
    var canceled = false;
    final progressNotifier = ValueNotifier<({int done, int total, int speed})>((
      done: 0,
      total: entry.media.sizeBytes,
      speed: 0,
    ));
    final sw = Stopwatch()..start();
    var lastMs = 0;
    var lastBytes = 0;
    var dialogClosed = false;

    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(
            zh ? '正在从 $sourceName 准备分享文件' : 'Preparing file from $sourceName',
          ),
          content: ValueListenableBuilder<({int done, int total, int speed})>(
            valueListenable: progressNotifier,
            builder: (_, snap, _) {
              final frac = snap.total > 0
                  ? (snap.done / snap.total).clamp(0.0, 1.0)
                  : null;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isSmb
                        ? (zh
                              ? 'SMB 共享视频需要先缓存到本机临时目录，完成后会自动弹出系统分享面板。'
                              : 'SMB media must be cached locally before opening the system share sheet.')
                        : (zh
                              ? '正在准备文件副本，完成后会自动弹出系统分享面板。'
                              : 'Preparing a temporary copy before opening the system share sheet.'),
                    style: Theme.of(dlgCtx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: frac),
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (snap.total > 0)
                        '${_formatSize(snap.done)} / ${_formatSize(snap.total)}'
                      else if (snap.done > 0)
                        _formatSize(snap.done),
                      if (frac != null) '${(frac * 100).round()}%',
                      if (snap.speed > 0) '${_formatSize(snap.speed)}/s',
                    ].join(' · '),
                    style: Theme.of(dlgCtx).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                canceled = true;
                unawaited(AndroidDownloadsBridge.cancelTransfer(nativeId));
              },
              child: Text(zh ? '取消' : 'Cancel'),
            ),
          ],
        ),
      ),
    );

    File? exported;
    Object? failure;
    try {
      exported = await prepareEntryForShare(
        entry,
        transferId: nativeId,
        onProgress: (done, total) {
          if (canceled) throw const TransferCanceledException();
          final nowMs = sw.elapsedMilliseconds;
          var speed = progressNotifier.value.speed;
          if (nowMs - lastMs >= 250) {
            final delta = done - lastBytes;
            if (delta >= 0) {
              speed = ((delta * 1000) / (nowMs - lastMs)).round();
            }
            lastMs = nowMs;
            lastBytes = done;
          }
          progressNotifier.value = (
            done: done,
            total: total > 0 ? total : entry.media.sizeBytes,
            speed: speed,
          );
        },
      );
    } on TransferCanceledException {
      canceled = true;
    } catch (e) {
      failure = e;
    } finally {
      if (!dialogClosed && context.mounted) {
        dialogClosed = true;
        Navigator.of(context, rootNavigator: false).pop();
      }
      await dialogFuture.catchError((_) {});
      progressNotifier.dispose();
    }

    if (canceled) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(zh ? '已取消分享准备' : 'Share preparation canceled'),
            ),
          );
      }
      return;
    }
    if (failure != null) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                zh ? '准备分享文件失败：$failure' : 'Failed to prepare share: $failure',
              ),
            ),
          );
      }
      return;
    }
    if (exported != null) {
      await Share.shareXFiles([
        XFile(exported.path),
      ], text: entry.media.fileName);
    }
  }

  static String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  // ── Background Library-to-Library Copy / Move Queue ──────────────────────────

  void _persistLibraryTransfers() {
    final store = _transferStore;
    if (store == null) return;
    final snapshot = List<LibraryTransferTask>.of(_libraryTransfers);
    _transferPersistChain = _transferPersistChain.then((_) async {
      try {
        await store.save(snapshot);
      } catch (_) {}
    });
  }

  /// Purpose: Restore persisted unfinished/failed library transfers on startup without auto-starting them.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Replaces `_libraryTransfers`, converts interrupted `queued`/`transferring` tasks to `failed`, prunes entries whose source no longer exists in an online library, persists changes, and notifies listeners.
  /// Notes: Must run after `_mountAllLibraries()` and before `DownloadManager.initialize()`.
  Future<void> _loadPersistedLibraryTransfers() async {
    final store = _transferStore;
    if (store == null) return;
    final loaded = await store.load();
    if (loaded.isEmpty) return;

    final now = DateTime.now().toUtc();
    final restored = <LibraryTransferTask>[];
    var changed = false;
    for (final task in loaded) {
      if (!task.isActive && task.status != LibraryTransferStatus.failed) {
        changed = true;
        continue;
      }
      final sourceLib = _hub?.libraryById(task.sourceLibraryId);
      final isFallbackPrimary =
          task.sourceLibraryId == 'local_default' && _primaryRootFallback;
      if (sourceLib != null && sourceLib.online && !isFallbackPrimary) {
        final stillPresent =
            sourceLib.indexDb.byId(task.sourceEntry.id) != null ||
            sourceLib.indexDb.byPath(task.sourceEntry.media.relativePath) !=
                null;
        if (!stillPresent) {
          changed = true;
          if (task.pendingTargetPaths.isNotEmpty) {
            unawaited(_cleanupPendingTargetPathsForTask(task));
          }
          continue;
        }
      }
      if (task.isActive) {
        restored.add(
          task.copyWith(
            status: LibraryTransferStatus.failed,
            transferredBytes: 0,
            speedBytesPerSec: 0,
            error: interruptedLibraryTransferError,
            updatedAt: now,
          ),
        );
        changed = true;
      } else {
        restored.add(task);
      }
    }

    _libraryTransfers
      ..clear()
      ..addAll(restored);
    if (changed) {
      _persistLibraryTransfers();
    }
    notifyListeners();
  }

  static String _normRel(String relativePath) =>
      relativePath.replaceAll('\\', '/').toLowerCase();

  static bool _isPathIndexedInEntries(
    Iterable<LocalLibraryEntry> entries,
    String relativePath,
  ) {
    final target = _normRel(relativePath);
    for (final entry in entries) {
      if (_normRel(entry.media.relativePath) == target) return true;
      for (final sub in entry.media.subtitles) {
        if (_normRel(sub.relativePath) == target) return true;
      }
    }
    return false;
  }

  bool _isPathProtectedByOtherPending(
    String transferId,
    String targetLibraryId,
    String relativePath,
  ) {
    final target = _normRel(relativePath);
    for (final item in _pendingIndexes.entries) {
      if (item.key == transferId) continue;
      if (item.value.$1.profile.id != targetLibraryId) continue;
      if (_isPathIndexedInEntries([item.value.$2], target)) return true;
    }
    for (final task in _libraryTransfers) {
      if (task.id == transferId) continue;
      if (task.targetLibraryId != targetLibraryId) continue;
      if (task.pendingTargetPaths.any((p) => _normRel(p) == target)) {
        return true;
      }
    }
    return false;
  }

  Future<List<LocalLibraryEntry>?> _loadRemoteIndexEntries(
    MountedMediaLibrary targetLib,
    DownloadFilesystem targetFs,
  ) async {
    try {
      final probe = LibraryIndexDb(
        libraryId: targetLib.profile.id,
        libraryName: targetLib.profile.name,
        readOnly: true,
      );
      await probe.load(targetFs);
      return probe.entries;
    } catch (_) {
      return null;
    }
  }

  /// Purpose: Detect and delete an unindexed remnant file at `relativePath` on `targetFs` before overwriting or after a failed/dismissed transfer.
  /// Inputs: Owning `transferId`, `targetLib`, `targetFs`, `relativePath`, optional `expectedSize`, `allowSameSize` (`true` only for paths previously written by this same transfer), and lazy `getRemoteEntries` loader.
  /// Returns: `true` if `relativePath` no longer needs cleanup (absent, already indexed/protected, or deleted), `false` if it still exists and could not be verified/deleted.
  /// Side effects: Reads a read-only remote index probe when the candidate exists and deletes unindexed remnant files on `targetFs`.
  /// Notes: Never deletes a file indexed in `targetLib.indexDb`, in the remote root index, or referenced by another transfer's pending paths.
  Future<bool> _tryDeleteUnindexedRemnant({
    required String transferId,
    required MountedMediaLibrary targetLib,
    required DownloadFilesystem targetFs,
    required String relativePath,
    int? expectedSize,
    required bool allowSameSize,
    required Future<List<LocalLibraryEntry>?> Function() getRemoteEntries,
  }) async {
    bool fileExists;
    try {
      fileExists = await targetFs.exists(relativePath);
    } catch (_) {
      return false;
    }
    if (!fileExists) return true;
    // For paths previously uploaded by *this* transfer (`allowSameSize == true`), rely on
    // the authoritative remote index probe rather than `targetLib.indexDb`, because a failed
    // `hub.recordEntry` leaves an unsaved `upsert` in memory inside `targetLib.indexDb`.
    if ((!allowSameSize &&
            _isPathIndexedInEntries(targetLib.indexDb.entries, relativePath)) ||
        _isPathProtectedByOtherPending(
          transferId,
          targetLib.profile.id,
          relativePath,
        )) {
      return true;
    }
    final remoteEntries = await getRemoteEntries();
    if (remoteEntries == null) return false;
    if (_isPathIndexedInEntries(remoteEntries, relativePath)) return true;

    if (!allowSameSize && expectedSize != null && expectedSize > 0) {
      int actualSize;
      try {
        actualSize = await targetFs.fileSize(relativePath);
      } catch (_) {
        return false;
      }
      if (actualSize == expectedSize) return true;
    }

    try {
      await targetFs.deleteFile(relativePath);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _cleanupPendingTargetPathsForTask(
    LibraryTransferTask task,
  ) async {
    if (task.pendingTargetPaths.isEmpty) return;
    final targetLib = _hub?.libraryById(task.targetLibraryId);
    final targetFs = targetLib?.filesystem;
    if (targetLib == null ||
        !targetLib.online ||
        targetLib.profile.readOnly ||
        targetFs == null) {
      return;
    }
    var remoteLoaded = false;
    List<LocalLibraryEntry>? remoteEntries;
    Future<List<LocalLibraryEntry>?> getRemoteEntries() async {
      if (!remoteLoaded) {
        remoteLoaded = true;
        remoteEntries = await _loadRemoteIndexEntries(targetLib, targetFs);
      }
      return remoteEntries;
    }

    for (final relPath in task.pendingTargetPaths) {
      await _tryDeleteUnindexedRemnant(
        transferId: task.id,
        targetLib: targetLib,
        targetFs: targetFs,
        relativePath: relPath,
        allowSameSize: true,
        getRemoteEntries: getRemoteEntries,
      );
    }
  }

  Future<void> _enqueueOrRecordDownloadTransfer({
    required LocalLibraryEntry entry,
    required MountedMediaLibrary targetLib,
  }) async {
    for (final existing in _libraryTransfers) {
      if ((existing.isActive ||
              existing.status == LibraryTransferStatus.failed) &&
          existing.sourceEntry.id == entry.id &&
          existing.targetLibraryId == targetLib.profile.id) {
        return;
      }
    }
    final sourceLib = _hub?.libraryById(entry.libraryId);
    if (sourceLib != null &&
        sourceLib.online &&
        sourceLib.filesystem != null &&
        targetLib.online &&
        targetLib.filesystem != null &&
        !targetLib.profile.readOnly) {
      await enqueueLibraryTransfer(
        entry: entry,
        targetLibraryId: targetLib.profile.id,
        deleteSourceAfterCopy: true,
      );
      return;
    }
    final detail = targetLib.statusMessage?.trim();
    final error = (detail != null && detail.isNotEmpty)
        ? '$offlineLibraryTransferError\n$detail'
        : offlineLibraryTransferError;
    _recordFailedDownloadTransfer(
      entry: entry,
      targetLib: targetLib,
      error: error,
    );
  }

  void _recordFailedDownloadTransfer({
    required LocalLibraryEntry entry,
    required MountedMediaLibrary targetLib,
    required String error,
  }) {
    final sourceLib = _hub?.libraryById(entry.libraryId);
    final now = DateTime.now().toUtc();
    final totalHint =
        entry.media.sizeBytes +
        entry.media.subtitles.fold<int>(0, (s, sub) => s + sub.sizeBytes);
    final task = LibraryTransferTask(
      id: 'ltx_${now.microsecondsSinceEpoch}_${++_transferSeq}',
      sourceEntry: entry,
      sourceLibraryId: sourceLib?.profile.id ?? entry.libraryId,
      sourceLibraryName:
          sourceLib?.profile.name ??
          (entry.libraryName.isNotEmpty ? entry.libraryName : 'Local'),
      targetLibraryId: targetLib.profile.id,
      targetLibraryName: targetLib.profile.name,
      deleteSourceAfterCopy: !(sourceLib?.profile.readOnly ?? false),
      status: LibraryTransferStatus.failed,
      totalBytes: totalHint,
      error: error,
      createdAt: now,
      updatedAt: now,
    );
    _libraryTransfers.insert(0, task);
    _persistLibraryTransfers();
    _syncAndroidForegroundService(_state);
  }

  /// Purpose: Enqueue a background copy (or move) of one indexed entry (video + sidecar subtitles) into another writable mounted library.
  /// Inputs: Source `entry`, `targetLibraryId`, and optional `deleteSourceAfterCopy` (default `false`).
  /// Returns: Created or existing active `LibraryTransferTask`.
  /// Side effects: Starts the non-blocking background transfer queue, persists active/failed jobs locally, updates target `.myanime_index.db` on completion, and keeps Android foreground service active.
  /// Notes: Safe to close any picker dialog immediately; progress is tracked in `libraryTransfers`.
  Future<LibraryTransferTask> enqueueLibraryTransfer({
    required LocalLibraryEntry entry,
    required String targetLibraryId,
    bool deleteSourceAfterCopy = false,
  }) async {
    await ensureInitialized();
    final hub = _hub;
    if (hub == null) {
      throw StateError('Multi-library hub is not initialized');
    }
    if (entry.libraryId == targetLibraryId) {
      throw ArgumentError('Source and target library cannot be the same');
    }
    final sourceLib = hub.libraryById(entry.libraryId);
    final targetLib = hub.libraryById(targetLibraryId);
    if (sourceLib == null ||
        !sourceLib.online ||
        sourceLib.filesystem == null) {
      throw StateError('Source library is offline');
    }
    if (targetLib == null ||
        !targetLib.online ||
        targetLib.profile.readOnly ||
        targetLib.filesystem == null) {
      throw StateError('Target library is offline or read-only');
    }

    // Deduplicate already-queued or running transfers for the same (entry -> target).
    for (final existing in _libraryTransfers) {
      if (existing.isActive &&
          existing.sourceEntry.id == entry.id &&
          existing.targetLibraryId == targetLibraryId) {
        return existing;
      }
    }

    final now = DateTime.now().toUtc();
    final totalHint =
        entry.media.sizeBytes +
        entry.media.subtitles.fold<int>(0, (s, sub) => s + sub.sizeBytes);
    final task = LibraryTransferTask(
      id: 'ltx_${now.microsecondsSinceEpoch}_${++_transferSeq}',
      sourceEntry: entry,
      sourceLibraryId: sourceLib.profile.id,
      sourceLibraryName: sourceLib.profile.name,
      targetLibraryId: targetLib.profile.id,
      targetLibraryName: targetLib.profile.name,
      deleteSourceAfterCopy:
          deleteSourceAfterCopy && !sourceLib.profile.readOnly,
      status: LibraryTransferStatus.queued,
      totalBytes: totalHint,
      createdAt: now,
      updatedAt: now,
    );
    _libraryTransfers.insert(0, task);
    _persistLibraryTransfers();
    _syncAndroidForegroundService(_state);
    notifyListeners();
    unawaited(_pumpLibraryTransferQueue());
    return task;
  }

  /// Purpose: Enqueue multiple entries into the background library transfer queue in one call.
  /// Inputs: `entries`, `targetLibraryId`, optional `deleteSourceAfterCopy`.
  /// Returns: List of created/deduplicated `LibraryTransferTask` records.
  /// Side effects: Enqueues eligible entries (skipping ones already in `targetLibraryId`) and kicks off the background worker.
  /// Notes: Ideal for copying an entire anime group from Local to SMB in one tap.
  Future<List<LibraryTransferTask>> enqueueLibraryTransferBatch({
    required List<LocalLibraryEntry> entries,
    required String targetLibraryId,
    bool deleteSourceAfterCopy = false,
  }) async {
    final created = <LibraryTransferTask>[];
    for (final entry in entries) {
      if (entry.libraryId == targetLibraryId) continue;
      created.add(
        await enqueueLibraryTransfer(
          entry: entry,
          targetLibraryId: targetLibraryId,
          deleteSourceAfterCopy: deleteSourceAfterCopy,
        ),
      );
    }
    return created;
  }

  /// Purpose: Cancel a queued or actively running library-to-library copy/move task.
  /// Inputs: `transferId`.
  /// Returns: Completion.
  /// Side effects: Cancels queued tasks immediately; aborts in-flight stream copies and cleans partial destination files.
  /// Notes: Source files are never deleted on canceled transfers.
  Future<void> cancelLibraryTransfer(String transferId) async {
    final idx = _libraryTransfers.indexWhere((t) => t.id == transferId);
    if (idx < 0) return;
    final task = _libraryTransfers[idx];
    if (task.isTerminal) return;
    _canceledTransferIds.add(transferId);
    final nativeId = _activeNativeTransferIds[transferId];
    if (nativeId != null) {
      await AndroidDownloadsBridge.cancelTransfer(nativeId);
    }
    if (task.status == LibraryTransferStatus.queued) {
      _libraryTransfers[idx] = task.copyWith(
        status: LibraryTransferStatus.canceled,
        speedBytesPerSec: 0,
        updatedAt: DateTime.now().toUtc(),
      );
      _persistLibraryTransfers();
      _syncAndroidForegroundService(_state);
      notifyListeners();
    }
  }

  /// Purpose: Retry a failed or canceled library transfer task directly from its source library.
  /// Inputs: `transferId`.
  /// Returns: Completion.
  /// Side effects: Attempts to reconnect an offline SMB target library, resets status to `queued`, persists state, and restarts the background transfer queue.
  /// Notes: No-op for active or already-completed tasks. Never replaces an already-online target mount so `_pendingIndexes` reuse stays intact.
  Future<void> retryLibraryTransfer(String transferId) async {
    final initialIdx = _libraryTransfers.indexWhere((t) => t.id == transferId);
    if (initialIdx < 0) return;
    final initialTask = _libraryTransfers[initialIdx];
    if (initialTask.status != LibraryTransferStatus.failed &&
        initialTask.status != LibraryTransferStatus.canceled) {
      return;
    }
    await _remountSmbLibraryIfOffline(initialTask.targetLibraryId);
    final idx = _libraryTransfers.indexWhere((t) => t.id == transferId);
    if (idx < 0) return;
    final task = _libraryTransfers[idx];
    if (task.status != LibraryTransferStatus.failed &&
        task.status != LibraryTransferStatus.canceled) {
      return;
    }
    _canceledTransferIds.remove(transferId);
    _libraryTransfers[idx] = task.copyWith(
      status: LibraryTransferStatus.queued,
      transferredBytes: 0,
      speedBytesPerSec: 0,
      clearError: true,
      updatedAt: DateTime.now().toUtc(),
    );
    _persistLibraryTransfers();
    _syncAndroidForegroundService(_state);
    notifyListeners();
    unawaited(_pumpLibraryTransferQueue());
  }

  /// Purpose: Dismiss one finished transfer record from the transfer tray and best-effort clean up any unindexed destination remnants for failed/canceled jobs.
  /// Inputs: `transferId`.
  /// Returns: None.
  /// Side effects: Removes terminal task, schedules remnant cleanup for failed/canceled items, persists queue, and notifies UI.
  /// Notes: Active tasks must be canceled first.
  void dismissLibraryTransfer(String transferId) {
    final removed = _libraryTransfers
        .where((t) => t.id == transferId && t.isTerminal)
        .toList();
    if (removed.isEmpty) return;
    for (final task in removed) {
      _pendingIndexes.remove(task.id);
      if ((task.status == LibraryTransferStatus.failed ||
              task.status == LibraryTransferStatus.canceled) &&
          task.pendingTargetPaths.isNotEmpty) {
        unawaited(_cleanupPendingTargetPathsForTask(task));
      }
    }
    _libraryTransfers.removeWhere((t) => t.id == transferId && t.isTerminal);
    _persistLibraryTransfers();
    notifyListeners();
  }

  /// Purpose: Clear all completed, failed, and canceled transfer records from the transfer tray and best-effort clean up unindexed remnants of failed/canceled jobs.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Prunes terminal entries, schedules remnant cleanup, persists queue, and notifies UI.
  /// Notes: Active/queued transfers stay untouched.
  void clearFinishedLibraryTransfers() {
    final removed = _libraryTransfers.where((t) => t.isTerminal).toList();
    if (removed.isEmpty) return;
    for (final t in removed) {
      _pendingIndexes.remove(t.id);
      if ((t.status == LibraryTransferStatus.failed ||
              t.status == LibraryTransferStatus.canceled) &&
          t.pendingTargetPaths.isNotEmpty) {
        unawaited(_cleanupPendingTargetPathsForTask(t));
      }
    }
    _libraryTransfers.removeWhere((t) => t.isTerminal);
    _persistLibraryTransfers();
    notifyListeners();
  }

  void _updateTransfer(
    String transferId,
    LibraryTransferTask Function(LibraryTransferTask cur) transform,
  ) {
    final idx = _libraryTransfers.indexWhere((t) => t.id == transferId);
    if (idx < 0) return;
    _libraryTransfers[idx] = transform(_libraryTransfers[idx]);
    _syncAndroidForegroundService(_state);
    notifyListeners();
  }

  Future<void> _pumpLibraryTransferQueue() async {
    if (_pumpingLibraryTransfers) return;
    _pumpingLibraryTransfers = true;
    try {
      while (true) {
        final next = _libraryTransfers
            .where((t) => t.status == LibraryTransferStatus.queued)
            .lastOrNull;
        if (next == null) break;
        await _executeLibraryTransfer(next.id);
      }
    } finally {
      _pumpingLibraryTransfers = false;
      _syncAndroidForegroundService(_state);
    }
  }

  /// Purpose: Transfer media, clean unindexed remnants, and verify publication before source cleanup.
  /// Inputs: Queued transfer ID.
  /// Returns: None.
  /// Side effects: Deletes stale unindexed remnants, copies files, tracks pending target paths, publishes the index, and optionally removes source files.
  /// Notes: A same-session retry reuses a verified copy on the same mount; failed uploads before index publication are deleted best-effort immediately and tracked for retry/dismiss cleanup if unreachable.
  Future<void> _executeLibraryTransfer(String transferId) async {
    final startTask = _libraryTransfers
        .where((t) => t.id == transferId)
        .firstOrNull;
    if (startTask == null) return;
    if (_canceledTransferIds.contains(transferId)) {
      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.canceled,
          speedBytesPerSec: 0,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();
      return;
    }

    final hub = _hub;
    final sourceLib = hub?.libraryById(startTask.sourceLibraryId);
    final targetLib = hub?.libraryById(startTask.targetLibraryId);
    if (hub == null ||
        sourceLib == null ||
        !sourceLib.online ||
        sourceLib.filesystem == null ||
        targetLib == null ||
        !targetLib.online ||
        targetLib.profile.readOnly ||
        targetLib.filesystem == null) {
      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.failed,
          speedBytesPerSec: 0,
          error: 'Source or target library is unavailable',
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();
      return;
    }

    final sourceFs = sourceLib.filesystem!;
    final targetFs = targetLib.filesystem!;
    Directory? tempDir;
    final uploadedPaths = <String>[];
    var enteredIndexPublication = false;
    var indexPublished = false;

    try {
      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.transferring,
          transferredBytes: 0,
          speedBytesPerSec: 0,
          clearError: true,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();

      // Reload latest entry metadata (including playback progress saved while waiting locally)
      // and refresh sibling sidecar subtitles best-effort before copying.
      var entry =
          sourceLib.indexDb.byId(startTask.sourceEntry.id) ??
          sourceLib.indexDb.byPath(startTask.sourceEntry.media.relativePath) ??
          startTask.sourceEntry;
      try {
        entry = await hub.refreshEntrySubtitles(entry);
      } catch (_) {}

      final videoSize = await sourceFs.fileSize(entry.media.relativePath);
      if (videoSize <= 0) throw StateError('Cannot verify source video size');
      final subsTotal = entry.media.subtitles.fold<int>(
        0,
        (s, sub) => s + sub.sizeBytes,
      );
      final singlePassTotal = videoSize + subsTotal;

      // Resolve anime hint for target library layout (preserve Year/Quarter/Season hierarchy).
      DownloadAnimeHint hint = DownloadAnimeHint(
        animeId: entry.animeId,
        title: entry.animeTitle.isNotEmpty
            ? entry.animeTitle
            : entry.media.fileName,
        episode: entry.episode,
      );
      if (entry.animeId != null) {
        try {
          final data = await AnimeStorage.load();
          final matched = data.animes
              .where((a) => a.id == entry.animeId)
              .firstOrNull;
          if (matched != null) {
            hint = hintFromAnime(matched, episode: entry.episode);
          }
        } catch (_) {}
      }

      final plan = planEpisodeDestination(
        targetLib.profile.layout,
        hint,
        entry.media.fileName,
        episodeOverride: entry.episode,
        isExtra: entry.isExtra,
      );

      final directSourceVideo = sourceFs.resolveDirectLocalPath(
        entry.media.relativePath,
      );
      final needsTempStage = directSourceVideo == null;
      final totalWorkBytes = needsTempStage
          ? (singlePassTotal * 2)
          : singlePassTotal;

      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          totalBytes: totalWorkBytes,
          transferredBytes: 0,
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      final sw = Stopwatch()..start();
      var lastSampleMs = 0;
      var lastSampleBytes = 0;
      var smoothedSpeed = 0;
      var completedOffset = 0;

      void reportProgress(int stepDone) {
        if (_canceledTransferIds.contains(transferId)) {
          throw const TransferCanceledException();
        }
        final overall = (completedOffset + stepDone).clamp(
          0,
          totalWorkBytes > 0 ? totalWorkBytes : (completedOffset + stepDone),
        );
        final nowMs = sw.elapsedMilliseconds;
        final dtMs = nowMs - lastSampleMs;
        if (dtMs >= 250) {
          final delta = overall - lastSampleBytes;
          if (delta >= 0) {
            final instant = ((delta * 1000) / dtMs).round();
            smoothedSpeed = smoothedSpeed == 0
                ? instant
                : ((smoothedSpeed * 3 + instant) ~/ 4);
          }
          lastSampleMs = nowMs;
          lastSampleBytes = overall;
        }
        _updateTransfer(
          transferId,
          (t) => t.copyWith(
            totalBytes: totalWorkBytes,
            transferredBytes: overall,
            speedBytesPerSec: smoothedSpeed,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
      }

      Future<String> importWithCancel(
        DownloadFilesystem fs,
        String srcPath,
        String relDir,
        String fileName, {
        required bool moveSource,
        required TransferProgressCallback onProgress,
      }) async {
        final nativeId =
            '${transferId}_imp_${DateTime.now().microsecondsSinceEpoch}';
        _activeNativeTransferIds[transferId] = nativeId;
        try {
          if (fs is AndroidSmbFilesystem) {
            return await fs.importLocalFile(
              srcPath,
              relDir,
              fileName,
              moveSource: moveSource,
              onProgress: onProgress,
              transferId: nativeId,
            );
          }
          if (fs is AndroidSafFilesystem) {
            return await fs.importLocalFile(
              srcPath,
              relDir,
              fileName,
              moveSource: moveSource,
              onProgress: onProgress,
              transferId: nativeId,
            );
          }
          return await fs.importLocalFile(
            srcPath,
            relDir,
            fileName,
            moveSource: moveSource,
            onProgress: onProgress,
          );
        } finally {
          _activeNativeTransferIds.remove(transferId);
        }
      }

      Future<void> copyOutWithCancel(
        DownloadFilesystem fs,
        String relPath,
        String destPath, {
        required TransferProgressCallback onProgress,
      }) async {
        final nativeId =
            '${transferId}_out_${DateTime.now().microsecondsSinceEpoch}';
        _activeNativeTransferIds[transferId] = nativeId;
        try {
          if (fs is AndroidSmbFilesystem) {
            await fs.copyOut(
              relPath,
              destPath,
              onProgress: onProgress,
              transferId: nativeId,
            );
            return;
          }
          if (fs is AndroidSafFilesystem) {
            await fs.copyOut(
              relPath,
              destPath,
              onProgress: onProgress,
              transferId: nativeId,
            );
            return;
          }
          await fs.copyOut(relPath, destPath, onProgress: onProgress);
        } finally {
          _activeNativeTransferIds.remove(transferId);
        }
      }

      final pending = _pendingIndexes[transferId];
      late final LocalLibraryEntry copiedEntry;
      if (pending != null && identical(pending.$1, targetLib)) {
        copiedEntry = pending.$2;
      } else {
        var remoteLoaded = false;
        List<LocalLibraryEntry>? remoteEntries;
        Future<List<LocalLibraryEntry>?> getRemoteEntries() async {
          if (!remoteLoaded) {
            remoteLoaded = true;
            remoteEntries = await _loadRemoteIndexEntries(targetLib, targetFs);
          }
          return remoteEntries;
        }

        // Clean up any unindexed destination remnants left by a prior failed/interrupted attempt
        // (e.g. after app restart when `_pendingIndexes` is gone, or partial files from a crash).
        if (startTask.pendingTargetPaths.isNotEmpty) {
          final retained = <String>[];
          for (final oldPath in startTask.pendingTargetPaths) {
            final cleared = await _tryDeleteUnindexedRemnant(
              transferId: transferId,
              targetLib: targetLib,
              targetFs: targetFs,
              relativePath: oldPath,
              allowSameSize: true,
              getRemoteEntries: getRemoteEntries,
            );
            if (!cleared) retained.add(oldPath);
          }
          if (retained.length != startTask.pendingTargetPaths.length) {
            _updateTransfer(
              transferId,
              (t) => t.copyWith(
                pendingTargetPaths: List.unmodifiable(retained),
                updatedAt: DateTime.now().toUtc(),
              ),
            );
            _persistLibraryTransfers();
          }
        }

        String localVideoPathToImport;
        final localSubSources = <({LocalSubtitleFile sub, String localPath})>[];

        if (!needsTempStage) {
          if (!await File(directSourceVideo).exists()) {
            throw FileSystemException(
              'Source video file missing',
              directSourceVideo,
            );
          }
          localVideoPathToImport = directSourceVideo;
          for (final sub in entry.media.subtitles) {
            final subAbs = sourceFs.resolveDirectLocalPath(sub.relativePath);
            if (subAbs != null && await File(subAbs).exists()) {
              localSubSources.add((sub: sub, localPath: subAbs));
            }
          }
        } else {
          final stageRoot = _stagingDir ?? await getTemporaryDirectory();
          tempDir = Directory(p.join(stageRoot.path, 'transfer_$transferId'));
          await tempDir.create(recursive: true);
          final tempVideo = p.join(tempDir.path, entry.media.fileName);
          await copyOutWithCancel(
            sourceFs,
            entry.media.relativePath,
            tempVideo,
            onProgress: (done, _) => reportProgress(done),
          );
          completedOffset += videoSize;
          reportProgress(0);
          localVideoPathToImport = tempVideo;

          for (final sub in entry.media.subtitles) {
            if (_canceledTransferIds.contains(transferId)) {
              throw const TransferCanceledException();
            }
            if (!await sourceFs.exists(sub.relativePath)) continue;
            final tempSub = p.join(tempDir.path, sub.fileName);
            await copyOutWithCancel(
              sourceFs,
              sub.relativePath,
              tempSub,
              onProgress: (done, _) => reportProgress(done),
            );
            completedOffset += sub.sizeBytes;
            reportProgress(0);
            localSubSources.add((sub: sub, localPath: tempSub));
          }
        }

        if (_canceledTransferIds.contains(transferId)) {
          throw const TransferCanceledException();
        }

        // Remove any truncated/mismatched unindexed remnant sitting at the exact planned video path.
        await _tryDeleteUnindexedRemnant(
          transferId: transferId,
          targetLib: targetLib,
          targetFs: targetFs,
          relativePath: plan.relativePath,
          expectedSize: videoSize,
          allowSameSize: false,
          getRemoteEntries: getRemoteEntries,
        );

        // Import video into target library.
        final finalVideoRel = await importWithCancel(
          targetFs,
          localVideoPathToImport,
          plan.relativeDir,
          plan.fileName,
          moveSource: needsTempStage,
          onProgress: (done, _) => reportProgress(done),
        );
        uploadedPaths.add(finalVideoRel);
        _updateTransfer(
          transferId,
          (t) => t.copyWith(
            pendingTargetPaths: List.unmodifiable({
              ...t.pendingTargetPaths,
              finalVideoRel,
            }),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
        _persistLibraryTransfers();
        completedOffset += videoSize;
        reportProgress(0);

        final finalVideoName = p.posix.basename(finalVideoRel);
        final finalVideoDir = p.posix.dirname(finalVideoRel);
        final finalVideoSize = await targetFs.fileSize(finalVideoRel);

        // Import sidecar subtitles alongside the video in target library.
        final copiedSubs = <LocalSubtitleFile>[];
        for (final item in localSubSources) {
          if (_canceledTransferIds.contains(transferId)) {
            throw const TransferCanceledException();
          }
          final subDir = finalVideoDir == '.' ? '' : finalVideoDir;
          final cleanSubName = sanitizeFileName(item.sub.fileName);
          final plannedSubRel = subDir.isEmpty
              ? cleanSubName
              : '$subDir/$cleanSubName';
          final expectedSubSize = await File(item.localPath).length();
          await _tryDeleteUnindexedRemnant(
            transferId: transferId,
            targetLib: targetLib,
            targetFs: targetFs,
            relativePath: plannedSubRel,
            expectedSize: expectedSubSize,
            allowSameSize: false,
            getRemoteEntries: getRemoteEntries,
          );
          final finalSubRel = await importWithCancel(
            targetFs,
            item.localPath,
            subDir,
            item.sub.fileName,
            moveSource: needsTempStage,
            onProgress: (done, _) => reportProgress(done),
          );
          uploadedPaths.add(finalSubRel);
          _updateTransfer(
            transferId,
            (t) => t.copyWith(
              pendingTargetPaths: List.unmodifiable({
                ...t.pendingTargetPaths,
                finalSubRel,
              }),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
          _persistLibraryTransfers();
          completedOffset += item.sub.sizeBytes;
          reportProgress(0);
          final finalSubName = p.posix.basename(finalSubRel);
          final meta = inferSubtitleMeta(
            fileStem(finalVideoName),
            finalSubName,
          );
          copiedSubs.add(
            LocalSubtitleFile(
              relativePath: finalSubRel,
              fileName: finalSubName,
              language: meta.language,
              label: meta.label,
              sizeBytes: item.sub.sizeBytes,
            ),
          );
        }

        copiedEntry = LocalLibraryEntry(
          id: 'copy_${DateTime.now().toUtc().microsecondsSinceEpoch}_${++_transferSeq}',
          libraryId: targetLib.profile.id,
          libraryName: targetLib.profile.name,
          animeId: entry.animeId,
          animeTitle: entry.animeTitle,
          episode: entry.episode,
          isExtra: entry.isExtra,
          media: LocalMediaFile(
            relativePath: finalVideoRel,
            fileName: finalVideoName,
            sizeBytes: finalVideoSize > 0 ? finalVideoSize : videoSize,
            episode: entry.episode,
            isExtra: entry.isExtra,
            subtitles: copiedSubs,
          ),
          origin: entry.origin,
          managedCopy: true,
          taskId: entry.taskId,
          releaseKey: entry.releaseKey,
          addedAt: DateTime.now().toUtc(),
          lastPositionMs: entry.lastPositionMs,
          durationMs: entry.durationMs,
          lastPlayedAt: entry.lastPlayedAt,
        );
      }
      if (await targetFs.fileSize(copiedEntry.media.relativePath) !=
              videoSize ||
          copiedEntry.media.subtitles.length != entry.media.subtitles.length) {
        throw StateError('Incomplete destination video or subtitles');
      }
      for (var i = 0; i < entry.media.subtitles.length; i++) {
        final expected = await sourceFs.fileSize(
          entry.media.subtitles[i].relativePath,
        );
        if (expected <= 0 ||
            await targetFs.fileSize(
                  copiedEntry.media.subtitles[i].relativePath,
                ) !=
                expected) {
          throw StateError('Destination subtitle size mismatch');
        }
      }
      if (!identical(targetLib, hub.libraryById(targetLib.profile.id))) {
        throw StateError('Destination library changed during transfer');
      }
      _pendingIndexes[transferId] = (targetLib, copiedEntry);
      enteredIndexPublication = true;
      await hub.recordEntry(targetLib.profile.id, copiedEntry);
      indexPublished = true;
      if (_canceledTransferIds.contains(transferId)) {
        throw const TransferCanceledException();
      }

      // Only delete source copy AFTER target copy + `.myanime_index.db` write succeeded!
      if (startTask.deleteSourceAfterCopy) {
        if (!identical(sourceLib, hub.libraryById(sourceLib.profile.id)) ||
            sourceLib.indexDb.byPath(entry.media.relativePath)?.id !=
                entry.id ||
            !await hub.deleteEntry(entry, deleteFiles: true)) {
          throw StateError('Source library changed during transfer');
        }
      }
      _pendingIndexes.remove(transferId);

      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.completed,
          totalBytes: totalWorkBytes,
          transferredBytes: totalWorkBytes,
          speedBytesPerSec: 0,
          pendingTargetPaths: const [],
          clearError: true,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();
    } on TransferCanceledException {
      if (indexPublished) {
        _pendingIndexes.remove(transferId);
      }
      final remainingPending = await _cleanupUnpublishedUploads(
        transferId: transferId,
        targetFs: targetFs,
        uploadedPaths: uploadedPaths,
        enteredIndexPublication: enteredIndexPublication,
        indexPublished: indexPublished,
      );
      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.canceled,
          speedBytesPerSec: 0,
          pendingTargetPaths: remainingPending,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();
    } catch (e) {
      if (indexPublished) {
        _pendingIndexes.remove(transferId);
      }
      final remainingPending = await _cleanupUnpublishedUploads(
        transferId: transferId,
        targetFs: targetFs,
        uploadedPaths: uploadedPaths,
        enteredIndexPublication: enteredIndexPublication,
        indexPublished: indexPublished,
      );
      _updateTransfer(
        transferId,
        (t) => t.copyWith(
          status: LibraryTransferStatus.failed,
          speedBytesPerSec: 0,
          error: '$e',
          pendingTargetPaths: remainingPending,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      _persistLibraryTransfers();
    } finally {
      _canceledTransferIds.remove(transferId);
      _activeNativeTransferIds.remove(transferId);
      if (tempDir != null) {
        try {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  Future<List<String>> _cleanupUnpublishedUploads({
    required String transferId,
    required DownloadFilesystem targetFs,
    required List<String> uploadedPaths,
    required bool enteredIndexPublication,
    required bool indexPublished,
  }) async {
    if (indexPublished) return const [];
    final live = _libraryTransfers.where((t) => t.id == transferId).firstOrNull;
    final current = List<String>.of(live?.pendingTargetPaths ?? const []);
    if (enteredIndexPublication) {
      // Keep uploaded files for same-session `_pendingIndexes` retry without recopying;
      // persisted `pendingTargetPaths` ensures cleanup after a restart or dismiss.
      return List.unmodifiable(current);
    }
    final remaining = Set<String>.of(current);
    for (final relPath in uploadedPaths.reversed) {
      try {
        await targetFs.deleteFile(relPath);
        remaining.remove(relPath);
      } catch (_) {
        remaining.add(relPath);
      }
    }
    return List.unmodifiable(remaining);
  }

  // ── Portable & Synced Playback Progress Integration ────────────────────────

  /// Purpose: Resolve the freshest playback resume point for `entry`, merging synced `playback_progress.json` with the library's portable `.myanime_index.db`.
  /// Inputs: `entry` and loaded `PlaybackProgressData`.
  /// Returns: Freshest valid `PlaybackProgressEntry` or null.
  /// Side effects: None.
  /// Notes: Works both with WebDAV-synced `playback_progress.json` and standalone shared SMB/USB `.myanime_index.db` libraries (including unassigned videos).
  static PlaybackProgressEntry? effectivePlaybackProgress(
    LocalLibraryEntry entry,
    PlaybackProgressData storeData,
  ) {
    PlaybackProgressEntry? storeEntry;
    if (entry.animeId != null) {
      final key = PlaybackProgressService.keyFor(
        entry.animeId!,
        entry.isExtra ? null : entry.episode,
        logicalUrlFor(entry.animeId, entry),
      );
      storeEntry = storeData.entries[key];
    }

    PlaybackProgressEntry? portableEntry;
    if (entry.hasPlaybackProgress) {
      final pos = Duration(milliseconds: entry.lastPositionMs!);
      final dur = Duration(milliseconds: entry.durationMs!);
      if (classifyPlayback(pos, dur) == PlaybackProgressRule.save) {
        portableEntry = PlaybackProgressEntry(
          key: entry.animeId != null
              ? PlaybackProgressService.keyFor(
                  entry.animeId!,
                  entry.isExtra ? null : entry.episode,
                  logicalUrlFor(entry.animeId, entry),
                )
              : logicalUrlFor(null, entry),
          animeId: entry.animeId ?? '',
          episode: entry.isExtra ? null : entry.episode,
          pageUrl: logicalUrlFor(entry.animeId, entry),
          positionMs: entry.lastPositionMs!,
          durationMs: entry.durationMs!,
          updatedAt: entry.lastPlayedAt ?? entry.addedAt,
        );
      }
    }

    if (storeEntry != null && portableEntry != null) {
      return storeEntry.newerOf(portableEntry);
    }
    return storeEntry ?? portableEntry;
  }

  /// Purpose: Record or clear portable playback progress on `entry` inside its library's `.myanime_index.db`.
  /// Inputs: `entry`, `position`, `duration`, `rule`, and whether to flush to library root immediately.
  /// Returns: Completion.
  /// Side effects: Updates entry metadata in `_hub` (and saves `.myanime_index.db` when `persist == true`).
  /// Notes: Safe no-op when `_hub` is unmounted.
  Future<void> recordEntryPlaybackProgress(
    LocalLibraryEntry entry, {
    required Duration position,
    required Duration duration,
    required PlaybackProgressRule rule,
    bool persist = true,
  }) async {
    final hub = _hub;
    if (hub == null || rule == PlaybackProgressRule.ignore) return;
    if (rule == PlaybackProgressRule.complete) {
      await hub.updateEntryPlaybackProgress(
        entry,
        clear: true,
        persistToRoot: persist,
      );
    } else {
      await hub.updateEntryPlaybackProgress(
        entry,
        positionMs: position.inMilliseconds,
        durationMs: duration.inMilliseconds,
        playedAt: DateTime.now().toUtc(),
        persistToRoot: persist,
      );
    }
    notifyListeners();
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
    try {
      if (_hub?.libraryById(entry.libraryId) != null) {
        refreshed = await _hub!.refreshEntrySubtitles(entry);
      } else if (_manager != null) {
        refreshed = await _manager!.refreshEntrySubtitles(entry.id) ?? entry;
      }
    } catch (_) {
      // Transient directory listing error should never block video playback.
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

    final initialUrl = logicalUrlFor(anime?.id ?? entry.animeId, entry);
    final items = playlistEntries.isNotEmpty ? playlistEntries : [entry];
    final byLogicalUrl = <String, LocalLibraryEntry>{initialUrl: entry};
    final playlist = <AnimePlaylistEntry>[];
    final addedUrls = <String>{};
    for (final rawItem in items) {
      final logicalUrl = logicalUrlFor(anime?.id ?? rawItem.animeId, rawItem);
      if (!addedUrls.add(logicalUrl)) continue;
      final item = logicalUrl == initialUrl ? entry : rawItem;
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

    final initialEpLabel = entry.episode != null && !entry.isExtra
        ? '${entry.episode}'
        : 'SP';
    final initialTitle = entry.episode != null && !entry.isExtra
        ? '${entry.animeTitle} · E${entry.episode.toString().padLeft(2, '0')}'
        : entry.media.fileName;

    if (!context.mounted) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (playerCtx) => AnimePlayerPage(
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
          resolveInitialResume: (url) async {
            final target = byLogicalUrl[url];
            if (target == null) return null;
            final latest =
                _hub?.libraryById(target.libraryId)?.indexDb.byId(target.id) ??
                target;
            return effectivePlaybackProgress(latest, PlaybackProgressData());
          },
          onProgressChanged:
              (url, pos, dur, rule, {required bool persist}) async {
                final target = byLogicalUrl[url];
                if (target == null) return;
                await recordEntryPlaybackProgress(
                  target,
                  position: pos,
                  duration: dur,
                  rule: rule,
                  persist: persist,
                );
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
              await revealOrShareEntry(
                target,
                context: playerCtx.mounted ? playerCtx : null,
              );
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
