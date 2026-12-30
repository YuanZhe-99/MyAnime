import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myapps_data/myapps_data.dart'
    show MyAppsDataSettingsTile, DataSettingsAction;
import 'package:myapps_ui/myapps_ui.dart'
    show MyAppsSettingsSection, MyAppsSettingsSegmentRow, MyAppsPaneBody;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:intl/intl.dart';
import 'package:myapps_ai_ui/myapps_ai_ui.dart'
    show MyAppsAiSettingsEntry, MyAppsAiSettingsPage;

import '../../../l10n/app_localizations.dart';
import '../../../app/theme.dart';
import '../../../shared/utils/jst_time.dart';
import '../../../shared/providers/app_settings.dart';
import '../../../shared/services/auto_sync_service.dart';
import '../../../shared/services/home_widget_service.dart';
import '../../../shared/services/import_export_service.dart';
import '../../../shared/services/local_api_server.dart';
import '../../../shared/services/reminder_service.dart';
import '../../../shared/services/tray_service.dart';
import '../../../shared/utils/adaptive_layout.dart';
import '../../../shared/utils/calendar_preferences.dart';
import '../../../shared/views/webdav_config_page.dart';
import '../../../shared/widgets/duplicate_check_page.dart';
import '../../../app/flavor.dart';
import '../../ai/widgets/ai_settings_tiles.dart';
import '../../anime/models/metadata_update.dart';
import '../../anime/services/anime_storage.dart';
import '../../anime/services/metadata_update_service.dart';
import '../../anime/services/resource_refresh.dart';
import '../../categories/widgets/categorize_now_tile.dart';
import '../../downloads/services/download_capability.dart';
import '../../downloads/views/download_settings_page.dart';
import '../../profile/views/profile_header.dart';
import 'backup_page.dart';
import 'home_widget_settings_page.dart';
import 'license_page.dart' as app_license;
import 'privacy_policy_page.dart';

/// The settings rows that lead to a second-level page (home-screen widgets
/// and AI since 1.9.7).
///
/// Only these participate in the two-pane layout. Everything else on the
/// page is either an inline control or a dialog, and neither is a page.
enum _SettingsDetail {
  widgets,
  ai,
  downloads,
  webdav,
  backup,
  duplicates,
  privacy,
  license,
}

class SettingsPage extends ConsumerStatefulWidget {
  /// Purpose: Create a settings page instance.
  /// Inputs: None.
  /// Returns: A new `SettingsPage` instance.
  /// Side effects: None.
  /// Notes: None.
  const SettingsPage({super.key});

  /// Purpose: Create the mutable state object for this widget.
  /// Inputs: None.
  /// Returns: A new state object.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String _version = '';
  String _storagePath = '';
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);
  // Tray settings
  bool _minimizeToTray = false;
  bool _closeToTray = false;
  bool _autoStart = false;
  // API server settings
  bool _apiEnabled = false;
  int _apiPort = 7788;
  String _apiListenAddress = 'localhost';
  String _apiUsername = '';
  String _apiPassword = '';
  // Background metadata updates
  MetadataUpdatePolicy _metaPolicy = MetadataUpdatePolicy.always;
  bool _autoResources = false;
  bool _metaPrefetchCovers = false;
  // Which second-level page the detail pane is showing, when there is one.
  // Kept when the window narrows back to one pane rather than cleared, so
  // folding a device shut and opening it again restores the selection.
  _SettingsDetail? _detail;
  bool _twoPane = false;

  /// Purpose: Initialize listeners, controllers, and first-load work for this state object.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Initializes owned state, listeners, or async work.
  /// Notes: Flutter lifecycle override.
  @override
  void initState() {
    super.initState();
    _loadVersion();
    _loadStoragePath();
    _loadReminder();
    if (AppFlavor.isFull) _loadMetadataSettings();
    AutoSyncService.instance.addOnStatusChanged(_refreshSyncStatus);
    if (_isDesktop) {
      _loadTraySettings();
      _loadAutoStartStatus();
      _loadApiSettings();
    }
  }

  /// Purpose: Release listeners owned by this state object.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Removes the sync-status listener.
  /// Notes: Flutter lifecycle override.
  @override
  void dispose() {
    AutoSyncService.instance.removeOnStatusChanged(_refreshSyncStatus);
    super.dispose();
  }

  /// Purpose: Refresh settings when sync status changes.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Triggers a rebuild.
  /// Notes: Internal helper used within this file only.
  void _refreshSyncStatus() {
    if (mounted) setState(() {});
  }

  /// Purpose: Provide the internal load version helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = '${info.version}+${info.buildNumber}');
    }
  }

  /// Purpose: Build the second-level page a settings row leads to.
  /// Inputs: `detail`.
  /// Returns: `Widget` — the page, which is a `Scaffold` with its own app bar.
  /// Side effects: None beyond building widgets.
  /// Notes: Internal helper used within this file only. The same widget serves
  /// both modes: pushed full-screen on a narrow window, and hosted in the
  /// detail pane on a wide one. None of the pages needed a change to be
  /// embeddable, because a nested `Navigator` holding one route reports
  /// `canPop == false` and their app bars therefore grow no back arrow.
  Widget _detailPage(_SettingsDetail detail) {
    return switch (detail) {
      _SettingsDetail.widgets => const HomeWidgetSettingsPage(),
      _SettingsDetail.ai => MyAppsAiSettingsPage(
        title: AppLocalizations.of(context)!.aiUseOnDevice,
        child: _aiSettingsBody(),
      ),
      _SettingsDetail.downloads => DownloadSettingsPage(embedded: _twoPane),
      _SettingsDetail.webdav => const WebDAVConfigPage(),
      _SettingsDetail.backup => const BackupPage(),
      _SettingsDetail.duplicates => const DuplicateCheckPage(),
      _SettingsDetail.privacy => const PrivacyPolicyPage(),
      _SettingsDetail.license => const app_license.LicensePage(),
    };
  }

  /// Purpose: Build the body of the AI settings page (1.9.7).
  /// Inputs: None.
  /// Returns: `Widget` — the on-device AI rows.
  /// Side effects: None beyond building widgets.
  /// Notes: Internal helper used within this file only. A `Consumer`, so the
  /// page reads the feature switches itself wherever it is hosted.
  Widget _aiSettingsBody() => Consumer(
    builder: (context, ref, _) {
      final settings = ref.watch(appSettingsProvider);
      return AiSettingsTiles(
        featuresOn:
            settings.autoCategoriesEnabled || settings.recommendationsEnabled,
      );
    },
  );

  /// Purpose: Open a second-level page the way the current layout calls for.
  /// Inputs: `detail`.
  /// Returns: None.
  /// Side effects: Either selects the detail pane's page or pushes a route on
  /// the root navigator.
  /// Notes: Internal helper used within this file only. Every one of these
  /// rows goes through here, so the two modes cannot drift apart.
  void _open(_SettingsDetail detail) {
    if (_twoPane) {
      setState(() => _detail = detail);
      return;
    }
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute(builder: (_) => _detailPage(detail)));
  }

  /// Purpose: Build the right-hand pane of the two-pane settings layout.
  /// Inputs: `l10n`.
  /// Returns: `Widget`.
  /// Side effects: None beyond building widgets.
  /// Notes: Internal helper used within this file only. The nested `Navigator`
  /// gives the hosted page a real route, which is what keeps `Navigator.pop`
  /// inside it meaningful and its app bar leading-free. Keying it on the
  /// selection disposes and rebuilds on every change, which is correct for
  /// three pages that load asynchronously when they mount.
  Widget _buildDetailPane(AppLocalizations l10n) {
    final detail = _detail;
    if (detail == null) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tune_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.settingsSelectItem,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Navigator(
      key: ValueKey(detail),
      onGenerateRoute: (_) =>
          MaterialPageRoute(builder: (_) => _detailPage(detail)),
    );
  }

  /// Purpose: Provide the internal build section helper for this file.
  /// Inputs: `title`, `children`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildSection(String title, List<Widget> children) =>
      MyAppsSettingsSection(title: title, children: children);

  /// Purpose: Return the localized label for a home calendar layout option.
  /// Inputs: `layout`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _calendarLayoutLabel(
    HomeCalendarLayout layout,
    AppLocalizations l10n,
  ) {
    return switch (layout) {
      HomeCalendarLayout.local => l10n.settingsHomeCalendarLayoutLocal,
      HomeCalendarLayout.japanese => l10n.settingsHomeCalendarLayoutJapanese,
    };
  }

  /// Purpose: Return the localized label for a home calendar time basis option.
  /// Inputs: `basis`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _homeCalendarTimeBasisLabel(
    HomeCalendarTimeBasis basis,
    AppLocalizations l10n,
  ) {
    return switch (basis) {
      HomeCalendarTimeBasis.jst => l10n.settingsHomeCalendarTimeBasisJst,
      HomeCalendarTimeBasis.local => l10n.settingsHomeCalendarTimeBasisLocal,
    };
  }

  /// Purpose: Load the background metadata-update preferences.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Reads `storage_config.json` and rebuilds.
  /// Notes: Internal helper used within this file only. The policy falls back
  /// to the platform default when nothing is stored, so the switch shows the
  /// behavior actually in force rather than a fixed value.
  Future<void> _loadMetadataSettings() async {
    final policy = await MetadataUpdateService.effectivePolicy();
    final covers = await AnimeStorage.getMetadataPrefetchCovers();
    final resources =
        (await AnimeStorage.readConfig())[ResourceRefresh.setting] == true;
    if (!mounted) return;
    setState(() {
      _metaPolicy = policy;
      _metaPrefetchCovers = covers;
      _autoResources = resources;
    });
  }

  /// Purpose: Persist a new background metadata-update policy.
  /// Inputs: `policy`.
  /// Returns: None.
  /// Side effects: Writes `storage_config.json` and starts or stops the
  /// background service so the change takes effect immediately.
  /// Notes: Internal helper used within this file only.
  Future<void> _setMetadataPolicy(MetadataUpdatePolicy policy) async {
    setState(() => _metaPolicy = policy);
    await AnimeStorage.setMetadataUpdatePolicy(policy.name);
    if (policy == MetadataUpdatePolicy.off) {
      await MetadataUpdateService.instance.stop();
    } else {
      await MetadataUpdateService.instance.start();
    }
  }

  /// Purpose: Localize a background-update policy option.
  /// Inputs: `policy`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. `noCellular` is worded
  /// as "don't use cellular data" rather than "Wi-Fi only", because the check
  /// also passes on a wired desktop connection.
  String _metadataPolicyLabel(
    MetadataUpdatePolicy policy,
    AppLocalizations l10n,
  ) {
    switch (policy) {
      case MetadataUpdatePolicy.off:
        return l10n.settingsMetaPolicyOff;
      case MetadataUpdatePolicy.noCellular:
        return l10n.settingsMetaPolicyNoCellular;
      case MetadataUpdatePolicy.always:
        return l10n.settingsMetaPolicyAlways;
    }
  }

  /// Purpose: Build the background-update policy picker.
  /// Inputs: `l10n`.
  /// Returns: `Widget` — a `DropdownButton`.
  /// Side effects: Persists the choice through `_setMetadataPolicy` when the
  /// user picks one.
  /// Notes: Sits on its tile's title row rather than in `trailing`, so the row
  /// description can run the full width beneath it. `style` is pinned to
  /// `bodyMedium` because `ListTile` styles its `title` slot larger than its
  /// `trailing` one, and the label should read the same size it always has.
  Widget _buildMetaPolicyDropdown(AppLocalizations l10n) {
    return DropdownButton<MetadataUpdatePolicy>(
      alignment: AlignmentDirectional.centerEnd,
      value: _metaPolicy,
      underline: const SizedBox.shrink(),
      style: Theme.of(context).textTheme.bodyMedium,
      items: [
        for (final policy in MetadataUpdatePolicy.values)
          DropdownMenuItem(
            alignment: AlignmentDirectional.centerEnd,
            value: policy,
            child: Text(_metadataPolicyLabel(policy, l10n)),
          ),
      ],
      onChanged: (policy) {
        if (policy != null) _setMetadataPolicy(policy);
      },
    );
  }

  /// Purpose: Return a localized weekday label for settings controls.
  /// Inputs: `weekday`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Weekday values use Dart's Monday=1 through Sunday=7 numbering.
  String _weekdayLabel(int weekday, AppLocalizations l10n) {
    final days = [
      '',
      l10n.dayMon,
      l10n.dayTue,
      l10n.dayWed,
      l10n.dayThu,
      l10n.dayFri,
      l10n.daySat,
      l10n.daySun,
    ];
    return days[weekday.clamp(1, 7)];
  }

  /// Purpose: Provide the internal is desktop helper for this file.
  /// Inputs: `isLinux`.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  /// Purpose: Provide the internal export data helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _exportData() async {
    final l10n = AppLocalizations.of(context)!;

    // Ask user which format to export
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.exportData),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'zip'),
            child: ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: Text(l10n.exportAsZip),
              subtitle: Text(
                l10n.exportAsZipDesc,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'markdown'),
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(l10n.exportAsMarkdown),
              subtitle: Text(
                l10n.exportAsMarkdownDesc,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;

    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null || !mounted) return;

    final String? path;
    if (choice == 'markdown') {
      path = await ImportExportService.exportMarkdown(dir);
    } else {
      path = await ImportExportService.exportZIP(dir);
    }
    if (!mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.exportSuccess)));
    }
  }

  /// Purpose: Provide the internal import data helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _importData() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (result == null || result.files.single.path == null || !mounted) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.importData),
        content: Text(l10n.importConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.importData),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final success = await ImportExportService.importZIP(
      result.files.single.path!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success ? l10n.importSuccess : l10n.importFailed)),
    );
  }

  /// Purpose: Provide the internal open data folder helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Future<void> _openDataFolder() async {
    final appDir = await AnimeStorage.getAppDir();
    if (Platform.isWindows) {
      await Process.run('explorer', [appDir.path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [appDir.path]);
    } else if (Platform.isLinux) {
      final uri = Uri.directory(appDir.path);
      await Process.run('xdg-open', [uri.toFilePath()]);
    }
  }

  /// Purpose: Provide the internal load storage path helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadStoragePath() async {
    final path = await AnimeStorage.getStoragePath();
    if (mounted) setState(() => _storagePath = path);
  }

  /// Purpose: Provide the internal load reminder helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadReminder() async {
    final config = await AnimeStorage.readConfig();
    if (!mounted) return;
    setState(() {
      _reminderEnabled = config['reminderEnabled'] as bool? ?? false;
      final ts = config['reminderTime'] as String?;
      if (ts != null) {
        final p = ts.split(':');
        _reminderTime = TimeOfDay(
          hour: int.tryParse(p[0]) ?? 18,
          minute: int.tryParse(p[1]) ?? 0,
        );
      }
    });
  }

  /// Purpose: Provide the internal load tray settings helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadTraySettings() async {
    final config = await AnimeStorage.readConfig();
    if (!mounted) return;
    setState(() {
      _minimizeToTray = config['minimizeToTray'] as bool? ?? false;
      _closeToTray = config['closeToTray'] as bool? ?? false;
    });
  }

  /// Purpose: Provide the internal load auto start status helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only. `launchAtStartup`
  /// throws `UnsupportedError` unless `main` has called `setup` on it, which
  /// nothing but the real app entry point does — so opening this page from a
  /// test, or on a platform the plugin does not implement, would otherwise
  /// raise an unhandled async error. The switch simply reads as off.
  Future<void> _loadAutoStartStatus() async {
    bool enabled;
    try {
      enabled = await launchAtStartup.isEnabled();
    } catch (_) {
      enabled = false;
    }
    if (!mounted) return;
    setState(() => _autoStart = enabled);
  }

  /// Purpose: Provide the internal load api settings helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _loadApiSettings() async {
    final config = await AnimeStorage.readConfig();
    if (!mounted) return;
    setState(() {
      _apiEnabled = config['apiEnabled'] as bool? ?? false;
      _apiPort = config['apiPort'] as int? ?? 7788;
      _apiListenAddress = config['apiListenAddress'] as String? ?? 'localhost';
      _apiUsername = config['apiUsername'] as String? ?? '';
      _apiPassword = config['apiPassword'] as String? ?? '';
    });
  }

  /// Purpose: Provide the internal show api settings dialog helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Future<void> _showApiSettingsDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final portCtrl = TextEditingController(text: _apiPort.toString());
    final addrCtrl = TextEditingController(text: _apiListenAddress);
    final userCtrl = TextEditingController(text: _apiUsername);
    final passCtrl = TextEditingController(text: _apiPassword);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsApiServer),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: addrCtrl,
              decoration: InputDecoration(
                labelText: l10n.settingsApiListenAddress,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: portCtrl,
              decoration: InputDecoration(labelText: l10n.settingsApiPort),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: userCtrl,
              decoration: InputDecoration(labelText: l10n.settingsApiUsername),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passCtrl,
              decoration: InputDecoration(labelText: l10n.settingsApiPassword),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) return;

    final newPort = int.tryParse(portCtrl.text.trim()) ?? 7788;
    final newAddr = addrCtrl.text.trim().isEmpty
        ? 'localhost'
        : addrCtrl.text.trim();
    final newUser = userCtrl.text.trim();
    final newPass = passCtrl.text.trim();
    await AnimeStorage.updateConfig((config) {
      config['apiPort'] = newPort;
      config['apiListenAddress'] = newAddr;
      config['apiUsername'] = newUser.isEmpty ? null : newUser;
      config['apiPassword'] = newPass.isEmpty ? null : newPass;
    });
    if (!mounted) return;
    setState(() {
      _apiPort = newPort;
      _apiListenAddress = newAddr;
      _apiUsername = newUser;
      _apiPassword = newPass;
    });
    await LocalApiServer.restart();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsApiRestarted(LocalApiServer.port))),
      );
    }
  }

  /// Purpose: Provide the internal set reminder enabled helper for this file.
  /// Inputs: `v`.
  /// Returns: None.
  /// Side effects: Queued config write through `AnimeStorage.updateConfig`; restarts the reminder check.
  /// Notes: Internal helper used within this file only.
  Future<void> _setReminderEnabled(bool v) async {
    setState(() => _reminderEnabled = v);
    await AnimeStorage.updateConfig((config) => config['reminderEnabled'] = v);
    ReminderService.startPeriodicCheck();
  }

  /// Purpose: Provide the internal pick reminder time helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Queued config write through `AnimeStorage.updateConfig` (also clears `lastReminderDate`); restarts the reminder check.
  /// Notes: Internal helper used within this file only.
  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked == null || !mounted) return;
    setState(() => _reminderTime = picked);
    await AnimeStorage.updateConfig((config) {
      config['reminderTime'] =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      // Reset lastReminderDate so the new time takes effect today.
      config.remove('lastReminderDate');
    });
    if (_reminderEnabled) ReminderService.startPeriodicCheck();
  }

  /// Purpose: Provide the internal show storage path dialog helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Future<void> _showStoragePathDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: _storagePath);

    final newPath = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsStorageLocation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.settingsStoragePathHint),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.settingsDirectoryPath,
                hintText: 'C:\\Users\\...\\MyAnime',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ''),
            child: Text(l10n.settingsResetDefault),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(l10n.settingsConfirm),
          ),
        ],
      ),
    );

    if (newPath == null) return;
    final pathToSet = newPath.isEmpty ? null : newPath;
    final ok = await AnimeStorage.setStoragePath(pathToSet);
    if (ok) {
      await _loadStoragePath();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              pathToSet == null
                  ? l10n.settingsResetDefaultLocation
                  : l10n.settingsStoragePathUpdated,
            ),
          ),
        );
      }
    }
  }

  /// Purpose: Build the current widget subtree for the active UI state.
  /// Inputs: `context`.
  /// Returns: The widget tree for the current state.
  /// Side effects: Creates UI widgets from the current state.
  /// Notes: Keep this method cheap because Flutter may call it often. On a
  /// window the app-wide split rule allows, the first-level list keeps its
  /// place on the left and the second-level page it leads to fills the right,
  /// the way a system settings app behaves. The list itself is identical in
  /// both modes; only where its five `›` rows land changes. `_twoPane` is
  /// cached here rather than recomputed in the tap handler so that what a tap
  /// does always matches what was on screen when it happened.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final usesJapaneseCalendar =
        settings.homeCalendarLayout == HomeCalendarLayout.japanese;

    final screen = MediaQuery.sizeOf(context);
    _twoPane = canSplitLayout(screen.width, screen.height);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final list = _buildSettingsList(
            l10n,
            settings,
            notifier,
            usesJapaneseCalendar,
          );
          return MyAppsPaneBody(
            primary: list,
            secondary: _buildDetailPane(l10n),
            allowSplit: canSplitLayout(screen.width, screen.height),
            primaryWidthFor: settingsLeftPaneWidth,
            topInset: MediaQuery.viewPaddingOf(context).top + kToolbarHeight,
            onSplitChanged: (value) => _twoPane = value,
          );
        },
      ),
    );
  }

  /// Purpose: Build the first-level settings list.
  /// Inputs: `l10n`, `settings`, `notifier`, `usesJapaneseCalendar`.
  /// Returns: `Widget` — the scrolling list of sections.
  /// Side effects: None beyond building widgets.
  /// Notes: Internal helper used within this file only. Extracted from `build`
  /// unchanged so the same list can be the whole body on a narrow window and
  /// the left pane on a wide one, rather than being written twice.
  Widget _buildSettingsList(
    AppLocalizations l10n,
    AppSettings settings,
    AppSettingsNotifier notifier,
    bool usesJapaneseCalendar,
  ) {
    return ListView(
      children: [
        // Avatar and name (1.7.0); synced, unlike everything device-local
        // below. Tapping opens the edit dialog.
        const ProfileHeader(),
        // ── General ──
        _buildSection(l10n.settingsGeneral, [
          MyAppsSettingsSegmentRow<ThemeMode>(
            leading: const Icon(Icons.palette_outlined),
            title: l10n.settingsTheme,
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto, size: 18),
                label: Text(l10n.settingsThemeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode, size: 18),
                label: Text(l10n.settingsThemeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode, size: 18),
                label: Text(l10n.settingsThemeDark),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (s) => notifier.setThemeMode(s.first),
          ),
          // Interface style (1.7.1), replacing 1.7.0's floating-bar switch:
          // Expressive (default) also floats the bottom bar, Material 3 keeps
          // the classic one. Laid out like the theme picker above.
          MyAppsSettingsSegmentRow<AppUiStyle>(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: l10n.settingsUiStyle,
            description: l10n.settingsUiStyleDesc,
            segments: [
              ButtonSegment(
                value: AppUiStyle.material3,
                label: Text(l10n.settingsUiStyleMaterial3),
              ),
              ButtonSegment(
                value: AppUiStyle.expressive,
                label: Text(l10n.settingsUiStyleExpressive),
              ),
            ],
            selected: {settings.uiStyle},
            onSelectionChanged: (s) => notifier.setUiStyle(s.first),
          ),
          // Navigation position (1.7.2, both styles): bottom everywhere (the
          // default), side rail on wide windows only, or side rail everywhere
          // (not recommended on phones). Left/right shows for either side
          // option.
          MyAppsSettingsSegmentRow<NavPlacement>(
            leading: const Icon(Icons.view_sidebar_outlined),
            title: l10n.settingsNavPlacement,
            description: l10n.settingsNavPlacementDesc,
            segments: [
              ButtonSegment(
                value: NavPlacement.bottom,
                label: Text(l10n.settingsNavPlacementBottom),
              ),
              ButtonSegment(
                value: NavPlacement.sideOnWide,
                label: Text(l10n.settingsNavPlacementSideOnWide),
              ),
              ButtonSegment(
                value: NavPlacement.side,
                label: Text(l10n.settingsNavPlacementSide),
              ),
            ],
            selected: {settings.navPlacement},
            onSelectionChanged: (s) => notifier.setNavPlacement(s.first),
          ),
          if (settings.navPlacement != NavPlacement.bottom) ...[
            MyAppsSettingsSegmentRow<bool>(
              leading: const Icon(Icons.swap_horiz),
              title: l10n.settingsRailSide,
              description: l10n.settingsRailSideDesc,
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.align_horizontal_left, size: 18),
                  label: Text(l10n.settingsRailSideLeft),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.align_horizontal_right, size: 18),
                  label: Text(l10n.settingsRailSideRight),
                ),
              ],
              selected: {settings.navRailOnRight},
              onSelectionChanged: (s) => notifier.setNavRailOnRight(s.first),
            ),
          ],
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.settingsLanguage),
            trailing: DropdownButton<Locale?>(
              alignment: AlignmentDirectional.centerEnd,
              value: settings.locale,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  alignment: AlignmentDirectional.centerEnd,
                  value: null,
                  child: Text(l10n.settingsLanguageSystem),
                ),
                const DropdownMenuItem(
                  alignment: AlignmentDirectional.centerEnd,
                  value: Locale('en'),
                  child: Text('English'),
                ),
                const DropdownMenuItem(
                  alignment: AlignmentDirectional.centerEnd,
                  value: Locale('zh'),
                  child: Text('简体中文'),
                ),
                const DropdownMenuItem(
                  alignment: AlignmentDirectional.centerEnd,
                  value: Locale('zh', 'TW'),
                  child: Text('繁體中文'),
                ),
                const DropdownMenuItem(value: Locale('ja'), child: Text('日本語')),
              ],
              onChanged: (locale) => notifier.setLocale(locale),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined),
            title: Text(l10n.settingsHomeCalendarLayout),
            trailing: DropdownButton<HomeCalendarLayout>(
              alignment: AlignmentDirectional.centerEnd,
              value: settings.homeCalendarLayout,
              underline: const SizedBox.shrink(),
              items: [
                for (final layout in HomeCalendarLayout.values)
                  DropdownMenuItem(
                    alignment: AlignmentDirectional.centerEnd,
                    value: layout,
                    child: Text(_calendarLayoutLabel(layout, l10n)),
                  ),
              ],
              onChanged: (layout) {
                if (layout != null) notifier.setHomeCalendarLayout(layout);
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.view_week_outlined),
            title: Text(l10n.settingsWeekStartDay),
            subtitle: usesJapaneseCalendar
                ? Text(l10n.settingsWeekStartLockedJapanese)
                : null,
            trailing: DropdownButton<int>(
              alignment: AlignmentDirectional.centerEnd,
              value: settings.effectiveWeekStartDay,
              underline: const SizedBox.shrink(),
              items: [
                for (final weekday in weekdaySequence(defaultWeekStartDay))
                  DropdownMenuItem(
                    alignment: AlignmentDirectional.centerEnd,
                    value: weekday,
                    child: Text(_weekdayLabel(weekday, l10n)),
                  ),
              ],
              onChanged: usesJapaneseCalendar
                  ? null
                  : (weekday) {
                      if (weekday != null) notifier.setWeekStartDay(weekday);
                    },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule_outlined),
            title: Text(l10n.settingsHomeCalendarTimeBasis),
            subtitle: Text(l10n.settingsHomeCalendarTimeBasisDesc),
            trailing: DropdownButton<HomeCalendarTimeBasis>(
              alignment: AlignmentDirectional.centerEnd,
              value: settings.homeCalendarTimeBasis,
              underline: const SizedBox.shrink(),
              items: [
                for (final basis in HomeCalendarTimeBasis.values)
                  DropdownMenuItem(
                    alignment: AlignmentDirectional.centerEnd,
                    value: basis,
                    child: Text(_homeCalendarTimeBasisLabel(basis, l10n)),
                  ),
              ],
              onChanged: (basis) {
                if (basis != null) {
                  notifier.setHomeCalendarTimeBasis(basis);
                }
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l10n.settingsReminder),
            subtitle: Text(
              _reminderEnabled
                  ? _reminderTime.format(context)
                  : l10n.settingsReminderOff,
            ),
            value: _reminderEnabled,
            onChanged: _setReminderEnabled,
          ),
          if (_reminderEnabled)
            ListTile(
              leading: const SizedBox(width: 24),
              title: Text(l10n.settingsReminderTime),
              trailing: TextButton(
                onPressed: _pickReminderTime,
                child: Text(_reminderTime.format(context)),
              ),
            ),
          // Off by default: kana practice lives in MyNihongo!!!!! now, and the
          // description names it without a store link.
          SwitchListTile(
            secondary: const Icon(Icons.translate_outlined),
            title: Text(l10n.settingsKanaTab),
            subtitle: Text(l10n.settingsKanaTabDesc),
            value: settings.kanaTabEnabled,
            onChanged: notifier.setKanaTabEnabled,
          ),
        ]),

        // ── Home-screen widgets (1.9.4) ──
        // Android and iOS only. Since 1.9.7 one row leads to a page with a
        // text-size slider and preview per widget.
        if (HomeWidgetService.isSupported)
          _buildSection(l10n.settingsWidgets, [
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: Text(l10n.settingsWidgetTextSize),
              subtitle: Text(l10n.settingsWidgetsDesc),
              trailing: const Icon(Icons.chevron_right),
              selected: _twoPane && _detail == _SettingsDetail.widgets,
              onTap: () => _open(_SettingsDetail.widgets),
            ),
          ]),

        // ── Categories & recommendations ──
        // Everything here is off by default. The on-device AI rows appear
        // on their own page since 1.9.7 (MyApps-AI's entry row), and the AI
        // switch there is usable only while a feature that needs it is on.
        _buildSection(l10n.aiSectionTitle, [
          SwitchListTile(
            secondary: const Icon(Icons.category_outlined),
            title: Text(l10n.settingsAutoCategories),
            subtitle: Text(l10n.settingsAutoCategoriesDesc),
            value: settings.autoCategoriesEnabled,
            onChanged: notifier.setAutoCategoriesEnabled,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.recommend_outlined),
            title: Text(l10n.settingsRecommendations),
            subtitle: Text(l10n.settingsRecommendationsDesc),
            value: settings.recommendationsEnabled,
            onChanged: notifier.setRecommendationsEnabled,
          ),
          MyAppsAiSettingsEntry(
            title: l10n.aiUseOnDevice,
            subtitle: l10n.aiSettingsEntryDesc,
            builder: (_) => _aiSettingsBody(),
            selected: _twoPane && _detail == _SettingsDetail.ai,
            onTap: () => _open(_SettingsDetail.ai),
          ),
          if (settings.autoCategoriesEnabled) const CategorizeNowTile(),
        ]),

        // ── Data ──
        _buildSection(l10n.settingsData, [
          // Online lookups ship in full builds only, so this whole group is
          // gated the same way the search and refresh actions are.
          if (AppFlavor.isFull) ...[
            ListTile(
              leading: const Icon(Icons.cloud_sync_outlined),
              // The policy dropdown rides the title row rather than the tile's
              // `trailing` slot. `trailing` shares its horizontal band with the
              // title *and* the subtitle, which left the description a narrow
              // ragged column beside it — six wrapped lines in the two-pane
              // settings layout. On the title row it costs the title alone, and
              // the description gets the full width, running under the dropdown.
              title: Row(
                children: [
                  Expanded(child: Text(l10n.settingsMetaAutoUpdate)),
                  const SizedBox(width: 8),
                  _buildMetaPolicyDropdown(l10n),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.settingsMetaAutoUpdateDesc),
                  if (_metaPolicy == MetadataUpdatePolicy.noCellular)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.settingsMetaPolicyHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              isThreeLine: true,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.video_library_outlined),
              title: Text(
                Localizations.localeOf(context).languageCode == 'zh'
                    ? '自动更新剧集来源'
                    : 'Update episode sources automatically',
              ),
              subtitle: Text(
                Localizations.localeOf(context).languageCode == 'zh'
                    ? '按上方联网策略向资源服务查询番剧标题或条目 ID。强制扫描也将包含资源。'
                    : 'Send titles or IDs to resource providers under the network policy above. Force scan also includes resources.',
              ),
              value: _autoResources,
              onChanged: (value) async {
                setState(() => _autoResources = value);
                await AnimeStorage.updateConfig(
                  (config) => config[ResourceRefresh.setting] = value,
                );
              },
            ),
            if (_metaPolicy != MetadataUpdatePolicy.off)
              SwitchListTile(
                secondary: const Icon(Icons.image_outlined),
                title: Text(l10n.settingsMetaPrefetchCovers),
                subtitle: Text(l10n.settingsMetaPrefetchCoversDesc),
                value: _metaPrefetchCovers,
                onChanged: (v) async {
                  setState(() => _metaPrefetchCovers = v);
                  await AnimeStorage.setMetadataPrefetchCovers(v);
                },
              ),
            if (DownloadCapability.isSupported)
              ListTile(
                key: const ValueKey('settingsDownloadsTile'),
                leading: const Icon(Icons.download_for_offline_outlined),
                title: Text(
                  Localizations.localeOf(context).languageCode == 'zh'
                      ? '下载与本地整理'
                      : 'Downloads & Organization',
                ),
                subtitle: Text(
                  Localizations.localeOf(context).languageCode == 'zh'
                      ? '保存目录、年份/季度/番剧/集数规则、aria2 与扫描配对'
                      : 'Download folder, organization layout, aria2 and scan/match',
                ),
                trailing: const Icon(Icons.chevron_right),
                selected: _twoPane && _detail == _SettingsDetail.downloads,
                onTap: () => _open(_SettingsDetail.downloads),
              ),
            const Divider(height: 1, indent: 16, endIndent: 16),
          ],
          MyAppsDataSettingsTile(
            action: DataSettingsAction.sync,
            title: Text(l10n.settingsWebDAVSync),
            subtitle: AutoSyncService.instance.lastError == null
                ? null
                : Text(
                    AutoSyncService.instance.hasPendingConflicts
                        ? '${l10n.settingsWebDAVAutoSyncConflict}: ${AutoSyncService.instance.lastError}'
                        : '${l10n.settingsWebDAVAutoSyncFailed}: ${AutoSyncService.instance.lastError}',
                  ),
            selected: _twoPane && _detail == _SettingsDetail.webdav,
            onTap: () => _open(_SettingsDetail.webdav),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          MyAppsDataSettingsTile(
            action: DataSettingsAction.backup,
            title: Text(l10n.backupTitle),
            subtitle: Text(l10n.backupSubtitle),
            selected: _twoPane && _detail == _SettingsDetail.backup,
            onTap: () => _open(_SettingsDetail.backup),
          ),
          MyAppsDataSettingsTile(
            action: DataSettingsAction.export,
            title: Text(l10n.exportData),
            onTap: _exportData,
          ),
          MyAppsDataSettingsTile(
            action: DataSettingsAction.import,
            title: Text(l10n.importData),
            onTap: _importData,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: const Icon(Icons.content_copy),
            title: Text(l10n.settingsDuplicateCheck),
            subtitle: Text(l10n.settingsDuplicateCheckDesc),
            trailing: const Icon(Icons.chevron_right),
            selected: _twoPane && _detail == _SettingsDetail.duplicates,
            onTap: () => _open(_SettingsDetail.duplicates),
          ),
          if (_isDesktop)
            MyAppsDataSettingsTile(
              action: DataSettingsAction.storage,
              title: Text(l10n.settingsStorageLocation),
              subtitle: Text(
                _storagePath,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: _showStoragePathDialog,
            ),
          if (_isDesktop)
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: Text(l10n.dataMigration),
              subtitle: Text(l10n.dataMigrationDesc),
              onTap: _openDataFolder,
            ),
        ]),

        // ── Debug ──
        if (kDebugMode)
          _buildSection('Debug', [
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('JST Time'),
              subtitle: Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(JstTime.now()),
              ),
            ),
          ]),

        // ── Desktop ──
        if (_isDesktop)
          _buildSection(l10n.settingsDesktop, [
            SwitchListTile(
              secondary: const Icon(Icons.minimize_outlined),
              title: Text(l10n.settingsMinimizeToTray),
              value: _minimizeToTray,
              onChanged: (v) {
                setState(() => _minimizeToTray = v);
                TrayService.instance.setMinimizeToTray(v);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.close_outlined),
              title: Text(l10n.settingsCloseToTray),
              value: _closeToTray,
              onChanged: (v) {
                setState(() => _closeToTray = v);
                TrayService.instance.setCloseToTray(v);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.login_outlined),
              title: Text(l10n.settingsAutoStart),
              value: _autoStart,
              onChanged: (v) async {
                if (v) {
                  await launchAtStartup.enable();
                } else {
                  await launchAtStartup.disable();
                }
                if (!mounted) return;
                setState(() => _autoStart = v);
              },
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            SwitchListTile(
              secondary: const Icon(Icons.dns_outlined),
              title: Text(l10n.settingsApiEnabled),
              subtitle: Text(
                LocalApiServer.isRunning
                    ? l10n.settingsApiRunning(LocalApiServer.port)
                    : LocalApiServer.lastError == 'credentials_required'
                    ? l10n.settingsApiNeedCredentials
                    : LocalApiServer.lastError != null
                    ? '${l10n.settingsApiStopped} (${LocalApiServer.lastError})'
                    : l10n.settingsApiStopped,
                style:
                    !LocalApiServer.isRunning &&
                        LocalApiServer.lastError != null
                    ? TextStyle(color: Theme.of(context).colorScheme.error)
                    : null,
              ),
              value: _apiEnabled,
              onChanged: (v) async {
                await AnimeStorage.updateConfig(
                  (config) => config['apiEnabled'] = v,
                );
                if (!mounted) return;
                setState(() => _apiEnabled = v);
                if (v) {
                  await LocalApiServer.start();
                } else {
                  await LocalApiServer.stop();
                }
                if (mounted) setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settingsApiServer),
              trailing: const Icon(Icons.chevron_right),
              enabled: _apiEnabled,
              onTap: _apiEnabled ? _showApiSettingsDialog : null,
            ),
          ]),

        // ── About ──
        _buildSection(l10n.settingsAbout, [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.settingsVersion),
            trailing: Text(
              _version,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.settingsPrivacyPolicy),
            trailing: const Icon(Icons.chevron_right),
            selected: _twoPane && _detail == _SettingsDetail.privacy,
            onTap: () => _open(_SettingsDetail.privacy),
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: Text(l10n.settingsLicense),
            trailing: const Icon(Icons.chevron_right),
            selected: _twoPane && _detail == _SettingsDetail.license,
            onTap: () => _open(_SettingsDetail.license),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l10n.settingsLicenses),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l10n.appTitle,
              applicationVersion: _version,
            ),
          ),
        ]),

        const SizedBox(height: 24),
      ],
    );
  }
}
