import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:myapps_ui/myapps_ui.dart' show MyAppsSettingsSection;
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../services/desktop_aria2_installer.dart';
import '../services/desktop_smb_connector.dart';
import '../services/download_capability.dart';
import '../services/download_config.dart';
import '../services/download_service.dart';

/// Settings page configuring download storage location, directory organization templates,
/// and local/remote aria2 RPC connectivity.
class DownloadSettingsPage extends StatefulWidget {
  final bool embedded;

  /// Purpose: Create the download and local media settings screen.
  /// Inputs: Optional `embedded` flag when hosted inside the two-pane Settings detail pane.
  /// Returns: `DownloadSettingsPage`.
  /// Side effects: None until mounted.
  /// Notes: Returns an empty widget on `store` builds and iOS.
  const DownloadSettingsPage({super.key, this.embedded = false});

  @override
  State<DownloadSettingsPage> createState() => _DownloadSettingsPageState();
}

class _DownloadSettingsPageState extends State<DownloadSettingsPage> {
  final _service = MyAnimeDownloadService.instance;
  final _rpcUrlCtrl = TextEditingController();
  final _rpcSecretCtrl = TextEditingController();
  bool _testingRpc = false;
  bool _updatingTrackers = false;
  bool _saving = false;
  String? _rpcTestFeedback;

  bool get _zh => Localizations.localeOf(context).languageCode == 'zh';

  String _tr(String zh, String en) => _zh ? zh : en;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    unawaited(_init());
  }

  Future<void> _init() async {
    if (!DownloadCapability.isSupported) return;
    await _service.ensureInitialized();
    if (!mounted) return;
    _syncControllers();
    setState(() {});
  }

  void _syncControllers() {
    final s = _service.settings;
    if (_rpcUrlCtrl.text != (s.remoteRpcUrl ?? '')) {
      _rpcUrlCtrl.text = s.remoteRpcUrl ?? '';
    }
    if (_rpcSecretCtrl.text != (s.remoteRpcSecret ?? '')) {
      _rpcSecretCtrl.text = s.remoteRpcSecret ?? '';
    }
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    _rpcUrlCtrl.dispose();
    _rpcSecretCtrl.dispose();
    super.dispose();
  }

  Future<void> _update(
    DownloadSettings next, {
    bool reconnectEngine = false,
  }) async {
    setState(() => _saving = true);
    try {
      await _service.updateSettings(next, reconnectEngine: reconnectEngine);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickFolder() async {
    setState(() => _saving = true);
    try {
      final picked = await _service.pickDownloadDirectory();
      if (!mounted || !picked) return;
      _showSnack(_tr('已更新下载整理目录', 'Download folder updated'));
    } catch (e) {
      if (mounted) _showSnack(_tr('选择目录失败：$e', 'Failed to pick folder: $e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickCustomAria2() async {
    final picked = await FilePicker.platform.pickFiles(
      type: Platform.isWindows ? FileType.custom : FileType.any,
      allowedExtensions: Platform.isWindows ? const ['exe'] : null,
    );
    final path = picked?.files.firstOrNull?.path;
    if (path == null || path.isEmpty) return;
    await _update(
      _service.settings.copyWith(customAria2Path: path),
      reconnectEngine: true,
    );
  }

  Future<void> _testAndSaveRemoteRpc() async {
    final url = _rpcUrlCtrl.text.trim();
    final secret = _rpcSecretCtrl.text.trim();
    setState(() {
      _testingRpc = true;
      _rpcTestFeedback = null;
    });
    try {
      final status = await _service.testRemoteAria2(url, secret: secret);
      if (!mounted) return;
      if (status.available) {
        await _update(
          _service.settings.copyWith(
            engineMode: DownloadEngineMode.remoteRpc,
            remoteRpcUrl: url,
            remoteRpcSecret: secret.isEmpty ? null : secret,
            clearRemoteRpcSecret: secret.isEmpty,
          ),
          reconnectEngine: true,
        );
        if (!mounted) return;
        setState(() {
          _rpcTestFeedback = _tr(
            '连接成功：aria2 ${status.version ?? ''}',
            'Connected: aria2 ${status.version ?? ''}',
          );
        });
      } else {
        setState(() {
          _rpcTestFeedback = _tr(
            '连接失败：${status.detail ?? '无法访问 RPC'}',
            'Connection failed: ${status.detail ?? 'unreachable'}',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _testingRpc = false);
    }
  }

  Future<void> _runMaintenance() async {
    final res = await _service.runMaintenance();
    if (!mounted) return;
    _showSnack(
      _tr(
        '已清理 ${res.stagingRemoved} 个临时目录，移除 ${res.missingPruned} 条失效记录',
        'Cleaned ${res.stagingRemoved} temp dirs and pruned ${res.missingPruned} missing entries',
      ),
    );
  }

  /// Purpose: Copy a desktop aria2c installation command to the clipboard and show confirmation.
  /// Inputs: `command` string for the active desktop OS (`winget` or `brew`).
  /// Returns: Completion.
  /// Side effects: Writes to system clipboard and displays a snackbar.
  /// Notes: None.
  Future<void> _copyAria2Command(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    if (!mounted) return;
    _showSnack(_tr('已复制命令：$command', 'Copied command: $command'));
  }

  /// Purpose: Open the official aria2 GitHub Releases page in an external browser.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Launches external browser via `url_launcher`.
  /// Notes: Used by the desktop aria2 installation guide on Windows and macOS.
  Future<void> _openAria2DownloadPage() async {
    final launched = await launchUrl(
      DesktopAria2Installer.releasesPageUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      _showSnack(
        _tr(
          '无法打开浏览器，请手动访问：${DesktopAria2Installer.releasesPageUri}',
          'Could not open browser. Visit: ${DesktopAria2Installer.releasesPageUri}',
        ),
      );
    }
  }

  /// Purpose: Download and install a standalone SHA-256-verified `aria2c` inside MyAnime's app-private directory.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Invokes `MyAnimeDownloadService.installAppPrivateAria2` and reports status in a snackbar.
  /// Notes: Never alters system `PATH`, registry, or Homebrew.
  Future<void> _installAppPrivateAria2() async {
    try {
      await _service.installAppPrivateAria2();
      if (!mounted) return;
      _showSnack(
        _tr(
          '已安装独立 aria2c 到 MyAnime 程序目录（未修改系统环境）',
          'Installed app-private aria2c inside MyAnime (no system changes)',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(_tr('安装失败：$e', 'Install failed: $e'));
    }
  }

  /// Purpose: Remove the app-private desktop `aria2c` binary from MyAnime's directory.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Deletes binary in `myapps_downloads/bin` and refreshes engine status.
  /// Notes: Never touches system-installed `aria2c`.
  Future<void> _removeAppPrivateAria2() async {
    try {
      await _service.removeAppPrivateAria2();
      if (!mounted) return;
      _showSnack(
        _tr('已移除 MyAnime 内部 aria2c', 'Removed app-private aria2c'),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(_tr('移除失败：$e', 'Removal failed: $e'));
    }
  }

  /// Purpose: Install system-wide `aria2` via Windows `winget` directly from the Settings page.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Runs `winget install` via `MyAnimeDownloadService` and shows outcome feedback.
  /// Notes: Windows only; macOS sandboxed builds show Terminal instructions instead.
  Future<void> _installAria2ViaWinget() async {
    final result = await _service.installAria2ViaPackageManager();
    if (!mounted) return;
    if (result.ok) {
      _showSnack(
        _tr('已通过 winget 安装 aria2c', 'Installed aria2c via winget'),
      );
    } else {
      _showSnack(
        _tr(
          'winget 安装未完成：${result.message}',
          'winget install failed: ${result.message}',
        ),
      );
    }
  }

  /// Purpose: Build an inline guided install/download card for Windows and macOS when local `aria2c` is missing.
  /// Inputs: Current `ThemeData` and `DownloadSettings`.
  /// Returns: Styled `Widget` card offering both app-private isolated install and `winget` / `brew` options.
  /// Side effects: None until user interacts with action buttons.
  /// Notes: Hidden on Android (`full` bundles `libaria2c.so` directly inside the APK).
  Widget _buildDesktopAria2Guide(ThemeData theme, DownloadSettings settings) {
    final scheme = theme.colorScheme;
    final isWindows = Platform.isWindows;
    final installing = _service.isInstallingAria2;
    final progress = _service.aria2InstallProgress;
    final installCmd = DesktopAria2Installer.packageManagerCommand();
    final pkgHint = isWindows
        ? _tr(
            '方式 2 · 通过 winget 安装到系统（可直接一键运行或复制到终端执行）：',
            'Option 2 · Install system-wide via winget (run directly or copy to Terminal):',
          )
        : _tr(
            '方式 2 · 通过 Homebrew 安装到系统（macOS 应用沙盒限制应用内直接调用 brew，请在终端执行后点击「重新检测」）：',
            'Option 2 · Install via Homebrew (macOS App Sandbox blocks running brew from inside the app — run in Terminal, then tap Re-detect):',
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Container(
        key: const ValueKey('desktopAria2GuideCard'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.download_for_offline_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _tr(
                      '获取本机 aria2c（用于磁力 / BT 下载）',
                      'Get local aria2c (for magnet / BT downloads)',
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _tr(
                '方式 1 · 程序内部安装（推荐）：将独立的 aria2c 下载到 MyAnime 应用目录内，不修改系统 PATH / 注册表 / Homebrew，可随时移除。',
                'Option 1 · Install inside MyAnime (recommended): Downloads a standalone SHA-256-verified aria2c into MyAnime\'s app directory with zero system environment changes. Removable anytime.',
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (installing) ...[
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 6),
              Text(
                progress != null
                    ? _tr(
                        '正在下载并校验 aria2c (${(progress * 100).round()}%)...',
                        'Downloading & verifying aria2c (${(progress * 100).round()}%)...',
                      )
                    : _tr('正在安装 aria2c...', 'Installing aria2c...'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('installAppPrivateAria2Button'),
                  onPressed: (_saving || installing)
                      ? null
                      : _installAppPrivateAria2,
                  icon: const Icon(Icons.inventory_2_outlined, size: 16),
                  label: Text(
                    _tr('安装到 MyAnime 目录', 'Install inside MyAnime'),
                  ),
                ),
                if (isWindows)
                  FilledButton.tonalIcon(
                    key: const ValueKey('installWingetAria2Button'),
                    onPressed: (_saving || installing)
                        ? null
                        : _installAria2ViaWinget,
                    icon: const Icon(Icons.terminal_outlined, size: 16),
                    label: Text(_tr('通过 winget 安装', 'Install via winget')),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(pkgHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      installCmd,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _tr('复制命令', 'Copy command'),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _copyAria2Command(installCmd),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _openAria2DownloadPage,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(_tr('前往 GitHub 下载', 'Download on GitHub')),
                ),
                OutlinedButton.icon(
                  onPressed: (_saving || installing)
                      ? null
                      : () => _update(settings, reconnectEngine: true),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: Text(_tr('重新检测', 'Re-detect')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _addExtraLocalLibrary() async {
    setState(() => _saving = true);
    try {
      final added = await _service.addExtraLocalLibrary();
      if (!mounted || added == null) return;
      _showSnack(
        _tr('已添加本地媒体库：${added.name}', 'Added local library: ${added.name}'),
      );
    } catch (e) {
      if (mounted) _showSnack(_tr('添加目录失败：$e', 'Failed to add folder: $e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refreshTrackers() async {
    setState(() => _updatingTrackers = true);
    try {
      final count = await _service.refreshTrackers();
      if (!mounted) return;
      _showSnack(
        _tr('已更新 $count 个公开 Tracker', 'Updated $count public trackers'),
      );
    } catch (e) {
      if (mounted) {
        _showSnack(_tr('更新 Tracker 失败：$e', 'Failed to update trackers: $e'));
      }
    } finally {
      if (mounted) setState(() => _updatingTrackers = false);
    }
  }

  Future<void> _showTrackerSettingsDialog() async {
    final s = _service.settings;
    final res =
        await showDialog<
          ({String trackerListUrl, List<String> customTrackers})
        >(
          context: context,
          builder: (_) => _TrackerSettingsDialog(
            initialUrl: s.trackerListUrl,
            initialCustomTrackers: s.customTrackers,
          ),
        );
    if (res == null) return;
    await _update(
      s.copyWith(
        trackerListUrl: res.trackerListUrl,
        customTrackers: res.customTrackers,
      ),
    );
  }

  String _formatSpeedLimit(int kbps) {
    if (kbps <= 0) return _tr('不限速', 'Unlimited');
    if (kbps >= 1024 && kbps % 1024 == 0) return '${kbps ~/ 1024} MB/s';
    if (kbps >= 1024) return '${(kbps / 1024).toStringAsFixed(1)} MB/s';
    return '$kbps KB/s';
  }

  String _seedingPresetId(DownloadSettings s) {
    if (s.seedTimeMinutes == 0 && s.seedRatio == 0) return 'off';
    if (s.seedTimeMinutes <= 20 && s.seedRatio <= 0.6) return 'light';
    if (s.seedTimeMinutes <= 90 && s.seedRatio <= 1.2) return 'standard';
    return 'generous';
  }

  Future<void> _applySeedingPreset(String preset) async {
    final s = _service.settings;
    final next = switch (preset) {
      'off' => s.copyWith(seedTimeMinutes: 0, seedRatio: 0.0),
      'light' => s.copyWith(seedTimeMinutes: 15, seedRatio: 0.5),
      'standard' => s.copyWith(seedTimeMinutes: 60, seedRatio: 1.0),
      _ => s.copyWith(seedTimeMinutes: 180, seedRatio: 2.0),
    };
    await _update(next);
  }

  Future<void> _showCustomSpeedDialog({required bool isUpload}) async {
    final s = _service.settings;
    final initial = isUpload
        ? s.maxOverallUploadLimitKbps
        : s.maxOverallDownloadLimitKbps;
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _SpeedLimitDialog(
        title: isUpload
            ? _tr('自定义上传限速 (KB/s)', 'Custom Upload Limit (KB/s)')
            : _tr('自定义下载限速 (KB/s)', 'Custom Download Limit (KB/s)'),
        initialKbps: initial,
      ),
    );
    if (value == null) return;
    await _update(
      isUpload
          ? s.copyWith(maxOverallUploadLimitKbps: value)
          : s.copyWith(maxOverallDownloadLimitKbps: value),
    );
  }

  Future<void> _showSmbLibraryDialog({MediaLibraryProfile? existing}) async {
    final result =
        await showDialog<({MediaLibraryProfile profile, String password})>(
          context: context,
          builder: (_) => _SmbLibraryDialog(
            existing: existing,
            existingPassword: existing != null
                ? (_service.settings.smbPasswords[existing.id] ?? '')
                : '',
            defaultLayout: _service.settings.layout,
          ),
        );
    if (result == null) return;
    setState(() => _saving = true);
    try {
      await _service.saveSmbLibrary(
        result.profile,
        password: result.password,
        clearPassword: result.password.isEmpty && existing != null,
      );
      if (mounted) {
        _showSnack(
          _tr(
            '已保存 SMB 媒体库：${result.profile.name}',
            'Saved SMB library: ${result.profile.name}',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!DownloadCapability.isSupported) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = _service.settings;
    final layout = settings.layout;
    final engine = _service.engineStatus;

    final folderSubtitle = settings.rootPath != null
        ? (settings.isAndroidSaf
              ? '${settings.rootLabel ?? settings.rootPath} (SAF)'
              : settings.rootPath!)
        : (_service.effectiveRootDisplay.isNotEmpty
              ? '${_tr('默认', 'Default')}: ${_service.effectiveRootDisplay}'
              : _tr('使用平台默认目录', 'Platform default directory'));

    final preview = layout.previewPath(
      animeTitle: _tr('葬送的芙莉莲', 'Frieren'),
      year: 2026,
      quarter: 1,
      seasonOrdinal: 2,
      episode: 3,
      fileName: _tr(
        '[字幕组] Frieren - 03 [1080p].mkv',
        '[Sub] Frieren - 03 [1080p].mkv',
      ),
    );

    final engineHeadline = switch (engine.mode) {
      'managedLocal' when engine.available =>
        engine.version != null && engine.version!.isNotEmpty
            ? _tr(
                '本机 aria2c 已就绪 (v${engine.version})',
                'Local aria2c ready (v${engine.version})',
              )
            : _tr(
                '本机 aria2c 已就绪（按需启动）',
                'Local aria2c ready (starts on demand)',
              ),
      'remoteRpc' when engine.available => _tr(
        '远程 aria2 RPC 已连接 (v${engine.version ?? ''})',
        'Remote aria2 RPC connected (v${engine.version ?? ''})',
      ),
      'remoteRpc' => _tr('远程 aria2 RPC 未连接', 'Remote aria2 RPC disconnected'),
      _ => _tr(
        '未检测到 aria2c（直链 HTTP 仍可用，磁力需配置 aria2）',
        'aria2c not found (HTTP works; configure aria2 for magnet links)',
      ),
    };

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(_tr('下载与本地整理', 'Downloads & Organization')),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // ── Storage Location ──
          MyAppsSettingsSection(
            title: _tr(
              '保存位置（仅本机，不同步不备份）',
              'Storage Location (Device-Local Only)',
            ),
            children: [
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(_tr('下载与整理根目录', 'Download & Library Folder')),
                subtitle: Text(folderSubtitle),
                trailing: FilledButton.tonal(
                  onPressed: _saving ? null : _pickFolder,
                  child: Text(_tr('选择目录', 'Choose')),
                ),
              ),
              if (Platform.isAndroid)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Text(
                    _tr(
                      '提示：Android 推荐通过系统文件夹选择器授权 Movies/MyAnime，下载暂存仍在私有空间，完成后自动整理写入所选目录（含外挂字幕），卸载应用成品不丢失。',
                      'Tip: On Android, pick a shared folder like Movies/MyAnime via SAF. In-progress files stay in private staging and move cleanly with sidecar subtitles once complete.',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (settings.rootPath != null)
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: Text(_tr('恢复默认目录', 'Reset to default folder')),
                  onTap: _saving
                      ? null
                      : () async {
                          await _service.resetDownloadDirectory();
                          if (mounted) {
                            _showSnack(_tr('已恢复默认目录', 'Reset to default'));
                          }
                        },
                ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Multi-Library (Local + Multiple SMB) ──
          MyAppsSettingsSection(
            title: _tr(
              '多媒体库（本地 + SMB，索引随库存储）',
              'Media Libraries (Local + SMB, Portable DB)',
            ),
            children: [
              for (final lib in _service.libraries)
                ListTile(
                  leading: Icon(
                    lib.profile.kind == MediaLibraryKind.smb
                        ? Icons.dns_outlined
                        : Icons.folder_special_outlined,
                    color: lib.online
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          lib.profile.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (settings.defaultTargetLibraryId == lib.profile.id)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _tr('默认下载目标', 'Default target'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    [
                      lib.profile.displayLocation,
                      '${lib.indexDb.entries.length} ${_tr('集', 'eps')}',
                      if (!lib.online)
                        lib.statusMessage ?? _tr('离线', 'Offline')
                      else if (lib.profile.readOnly)
                        _tr('只读', 'Read-only'),
                    ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      if (action == 'default') {
                        await _service.setDefaultTargetLibrary(lib.profile.id);
                      } else if (action == 'edit') {
                        await _showSmbLibraryDialog(existing: lib.profile);
                      } else if (action == 'remove') {
                        await _service.removeLibrary(lib.profile.id);
                      }
                    },
                    itemBuilder: (_) => [
                      if (!lib.profile.readOnly &&
                          settings.defaultTargetLibraryId != lib.profile.id)
                        PopupMenuItem(
                          value: 'default',
                          child: Text(
                            _tr('设为默认下载目录', 'Set as download target'),
                          ),
                        ),
                      if (lib.profile.kind == MediaLibraryKind.smb)
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(
                            _tr('编辑 / 配置本机密码', 'Edit / Set password'),
                          ),
                        ),
                      if (lib.profile.id != 'local_default')
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(_tr('移除媒体库', 'Remove library')),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('addExtraLocalLibraryButton'),
                      onPressed: _saving ? null : _addExtraLocalLibrary,
                      icon: const Icon(
                        Icons.create_new_folder_outlined,
                        size: 18,
                      ),
                      label: Text(_tr('添加本地目录', 'Add local folder')),
                    ),
                    FilledButton.tonalIcon(
                      key: const ValueKey('addSmbLibraryButton'),
                      onPressed: _saving ? null : () => _showSmbLibraryDialog(),
                      icon: const Icon(Icons.dns_outlined, size: 18),
                      label: Text(_tr('添加 SMB / NAS', 'Add SMB / NAS')),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Organization Layout ──
          MyAppsSettingsSection(
            title: _tr('目录整理规则', 'Organization Rules'),
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.drive_file_move_outlined),
                title: Text(
                  _tr('下载完成后自动整理归类', 'Auto-organize completed downloads'),
                ),
                subtitle: Text(
                  _tr(
                    '按年份、季度、番剧名和集数整理视频与同目录字幕',
                    'Organize videos and sidecar subtitles by year, quarter, title, and episode',
                  ),
                ),
                value: settings.autoOrganize,
                onChanged: (v) => _update(settings.copyWith(autoOrganize: v)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('年份与季度格式', 'Year / Quarter Folder'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choiceChip(
                          label: '2026/Q1',
                          selected:
                              layout.quarterFormat == QuarterFormat.yearSlashQ,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                quarterFormat: QuarterFormat.yearSlashQ,
                              ),
                            ),
                          ),
                        ),
                        _choiceChip(
                          label: '2026Q1',
                          selected: layout.quarterFormat == QuarterFormat.yearQ,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                quarterFormat: QuarterFormat.yearQ,
                              ),
                            ),
                          ),
                        ),
                        _choiceChip(
                          label: '2026/01',
                          selected:
                              layout.quarterFormat ==
                              QuarterFormat.yearSlashMonth,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                quarterFormat: QuarterFormat.yearSlashMonth,
                              ),
                            ),
                          ),
                        ),
                        _choiceChip(
                          label: _tr('不按季度分目录', 'No quarter folder'),
                          selected: layout.quarterFormat == QuarterFormat.none,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                quarterFormat: QuarterFormat.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _tr('集数存放方式', 'Episode Layout'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choiceChip(
                          label: _tr(
                            '每集子目录 (E03/文件)',
                            'Per-episode folder (E03/)',
                          ),
                          selected:
                              layout.episodeLayout ==
                              EpisodeLayout.episodeFolder,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                episodeLayout: EpisodeLayout.episodeFolder,
                              ),
                            ),
                          ),
                        ),
                        _choiceChip(
                          label: _tr(
                            '平铺加集号 (E03 - 文件)',
                            'Flat prefixed (E03 - file)',
                          ),
                          selected:
                              layout.episodeLayout ==
                              EpisodeLayout.flatPrefixed,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                episodeLayout: EpisodeLayout.flatPrefixed,
                              ),
                            ),
                          ),
                        ),
                        _choiceChip(
                          label: _tr('平铺保持原名', 'Flat original name'),
                          selected:
                              layout.episodeLayout ==
                              EpisodeLayout.flatOriginal,
                          onTap: () => _update(
                            settings.copyWith(
                              layout: layout.copyWith(
                                episodeLayout: EpisodeLayout.flatOriginal,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.layers_outlined),
                title: Text(_tr('多季番剧使用季子目录', 'Separate subfolder per season')),
                subtitle: Text(
                  _tr(
                    '例如 Season 2，避免不同季度同名文件冲突',
                    'e.g. Season 2 to keep seasons distinct',
                  ),
                ),
                value: layout.includeSeasonSubfolder,
                onChanged: (v) => _update(
                  settings.copyWith(
                    layout: layout.copyWith(includeSeasonSubfolder: v),
                  ),
                ),
              ),
              // Live path preview box
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr('路径预览', 'Path preview'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview,
                        key: const ValueKey('downloadLayoutPreview'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Download Engine (aria2) ──
          MyAppsSettingsSection(
            title: _tr('下载引擎（aria2）', 'Download Engine (aria2)'),
            children: [
              ListTile(
                leading: Icon(
                  engine.available
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  color: engine.available ? scheme.primary : scheme.tertiary,
                ),
                title: Text(engineHeadline),
                subtitle: engine.detail != null ? Text(engine.detail!) : null,
                trailing: IconButton(
                  tooltip: _tr('重新检测', 'Reconnect'),
                  icon: const Icon(Icons.refresh),
                  onPressed: _saving
                      ? null
                      : () => _update(settings, reconnectEngine: true),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SegmentedButton<DownloadEngineMode>(
                  segments: [
                    ButtonSegment(
                      value: DownloadEngineMode.managedLocal,
                      icon: const Icon(Icons.computer_outlined),
                      label: Text(_tr('本机 aria2c', 'Local aria2c')),
                    ),
                    ButtonSegment(
                      value: DownloadEngineMode.remoteRpc,
                      icon: const Icon(Icons.dns_outlined),
                      label: Text(_tr('远程 aria2 RPC', 'Remote RPC')),
                    ),
                  ],
                  selected: {settings.engineMode},
                  onSelectionChanged: (sel) => _update(
                    settings.copyWith(engineMode: sel.first),
                    reconnectEngine: true,
                  ),
                ),
              ),
              if (settings.engineMode == DownloadEngineMode.managedLocal) ...[
                if (!Platform.isAndroid && !engine.available)
                  _buildDesktopAria2Guide(theme, settings),
                if (!Platform.isAndroid &&
                    (_service.hasAppPrivateAria2 || engine.available))
                  ListTile(
                    key: const ValueKey('appPrivateAria2Tile'),
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(
                      _tr(
                        '程序内部 aria2c（不改变系统环境）',
                        'App-private aria2c (isolated in MyAnime)',
                      ),
                    ),
                    subtitle: Text(
                      _service.appPrivateAria2Path ??
                          _tr(
                            '未安装（当前使用系统或自定义 aria2c）',
                            'Not installed (using system or custom aria2c)',
                          ),
                    ),
                    trailing: _service.hasAppPrivateAria2
                        ? TextButton(
                            key: const ValueKey('removeAppPrivateAria2Button'),
                            onPressed: (_saving || _service.isInstallingAria2)
                                ? null
                                : _removeAppPrivateAria2,
                            child: Text(_tr('移除', 'Remove')),
                          )
                        : FilledButton.tonal(
                            key: const ValueKey(
                              'installAppPrivateAria2TileButton',
                            ),
                            onPressed: (_saving || _service.isInstallingAria2)
                                ? null
                                : _installAppPrivateAria2,
                            child: Text(_tr('安装到程序目录', 'Install privately')),
                          ),
                  ),
                if (!Platform.isAndroid &&
                    engine.available &&
                    _service.isInstallingAria2)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: LinearProgressIndicator(
                      value: _service.aria2InstallProgress,
                    ),
                  ),
                if (!Platform.isAndroid)
                  ListTile(
                    leading: const Icon(Icons.terminal_outlined),
                    title: Text(_tr('自定义 aria2c 路径', 'Custom aria2c binary')),
                    subtitle: Text(
                      settings.customAria2Path ??
                          _tr('自动检测内置或系统 PATH', 'Auto-detect bundled or PATH'),
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        if (settings.customAria2Path != null)
                          IconButton(
                            tooltip: _tr('清除', 'Clear'),
                            icon: const Icon(Icons.clear),
                            onPressed: () => _update(
                              settings.copyWith(clearCustomAria2Path: true),
                              reconnectEngine: true,
                            ),
                          ),
                        FilledButton.tonal(
                          onPressed: _pickCustomAria2,
                          child: Text(_tr('浏览', 'Browse')),
                        ),
                      ],
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.speed_outlined),
                  title: Text(_tr('最大同时下载数', 'Max concurrent downloads')),
                  trailing: DropdownButton<int>(
                    value: settings.maxConcurrentDownloads,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final n in const [1, 2, 3, 4, 5, 6, 8])
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        _update(settings.copyWith(maxConcurrentDownloads: v));
                      }
                    },
                  ),
                ),
                // Download / Upload speed limits
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${_tr('下载限速', 'Download limit')}: ${_formatSpeedLimit(settings.maxOverallDownloadLimitKbps)}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                _showCustomSpeedDialog(isUpload: false),
                            child: Text(_tr('自定义', 'Custom')),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final kbps in const [
                            0,
                            1024,
                            5120,
                            10240,
                            20480,
                          ])
                            _choiceChip(
                              label: _formatSpeedLimit(kbps),
                              selected:
                                  settings.maxOverallDownloadLimitKbps == kbps,
                              onTap: () => _update(
                                settings.copyWith(
                                  maxOverallDownloadLimitKbps: kbps,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '${_tr('上传限速', 'Upload limit')}: ${_formatSpeedLimit(settings.maxOverallUploadLimitKbps)}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                _showCustomSpeedDialog(isUpload: true),
                            child: Text(_tr('自定义', 'Custom')),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final kbps in const [0, 256, 512, 2048, 5120])
                            _choiceChip(
                              label: _formatSpeedLimit(kbps),
                              selected:
                                  settings.maxOverallUploadLimitKbps == kbps,
                              onTap: () => _update(
                                settings.copyWith(
                                  maxOverallUploadLimitKbps: kbps,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _tr('BT 共享程度（完成后做种策略）', 'BT Sharing / Seeding Policy'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _choiceChip(
                            label: _tr(
                              '下完即整理 (0x)',
                              'Organize immediately (0x)',
                            ),
                            selected: _seedingPresetId(settings) == 'off',
                            onTap: () => _applySeedingPreset('off'),
                          ),
                          _choiceChip(
                            label: _tr(
                              '轻度共享 (0.5x / 15分)',
                              'Light (0.5x / 15m)',
                            ),
                            selected: _seedingPresetId(settings) == 'light',
                            onTap: () => _applySeedingPreset('light'),
                          ),
                          _choiceChip(
                            label: _tr(
                              '标准共享 (1.0x / 60分)',
                              'Standard (1.0x / 60m)',
                            ),
                            selected: _seedingPresetId(settings) == 'standard',
                            onTap: () => _applySeedingPreset('standard'),
                          ),
                          _choiceChip(
                            label: _tr(
                              '积极共享 (2.0x / 3时)',
                              'Generous (2.0x / 3h)',
                            ),
                            selected: _seedingPresetId(settings) == 'generous',
                            onTap: () => _applySeedingPreset('generous'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.group_work_outlined),
                  title: Text(_tr('单任务最大 BT 节点数', 'Max BT peers per task')),
                  trailing: DropdownButton<int>(
                    value: settings.btMaxPeers,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final n in const [30, 55, 100, 150])
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        _update(settings.copyWith(btMaxPeers: v));
                      }
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: Text(_tr('BT Tracker 列表', 'BT Tracker List')),
                  subtitle: Text(
                    settings.cachedTrackers.isNotEmpty
                        ? _tr(
                            '已启用 ${settings.effectiveTrackers.length} 个 Tracker（来源：GitHub ngosang/trackerslist${settings.customTrackers.isNotEmpty ? ' + 自定义' : ''}）',
                            '${settings.effectiveTrackers.length} active trackers (GitHub ngosang/trackerslist${settings.customTrackers.isNotEmpty ? ' + custom' : ''})',
                          )
                        : _tr(
                            '默认使用内置基础 Tracker，点击右侧一键从 GitHub 拉取最新公开列表',
                            'Using built-in defaults; tap update to fetch GitHub ngosang/trackerslist',
                          ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: _tr(
                          '编辑源地址与自定义 Tracker',
                          'Edit tracker source',
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: _showTrackerSettingsDialog,
                      ),
                      FilledButton.tonal(
                        key: const ValueKey('updateTrackersButton'),
                        onPressed: _updatingTrackers ? null : _refreshTrackers,
                        child: _updatingTrackers
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_tr('更新', 'Update')),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _rpcUrlCtrl,
                        decoration: InputDecoration(
                          labelText: _tr('RPC 地址', 'RPC Endpoint URL'),
                          hintText: 'http://192.168.1.10:6800/jsonrpc',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _rpcSecretCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: _tr(
                            'RPC 密钥（可选，仅存本机）',
                            'RPC Secret (optional, local only)',
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: _testingRpc
                                ? null
                                : _testAndSaveRemoteRpc,
                            icon: _testingRpc
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.link),
                            label: Text(_tr('测试并保存', 'Test & Save')),
                          ),
                          if (_rpcTestFeedback != null) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _rpcTestFeedback!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // ── Maintenance ──
          MyAppsSettingsSection(
            title: _tr('维护', 'Maintenance'),
            children: [
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: Text(
                  _tr('清理残留暂存与失效索引', 'Clean temp staging & missing entries'),
                ),
                subtitle: Text(
                  _tr(
                    '不会删除进行中的断点或已整理好的番剧视频',
                    'Preserves active/paused downloads and organized videos',
                  ),
                ),
                onTap: _runMaintenance,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

/// Self-contained dialog owning its `TextEditingController` lifecycle cleanly across exit animations.
class _SmbLibraryDialog extends StatefulWidget {
  final MediaLibraryProfile? existing;
  final String existingPassword;
  final LibraryLayoutConfig defaultLayout;

  const _SmbLibraryDialog({
    required this.existing,
    required this.existingPassword,
    required this.defaultLayout,
  });

  @override
  State<_SmbLibraryDialog> createState() => _SmbLibraryDialogState();
}

class _SmbLibraryDialogState extends State<_SmbLibraryDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _shareCtrl;
  late final TextEditingController _baseCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _domainCtrl;
  late final TextEditingController _pwdCtrl;
  late bool _readOnly;
  bool _testing = false;
  String? _feedback;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void initState() {
    super.initState();
    final smb = widget.existing?.smb;
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _hostCtrl = TextEditingController(text: smb?.host ?? '');
    _portCtrl = TextEditingController(text: '${smb?.port ?? 445}');
    _shareCtrl = TextEditingController(text: smb?.share ?? '');
    _baseCtrl = TextEditingController(text: smb?.basePath ?? '');
    _userCtrl = TextEditingController(text: smb?.username ?? '');
    _domainCtrl = TextEditingController(text: smb?.domain ?? '');
    _pwdCtrl = TextEditingController(text: widget.existingPassword);
    _readOnly = widget.existing?.readOnly ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _shareCtrl.dispose();
    _baseCtrl.dispose();
    _userCtrl.dispose();
    _domainCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  SmbSourceConfig? _buildConfig() {
    final host = _hostCtrl.text.trim();
    final share = _shareCtrl.text.trim();
    if (host.isEmpty || share.isEmpty) return null;
    return SmbSourceConfig(
      host: host,
      port: (int.tryParse(_portCtrl.text.trim()) ?? 445).clamp(1, 65535),
      share: share,
      basePath: _baseCtrl.text.trim(),
      username: _userCtrl.text.trim().isEmpty ? null : _userCtrl.text.trim(),
      domain: _domainCtrl.text.trim().isEmpty ? null : _domainCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? _tr('添加 SMB / NAS 媒体库', 'Add SMB / NAS Library')
            : _tr('编辑 SMB / NAS 媒体库', 'Edit SMB / NAS Library'),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _tr(
                  '服务器地址、共享名、路径与用户名会随 WebDAV 同步；密码与媒体库索引 (.myanime_index.db) 仅保留在本地/媒体库内，不上传 WebDAV。',
                  'Host, share, subfolder and username sync via WebDAV; passwords stay device-local and SQLite index DBs (.myanime_index.db) live with each library.',
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: _tr('显示名称', 'Display name'),
                  hintText: _tr('例如：客厅 NAS', 'e.g. Living Room NAS'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _hostCtrl,
                      decoration: InputDecoration(
                        labelText: _tr('主机 / IP', 'Host / IP'),
                        hintText: '192.168.1.10',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _tr('端口', 'Port'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _shareCtrl,
                decoration: InputDecoration(
                  labelText: _tr('共享名 (Share)', 'Share name'),
                  hintText: 'Anime',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _baseCtrl,
                decoration: InputDecoration(
                  labelText: _tr('子目录（可选）', 'Subfolder (optional)'),
                  hintText: 'Bangumi',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _userCtrl,
                      decoration: InputDecoration(
                        labelText: _tr('用户名（可选）', 'Username (optional)'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _domainCtrl,
                      decoration: InputDecoration(
                        labelText: _tr('域（可选）', 'Domain (optional)'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _pwdCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: _tr('密码（仅存本机，不同步）', 'Password (local only)'),
                  border: const OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _readOnly,
                title: Text(_tr('只读归档库（不写入也不移动文件）', 'Read-only library')),
                onChanged: (v) => setState(() => _readOnly = v),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _testing
                        ? null
                        : () async {
                            final cfg = _buildConfig();
                            if (cfg == null) {
                              setState(
                                () => _feedback = _tr(
                                  '请先填写主机和共享名',
                                  'Enter host and share first',
                                ),
                              );
                              return;
                            }
                            setState(() {
                              _testing = true;
                              _feedback = null;
                            });
                            try {
                              final msg = await SmbConnector.testConnection(
                                cfg,
                                password: _pwdCtrl.text,
                              );
                              if (mounted) setState(() => _feedback = msg);
                            } catch (e) {
                              if (mounted) setState(() => _feedback = '$e');
                            } finally {
                              if (mounted) setState(() => _testing = false);
                            }
                          },
                    icon: _testing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering, size: 18),
                    label: Text(_tr('测试连接', 'Test')),
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _feedback!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_tr('取消', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            final cfg = _buildConfig();
            if (cfg == null) return;
            final displayName = _nameCtrl.text.trim();
            final profile = MediaLibraryProfile(
              id:
                  widget.existing?.id ??
                  'smb_${const Uuid().v4().substring(0, 8)}',
              name: displayName.isNotEmpty
                  ? displayName
                  : '${cfg.host}/${cfg.share}',
              kind: MediaLibraryKind.smb,
              smb: cfg,
              layout: widget.existing?.layout ?? widget.defaultLayout,
              readOnly: _readOnly,
              enabled: widget.existing?.enabled ?? true,
              updatedAt: DateTime.now().toUtc(),
            );
            Navigator.of(
              context,
            ).pop((profile: profile, password: _pwdCtrl.text));
          },
          child: Text(_tr('保存', 'Save')),
        ),
      ],
    );
  }
}

/// Self-contained dialog for configuring the open-source tracker list URL and extra custom trackers.
class _TrackerSettingsDialog extends StatefulWidget {
  final String initialUrl;
  final List<String> initialCustomTrackers;

  const _TrackerSettingsDialog({
    required this.initialUrl,
    required this.initialCustomTrackers,
  });

  @override
  State<_TrackerSettingsDialog> createState() => _TrackerSettingsDialogState();
}

class _TrackerSettingsDialogState extends State<_TrackerSettingsDialog> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _customCtrl;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.initialUrl);
    _customCtrl = TextEditingController(
      text: widget.initialCustomTrackers.join('\n'),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_tr('BT Tracker 源设置', 'BT Tracker Settings')),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _urlCtrl,
                decoration: InputDecoration(
                  labelText: _tr('订阅源 URL', 'Tracker list URL'),
                  hintText: defaultAria2TrackerListUrl,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    label: const Text('ngosang best'),
                    onPressed: () => _urlCtrl.text = defaultAria2TrackerListUrl,
                  ),
                  ActionChip(
                    label: const Text('ngosang all'),
                    onPressed: () => _urlCtrl.text =
                        'https://raw.githubusercontent.com/ngosang/trackerslist/master/trackers_all.txt',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _customCtrl,
                minLines: 3,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: _tr(
                    '自定义附加 Tracker（每行一个）',
                    'Extra custom trackers (one per line)',
                  ),
                  hintText: 'udp://tracker.example.org:1337/announce',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_tr('取消', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            final url = _urlCtrl.text.trim().isEmpty
                ? defaultAria2TrackerListUrl
                : _urlCtrl.text.trim();
            final custom = MyAnimeDownloadService.parseTrackerListText(
              _customCtrl.text,
            );
            Navigator.of(
              context,
            ).pop((trackerListUrl: url, customTrackers: custom));
          },
          child: Text(_tr('保存', 'Save')),
        ),
      ],
    );
  }
}

/// Self-contained dialog for entering a custom KB/s speed limit (`0` = unlimited).
class _SpeedLimitDialog extends StatefulWidget {
  final String title;
  final int initialKbps;

  const _SpeedLimitDialog({required this.title, required this.initialKbps});

  @override
  State<_SpeedLimitDialog> createState() => _SpeedLimitDialogState();
}

class _SpeedLimitDialogState extends State<_SpeedLimitDialog> {
  late final TextEditingController _ctrl;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.initialKbps > 0 ? '${widget.initialKbps}' : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(
          hintText: _tr('0 或留空表示不限速', '0 or empty = unlimited'),
          suffixText: 'KB/s',
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_tr('取消', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(_ctrl.text.trim()) ?? 0;
            Navigator.of(context).pop(parsed.clamp(0, 1048576));
          },
          child: Text(_tr('确定', 'Apply')),
        ),
      ],
    );
  }
}
