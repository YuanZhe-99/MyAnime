import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

import '../../anime/models/anime.dart';
import '../../anime/services/anime_storage.dart';
import '../services/download_capability.dart';
import '../services/download_service.dart';
import '../utils/media_display_label.dart';
import '../widgets/library_transfer_tray.dart';
import 'download_settings_page.dart';
import 'media_library_page.dart';

/// Dedicated download-queue sub-page under Management (`/downloads`).
class DownloadTasksPage extends StatefulWidget {
  final List<Anime>? animesOverride;

  /// Purpose: Open the active and historical download-task queue sub-page.
  /// Inputs: Optional test `animesOverride` for the manual-add anime picker.
  /// Returns: `DownloadTasksPage`.
  /// Side effects: None until mounted.
  /// Notes: Hidden on `store` builds and iOS; AppBar links directly to Media Library and Download Settings.
  const DownloadTasksPage({super.key, this.animesOverride});

  @override
  State<DownloadTasksPage> createState() => _DownloadTasksPageState();
}

class _DownloadTasksPageState extends State<DownloadTasksPage> {
  final _service = MyAnimeDownloadService.instance;
  bool _transferTrayExpanded = true;

  bool get _zh => Localizations.localeOf(context).languageCode == 'zh';

  String _tr(String zh, String en) => _zh ? zh : en;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    if (DownloadCapability.isSupported) {
      unawaited(_service.ensureInitialized());
    }
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    super.dispose();
  }

  Future<void> _showAddManualDialog() async {
    List<Anime> animes = const [];
    try {
      animes = widget.animesOverride ?? (await AnimeStorage.load()).animes;
    } catch (_) {}
    if (!mounted) return;

    final result =
        await showDialog<
          ({String uri, String? title, Anime? anime, int? episode})
        >(
          context: context,
          builder: (_) => _AddManualDownloadDialog(animes: animes),
        );
    if (result == null || result.uri.isEmpty) return;

    try {
      await _service.enqueueManualUri(
        uri: result.uri,
        title: result.title,
        anime: result.anime,
        episode: result.episode,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(_tr('添加任务失败：$e', 'Failed to add task: $e'))),
          );
      }
    }
  }

  Future<void> _clearCompletedTasks() async {
    final cleared = await _service.clearCompletedTasks();
    if (!mounted || cleared <= 0) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              '已清除 $cleared 条已完成任务（媒体文件已保留）',
              'Cleared $cleared completed task(s) (media files kept)',
            ),
          ),
        ),
      );
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    if (!DownloadCapability.isSupported) {
      return Scaffold(
        appBar: AppBar(title: Text(_tr('下载任务', 'Downloads'))),
        body: Center(
          child: Text(
            _tr(
              '当前平台或构建版本不支持下载功能',
              'Downloads are not available on this build',
            ),
          ),
        ),
      );
    }

    final state = _service.state;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final activeTransferSpeed = state.tasks
        .where((t) => t.status == DownloadTaskStatus.organizing)
        .fold<int>(0, (sum, t) => sum + t.transferSpeedBytes);
    final showSpeedBanner =
        state.globalDownloadSpeedBytes > 0 || activeTransferSpeed > 0;
    final completedCount = state.tasks
        .where((t) => t.status == DownloadTaskStatus.completed)
        .length;
    final transfers = _service.libraryTransfers;
    final activeCount =
        state.activeTaskCount + _service.activeLibraryTransferCount;
    final transferTray = transfers.isEmpty
        ? null
        : LibraryTransferTray(
            transfers: transfers,
            expanded: _transferTrayExpanded,
            onToggleExpanded: () =>
                setState(() => _transferTrayExpanded = !_transferTrayExpanded),
            onCancel: _service.cancelLibraryTransfer,
            onRetry: _service.retryLibraryTransfer,
            onDismiss: _service.dismissLibraryTransfer,
            onClearFinished: _service.clearFinishedLibraryTransfers,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          activeCount > 0
              ? '${_tr('下载任务', 'Downloads')} ($activeCount)'
              : _tr('下载任务', 'Downloads'),
        ),
        actions: [
          IconButton(
            tooltip: _tr('新建下载任务', 'Add magnet / URL'),
            icon: const Icon(Icons.add),
            onPressed: _showAddManualDialog,
          ),
          IconButton(
            key: const ValueKey('tasksToLibraryButton'),
            tooltip: _tr('媒体库与整理', 'Media library'),
            icon: const Icon(Icons.perm_media_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    MediaLibraryPage(animesOverride: widget.animesOverride),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('tasksToSettingsButton'),
            tooltip: _tr('下载与媒体库设置', 'Download settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const DownloadSettingsPage(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          ?transferTray,
          Expanded(
            child: state.tasks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.download_outlined,
                            size: 48,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _tr('还没有下载任务', 'No download tasks yet'),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _tr(
                              '可在番剧观看页一键下载资源，或点击右上角 + 添加磁力/直链',
                              'Start downloads from any anime Watch page or tap + to add a magnet or URL',
                            ),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.tonalIcon(
                            onPressed: _showAddManualDialog,
                            icon: const Icon(Icons.add),
                            label: Text(_tr('新建下载任务', 'Add magnet / URL')),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
              children: [
                if (completedCount > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _tr(
                              '已完成 $completedCount 项（清理列表不删文件）',
                              '$completedCount completed (list only, keeps files)',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          key: const ValueKey('clearCompletedTasksButton'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: _clearCompletedTasks,
                          icon: const Icon(
                            Icons.cleaning_services_outlined,
                            size: 16,
                          ),
                          label: Text(_tr('清除已完成', 'Clear completed')),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    itemCount: state.tasks.length + (showSpeedBanner ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (showSpeedBanner && index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            elevation: 0,
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.45,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    state.globalDownloadSpeedBytes > 0
                                        ? Icons.downloading
                                        : Icons.drive_file_move_outlined,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  if (state.globalDownloadSpeedBytes > 0)
                                    Text(
                                      '↓ ${_formatBytes(state.globalDownloadSpeedBytes)}/s',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  if (state.globalUploadSpeedBytes > 0) ...[
                                    const SizedBox(width: 14),
                                    Text(
                                      '↑ ${_formatBytes(state.globalUploadSpeedBytes)}/s',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                  if (activeTransferSpeed > 0) ...[
                                    if (state.globalDownloadSpeedBytes > 0 ||
                                        state.globalUploadSpeedBytes > 0)
                                      const SizedBox(width: 14),
                                    Text(
                                      '${_tr('传输', 'Transfer')} ${_formatBytes(activeTransferSpeed)}/s',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      final task =
                          state.tasks[index - (showSpeedBanner ? 1 : 0)];
                      return _buildTaskCard(task);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(DownloadTask task) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final display = formatDownloadTaskDisplay(task, zh: _zh);
    final hasNamedTarget =
        task.targetLibraryName != null &&
        task.targetLibraryName!.isNotEmpty &&
        task.targetLibraryId != 'local_default';
    final statusLabel = switch (task.status) {
      DownloadTaskStatus.queued => _tr('等待中', 'Queued'),
      DownloadTaskStatus.downloading => _tr('下载中', 'Downloading'),
      DownloadTaskStatus.paused => _tr('已暂停', 'Paused'),
      DownloadTaskStatus.organizing =>
        hasNamedTarget
            ? _tr(
                '传至 ${task.targetLibraryName}…',
                'Uploading to ${task.targetLibraryName}…',
              )
            : _tr('正在整理…', 'Organizing…'),
      DownloadTaskStatus.completed => _tr('已完成', 'Completed'),
      DownloadTaskStatus.failed => _tr('失败', 'Failed'),
      DownloadTaskStatus.canceled => _tr('已取消', 'Canceled'),
    };
    final entry = task.status == DownloadTaskStatus.completed
        ? _service
              .allLibraryEntries()
              .where((e) => e.taskId == task.id)
              .firstOrNull
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        display.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (display.fileName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          display.fileName!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: task.status == DownloadTaskStatus.failed
                        ? scheme.errorContainer
                        : task.status == DownloadTaskStatus.completed
                        ? scheme.secondaryContainer
                        : task.status == DownloadTaskStatus.organizing
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: task.status == DownloadTaskStatus.failed
                          ? scheme.onErrorContainer
                          : task.status == DownloadTaskStatus.organizing
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (task.isActive || task.status == DownloadTaskStatus.paused) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                key: ValueKey('taskProgress-${task.id}'),
                value: task.progress,
              ),
              const SizedBox(height: 6),
              if (task.status == DownloadTaskStatus.organizing)
                Text(
                  [
                    if (hasNamedTarget)
                      _tr(
                        '正在传至 ${task.targetLibraryName}',
                        'Transferring to ${task.targetLibraryName}',
                      )
                    else
                      _tr('正在整理并归档到媒体库', 'Organizing into library'),
                    if (task.transferTotalBytes > 0)
                      '${_formatBytes(task.transferCompletedBytes)} / ${_formatBytes(task.transferTotalBytes)}',
                    if (task.progress != null)
                      '${(task.progress! * 100).round()}%',
                    if (task.transferSpeedBytes > 0)
                      '${_formatBytes(task.transferSpeedBytes)}/s',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                  ),
                )
              else
                Text(
                  [
                    if (task.totalBytes > 0)
                      '${_formatBytes(task.completedBytes)} / ${_formatBytes(task.totalBytes)}'
                    else if (task.completedBytes > 0)
                      _formatBytes(task.completedBytes),
                    if (task.downloadSpeedBytes > 0)
                      '${_formatBytes(task.downloadSpeedBytes)}/s',
                    if (task.peers > 0) '${task.peers} peers',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
            if (task.error != null && task.error!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                task.error!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            if (task.outputs.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                [
                  if (hasNamedTarget) '[${task.targetLibraryName}] ',
                  task.outputs.first.relativePath,
                ].join(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFamily: 'monospace',
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (task.status == DownloadTaskStatus.downloading ||
                    task.status == DownloadTaskStatus.queued)
                  TextButton.icon(
                    onPressed: () => _service.pause(task.id),
                    icon: const Icon(Icons.pause, size: 18),
                    label: Text(_tr('暂停', 'Pause')),
                  ),
                if (task.status == DownloadTaskStatus.paused ||
                    task.status == DownloadTaskStatus.failed)
                  TextButton.icon(
                    onPressed: () => _service.resume(task.id),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: Text(
                      task.status == DownloadTaskStatus.failed
                          ? _tr('重试', 'Retry')
                          : _tr('继续', 'Resume'),
                    ),
                  ),
                if (!task.isTerminal &&
                    task.status != DownloadTaskStatus.organizing)
                  TextButton.icon(
                    onPressed: () => _service.cancel(task.id),
                    icon: const Icon(Icons.close, size: 18),
                    label: Text(_tr('取消', 'Cancel')),
                  ),
                if (entry != null)
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        _service.openLocalEntryInPlayer(context, entry: entry),
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: Text(_tr('播放', 'Play')),
                  ),
                if (task.isTerminal)
                  IconButton(
                    tooltip: _tr('移除记录', 'Remove'),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _service.removeTask(task.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Self-contained dialog for manually enqueueing a magnet or HTTP(S) download task.
class _AddManualDownloadDialog extends StatefulWidget {
  final List<Anime> animes;

  const _AddManualDownloadDialog({required this.animes});

  @override
  State<_AddManualDownloadDialog> createState() =>
      _AddManualDownloadDialogState();
}

class _AddManualDownloadDialogState extends State<_AddManualDownloadDialog> {
  final _uriCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _epCtrl = TextEditingController();
  Anime? _selectedAnime;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void dispose() {
    _uriCtrl.dispose();
    _titleCtrl.dispose();
    _epCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_tr('新建下载任务', 'New Download Task')),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _uriCtrl,
                minLines: 2,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _tr('磁力链接或直链 URL', 'Magnet URI or HTTP(S) URL'),
                  hintText: 'magnet:?xt=urn:btih:...',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: _tr('任务标题（可选）', 'Task title (optional)'),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (widget.animes.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedAnime?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _tr(
                      '归类到番剧（可选）',
                      'Organize under anime (optional)',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final a in widget.animes)
                      DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          a.displayTitle,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() {
                    _selectedAnime = widget.animes
                        .where((a) => a.id == id)
                        .firstOrNull;
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _epCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _tr(
                      '集数（可选，多集包留空自动识别）',
                      'Episode (optional; leave blank for batch)',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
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
            final uri = _uriCtrl.text.trim();
            if (uri.isEmpty) return;
            final title = _titleCtrl.text.trim();
            Navigator.of(context).pop((
              uri: uri,
              title: title.isEmpty ? null : title,
              anime: _selectedAnime,
              episode: int.tryParse(_epCtrl.text.trim()),
            ));
          },
          child: Text(_tr('开始下载', 'Start')),
        ),
      ],
    );
  }
}
