import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

import '../../../shared/utils/playback_time.dart';
import '../../anime/models/anime.dart';
import '../../anime/models/playback_progress.dart';
import '../../anime/services/anime_storage.dart';
import '../../anime/services/playback_progress_store.dart';
import '../models/library_transfer_task.dart';
import '../services/android_saf_filesystem.dart';
import '../services/download_capability.dart';
import '../services/download_config.dart';
import '../services/download_service.dart';
import '../utils/media_display_label.dart';
import 'download_settings_page.dart';
import 'download_tasks_page.dart';

/// Purpose: Reorder visible anime group keys inside a full persisted custom order without losing keys from filtered-out libraries.
/// Inputs: Persisted `fullOrder`, currently visible ordered `visibleKeys`, and `ReorderableListView.onReorderItem` indices (`oldIndex`, `newIndex`).
/// Returns: Updated full ordered key list.
/// Side effects: None.
/// Notes: Expects `newIndex` already adjusted for item removal at `oldIndex` (`0 <= newIndex < visibleKeys.length`), matching Flutter's `onReorderItem` callback.
List<String> reorderCustomLibraryKeys({
  required List<String> fullOrder,
  required List<String> visibleKeys,
  required int oldIndex,
  required int newIndex,
}) {
  if (oldIndex < 0 ||
      oldIndex >= visibleKeys.length ||
      newIndex < 0 ||
      newIndex >= visibleKeys.length ||
      newIndex == oldIndex) {
    return List<String>.of(fullOrder);
  }

  final merged = <String>[];
  final seen = <String>{};
  for (final k in fullOrder) {
    if (k.isNotEmpty && seen.add(k)) merged.add(k);
  }
  for (final k in visibleKeys) {
    if (k.isNotEmpty && seen.add(k)) merged.add(k);
  }

  final reorderedVisible = List<String>.of(visibleKeys);
  final moved = reorderedVisible.removeAt(oldIndex);
  reorderedVisible.insert(newIndex, moved);

  final visibleSet = visibleKeys.toSet();
  var nextVisibleIdx = 0;
  for (var i = 0; i < merged.length; i++) {
    if (visibleSet.contains(merged[i])) {
      merged[i] = reorderedVisible[nextVisibleIdx++];
    }
  }
  return merged;
}

/// Dedicated Multi-Library Browser and Incremental Scan & Organize sub-page under Management (`/media-library`).
class MediaLibraryPage extends StatefulWidget {
  final int initialTab;
  final List<Anime>? animesOverride;

  /// Purpose: Open the multi-library browser and incremental auto-organize sub-page.
  /// Inputs: Optional `initialTab` (`0` Library, `1` Organize) and test `animesOverride`.
  /// Returns: `MediaLibraryPage`.
  /// Side effects: None until mounted.
  /// Notes: Hidden on `store` builds and iOS; AppBar links directly to Downloads Queue and Download Settings.
  const MediaLibraryPage({super.key, this.initialTab = 0, this.animesOverride});

  @override
  State<MediaLibraryPage> createState() => _MediaLibraryPageState();
}

class _MediaLibraryPageState extends State<MediaLibraryPage>
    with SingleTickerProviderStateMixin {
  final _service = MyAnimeDownloadService.instance;
  late final TabController _tabs;

  String? _libraryFilterId;
  bool _refreshingIndexes = false;
  bool _transferTrayExpanded = true;
  final Set<String> _expandedGroupKeys = {};
  Map<String, Anime> _animesById = const {};
  PlaybackProgressData _playbackProgress = PlaybackProgressData();
  StreamSubscription<void>? _progressSub;
  String _selectedScanLibraryId = 'local_default';
  bool _scanning = false;
  bool _applyingOrganize = false;
  Directory? _scanExternalDir;
  int _lastSkippedUnchanged = 0;
  int _lastRemovedMissing = 0;
  List<AnimeMatchCandidate> _catalog = const [];
  List<OrganizedMatchProposal> _proposals = const [];
  final Set<String> _selectedSources = {};

  bool get _zh => Localizations.localeOf(context).languageCode == 'zh';

  String _tr(String zh, String en) => _zh ? zh : en;

  @override
  void initState() {
    super.initState();
    if (widget.animesOverride != null) {
      _animesById = {for (final a in widget.animesOverride!) a.id: a};
    }
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _service.addListener(_onServiceChanged);
    _progressSub = PlaybackProgressStore.onChanged.listen((_) {
      unawaited(_reloadPlaybackProgress());
    });
    unawaited(_init());
  }

  Future<void> _init() async {
    if (!DownloadCapability.isSupported) return;
    await _service.ensureInitialized();
    unawaited(_reloadPlaybackProgress());
    if (widget.animesOverride == null) {
      unawaited(_loadAnimes());
    }
    if (!mounted) return;
    setState(() {});
    if (widget.initialTab == 1) {
      unawaited(_runScan());
    }
  }

  Future<void> _loadAnimes() async {
    try {
      final loaded = (await AnimeStorage.load()).animes;
      if (!mounted) return;
      setState(() {
        _animesById = {for (final a in loaded) a.id: a};
      });
    } catch (_) {}
  }

  Future<void> _reloadPlaybackProgress() async {
    try {
      final data = await PlaybackProgressStore.load();
      if (!mounted) return;
      setState(() => _playbackProgress = data);
    } catch (_) {}
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    unawaited(_progressSub?.cancel());
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _refreshPortableIndexes() async {
    setState(() => _refreshingIndexes = true);
    try {
      final count = await _service.refreshPortableIndexes();
      if (!mounted) return;
      _showSnack(
        _tr('已从 $count 个媒体库刷新索引', 'Refreshed index DB from $count libraries'),
      );
    } finally {
      if (mounted) setState(() => _refreshingIndexes = false);
    }
  }

  Future<void> _runScan({
    Directory? externalDir,
    bool fullRescan = false,
  }) async {
    setState(() {
      _scanning = true;
      _scanExternalDir = externalDir;
    });
    try {
      List<OrganizedMatchProposal> props;
      List<AnimeMatchCandidate> cat;
      var skipped = 0;
      var removed = 0;

      if (externalDir != null) {
        final res = await _service.scanForLocalMedia(
          externalDirectory: externalDir,
          animesOverride: widget.animesOverride,
        );
        props = res.proposals;
        cat = res.catalog;
      } else {
        final res = await _service.scanLibraryIncremental(
          _selectedScanLibraryId,
          fullRescan: fullRescan,
          animesOverride: widget.animesOverride,
        );
        props = res.report.proposals;
        cat = res.catalog;
        skipped = res.report.skippedUnchangedCount;
        removed = res.report.removedMissingCount;
      }
      if (!mounted) return;
      _catalog = cat;
      _proposals = props;
      _lastSkippedUnchanged = skipped;
      _lastRemovedMissing = removed;
      _selectedSources
        ..clear()
        ..addAll(
          props
              .where(
                (p) =>
                    p.confidence == MatchConfidence.high && !p.alreadyIndexed,
              )
              .map((p) => p.sourceRelativePath),
        );
      setState(() {});
    } catch (e) {
      if (mounted) _showSnack(_tr('扫描失败：$e', 'Scan failed: $e'));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pickExternalScanFolder() async {
    final picked = await FilePicker.platform.getDirectoryPath();
    if (picked == null || picked.trim().isEmpty) return;
    await _runScan(externalDir: Directory(picked.trim()));
  }

  Future<void> _applySelected({required bool moveFiles}) async {
    final chosen = _proposals
        .where(
          (p) =>
              _selectedSources.contains(p.sourceRelativePath) &&
              p.animeId != null,
        )
        .toList();
    if (chosen.isEmpty) return;

    setState(() => _applyingOrganize = true);
    try {
      final created = _scanExternalDir != null
          ? await _service.applyOrganizeProposals(
              proposals: chosen,
              catalog: _catalog,
              moveFiles: moveFiles,
              externalDirectory: _scanExternalDir,
            )
          : await _service.applyLibraryProposals(
              libraryId: _selectedScanLibraryId,
              proposals: chosen,
              catalog: _catalog,
              moveFiles: moveFiles,
            );
      if (!mounted) return;
      _showSnack(
        moveFiles
            ? _tr(
                '已整理并归入 ${created.length} 个剧集',
                'Organized ${created.length} episodes',
              )
            : _tr(
                '已就地关联 ${created.length} 个剧集',
                'Linked ${created.length} episodes',
              ),
      );
      await _runScan(externalDir: _scanExternalDir);
    } catch (e) {
      if (mounted) _showSnack(_tr('整理失败：$e', 'Organize failed: $e'));
    } finally {
      if (mounted) setState(() => _applyingOrganize = false);
    }
  }

  Future<void> _editProposal(int index) async {
    final prop = _proposals[index];
    final result =
        await showDialog<({String animeId, int? episode, bool isExtra})>(
          context: context,
          builder: (_) =>
              _EditProposalDialog(proposal: prop, catalog: _catalog),
        );
    if (result == null) return;

    final candidate = _catalog.firstWhere((c) => c.animeId == result.animeId);
    final updated = prop.withOverride(
      candidate: candidate,
      episode: result.episode,
      clearEpisode: result.isExtra || result.episode == null,
      isExtra: result.isExtra,
      layout: _service.settings.layout,
    );
    setState(() {
      final list = List<OrganizedMatchProposal>.of(_proposals);
      list[index] = updated;
      _proposals = list;
      _selectedSources.add(updated.sourceRelativePath);
    });
  }

  Future<void> _exportEntry(LocalLibraryEntry entry) async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null || dir.trim().isEmpty || !mounted) return;
    final zh = _zh;
    final nativeId = 'exp_${DateTime.now().microsecondsSinceEpoch}';
    var canceled = false;
    final prog = ValueNotifier<({int done, int total, int speed})>((
      done: 0,
      total: entry.media.sizeBytes,
      speed: 0,
    ));
    final sw = Stopwatch()..start();
    var lastMs = 0;
    var lastBytes = 0;
    var dialogClosed = false;

    final dlgFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(_tr('正在导出副本', 'Exporting copy')),
          content: ValueListenableBuilder<({int done, int total, int speed})>(
            valueListenable: prog,
            builder: (_, snap, _) {
              final frac = snap.total > 0
                  ? (snap.done / snap.total).clamp(0.0, 1.0)
                  : null;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    entry.media.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(dlgCtx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: frac),
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (snap.total > 0)
                        '${_formatBytes(snap.done)} / ${_formatBytes(snap.total)}'
                      else if (snap.done > 0)
                        _formatBytes(snap.done),
                      if (frac != null) '${(frac * 100).round()}%',
                      if (snap.speed > 0) '${_formatBytes(snap.speed)}/s',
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

    Object? failure;
    try {
      await _service.exportLibraryEntry(
        entry.id,
        dir.trim(),
        entry: entry,
        transferId: nativeId,
        onProgress: (done, total) {
          if (canceled) throw const TransferCanceledException();
          final nowMs = sw.elapsedMilliseconds;
          var speed = prog.value.speed;
          if (nowMs - lastMs >= 250) {
            final delta = done - lastBytes;
            if (delta >= 0) {
              speed = ((delta * 1000) / (nowMs - lastMs)).round();
            }
            lastMs = nowMs;
            lastBytes = done;
          }
          prog.value = (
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
      if (!dialogClosed && mounted) {
        dialogClosed = true;
        Navigator.of(context, rootNavigator: false).pop();
      }
      await dlgFuture.catchError((_) {});
      prog.dispose();
    }

    if (!mounted) return;
    if (canceled) {
      _showSnack(_tr('已取消导出', 'Export canceled'));
    } else if (failure != null) {
      _showSnack(_tr('导出失败：$failure', 'Export failed: $failure'));
    } else {
      _showSnack(_tr('已导出到 $dir', 'Exported to $dir'));
    }
  }

  Future<void> _showCopyToLibraryDialog({
    required List<LocalLibraryEntry> entries,
    required String title,
  }) async {
    if (entries.isEmpty) return;
    final sourceLibIds = {for (final e in entries) e.libraryId};
    final singleSourceId = sourceLibIds.length == 1 ? sourceLibIds.single : null;
    final targets = _service.writableTargetLibraries(
      excludeLibraryId: singleSourceId,
    );
    if (targets.isEmpty) {
      _showSnack(
        _tr(
          '没有其他可用的可写媒体库，请先在下载设置中添加并连接 SMB 或其他目录',
          'No other online writable library is available. Configure one in Download Settings first.',
        ),
      );
      return;
    }

    final allCanDeleteSource = entries.every((e) {
      final srcLib = _service.hub?.libraryById(e.libraryId);
      return e.managedCopy && srcLib != null && !srcLib.profile.readOnly;
    });

    final result = await showDialog<({String targetId, bool deleteSource})>(
      context: context,
      builder: (_) => _CopyToLibraryDialog(
        title: title,
        itemCount: entries.length,
        targets: targets,
        canDeleteSource: allCanDeleteSource,
      ),
    );
    if (result == null || !mounted) return;

    final eligible = entries
        .where((e) => e.libraryId != result.targetId)
        .toList();
    if (eligible.isEmpty) return;

    try {
      setState(() => _transferTrayExpanded = true);
      if (eligible.length == 1) {
        await _service.enqueueLibraryTransfer(
          entry: eligible.single,
          targetLibraryId: result.targetId,
          deleteSourceAfterCopy: result.deleteSource,
        );
      } else {
        await _service.enqueueLibraryTransferBatch(
          entries: eligible,
          targetLibraryId: result.targetId,
          deleteSourceAfterCopy: result.deleteSource,
        );
      }
      if (!mounted) return;
      final targetName =
          targets
              .where((t) => t.profile.id == result.targetId)
              .firstOrNull
              ?.profile
              .name ??
          result.targetId;
      _showSnack(
        result.deleteSource
            ? _tr(
                '已加入后台移动队列（${eligible.length} 项 → $targetName）',
                'Queued ${eligible.length} item(s) to move to $targetName in background',
              )
            : _tr(
                '已加入后台复制队列（${eligible.length} 项 → $targetName）',
                'Queued ${eligible.length} item(s) to copy to $targetName in background',
              ),
      );
    } catch (e) {
      if (mounted) {
        _showSnack(_tr('无法开始复制：$e', 'Could not start transfer: $e'));
      }
    }
  }

  Future<void> _confirmDeleteEntry(LocalLibraryEntry entry) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr('移除媒体剧集', 'Remove Episode')),
        content: Text(
          entry.managedCopy
              ? _tr(
                  '选择仅从索引取消关联，或同时删除视频和外挂字幕文件？\n\n${entry.media.fileName}',
                  'Unlink from library index only, or delete the managed video and sidecar subtitles?\n\n${entry.media.fileName}',
                )
              : _tr(
                  '此文件是就地关联的外部副本。建议仅取消关联，以免误删原文件。\n\n${entry.media.fileName}',
                  'This entry is linked in place. Unlinking removes it from the index without touching your file.\n\n${entry.media.fileName}',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(_tr('取消', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('unlink'),
            child: Text(_tr('仅取消关联', 'Unlink only')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop('delete'),
            child: Text(_tr('删除文件', 'Delete files')),
          ),
        ],
      ),
    );
    if (choice == null) return;
    await _service.deleteLibraryEntry(
      entry.id,
      entry: entry,
      deleteFiles: choice == 'delete',
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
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
        appBar: AppBar(title: Text(_tr('媒体库', 'Media Library'))),
        body: Center(
          child: Text(
            _tr(
              '当前平台或构建版本不支持媒体库功能',
              'Media library is not available on this build',
            ),
          ),
        ),
      );
    }

    final allLibEntries = _service.allLibraryEntries();
    final activeDownloads = _service.state.activeTaskCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(_tr('媒体库与整理', 'Media Library')),
        actions: [
          IconButton(
            key: const ValueKey('libraryToTasksButton'),
            tooltip: _tr('下载任务', 'Download tasks'),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    DownloadTasksPage(animesOverride: widget.animesOverride),
              ),
            ),
            icon: Badge(
              isLabelVisible: activeDownloads > 0,
              label: Text('$activeDownloads'),
              child: const Icon(Icons.download_outlined),
            ),
          ),
          IconButton(
            key: const ValueKey('libraryToSettingsButton'),
            tooltip: _tr('下载与媒体库设置', 'Download & library settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const DownloadSettingsPage(),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(
              text: allLibEntries.isNotEmpty
                  ? '${_tr('媒体库', 'Library')} (${allLibEntries.length})'
                  : _tr('媒体库', 'Library'),
            ),
            Tab(text: _tr('扫描整理', 'Organize')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_buildLibraryTab(), _buildScanTab()],
      ),
    );
  }

  Widget _buildLibraryTab() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final libs = _service.libraries;
    final visibleEntries = _service.allLibraryEntries(
      libraryId: _libraryFilterId,
    );
    final sortMode = _service.settings.librarySortMode;
    final customOrder = _service.settings.libraryCustomOrder;
    final isCustomSort = sortMode == MediaLibrarySortMode.custom;

    final grouped = <String, List<LocalLibraryEntry>>{};
    for (final entry in visibleEntries) {
      final key = (entry.animeId != null && entry.animeId!.isNotEmpty)
          ? 'id:${entry.animeId}'
          : (entry.animeTitle.isNotEmpty
                ? 'title:${entry.animeTitle}'
                : 'unassigned');
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    final groups = grouped.entries.map((e) {
      final first = e.value.first;
      final anime = first.animeId != null ? _animesById[first.animeId!] : null;
      final baseTitle = first.animeTitle.isNotEmpty
          ? first.animeTitle
          : (anime?.displayTitle ?? _tr('未归类', 'Unassigned'));
      final heading = formatLibraryGroupTitle(
        animeTitle: baseTitle,
        anime: anime,
        zh: _zh,
      );
      var latestAdded = e.value.first.addedAt;
      for (final item in e.value) {
        if (item.addedAt.isAfter(latestAdded)) latestAdded = item.addedAt;
      }
      return (
        key: e.key,
        title: heading,
        anime: anime,
        entries: e.value,
        latestAdded: latestAdded,
      );
    }).toList();

    final customRank = <String, int>{
      for (var i = 0; i < customOrder.length; i++) customOrder[i]: i,
    };
    switch (sortMode) {
      case MediaLibrarySortMode.title:
        groups.sort((a, b) => a.title.compareTo(b.title));
      case MediaLibrarySortMode.recent:
        groups.sort((a, b) {
          final cmp = b.latestAdded.compareTo(a.latestAdded);
          return cmp != 0 ? cmp : a.title.compareTo(b.title);
        });
      case MediaLibrarySortMode.custom:
        groups.sort((a, b) {
          final ra = customRank[a.key];
          final rb = customRank[b.key];
          if (ra != null && rb != null) return ra.compareTo(rb);
          if (ra != null) return -1;
          if (rb != null) return 1;
          return a.title.compareTo(b.title);
        });
    }

    final sortLabel = switch (sortMode) {
      MediaLibrarySortMode.title => _tr('按名称', 'Title'),
      MediaLibrarySortMode.recent => _tr('最新添加', 'Recent'),
      MediaLibrarySortMode.custom => _tr('自定义', 'Custom'),
    };

    final sortMenuButton = PopupMenuButton<String>(
      key: const ValueKey('librarySortButton'),
      tooltip: _tr('排序方式', 'Sort order'),
      onSelected: (value) async {
        switch (value) {
          case 'title':
            await _service.setLibrarySortMode(MediaLibrarySortMode.title);
          case 'recent':
            await _service.setLibrarySortMode(MediaLibrarySortMode.recent);
          case 'custom':
            final seedOrder = customOrder.isEmpty
                ? [for (final g in groups) g.key]
                : customOrder;
            await _service.setLibrarySortMode(
              MediaLibrarySortMode.custom,
              customOrder: seedOrder,
            );
          case 'resetCustom':
            await _service.setLibraryCustomOrder(
              const [],
              switchToCustom: false,
            );
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'title',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                sortMode == MediaLibrarySortMode.title
                    ? Icons.check
                    : Icons.sort_by_alpha,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _tr('按名称排序', 'Sort by title'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'recent',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                sortMode == MediaLibrarySortMode.recent
                    ? Icons.check
                    : Icons.schedule,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _tr('按最新添加', 'Recently added'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'custom',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                sortMode == MediaLibrarySortMode.custom
                    ? Icons.check
                    : Icons.drag_indicator,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _tr('自定义顺序（拖动）', 'Custom order'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (customOrder.isNotEmpty) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'resetCustom',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.restart_alt, size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _tr('重置自定义顺序', 'Reset custom order'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isCustomSort
              ? scheme.secondaryContainer
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCustomSort ? Icons.reorder : Icons.sort,
              size: 16,
              color: isCustomSort
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              sortLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isCustomSort
                    ? scheme.onSecondaryContainer
                    : scheme.onSurface,
                fontWeight: isCustomSort ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );

    final filterBar = (libs.isNotEmpty || visibleEntries.isNotEmpty)
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: libs.isNotEmpty
                      ? SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              if (libs.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(_tr('全部库', 'All')),
                                    selected: _libraryFilterId == null,
                                    onSelected: (_) =>
                                        setState(() => _libraryFilterId = null),
                                  ),
                                ),
                              for (final lib in libs)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    avatar: Icon(
                                      lib.profile.kind == MediaLibraryKind.smb
                                          ? Icons.dns_outlined
                                          : Icons.folder_outlined,
                                      size: 16,
                                    ),
                                    label: Text(lib.profile.name),
                                    selected:
                                        libs.length == 1 ||
                                        _libraryFilterId == lib.profile.id,
                                    onSelected: (_) => setState(
                                      () => _libraryFilterId = libs.length == 1
                                          ? null
                                          : lib.profile.id,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 6),
                sortMenuButton,
                if (libs.isNotEmpty)
                  IconButton(
                    tooltip: _tr(
                      '同步媒体库索引 (.myanime_index.db)',
                      'Refresh portable SQLite index DBs',
                    ),
                    onPressed: _refreshingIndexes
                        ? null
                        : _refreshPortableIndexes,
                    icon: _refreshingIndexes
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync),
                  ),
              ],
            ),
          )
        : null;

    final transferTray = _buildTransferProgressTray(theme, scheme);

    if (visibleEntries.isEmpty) {
      return Column(
        children: [
          ?filterBar,
          ?transferTray,
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.video_library_outlined,
                      size: 48,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _tr('媒体库为空', 'No episodes indexed yet'),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        _tabs.animateTo(1);
                        unawaited(_runScan());
                      },
                      icon: const Icon(Icons.auto_fix_high),
                      label: Text(_tr('扫描目录自动配对', 'Scan & auto-match files')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget buildGroupCard(int index) {
      final group = groups[index];
      final entries = List<LocalLibraryEntry>.of(group.entries)
        ..sort((a, b) {
          final extraCmp = (a.isExtra ? 1 : 0).compareTo(b.isExtra ? 1 : 0);
          if (extraCmp != 0) return extraCmp;
          final epCmp = (a.episode ?? 9999).compareTo(b.episode ?? 9999);
          if (epCmp != 0) return epCmp;
          return a.media.fileName.compareTo(b.media.fileName);
        });
      final totalBytes = entries.fold<int>(
        0,
        (sum, e) => sum + e.media.sizeBytes,
      );
      final canBatchCopy =
          entries.length > 1 &&
          entries.any(
            (e) => _service
                .writableTargetLibraries(excludeLibraryId: e.libraryId)
                .isNotEmpty,
          );
      return Card(
        key: ValueKey('animeGroup-${group.key}'),
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: ValueKey('libGroupTile-${group.key}'),
          initiallyExpanded: _expandedGroupKeys.contains(group.key),
          onExpansionChanged: (expanded) {
            if (expanded) {
              _expandedGroupKeys.add(group.key);
            } else {
              _expandedGroupKeys.remove(group.key);
            }
          },
          leading: isCustomSort
              ? ReorderableDragStartListener(
                  index: index,
                  child: Tooltip(
                    message: _tr('拖动调整顺序', 'Drag to reorder'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 2,
                      ),
                      child: Icon(
                        Icons.drag_handle,
                        key: ValueKey('dragHandle-${group.key}'),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : null,
          title: Text(
            group.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '${entries.length} ${_tr('集', 'eps')} · ${_formatBytes(totalBytes)}',
          ),
          children: [
            for (final entry in entries)
              Builder(
                builder: (context) {
                  final entryAnime = entry.animeId != null
                      ? _animesById[entry.animeId!]
                      : group.anime;
                  final display = formatLibraryEntryDisplay(
                    entry,
                    anime: entryAnime,
                    zh: _zh,
                  );
                  final resume =
                      MyAnimeDownloadService.effectivePlaybackProgress(
                        entry,
                        _playbackProgress,
                      );
                  final hasOtherTargets = _service
                      .writableTargetLibraries(
                        excludeLibraryId: entry.libraryId,
                      )
                      .isNotEmpty;
                  final needsCacheToShare = _service.requiresTempCopyToShare(
                    entry,
                  );
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: resume != null
                          ? scheme.primaryContainer
                          : scheme.secondaryContainer,
                      child: Text(
                        entry.isExtra
                            ? 'SP'
                            : (entry.episode != null
                                  ? 'E${entry.episode}'
                                  : '•'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: resume != null
                              ? scheme.onPrimaryContainer
                              : scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      display.headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (display.fileName != null) ...[
                          const SizedBox(height: 1),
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
                          const SizedBox(height: 2),
                        ],
                        Text(
                          [
                            if (libs.length > 1 && entry.libraryName.isNotEmpty)
                              entry.libraryName,
                            _formatBytes(entry.media.sizeBytes),
                            if (entry.media.subtitles.isNotEmpty)
                              _tr(
                                '${entry.media.subtitles.length} 个外挂字幕',
                                '${entry.media.subtitles.length} sidecar subs',
                              ),
                            switch (entry.origin) {
                              LocalMediaOrigin.downloaded => _tr(
                                '已下载',
                                'Downloaded',
                              ),
                              LocalMediaOrigin.organizedImport => _tr(
                                '已整理',
                                'Organized',
                              ),
                              LocalMediaOrigin.linkedInPlace => _tr(
                                '仅关联',
                                'Linked',
                              ),
                            },
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (resume != null) ...[
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: resume.fraction,
                            minHeight: 3,
                            borderRadius: BorderRadius.circular(2),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tr(
                              '上次看到 ${formatPlaybackClock(resume.position)} / ${formatPlaybackClock(resume.duration)}',
                              'Resume ${formatPlaybackClock(resume.position)} / ${formatPlaybackClock(resume.duration)}',
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    onTap: () async {
                      await _service.openLocalEntryInPlayer(
                        context,
                        entry: entry,
                        anime: entryAnime,
                        playlistEntries: entries,
                      );
                      await _reloadPlaybackProgress();
                    },
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        switch (action) {
                          case 'play':
                            await _service.openLocalEntryInPlayer(
                              context,
                              entry: entry,
                              anime: entryAnime,
                              playlistEntries: entries,
                            );
                            await _reloadPlaybackProgress();
                          case 'copyToLibrary':
                            await _showCopyToLibraryDialog(
                              entries: [entry],
                              title: '${group.title} · ${display.headline}',
                            );
                          case 'reveal':
                            await _service.revealOrShareEntry(
                              entry,
                              context: context,
                            );
                          case 'export':
                            await _exportEntry(entry);
                          case 'delete':
                            await _confirmDeleteEntry(entry);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'play',
                          child: Text(
                            resume != null
                                ? _tr(
                                    '续播 (${formatPlaybackClock(resume.position)})',
                                    'Resume (${formatPlaybackClock(resume.position)})',
                                  )
                                : _tr('离线 / 局域网播放', 'Play'),
                          ),
                        ),
                        if (hasOtherTargets)
                          PopupMenuItem(
                            value: 'copyToLibrary',
                            child: Text(
                              _tr('复制到其他媒体库…', 'Copy to another library…'),
                            ),
                          ),
                        PopupMenuItem(
                          value: 'reveal',
                          child: Text(
                            Platform.isAndroid
                                ? (needsCacheToShare
                                      ? _tr(
                                          '分享 / 发送副本（需先缓存）',
                                          'Share copy (caches first)',
                                        )
                                      : _tr('分享 / 发送副本', 'Share copy'))
                                : _tr('在文件夹中显示', 'Reveal in folder'),
                          ),
                        ),
                        if (!Platform.isAndroid)
                          PopupMenuItem(
                            value: 'export',
                            child: Text(_tr('导出副本到…', 'Export copy to…')),
                          ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(_tr('移除 / 删除', 'Remove / Delete')),
                        ),
                      ],
                    ),
                  );
                },
              ),
            if (canBatchCopy)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _showCopyToLibraryDialog(
                      entries: entries,
                      title: group.title,
                    ),
                    icon: const Icon(Icons.drive_file_move_outlined, size: 18),
                    label: Text(
                      _tr('将本组复制到其他媒体库…', 'Copy all to another library…'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      children: [
        ?filterBar,
        ?transferTray,
        Expanded(
          child: isCustomSort
              ? ReorderableListView.builder(
                  key: const ValueKey('mediaLibraryReorderableList'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  buildDefaultDragHandles: false,
                  itemCount: groups.length,
                  onReorderItem: (oldIndex, newIndex) {
                    final nextOrder = reorderCustomLibraryKeys(
                      fullOrder: customOrder,
                      visibleKeys: [for (final g in groups) g.key],
                      oldIndex: oldIndex,
                      newIndex: newIndex,
                    );
                    unawaited(_service.setLibraryCustomOrder(nextOrder));
                  },
                  proxyDecorator: (child, index, animation) => Material(
                    elevation: 6,
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: child,
                  ),
                  itemBuilder: (_, index) => buildGroupCard(index),
                )
              : ListView.builder(
                  key: const ValueKey('mediaLibraryList'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: groups.length,
                  itemBuilder: (_, index) => buildGroupCard(index),
                ),
        ),
      ],
    );
  }

  /// Purpose: Render a collapsible tray at the top of the Media Library tab tracking active and finished background library transfers.
  /// Inputs: Active `theme` and `scheme`.
  /// Returns: Tray widget, or null when no transfers exist.
  /// Side effects: User taps toggle expand/collapse, cancel, retry, or clear finished jobs.
  /// Notes: Runs completely in the background — users can collapse the tray or leave the page without interrupting copies.
  Widget? _buildTransferProgressTray(ThemeData theme, ColorScheme scheme) {
    final transfers = _service.libraryTransfers;
    if (transfers.isEmpty) return null;

    final active = transfers.where((t) => t.isActive).toList();
    final running = transfers
        .where((t) => t.status == LibraryTransferStatus.transferring)
        .firstOrNull;
    final failedCount = transfers
        .where((t) => t.status == LibraryTransferStatus.failed)
        .length;
    final doneCount = transfers
        .where((t) => t.status == LibraryTransferStatus.completed)
        .length;
    final hasFinished = transfers.any((t) => t.isTerminal);

    final overallProgress = running?.progress;
    final headerTitle = active.isNotEmpty
        ? _tr(
            '后台复制进行中（${active.length} 项）',
            'Background transfers (${active.length} active)',
          )
        : failedCount > 0
        ? _tr(
            '复制任务结束（$doneCount 成功，$failedCount 失败）',
            'Transfers finished ($doneCount done, $failedCount failed)',
          )
        : _tr(
            '媒体库复制已完成（$doneCount 项）',
            'Library transfers finished ($doneCount)',
          );
    final headerSubtitle = running != null
        ? [
            '${running.displayLabel} → ${running.targetLibraryName}',
            if (running.progress != null)
              '${(running.progress! * 100).round()}%',
            if (running.speedBytesPerSec > 0)
              '${_formatBytes(running.speedBytesPerSec)}/s',
          ].join(' · ')
        : (active.isNotEmpty
              ? _tr('等待开始…', 'Queued…')
              : _tr('点击展开查看详情', 'Tap to view details'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Card(
        key: const ValueKey('libraryTransferTray'),
        margin: EdgeInsets.zero,
        elevation: 0,
        color: active.isNotEmpty
            ? scheme.primaryContainer.withValues(alpha: 0.42)
            : failedCount > 0
            ? scheme.errorContainer.withValues(alpha: 0.4)
            : scheme.secondaryContainer.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: (active.isNotEmpty ? scheme.primary : scheme.outlineVariant)
                .withValues(alpha: 0.45),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const ValueKey('libraryTransferTrayHeader'),
              onTap: () => setState(
                () => _transferTrayExpanded = !_transferTrayExpanded,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    if (active.isNotEmpty)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          value: overallProgress,
                          strokeWidth: 2.3,
                        ),
                      )
                    else
                      Icon(
                        failedCount > 0
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        size: 20,
                        color: failedCount > 0
                            ? scheme.error
                            : scheme.primary,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            headerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            headerSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (active.isEmpty && hasFinished)
                      TextButton(
                        key: const ValueKey('clearFinishedTransfersButton'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _service.clearFinishedLibraryTransfers,
                        child: Text(_tr('清除', 'Clear')),
                      ),
                    Icon(
                      _transferTrayExpanded
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            if (!_transferTrayExpanded && active.isNotEmpty)
              LinearProgressIndicator(value: overallProgress, minHeight: 3),
            if (_transferTrayExpanded) ...[
              const Divider(height: 1),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  itemCount: transfers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) =>
                      _buildTransferItemRow(transfers[idx], theme, scheme),
                ),
              ),
              if (active.isNotEmpty && hasFinished)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 8, 6),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _service.clearFinishedLibraryTransfers,
                      child: Text(_tr('清除已完成', 'Clear finished')),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTransferItemRow(
    LibraryTransferTask task,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final routeText =
        '${task.sourceLibraryName} → ${task.targetLibraryName}'
        '${task.deleteSourceAfterCopy ? _tr('（移动）', ' (Move)') : ''}';
    final statusDetail = switch (task.status) {
      LibraryTransferStatus.queued => _tr('排队等待中…', 'Queued…'),
      LibraryTransferStatus.transferring => [
        if (task.totalBytes > 0)
          '${_formatBytes(task.transferredBytes)} / ${_formatBytes(task.totalBytes)}'
        else if (task.transferredBytes > 0)
          _formatBytes(task.transferredBytes),
        if (task.progress != null) '${(task.progress! * 100).round()}%',
        if (task.speedBytesPerSec > 0)
          '${_formatBytes(task.speedBytesPerSec)}/s',
      ].join(' · '),
      LibraryTransferStatus.completed => _tr('已完成', 'Completed'),
      LibraryTransferStatus.failed =>
        task.error?.isNotEmpty == true
            ? '${_tr('失败', 'Failed')}: ${task.error}'
            : _tr('复制失败', 'Transfer failed'),
      LibraryTransferStatus.canceled => _tr('已取消', 'Canceled'),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                task.displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                routeText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (task.isActive) ...[
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: task.progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                statusDetail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: task.status == LibraryTransferStatus.failed
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (task.isActive)
          IconButton(
            tooltip: _tr('取消', 'Cancel'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => _service.cancelLibraryTransfer(task.id),
          )
        else ...[
          if (task.status == LibraryTransferStatus.failed ||
              task.status == LibraryTransferStatus.canceled)
            IconButton(
              tooltip: _tr('重试', 'Retry'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh, size: 18),
              onPressed: () => _service.retryLibraryTransfer(task.id),
            ),
          IconButton(
            tooltip: _tr('移除', 'Dismiss'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => _service.dismissLibraryTransfer(task.id),
          ),
        ],
      ],
    );
  }

  Widget _buildScanTab() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onlineLibs = _service.libraries
        .where((l) => l.online && l.profile.enabled)
        .toList();
    if (onlineLibs.isNotEmpty &&
        !onlineLibs.any((l) => l.profile.id == _selectedScanLibraryId)) {
      _selectedScanLibraryId = onlineLibs.first.profile.id;
    }
    final activeLib = _service.hub?.libraryById(_selectedScanLibraryId);
    final actionableCount = _proposals
        .where(
          (p) =>
              _selectedSources.contains(p.sourceRelativePath) &&
              p.animeId != null,
        )
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onlineLibs.length > 1) ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedScanLibraryId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _tr('选择要扫描的媒体库', 'Library to scan'),
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final lib in onlineLibs)
                      DropdownMenuItem(
                        value: lib.profile.id,
                        child: Text(
                          lib.profile.kind == MediaLibraryKind.smb
                              ? '${lib.profile.name} (SMB)'
                              : lib.profile.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _scanning
                      ? null
                      : (v) {
                          if (v != null) {
                            setState(() {
                              _selectedScanLibraryId = v;
                              _scanExternalDir = null;
                            });
                          }
                        },
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('scanDownloadRootButton'),
                    onPressed: _scanning ? null : () => _runScan(),
                    icon: _scanning
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                    label: Text(_tr('增量扫描', 'Incremental scan')),
                  ),
                  if (!Platform.isAndroid)
                    OutlinedButton.icon(
                      onPressed: _scanning ? null : _pickExternalScanFolder,
                      icon: const Icon(Icons.drive_folder_upload_outlined),
                      label: Text(_tr('扫描外部文件夹…', 'Scan external folder…')),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _scanExternalDir != null
                    ? '${_tr('扫描来源', 'Source')}: ${_scanExternalDir!.path}'
                    : '${_tr('当前库', 'Library')}: ${activeLib?.profile.displayLocation ?? _service.effectiveRootDisplay}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (_lastSkippedUnchanged > 0 || _lastRemovedMissing > 0) ...[
                const SizedBox(height: 4),
                Text(
                  _tr(
                    '增量扫描已跳过 $_lastSkippedUnchanged 个未变更文件，移除 $_lastRemovedMissing 条失效记录（索引存于 .myanime_index.db）',
                    'Incremental scan skipped $_lastSkippedUnchanged unchanged files, pruned $_lastRemovedMissing missing (DB: .myanime_index.db)',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _proposals.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _scanning
                          ? _tr(
                              '正在扫描视频和外挂字幕…',
                              'Scanning videos and sidecar subtitles…',
                            )
                          : _tr(
                              '将自行下载的番剧复制到媒体库目录后点击「增量扫描」，即可自动识别番剧名、集数和外挂字幕并一键整理归档。',
                              'Copy your own downloaded anime files into the library folder and tap Incremental scan to auto-match episodes & sidecar subtitles.',
                            ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                  itemCount: _proposals.length,
                  itemBuilder: (context, index) {
                    final prop = _proposals[index];
                    final checked = _selectedSources.contains(
                      prop.sourceRelativePath,
                    );
                    final confColor = switch (prop.confidence) {
                      MatchConfidence.high => scheme.primaryContainer,
                      MatchConfidence.ambiguous => scheme.tertiaryContainer,
                      MatchConfidence.unmatched =>
                        scheme.surfaceContainerHighest,
                    };
                    final confText = switch (prop.confidence) {
                      MatchConfidence.high => _tr('高置信', 'Matched'),
                      MatchConfidence.ambiguous => _tr('待确认', 'Review'),
                      MatchConfidence.unmatched => _tr('未匹配', 'Unmatched'),
                    };

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: checked
                              ? scheme.primary.withValues(alpha: 0.6)
                              : scheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: checked,
                              onChanged: prop.animeId == null
                                  ? null
                                  : (v) => setState(() {
                                      if (v == true) {
                                        _selectedSources.add(
                                          prop.sourceRelativePath,
                                        );
                                      } else {
                                        _selectedSources.remove(
                                          prop.sourceRelativePath,
                                        );
                                      }
                                    }),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          prop.fileName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: confColor,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          prop.alreadyIndexed
                                              ? _tr('已索引', 'Indexed')
                                              : confText,
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  if (prop.animeTitle != null)
                                    Text(
                                      [
                                        prop.animeTitle!,
                                        if (prop.isExtra)
                                          'SP/OVA'
                                        else if (prop.episode != null)
                                          'E${prop.episode.toString().padLeft(2, '0')}',
                                        if (prop.sidecarSubtitles.isNotEmpty)
                                          _tr(
                                            '+${prop.sidecarSubtitles.length} 外挂字幕',
                                            '+${prop.sidecarSubtitles.length} subs',
                                          ),
                                      ].join(' · '),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  if (prop.plannedRelativePath != null) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      prop.alreadyOrganized
                                          ? _tr('已在目标目录中', 'Already organized')
                                          : '→ ${prop.plannedRelativePath}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            fontFamily: 'monospace',
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: _tr('手动指定', 'Assign manually'),
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _editProposal(index),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (actionableCount > 0)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('linkInPlaceButton'),
                      onPressed: _applyingOrganize
                          ? null
                          : () => _applySelected(moveFiles: false),
                      child: Text(
                        _scanExternalDir != null
                            ? _tr(
                                '复制并整理 ($actionableCount)',
                                'Copy & Organize ($actionableCount)',
                              )
                            : _tr(
                                '仅关联不移动 ($actionableCount)',
                                'Link in place ($actionableCount)',
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('organizeAndMoveButton'),
                      onPressed: _applyingOrganize
                          ? null
                          : () => _applySelected(moveFiles: true),
                      child: Text(
                        _tr(
                          '整理并移动 ($actionableCount)',
                          'Organize & Move ($actionableCount)',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Self-contained manual anime/episode override dialog owning its controller safely.
class _EditProposalDialog extends StatefulWidget {
  final OrganizedMatchProposal proposal;
  final List<AnimeMatchCandidate> catalog;

  const _EditProposalDialog({required this.proposal, required this.catalog});

  @override
  State<_EditProposalDialog> createState() => _EditProposalDialogState();
}

class _EditProposalDialogState extends State<_EditProposalDialog> {
  String? _pickedAnimeId;
  late final TextEditingController _epCtrl;
  late bool _isExtra;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void initState() {
    super.initState();
    _pickedAnimeId = widget.proposal.animeId;
    _epCtrl = TextEditingController(
      text: widget.proposal.episode != null ? '${widget.proposal.episode}' : '',
    );
    _isExtra = widget.proposal.isExtra;
  }

  @override
  void dispose() {
    _epCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_tr('手动指定番剧与集数', 'Assign Anime & Episode')),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.proposal.fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue:
                  widget.catalog.any((c) => c.animeId == _pickedAnimeId)
                  ? _pickedAnimeId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _tr('番剧', 'Anime'),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final c in widget.catalog)
                  DropdownMenuItem(
                    value: c.animeId,
                    child: Text(
                      c.seasonOrdinal > 1
                          ? '${c.title} (${c.seasonLabel ?? 'S${c.seasonOrdinal}'})'
                          : c.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _pickedAnimeId = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _epCtrl,
              keyboardType: TextInputType.number,
              enabled: !_isExtra,
              decoration: InputDecoration(
                labelText: _tr('集数', 'Episode'),
                border: const OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _isExtra,
              title: Text(_tr('标记为特别篇 / OVA', 'Mark as Extra / OVA')),
              onChanged: (v) => setState(() => _isExtra = v ?? false),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_tr('取消', 'Cancel')),
        ),
        FilledButton(
          onPressed: _pickedAnimeId == null
              ? null
              : () => Navigator.of(context).pop((
                  animeId: _pickedAnimeId!,
                  episode: _isExtra ? null : int.tryParse(_epCtrl.text.trim()),
                  isExtra: _isExtra,
                )),
          child: Text(_tr('确定', 'Apply')),
        ),
      ],
    );
  }
}

/// Purpose: Open a lightweight non-blocking dialog choosing a target writable library for background copy/move.
/// Inputs: `context`, display `title`, `itemCount`, eligible writable `targets`, and whether source deletion (move) is allowed.
/// Returns: `{targetId, deleteSource}` or null if canceled.
/// Side effects: Shows modal picker; returns immediately when confirmed so the transfer runs in background.
/// Notes: Shared by `MediaLibraryPage` and `ResourcePicker`.
Future<({String targetId, bool deleteSource})?> showCopyToLibraryPickerDialog(
  BuildContext context, {
  required String title,
  required int itemCount,
  required List<MountedMediaLibrary> targets,
  required bool canDeleteSource,
}) => showDialog<({String targetId, bool deleteSource})>(
  context: context,
  builder: (_) => _CopyToLibraryDialog(
    title: title,
    itemCount: itemCount,
    targets: targets,
    canDeleteSource: canDeleteSource,
  ),
);

/// Non-blocking target-library picker for background media copy/move.
class _CopyToLibraryDialog extends StatefulWidget {
  final String title;
  final int itemCount;
  final List<MountedMediaLibrary> targets;
  final bool canDeleteSource;

  const _CopyToLibraryDialog({
    required this.title,
    required this.itemCount,
    required this.targets,
    required this.canDeleteSource,
  });

  @override
  State<_CopyToLibraryDialog> createState() => _CopyToLibraryDialogState();
}

class _CopyToLibraryDialogState extends State<_CopyToLibraryDialog> {
  late String _selectedId;
  bool _deleteSource = false;

  String _tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.targets.first.profile.id;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      title: Text(
        widget.itemCount > 1
            ? _tr(
                '复制 ${widget.itemCount} 集到其他媒体库',
                'Copy ${widget.itemCount} episodes to library',
              )
            : _tr('复制到其他媒体库', 'Copy to another library'),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _tr('选择目标媒体库', 'Choose target library'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              for (final lib in widget.targets)
                ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  selected: _selectedId == lib.profile.id,
                  selectedTileColor: scheme.primaryContainer.withValues(
                    alpha: 0.35,
                  ),
                  leading: Icon(
                    lib.profile.kind == MediaLibraryKind.smb
                        ? Icons.dns_outlined
                        : Icons.folder_outlined,
                    color: _selectedId == lib.profile.id
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  title: Text(lib.profile.name),
                  subtitle: Text(
                    lib.profile.kind == MediaLibraryKind.smb
                        ? 'SMB · ${lib.profile.smb?.host ?? ''}/${lib.profile.smb?.share ?? ''}'
                        : (lib.profile.localLabel ??
                              lib.profile.localPath ??
                              ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    _selectedId == lib.profile.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _selectedId == lib.profile.id
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  onTap: () => setState(() => _selectedId = lib.profile.id),
                ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: widget.canDeleteSource && _deleteSource,
                onChanged: widget.canDeleteSource
                    ? (v) => setState(() => _deleteSource = v)
                    : null,
                title: Text(
                  _tr('复制完成后删除原库文件（改为移动）', 'Delete source after copy (move)'),
                  style: theme.textTheme.bodyMedium,
                ),
                subtitle: Text(
                  widget.canDeleteSource
                      ? _tr(
                          '仅在目标媒体库写入并校验完成后删除原副本，复制在后台进行，无需停留在本窗口',
                          'Deletes the original only after target copy & index succeed; runs in background',
                        )
                      : _tr(
                          '原文件为只读或就地关联，仅支持复制',
                          'Source is read-only or linked in place; copy only',
                        ),
                  style: theme.textTheme.bodySmall,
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
        FilledButton.icon(
          key: const ValueKey('confirmCopyToLibraryButton'),
          onPressed: () => Navigator.of(context).pop((
            targetId: _selectedId,
            deleteSource: widget.canDeleteSource && _deleteSource,
          )),
          icon: const Icon(Icons.drive_file_move_outlined, size: 18),
          label: Text(
            _deleteSource && widget.canDeleteSource
                ? _tr('后台开始移动', 'Move in background')
                : _tr('后台开始复制', 'Copy in background'),
          ),
        ),
      ],
    );
  }
}
