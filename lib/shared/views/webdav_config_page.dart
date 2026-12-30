import 'dart:convert';
import '../../app/data_modules.dart';

import 'package:material_ui/material_ui.dart';
import 'package:myapps_data/myapps_data.dart'
    show
        MyAppsReplicaPanel,
        MyAppsWebDavSettings,
        MyAppsWebDavStatus,
        MyAppsWebDavAutoSync,
        MyAppsWebDavConnectionActions,
        MyAppsWebDavSyncActions,
        MyAppsWebDavDisconnect;

import '../../features/anime/models/anime.dart';
import '../../features/anime/services/metadata_update_service.dart';
import '../../app/flavor.dart';
import '../../l10n/app_localizations.dart';
import '../services/auto_sync_service.dart';
import '../utils/adaptive_layout.dart';
import '../services/sync_merge.dart';
import '../services/sync_progress.dart';
import '../services/sync_wake_lock.dart';
import '../services/webdav_service.dart';
import '../services/webdav_privacy.dart';
import 'package:myapps_data/myapps_data.dart'
    show MyAppsWebDavSyncPausedBanner, WebDavPrivacyStatus;

class WebDAVConfigPage extends StatefulWidget {
  /// Purpose: Create a web davconfig page instance.
  /// Inputs: None.
  /// Returns: A new `WebDAVConfigPage` instance.
  /// Side effects: None.
  /// Notes: None.
  const WebDAVConfigPage({super.key});

  /// Purpose: Create the mutable state object for this widget.
  /// Inputs: None.
  /// Returns: A new state object.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  State<WebDAVConfigPage> createState() => _WebDAVConfigPageState();
}

class _WebDAVConfigPageState extends State<WebDAVConfigPage> {
  final _urlController = TextEditingController();
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  final _pathController = TextEditingController(text: '/MyAnime');
  bool _loading = true;
  bool _testing = false;
  bool _syncing = false;
  bool _isConfigured = false;
  bool _autoSync = false;
  WebDavPrivacyStatus _privacyStatus = WebDavPrivacyStatus.firstEnable;

  /// Purpose: Initialize listeners, controllers, and first-load work for this state object.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Initializes owned state, listeners, or async work.
  /// Notes: Flutter lifecycle override.
  @override
  void initState() {
    super.initState();
    AutoSyncService.instance.addOnStatusChanged(_refreshSyncStatus);
    animeWorkspace.state.addListener(_refreshSyncStatus);
    _loadConfig();
  }

  /// Purpose: Refresh this page when background sync status changes.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Triggers a rebuild.
  /// Notes: Internal helper used within this file only.
  void _refreshSyncStatus() {
    if (mounted) setState(() {});
  }

  /// Purpose: Provide the internal load config helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadConfig() async {
    final config = await WebDAVService.loadConfig();
    _privacyStatus = await WebDavPrivacy.status(config?.isConfigured ?? false);
    if (!mounted) return;
    if (config != null) {
      _urlController.text = config.serverUrl;
      _userController.text = config.username;
      _passController.text = config.password;
      _pathController.text = config.remotePath;
      _isConfigured = config.isConfigured;
      _autoSync = config.autoSync;
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Purpose: Release listeners, controllers, and other owned resources.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Disposes controllers, listeners, and other owned resources.
  /// Notes: Flutter lifecycle override.
  @override
  void dispose() {
    animeWorkspace.state.removeListener(_refreshSyncStatus);
    AutoSyncService.instance.removeOnStatusChanged(_refreshSyncStatus);
    _urlController.dispose();
    _userController.dispose();
    _passController.dispose();
    _pathController.dispose();
    super.dispose();
  }

  /// Purpose: Provide the internal current config helper for this file.
  /// Inputs: `_autoSync`.
  /// Returns: `WebDAVConfig`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  WebDAVConfig get _currentConfig => WebDAVConfig(
    serverUrl: _urlController.text.trim(),
    username: _userController.text.trim(),
    password: _passController.text.trim(),
    remotePath: _pathController.text.trim(),
    autoSync: _autoSync,
  );

  /// Purpose: Provide the internal save config helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  /// Returns without touching state when the page is unmounted after the awaited save.
  Future<void> _saveConfig() async {
    final config = _currentConfig;
    if (!await WebDavPrivacy.ensure(context, config)) return;
    if (!await animeWorkspace.accepts(config)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.replicaReconnect)),
      );
      await _loadConfig();
      return;
    }
    await WebDAVService.saveConfig(config);
    _privacyStatus = await WebDavPrivacy.status(config.isConfigured);
    if (config.isConfigured && config.autoSync) {
      AutoSyncService.instance.requestSyncNow();
    }
    if (!mounted) return;
    setState(() => _isConfigured = config.isConfigured);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.settingsWebDAVConfigSaved),
      ),
    );
  }

  /// Purpose: Provide the internal test connection helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May perform network or file-system operations.
  /// Notes: Internal helper used within this file only.
  Future<void> _testConnection() async {
    if (!await WebDavPrivacy.ensure(context, _currentConfig)) return;
    if (!mounted) return;
    setState(() => _testing = true);
    final ok = await WebDAVService.testConnection(_currentConfig);
    if (mounted) {
      setState(() => _testing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? AppLocalizations.of(context)!.settingsWebDAVConnectionSuccess
                : AppLocalizations.of(context)!.settingsWebDAVConnectionFailed,
          ),
        ),
      );
    }
  }

  /// Purpose: Provide the internal sync now helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service
  /// resources. Holds the sync wake lock while the sync request runs.
  /// Notes: Internal helper used within this file only. Notifies UI reload
  /// listeners when the sync wrote local data files. The wake lock and the
  /// `_syncing` busy flag are both reset in `finally` so failures and
  /// exceptions cannot leak them.
  Future<void> _syncNow() async {
    if (!await WebDavPrivacy.ensure(context, _currentConfig)) return;
    if (!mounted) return;
    setState(() => _syncing = true);
    await SyncWakeLock.acquire();
    SyncResult result;
    try {
      result = await WebDAVService.sync(_currentConfig);
    } finally {
      await SyncWakeLock.release();
      if (mounted) setState(() => _syncing = false);
    }
    if (!mounted) return;
    AutoSyncService.instance.recordSyncResult(result);
    AutoSyncService.instance.notifyLocalDataChangedIfNeeded();

    // Record conflicts are reviewed in the persistent v2 panel, including after restart.
    if (result.hasConflicts && result.pending == null) return;
    if (result.hasConflicts) {
      await _resolveConflicts(result);
      return;
    }

    await _showSyncResult(result);
  }

  /// Purpose: Present a non-conflict sync/force result to the user.
  /// Inputs: `result`.
  /// Returns: None.
  /// Side effects: Shows a dialog for failures/warnings or a snackbar on success.
  /// Notes: Internal helper used within this file only.
  Future<void> _showSyncResult(SyncResult result) async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;

    if (!result.success) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.settingsWebDAVSyncFailed),
          content: SingleChildScrollView(
            child: SelectableText(result.error ?? '-'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
      return;
    }

    if (result.warnings.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.settingsWebDAVSyncSuccess),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.settingsWebDAVSyncImageWarnings(result.warnings.length),
                ),
                const SizedBox(height: 8),
                ...result.warnings.map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(w, style: Theme.of(ctx).textTheme.bodySmall),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.settingsWebDAVSyncSuccess)));
  }

  /// Purpose: Confirm and run a force upload (local overwrites remote).
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Overwrites remote data after user confirmation. Holds the
  /// sync wake lock while the upload runs.
  /// Notes: Internal helper used within this file only. The wake lock is
  /// acquired only after the user confirms; it and the `_syncing` busy flag
  /// are both reset in `finally`.
  Future<void> _forceUpload() async {
    if (!await WebDavPrivacy.ensure(context, _currentConfig)) return;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirmForceAction(
      title: l10n.settingsWebDAVForceUploadConfirmTitle,
      body: l10n.settingsWebDAVForceUploadConfirmBody,
      confirmLabel: l10n.settingsWebDAVForceUpload,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _syncing = true);
    await SyncWakeLock.acquire();
    SyncResult result;
    try {
      result = await WebDAVService.forceUpload(_currentConfig);
    } finally {
      await SyncWakeLock.release();
      if (mounted) setState(() => _syncing = false);
    }
    if (!mounted) return;
    AutoSyncService.instance.recordSyncResult(result);
    AutoSyncService.instance.notifyLocalDataChangedIfNeeded();
    await _showSyncResult(result);
  }

  /// Purpose: Confirm and run a force download (remote overwrites local).
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Overwrites local data after user confirmation. Holds the
  /// sync wake lock while the download runs.
  /// Notes: Internal helper used within this file only. The wake lock is
  /// acquired only after the user confirms; it and the `_syncing` busy flag
  /// are both reset in `finally`.
  Future<void> _forceDownload() async {
    if (!await WebDavPrivacy.ensure(context, _currentConfig)) return;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirmForceAction(
      title: l10n.settingsWebDAVForceDownloadConfirmTitle,
      body: l10n.settingsWebDAVForceDownloadConfirmBody,
      confirmLabel: l10n.settingsWebDAVForceDownload,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _syncing = true);
    await SyncWakeLock.acquire();
    SyncResult result;
    try {
      result = await WebDAVService.forceDownload(_currentConfig);
    } finally {
      await SyncWakeLock.release();
      if (mounted) setState(() => _syncing = false);
    }
    if (!mounted) return;
    AutoSyncService.instance.recordSyncResult(result);
    AutoSyncService.instance.notifyLocalDataChangedIfNeeded();
    await _showSyncResult(result);
  }

  /// Purpose: Ask the user to confirm a destructive force upload/download.
  /// Inputs: `title`, `body`, `confirmLabel`.
  /// Returns: `Future<bool?>` — true when confirmed.
  /// Side effects: Opens a modal dialog.
  /// Notes: Internal helper used within this file only.
  Future<bool?> _confirmForceAction({
    required String title,
    required String body,
    required String confirmLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(ctx)!.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  /// Purpose: Map a sync progress snapshot to a localized status line.
  /// Inputs: `l10n`, `progress`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _progressText(AppLocalizations l10n, SyncProgress progress) {
    switch (progress.phase) {
      case SyncPhase.connecting:
        return l10n.syncPhaseConnecting;
      case SyncPhase.downloadingData:
        return l10n.syncPhaseDownloadingData(
          progress.detail ?? '',
          progress.current,
          progress.total,
        );
      case SyncPhase.merging:
        return l10n.syncPhaseMerging(progress.detail ?? '');
      case SyncPhase.uploadingData:
        return l10n.syncPhaseUploadingData(progress.detail ?? '');
      case SyncPhase.uploadingImages:
        return l10n.syncPhaseUploadingImages(progress.current, progress.total);
      case SyncPhase.downloadingImages:
        return l10n.syncPhaseDownloadingImages(
          progress.current,
          progress.total,
        );
      case SyncPhase.idle:
      case SyncPhase.done:
      case SyncPhase.error:
        return '';
    }
  }

  /// Purpose: Ask the user to resolve each pending sync conflict, then upload
  /// the resolved data.
  /// Inputs: `result` — the conflicting sync result carrying the pending merge.
  /// Returns: None.
  /// Side effects: Shows one dialog per conflict; on full resolution uploads
  /// the resolved data under the sync wake lock and records the outcome.
  /// Notes: Internal helper used within this file only. Dismissing any
  /// conflict dialog (system back) aborts the whole resolution: nothing is
  /// uploaded, the conflict stays pending in the visible sync status, and no
  /// record is silently resolved to the local version.
  Future<void> _resolveConflicts(SyncResult result) async {
    final pending = result.pending!;
    final resolutions = <String, Anime>{};

    for (final conflict in pending.allConflicts) {
      if (!mounted) return;
      final chosen = await showDialog<Anime>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _ConflictDialog(conflict: conflict),
      );
      if (chosen == null) {
        // User backed out — abort without uploading; conflict stays pending.
        AutoSyncService.instance.recordSyncResult(result);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.settingsWebDAVSyncFailed,
              ),
            ),
          );
        }
        return;
      }
      resolutions[conflict.id] = chosen;
    }

    await SyncWakeLock.acquire();
    bool ok;
    try {
      ok = await WebDAVService.finalizePendingSync(
        _currentConfig,
        pending,
        resolutions,
      );
    } finally {
      await SyncWakeLock.release();
    }
    AutoSyncService.instance.recordFinalizeResult(ok);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? AppLocalizations.of(context)!.settingsWebDAVSyncSuccess
                : AppLocalizations.of(context)!.settingsWebDAVSyncFailed,
          ),
        ),
      );
    }
  }

  /// Purpose: Provide the internal disconnect helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Deletes the WebDAV config and clears the form.
  /// Notes: Internal helper used within this file only.
  /// Returns without touching the controllers when the page is unmounted after the awaited delete.
  Future<void> _disconnect() async {
    await WebDAVService.deleteConfig();
    if (!mounted) return;
    _urlController.clear();
    _userController.clear();
    _passController.clear();
    _pathController.text = '/MyAnime';
    setState(() {
      _isConfigured = false;
      _autoSync = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.settingsWebDAVConfigRemoved,
          ),
        ),
      );
    }
  }

  /// Purpose: Provide the internal fill nextcloud helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  void _fillNextcloud() {
    _urlController.text =
        'https://your-nextcloud-host/remote.php/dav/files/USERNAME';
    _pathController.text = '/MyAnime';
    setState(() {});
  }

  /// Purpose: Build the current widget subtree for the active UI state.
  /// Inputs: `context`.
  /// Returns: The widget tree for the current state.
  /// Side effects: Creates UI widgets from the current state.
  /// Notes: Keep this method cheap because Flutter may call it often.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsWebDAVSync), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: dataSettingsMaxWidth,
                ),
                child: ListView(
                  padding: navBarAwarePadding(
                    context,
                    const EdgeInsets.all(16),
                  ),
                  children: [
                    Wrap(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _fillNextcloud,
                          icon: const Icon(Icons.cloud, size: 18),
                          label: Text(l10n.settingsWebDAVNextcloud),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_privacyStatus == WebDavPrivacyStatus.syncPaused)
                      MyAppsWebDavSyncPausedBanner(
                        message: l10n.webdavPrivacyPaused,
                        reviewLabel: l10n.webdavPrivacyReview,
                        onReview: _saveConfig,
                      ),
                    MyAppsReplicaPanel(
                      pauseForPreview: AppFlavor.isFull
                          ? MetadataUpdateService.instance.pauseForPreview
                          : null,
                      workspace: animeWorkspace,
                      configured: _isConfigured,
                      busy: _testing || _syncing,
                      config: () => _currentConfig,
                      ensure: WebDavPrivacy.ensure,
                      authorized: WebDavPrivacy.allowed,
                      onChanged: () async {
                        final service = AutoSyncService.instance;
                        service.notifyLocalDataChangedNow();
                        if (mounted) await _loadConfig();
                      },
                      setupLabels: (
                        verify: l10n.replicaVerify,
                        publish: l10n.replicaPublish,
                        install: l10n.replicaInstall,
                        refresh: l10n.replicaRefresh,
                        recheck: l10n.replicaRecheck,
                        busy: l10n.replicaBusy,
                        legacyConflict: l10n.replicaLegacyConflict,
                        legacyUncertain: l10n.replicaLegacyUncertain,
                        localChanged: l10n.replicaLocalChanged,
                        remoteChanged: l10n.replicaRemoteChanged,
                        legacyBusy: l10n.replicaLegacyBusy,
                        legacyEmpty: l10n.replicaLegacyEmpty,
                        reconcile: l10n.replicaReconcile,
                        localReview: l10n.replicaLocalReview,
                        source: l10n.replicaSource,
                      ),
                      errorLabels: (
                        address: l10n.replicaAddress,
                        locked: l10n.replicaLocked,
                        limited: l10n.replicaLimited,
                        quota: l10n.replicaQuota,
                        server: l10n.replicaServer,
                        network: l10n.replicaNetwork,
                      ),
                      labels: (
                        title: l10n.replicaTitle,
                        intro: l10n.replicaIntro,
                        configure: l10n.replicaConfigure,
                        start: l10n.replicaStart,
                        check: l10n.replicaCheck,
                        disclosure: l10n.replicaDisclosure,
                        localSource: l10n.replicaLocalSource,
                        legacySource: l10n.replicaLegacySource,
                        choose: l10n.replicaChoose,
                        join: l10n.replicaJoin,
                        initialize: l10n.replicaInitialize,
                        review: l10n.replicaReview,
                        reviewHint: l10n.replicaReviewHint,
                        activate: l10n.replicaActivate,
                        ready: l10n.replicaReady,
                        pending: l10n.replicaPending,
                        revision: l10n.replicaRevision,
                        conflicts: l10n.replicaConflicts,
                        local: l10n.replicaLocal,
                        cloud: l10n.replicaCloud,
                        absent: l10n.replicaAbsent,
                        apply: l10n.replicaApply,
                        paused: l10n.replicaPaused,
                        approve: l10n.replicaApprove,
                        failure: l10n.replicaFailure,
                        unsupported: l10n.replicaUnsupported,
                        changed: l10n.replicaChanged,
                        denied: l10n.replicaDenied,
                        invalid: l10n.replicaInvalid,
                        reconnect: l10n.replicaReconnect,
                        working: l10n.replicaWorking,
                        cancel: l10n.cancel,
                        module: (name) => switch (name) {
                          'anime' => l10n.backupModuleAnime,
                          'recommendations' => l10n.backupModuleRecommendations,
                          'playback' => l10n.backupModulePlayback,
                          'mediaSources' => l10n.backupModuleMediaSources,
                          'profile' => l10n.backupModuleProfile,
                          '@images' => l10n.replicaImages,
                          _ => name,
                        },
                      ),
                    ),
                    MyAppsWebDavSettings(
                      urlController: _urlController,
                      usernameController: _userController,
                      passwordController: _passController,
                      pathController: _pathController,
                      urlLabel: l10n.settingsWebDAVServerURL,
                      usernameLabel: l10n.settingsWebDAVUsername,
                      passwordLabel: l10n.settingsWebDAVPassword,
                      pathLabel: l10n.settingsWebDAVRemotePath,
                      pathHint: '/MyAnime',
                    ),
                    const SizedBox(height: 24),
                    MyAppsWebDavConnectionActions(
                      saveLabel: l10n.save,
                      testLabel: l10n.settingsWebDAVTestConnection,
                      onSave: _saveConfig,
                      onTest: _testConnection,
                      testing: _testing,
                    ),
                    const SizedBox(height: 12),
                    if (_isConfigured) ...[
                      MyAppsWebDavStatus(
                        status: AutoSyncService.instance.status,
                        automatic:
                            _autoSync &&
                            _privacyStatus != WebDavPrivacyStatus.syncPaused,
                        pending: l10n.syncPending,
                        uncertain: l10n.syncUncertain,
                        retry: l10n.syncRetry,
                        conflict: l10n.settingsWebDAVAutoSyncConflict,
                        failed: l10n.settingsWebDAVSyncFailed,
                        lastSuccess: l10n.settingsWebDAVLastSuccess,
                        warnings: l10n.settingsWebDAVSyncImageWarnings,
                      ),
                      ValueListenableBuilder<SyncProgress>(
                        valueListenable: WebDAVService.progress,
                        builder: (context, progress, _) {
                          if (!progress.isRunning) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LinearProgressIndicator(value: progress.fraction),
                              const SizedBox(height: 8),
                              Text(
                                _progressText(l10n, progress),
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                            ],
                          );
                        },
                      ),
                      if (animeWorkspace.state.value?.paused != true)
                        MyAppsWebDavSyncActions(
                          allowForce: animeWorkspace.state.value == null,
                          syncing: _syncing,
                          syncLabel: l10n.settingsWebDAVSyncNow,
                          syncingLabel: l10n.settingsWebDAVSyncing,
                          uploadLabel: l10n.settingsWebDAVForceUpload,
                          downloadLabel: l10n.settingsWebDAVForceDownload,
                          onSync: _syncNow,
                          onUpload: _forceUpload,
                          onDownload: _forceDownload,
                        ),
                      const SizedBox(height: 12),
                      if (animeWorkspace.state.value?.paused != true)
                        MyAppsWebDavAutoSync(
                          title: l10n.settingsWebDAVAutoSync,
                          description: l10n.settingsWebDAVAutoSyncDesc,
                          value: _autoSync,
                          onChanged: (v) async {
                            setState(() => _autoSync = v);
                            await _saveConfig();
                            if (mounted) await _loadConfig();
                          },
                        ),
                      const SizedBox(height: 12),
                      MyAppsWebDavDisconnect(
                        onPressed: _disconnect,
                        label: l10n.settingsWebDAVDisconnect,
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _ConflictDialog extends StatelessWidget {
  final RecordConflict<Anime> conflict;

  /// Purpose: Describe one side's series membership.
  /// Inputs: `anime`, `l10n`.
  /// Returns: `String` — linked by the user, standalone, or automatic.
  /// Side effects: None.
  /// Notes: Shown only when the two sides' `seriesLink` differ.
  /// Purpose: Describe one side's own category choice.
  /// Inputs: `anime`, `l10n`.
  /// Returns: `String` — the chosen ids, or "automatic".
  /// Side effects: None.
  /// Notes: Shown only when the two sides' `categories` differ, so a conflict
  /// about categories alone does not look like two identical versions. Ids
  /// are shown raw: this is a diagnostic line.
  static String _categoriesLine(Anime anime, AppLocalizations l10n) {
    final ids = anime.categories;
    return ids == null
        ? l10n.syncCategoriesAuto
        : l10n.syncCategories(ids.isEmpty ? '—' : ids.join(', '));
  }

  static String _seriesLine(Anime anime, AppLocalizations l10n) {
    final link = anime.seriesLink;
    if (link?.standalone == true) return l10n.syncSeriesStandalone;
    if (link?.curatedSeriesId != null) return l10n.syncSeriesLinked;
    return l10n.syncSeriesAuto;
  }

  /// Purpose: Create a conflict dialog instance.
  /// Inputs: None.
  /// Returns: A new `_ConflictDialog` instance.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  const _ConflictDialog({required this.conflict});

  /// Purpose: Build the current widget subtree for the active UI state.
  /// Inputs: `context`.
  /// Returns: The widget tree for the current state.
  /// Side effects: Creates UI widgets from the current state.
  /// Notes: Keep this method cheap because Flutter may call it often.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final local = conflict.localRecord;
    final remote = conflict.remoteRecord;
    // A conflict about the series alone would otherwise look like two
    // identical versions, so name it when the two sides disagree.
    final seriesDiffers =
        jsonEncode(local.seriesLink?.toJson()) !=
        jsonEncode(remote.seriesLink?.toJson());
    final categoriesDiffer =
        jsonEncode(local.categories) != jsonEncode(remote.categories);

    return AlertDialog(
      title: Text(l10n.syncConflictTitle(conflict.displayName)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.syncConflictDesc),
            const SizedBox(height: 16),
            Text(
              l10n.syncLocalVersion,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(l10n.syncModifiedAt('${local.modifiedAt.toLocal()}')),
            if (local.endEpisode != null)
              Text(
                l10n.syncEpisodeRange(local.startEpisode, local.endEpisode!),
              ),
            Text(
              l10n.syncWatched(
                local.episodeStatuses.values
                    .where((s) => s == EpisodeStatus.watched)
                    .length,
              ),
            ),
            if (seriesDiffers) Text(_seriesLine(local, l10n)),
            if (categoriesDiffer) Text(_categoriesLine(local, l10n)),
            const SizedBox(height: 12),
            Text(
              l10n.syncRemoteVersion,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(l10n.syncModifiedAt('${remote.modifiedAt.toLocal()}')),
            if (remote.endEpisode != null)
              Text(
                l10n.syncEpisodeRange(remote.startEpisode, remote.endEpisode!),
              ),
            Text(
              l10n.syncWatched(
                remote.episodeStatuses.values
                    .where((s) => s == EpisodeStatus.watched)
                    .length,
              ),
            ),
            if (seriesDiffers) Text(_seriesLine(remote, l10n)),
            if (categoriesDiffer) Text(_categoriesLine(remote, l10n)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(local),
          child: Text(l10n.syncKeepLocal),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(remote),
          child: Text(l10n.syncKeepRemote),
        ),
      ],
    );
  }
}
