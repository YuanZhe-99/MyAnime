import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:myapps_downloads/myapps_downloads.dart';

import '../../anime/models/anime.dart';
import '../services/download_capability.dart';
import '../services/download_service.dart';
import 'download_settings_page.dart';
import 'download_tasks_page.dart';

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
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _service.addListener(_onServiceChanged);
    unawaited(_init());
  }

  Future<void> _init() async {
    if (!DownloadCapability.isSupported) return;
    await _service.ensureInitialized();
    if (!mounted) return;
    setState(() {});
    if (widget.initialTab == 1) {
      unawaited(_runScan());
    }
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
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
    if (dir == null || dir.trim().isEmpty) return;
    try {
      await _service.exportLibraryEntry(entry.id, dir.trim(), entry: entry);
      if (mounted) _showSnack(_tr('已导出到 $dir', 'Exported to $dir'));
    } catch (e) {
      if (mounted) _showSnack(_tr('导出失败：$e', 'Export failed: $e'));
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

    final filterBar = libs.isNotEmpty
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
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
                  ),
                ),
                IconButton(
                  tooltip: _tr(
                    '同步媒体库索引 (.myanime_index.json)',
                    'Refresh portable library index DBs',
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

    if (visibleEntries.isEmpty) {
      return Column(
        children: [
          ?filterBar,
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

    final grouped = <String, List<LocalLibraryEntry>>{};
    for (final entry in visibleEntries) {
      final key = entry.animeTitle.isNotEmpty
          ? entry.animeTitle
          : _tr('未归类', 'Unassigned');
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    final groups = grouped.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Column(
      children: [
        ?filterBar,
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final entries = List<LocalLibraryEntry>.of(group.value)
                ..sort(
                  (a, b) => (a.episode ?? 9999).compareTo(b.episode ?? 9999),
                );
              final totalBytes = entries.fold<int>(
                0,
                (sum, e) => sum + e.media.sizeBytes,
              );
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                color: scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: groups.length <= 4,
                  title: Text(
                    group.key,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${entries.length} ${_tr('集', 'eps')} · ${_formatBytes(totalBytes)}',
                  ),
                  children: [
                    for (final entry in entries)
                      ListTile(
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: scheme.secondaryContainer,
                          child: Text(
                            entry.isExtra
                                ? 'SP'
                                : (entry.episode != null
                                      ? 'E${entry.episode}'
                                      : '•'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          entry.media.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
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
                        onTap: () => _service.openLocalEntryInPlayer(
                          context,
                          entry: entry,
                          playlistEntries: entries,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            switch (action) {
                              case 'play':
                                await _service.openLocalEntryInPlayer(
                                  context,
                                  entry: entry,
                                  playlistEntries: entries,
                                );
                              case 'reveal':
                                await _service.revealOrShareEntry(entry);
                              case 'export':
                                await _exportEntry(entry);
                              case 'delete':
                                await _confirmDeleteEntry(entry);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'play',
                              child: Text(_tr('离线 / 局域网播放', 'Play')),
                            ),
                            PopupMenuItem(
                              value: 'reveal',
                              child: Text(
                                Platform.isAndroid
                                    ? _tr('分享 / 发送副本', 'Share copy')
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
                      ),
                  ],
                ),
              );
            },
          ),
        ),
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
                    '增量扫描已跳过 $_lastSkippedUnchanged 个未变更文件，移除 $_lastRemovedMissing 条失效记录（索引存于 .myanime_index.json）',
                    'Incremental scan skipped $_lastSkippedUnchanged unchanged files, pruned $_lastRemovedMissing missing (DB: .myanime_index.json)',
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
