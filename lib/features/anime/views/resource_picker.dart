import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:myapps_resources/myapps_resources.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/flavor.dart';
import '../../../shared/utils/detail_layout.dart';
import '../../../shared/utils/playback_time.dart';
import '../../../shared/utils/season_label.dart';
import '../../downloads/services/download_capability.dart';
import '../../downloads/services/download_service.dart';
import '../../downloads/utils/media_display_label.dart';
import '../../downloads/views/downloads_page.dart';
import '../../downloads/views/media_library_page.dart';
import '../models/anime.dart';
import '../models/playback_progress.dart';
import '../services/anime_episode_service.dart';
import '../services/anime_storage.dart';
import '../services/playback_progress_store.dart';
import '../services/resource_refresh.dart';
import 'anime_match_page.dart';

/// Threshold above which numbered episodes collapse into a focused window
/// with an explicit expand/collapse control.
const _episodeCollapseThreshold = 24;

class ResourcePicker extends StatefulWidget {
  final Anime anime;
  final int? episode;
  final Map<String, Source> sources;

  /// Purpose: Open the clean unified watch and resource selection screen for one anime.
  /// Inputs: Current record, optional target episode and source registry.
  /// Returns: Watch / resource picker page.
  /// Side effects: None.
  /// Notes: Configuration, multi-binding and episode alignment live in `AnimeMatchPage`, reached from the AppBar.
  const ResourcePicker({
    super.key,
    required this.anime,
    this.episode,
    this.sources = resourceSources,
  });

  /// Purpose: Allocate an isolated resource session for this route.
  /// Inputs: None.
  /// Returns: Page state.
  /// Side effects: None.
  /// Notes: Transport lifetime follows the page.
  @override
  State<ResourcePicker> createState() => _PickerState();
}

class _PickerState extends State<ResourcePicker> {
  late String source = widget.sources.keys.first;
  late ResourceAdapter api;
  late Anime a = widget.anime;
  String? cursor;

  /// Purpose: Namespace synchronized fields by adapter key.
  /// Inputs: Selected source.
  /// Returns: Stable extension key.
  /// Side effects: None.
  /// Notes: Never use display names for persistence.
  String get storageKey => 'resource:$source';

  late int selected = widget.episode ?? a.startEpisode;
  Json data = {};
  List<ResourceBinding> activeBindings = const [];
  String cacheKey = '';

  bool busy = false, failed = false, stale = false, sizeSort = false;
  bool episodesExpanded = false;
  List<Subject> choices = [];
  List<Release> rows = [];
  final filters = <int, String>{};
  PlaybackProgressData _playbackProgress = PlaybackProgressData();
  StreamSubscription<void>? _progressSub;

  /// Purpose: Read the persisted numbering offset for the active source.
  /// Inputs: None.
  /// Returns: Saved integer offset, defaulting to 0.
  /// Side effects: None.
  /// Notes: Edited in `AnimeMatchPage`.
  int get savedOffset => data['offset'] is int ? data['offset'] as int : 0;

  /// Purpose: Read the persisted or inferred season ordinal for the active source.
  /// Inputs: None.
  /// Returns: Season number or null.
  /// Side effects: None.
  /// Notes: Falls back to `seasonOrdinal(a.season)`.
  int? get savedSeason =>
      data['season'] is int ? data['season'] as int : seasonOrdinal(a.season);

  /// Purpose: Select a localized label for the active locale.
  /// Inputs: Chinese and English strings.
  /// Returns: Display string.
  /// Side effects: Reads locale from context.
  /// Notes: English fallback.
  String tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  /// Purpose: Restore bindings and fresh cache before network access.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Starts lookup in full builds.
  /// Notes: Unrecognized cache formats are ignored.
  @override
  void initState() {
    super.initState();
    if (!AppFlavor.isFull) return;
    if (DownloadCapability.isSupported) {
      MyAnimeDownloadService.instance.addListener(_onDownloadsChanged);
      unawaited(MyAnimeDownloadService.instance.ensureInitialized());
    }
    _progressSub = PlaybackProgressStore.onChanged.listen((_) {
      unawaited(_reloadPlaybackProgress());
    });
    unawaited(_reloadPlaybackProgress());
    openSource(source);
  }

  Future<void> _reloadPlaybackProgress() async {
    try {
      final loaded = await PlaybackProgressStore.load();
      if (mounted) setState(() => _playbackProgress = loaded);
    } catch (_) {}
  }

  /// Purpose: Refresh Watch badges and download buttons when download state changes.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Rebuilds UI when mounted.
  /// Notes: Subscribed only when `DownloadCapability.isSupported`.
  void _onDownloadsChanged() {
    if (mounted) setState(() {});
  }

  /// Purpose: Start a fresh session for the selected adapter.
  /// Inputs: Registry key.
  /// Returns: None.
  /// Side effects: Creates transport and loads adapter-specific data.
  /// Notes: The caller closes the previous idle session.
  void openSource(String key) {
    source = key;
    api = widget.sources[key]!.create();
    data = {};
    choices = [];
    rows = [];
    filters.clear();
    cursor = null;
    stale = false;
    failed = false;
    final saved = a.extraJson[storageKey];
    if (saved is Json) data = saved;
    activeBindings = ResourceRefresh.bindings(api, a, data);
    cacheKey = ResourceRefresh.cacheKey(activeBindings);
    if (data['cache'] case {
      'query': String cachedKey,
      'at': String at,
      'items': List _,
      'next': final next,
    } when cachedKey == cacheKey && cacheKey.isNotEmpty) {
      final time = DateTime.tryParse(at);
      if (time != null) {
        rows = ResourceRefresh.cachedReleases(data['cache']);
        cursor = next is String ? next : null;
        final age = DateTime.now().toUtc().difference(time);
        stale = age.isNegative || age >= const Duration(hours: 1);
        if (!stale) return;
      }
    }
    load();
  }

  /// Purpose: Cancel transport when leaving the route.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Closes network transport.
  /// Notes: Pending callbacks guard mounted state.
  @override
  void dispose() {
    if (DownloadCapability.isSupported) {
      MyAnimeDownloadService.instance.removeListener(_onDownloadsChanged);
    }
    unawaited(_progressSub?.cancel());
    if (AppFlavor.isFull) api.close();
    super.dispose();
  }

  /// Purpose: Enqueue one release target via `MyAnimeDownloadService` and display confirmation feedback.
  /// Inputs: Release item, stable key, validated target and optional episode number.
  /// Returns: Completion.
  /// Side effects: Starts a magnet/HTTP download task and shows a snackbar linking to `DownloadsPage`.
  /// Notes: Only reachable when `DownloadCapability.isSupported`.
  Future<void> _enqueueDownload(
    Release release,
    String releaseKey,
    ResourceTarget target,
  ) async {
    try {
      final ep = selected > 0 ? selected : null;
      final task = await MyAnimeDownloadService.instance.enqueueRelease(
        anime: a,
        release: release,
        target: target,
        episode: ep,
        releaseKey: releaseKey,
        provider: source,
      );
      if (!mounted) return;
      final failedMsg = task.status == DownloadTaskStatus.failed
          ? (task.error ?? tr('下载引擎不可用', 'Download engine unavailable'))
          : null;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text(failedMsg ?? tr('已加入下载队列', 'Added to downloads')),
            action: SnackBarAction(
              label: tr('查看', 'View'),
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(builder: (_) => const DownloadsPage()),
              ),
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  /// Purpose: Let the user pick a local video file and pair/import it into the selected episode.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Copies file (plus sibling sidecar subtitles) into the organized library.
  /// Notes: Only reachable when `DownloadCapability.isSupported`.
  Future<void> _importLocalEpisode() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'mkv',
        'mp4',
        'webm',
        'm4v',
        'avi',
        'ts',
        'mov',
      ],
    );
    final path = picked?.files.firstOrNull?.path;
    if (path == null || path.isEmpty) return;
    try {
      final entry = await MyAnimeDownloadService.instance
          .importLocalFileForAnime(
            anime: a,
            filePath: path,
            episode: selected > 0 ? selected : null,
            isExtra: selected == 0,
            moveSource: false,
          );
      if (!mounted || entry == null) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              tr('已导入本地视频并自动整理', 'Imported and organized local episode'),
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  /// Purpose: Merge edits into the latest stored anime record.
  /// Inputs: Changed extension fields.
  /// Returns: Completion or stale-write error.
  /// Side effects: Queued storage write.
  /// Notes: Rejects concurrent binding changes and retains unknown fields.
  Future<void> save(Json changes) async {
    if (!AppFlavor.isFull) return;
    final written = await AnimeStorage.updateRecord(
      a.id,
      (fresh) => ResourceRefresh.patch(fresh, storageKey, data, changes),
    );
    if (!written) throw StateError('Stale record');
    data = {...data, ...changes};
    a = a.withExtraJson({...a.extraJson, storageKey: data});
  }

  /// Purpose: Persist a refreshed or paginated cache snapshot without blocking UI or failing isolated tests.
  /// Inputs: Bounded cache map from `ResourceRefresh.snapshot`.
  /// Returns: None.
  /// Side effects: Updates in-memory `data` / `a` immediately and enqueues a queued `anime_data.json` write via `AnimeStorage.updateRecord`.
  /// Notes: Never bumps `modifiedAt` and refuses to overwrite concurrent user binding edits; persists even if the route pops immediately.
  void _saveCache(Json cache) {
    if (!AppFlavor.isFull) return;
    final prevData = data;
    final key = storageKey;
    final animeId = a.id;
    final nextData = {...data, 'cache': cache};
    data = nextData;
    a = a.withExtraJson({...a.extraJson, key: nextData});
    unawaited(
      AnimeStorage.updateRecord(
        animeId,
        (fresh) => ResourceRefresh.patch(fresh, key, prevData, {'cache': cache}),
      ).catchError((_) => false),
    );
  }

  /// Purpose: Open the unified match, multi-binding and alignment page and reload on return.
  /// Inputs: Optional starting step (`configure` on Resources tab by default).
  /// Returns: Completion.
  /// Side effects: Pushes `AnimeMatchPage`, reloads stored record and refreshes the active source.
  /// Notes: Keeps Watch completely uncluttered while making all settings one tap away.
  Future<void> openConfigure({
    AnimeMatchStep step = AnimeMatchStep.configure,
  }) async {
    if (!AppFlavor.isFull || busy) return;
    final changed = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => AnimeMatchPage(
          animeId: a.id,
          initialStep: step,
          initialTab: 1,
          sources: widget.sources,
        ),
      ),
    );
    if (!mounted || changed == null) return;
    try {
      final stored = (await AnimeStorage.load()).animes
          .where((e) => e.id == a.id)
          .firstOrNull;
      if (stored != null && mounted) {
        api.close();
        setState(() {
          a = stored;
          openSource(source);
        });
      }
    } catch (_) {
      // Ignore storage read failures in isolated widget tests.
    }
  }

  /// Purpose: Resolve automatic matches, persist quick candidate binding or fetch releases.
  /// Inputs: Optional quick subject bind and pagination flag.
  /// Returns: Completion.
  /// Side effects: API calls, cache writes and UI updates.
  /// Notes: Failed refresh retains stale rows. Multi-selected bindings merge and deduplicate automatically.
  Future<void> load({Subject? quickBind, bool more = false}) async {
    if (!AppFlavor.isFull || busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (quickBind != null) {
        final list = [
          (id: quickBind.id, label: quickBind.name, offset: savedOffset),
        ];
        await save({
          ...ResourceRefresh.bindingFields(list),
          'season': savedSeason,
          'corrections': <String, dynamic>{},
          'cache': null,
        });
        if (!mounted) return;
        activeBindings = list;
        cacheKey = ResourceRefresh.cacheKey(list);
        rows = [];
        cursor = null;
        choices = [];
        filters.clear();
        stale = false;
      }

      if (activeBindings.isEmpty) {
        choices = await ResourceRefresh.candidates(api, a);
        final id = ResourceRefresh.confident(choices);
        if (!mounted || id == null) return;
        final name = choices.where((c) => c.id == id).firstOrNull?.name ?? id;
        activeBindings = [(id: id, label: name, offset: savedOffset)];
        cacheKey = ResourceRefresh.cacheKey(activeBindings);
      }

      final response = await ResourceRefresh.fetchMerged(
        api,
        activeBindings,
        cursor: more ? cursor : null,
      );
      if (!mounted) return;
      if (more) {
        rows = ResourceRefresh.mergeReleases(rows, response.items);
        cursor = response.next;
      } else if (quickBind == null && rows.isNotEmpty) {
        final merged = ResourceRefresh.mergeWithExistingCache(
          response,
          rows,
          cursor,
        );
        rows = merged.items;
        cursor = merged.next;
      } else {
        rows = ResourceRefresh.mergeReleases(response.items, const []);
        cursor = response.next;
      }
      stale = false;
      final cache = ResourceRefresh.snapshot(a, cacheKey, (
        items: rows,
        next: cursor,
      ));
      if (cache != null) {
        _saveCache(cache);
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  /// Purpose: Confirm an ambiguous release, optionally applying its offset to the whole fansub team, or reset.
  /// Inputs: Target release and stable release key.
  /// Returns: Completion.
  /// Side effects: Prompts for and persists the canonical episode or team offset.
  /// Notes: Corrections and team overrides belong to the active source and bindings.
  Future<void> correct(Release release, String key) async {
    var input = '';
    var applyToTeam = false;
    final parsed = release.parseEpisode();
    final rawSingle = parsed != null && parsed.start == parsed.end
        ? parsed.start
        : null;
    final team = release.team.trim();
    final canTeamOverride = team.isNotEmpty && team != '-' && rawSingle != null;

    final result = await showDialog<({int ep, bool forTeam})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final parsedEp = int.tryParse(input.trim());
          final validEp =
              parsedEp != null &&
              parsedEp >= a.startEpisode &&
              parsedEp <= (a.endEpisode ?? 99999);
          final teamDelta = validEp && rawSingle != null
              ? parsedEp - rawSingle
              : null;

          return AlertDialog(
            title: Text(tr('指定剧集', 'Assign episode')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setDialogState(() => input = v),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: '${a.startEpisode} – ${a.endEpisode ?? '…'}',
                  ),
                ),
                if (canTeamOverride && teamDelta != null) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: applyToTeam,
                    onChanged: (v) =>
                        setDialogState(() => applyToTeam = v ?? false),
                    title: Text(
                      tr(
                        '同时按偏移 ($teamDelta) 对齐「$team」全部资源',
                        'Apply offset ($teamDelta) to all "$team" releases',
                      ),
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, (ep: -1, forTeam: false)),
                child: Text(tr('恢复自动', 'Reset')),
              ),
              FilledButton(
                onPressed: validEp
                    ? () => Navigator.pop(ctx, (
                        ep: parsedEp,
                        forTeam: applyToTeam,
                      ))
                    : null,
                child: Text(tr('确认', 'Confirm')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null) return;

    final corrections = <String, dynamic>{
      if (data['corrections'] is Json) ...data['corrections'] as Json,
    };
    final teamMap = <String, dynamic>{...ResourceRefresh.teamOffsets(data)};
    if (result.ep == -1) {
      corrections.remove(key);
      if (team.isNotEmpty && team != '-') teamMap.remove(team);
    } else if (result.forTeam && canTeamOverride) {
      teamMap[team] = result.ep - rawSingle;
      corrections.remove(key);
    } else {
      corrections[key] = result.ep;
    }

    setState(() => busy = true);
    try {
      await save({
        'corrections': corrections,
        'teamOffsets': teamMap.isEmpty ? null : teamMap,
      });
      if (result.ep > 0) {
        selected = result.ep;
        filters.removeWhere((idx, val) => release.tags[idx] != val);
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Purpose: Open a validated public viewing page externally.
  /// Inputs: Previously validated URI.
  /// Returns: Completion.
  /// Side effects: Opens browser or reports launch failure.
  /// Notes: No automatic playback or downloads.
  Future<void> openPage(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) setState(() => failed = true);
  }

  /// Purpose: Select a bounded window of numbered episodes when a series is very long.
  /// Inputs: Sorted numbered episodes list.
  /// Returns: Either all episodes or a 24-episode slice containing `selected`.
  /// Side effects: None.
  /// Notes: Keeps long-running series (50–1000+ eps) compact until expanded.
  List<int> _visibleNumberedEpisodes(List<int> numbered) {
    if (episodesExpanded || numbered.length <= _episodeCollapseThreshold) {
      return numbered;
    }
    final selIndex = numbered.indexOf(selected);
    if (selIndex < 0 || selIndex < _episodeCollapseThreshold) {
      return numbered.sublist(0, _episodeCollapseThreshold);
    }
    final pageStart =
        (selIndex ~/ _episodeCollapseThreshold) * _episodeCollapseThreshold;
    final pageEnd = (pageStart + _episodeCollapseThreshold).clamp(
      0,
      numbered.length,
    );
    return numbered.sublist(pageStart, pageEnd);
  }

  /// Purpose: Switch to `ep` while preserving active source filters that still match on that episode.
  /// Inputs: Current episode release buckets `groups` and destination episode index `ep`.
  /// Returns: None.
  /// Side effects: Updates `selected` and drops only the specific filter dimensions that would yield zero matches on `ep`.
  /// Notes: When `ep` has no releases at all, active filters stay intact until the user leaves the page or clears them.
  void _selectEpisode(Map<int, List<Release>> groups, int ep) {
    setState(() {
      selected = ep;
      _pruneFiltersForEpisode(groups, ep);
    });
  }

  /// Purpose: Drop only the specific active filter entries that leave zero matching releases on `ep`.
  /// Inputs: Episode release buckets `groups` and target episode index `ep`.
  /// Returns: None.
  /// Side effects: Mutates `filters` in place.
  /// Notes: Evaluates in priority order (`Team` → `Language` → `Quality` → `Codec`) so compatible higher-priority choices survive when only a single dimension (e.g. codec) differs.
  void _pruneFiltersForEpisode(Map<int, List<Release>> groups, int ep) {
    final nextAll = groups[ep] ?? const <Release>[];
    if (filters.isEmpty || nextAll.isEmpty) return;
    var candidates = nextAll;
    for (var i = 0; i < 4; i++) {
      final wanted = filters[i];
      if (wanted == null) continue;
      final narrowed = candidates.where((r) => r.tags[i] == wanted).toList();
      if (narrowed.isEmpty) {
        filters.remove(i);
      } else {
        candidates = narrowed;
      }
    }
  }

  /// Purpose: Build the full-width equal-column episode grid with collapsible long-series support.
  /// Inputs: Theme, episode release buckets and sorted episode numbers.
  /// Returns: Episode selector widget subtree.
  /// Side effects: Tapping switches `selected` episode or expands/collapses long lists.
  /// Notes: Uses `LayoutBuilder` equal-width columns so rows align flush with both edges.
  Widget _buildEpisodeSelector(
    ThemeData theme,
    Map<int, List<Release>> groups,
    List<int> episodes,
    Set<int> localEpisodes,
  ) {
    final scheme = theme.colorScheme;
    final reviewCount = groups[-1]?.length ?? 0;
    final extrasCount = groups[0]?.length ?? 0;
    final numbered = episodes.where((ep) => ep > 0).toList();
    final shown = _visibleNumberedEpisodes(numbered);
    final isCollapsible = numbered.length > _episodeCollapseThreshold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              tr('集数', 'Episodes'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (reviewCount > 0 || selected == -1)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: _specialEpisodeChip(
                  theme,
                  selected: selected == -1,
                  label: reviewCount > 0
                      ? '${tr('待确认', 'Review')} ($reviewCount)'
                      : tr('待确认', 'Review'),
                  accent: scheme.tertiaryContainer,
                  onAccent: scheme.onTertiaryContainer,
                  onTap: () => _selectEpisode(groups, -1),
                ),
              ),
            if (extrasCount > 0 || selected == 0)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: _specialEpisodeChip(
                  theme,
                  selected: selected == 0,
                  label: extrasCount > 0
                      ? '${tr('特别篇', 'Extras')} ($extrasCount)'
                      : tr('特别篇', 'Extras'),
                  accent: scheme.secondaryContainer,
                  onAccent: scheme.onSecondaryContainer,
                  onTap: () => _selectEpisode(groups, 0),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            const gap = 6.0;
            final cols = ((box.maxWidth + gap) / (48 + gap)).floor().clamp(
              3,
              8,
            );
            final rowCount = (shown.length / cols).ceil();
            return Column(
              children: [
                for (var r = 0; r < rowCount; r++) ...[
                  if (r > 0) const SizedBox(height: gap),
                  Row(
                    children: [
                      for (var c = 0; c < cols; c++) ...[
                        if (c > 0) const SizedBox(width: gap),
                        Expanded(
                          child: r * cols + c < shown.length
                              ? _episodePill(
                                  theme,
                                  episode: shown[r * cols + c],
                                  isSelected: selected == shown[r * cols + c],
                                  hasSources:
                                      groups.containsKey(shown[r * cols + c]) ||
                                      localEpisodes.contains(
                                        shown[r * cols + c],
                                      ),
                                  hasLocal: localEpisodes.contains(
                                    shown[r * cols + c],
                                  ),
                                  isWatched:
                                      a.episodeStatuses[shown[r * cols + c]] ==
                                      EpisodeStatus.watched,
                                  onTap: () =>
                                      _selectEpisode(groups, shown[r * cols + c]),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
        if (isCollapsible) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('toggleEpisodesExpand'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              onPressed: () =>
                  setState(() => episodesExpanded = !episodesExpanded),
              icon: Icon(
                episodesExpanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
              ),
              label: Text(
                episodesExpanded
                    ? tr('收起集数', 'Collapse')
                    : tr(
                        '展开全部（共 ${numbered.length} 集）',
                        'Show all (${numbered.length})',
                      ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Purpose: Build a tonal pill for Review or Extras buckets.
  /// Inputs: Theme, active flag, label, accent colors and tap handler.
  /// Returns: Compact pill widget.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _specialEpisodeChip(
    ThemeData theme, {
    required bool selected,
    required String label,
    required Color accent,
    required Color onAccent,
    required VoidCallback onTap,
  }) {
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primary : accent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? scheme.onPrimary : onAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  /// Purpose: Build one full-cell numbered episode selector pill.
  /// Inputs: Theme, episode number, selection/availability/watched flags and tap handler.
  /// Returns: Compact tactile episode button.
  /// Side effects: None.
  /// Notes: Uses a subtle bottom bar for watched state so it never clashes with selection state.
  Widget _episodePill(
    ThemeData theme, {
    required int episode,
    required bool isSelected,
    required bool hasSources,
    required bool hasLocal,
    required bool isWatched,
    required VoidCallback onTap,
  }) {
    final scheme = theme.colorScheme;
    final bg = isSelected
        ? scheme.primary
        : hasSources
        ? scheme.secondaryContainer
        : Colors.transparent;
    final fg = isSelected
        ? scheme.onPrimary
        : hasSources
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant.withValues(alpha: 0.7);
    final border = isSelected || hasSources
        ? BorderSide.none
        : BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.75));

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${tr('第', 'Ep')} $episode',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: border,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$episode',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontWeight: isSelected || hasSources
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (hasLocal) ...[
                        const SizedBox(width: 2),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? scheme.onPrimary
                                : scheme.tertiary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isWatched) ...[
                    const SizedBox(height: 2),
                    Container(
                      width: 14,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? scheme.onPrimary.withValues(alpha: 0.85)
                            : scheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Purpose: Build a single clean release card with full-width title, filtered tags and magnet action.
  /// Inputs: Theme, release item, stable key and saved preferences.
  /// Returns: Styled release card widget.
  /// Side effects: Tapping opens web page; magnet copies BEP-9 URI; star saves preference; edit overrides episode.
  /// Notes: Omits `-` placeholder tags and exposes `api.downloadTarget` for Phase 2 readiness.
  Widget _buildReleaseCard(
    ThemeData theme, {
    required Release release,
    required String releaseKey,
    required Object? prefs,
  }) {
    final scheme = theme.colorScheme;
    final page = api.pageLink(release);
    final download = api.downloadTarget(release);
    final isPreferred = jsonEncode(prefs) == jsonEncode(release.tags);
    final tags = release.tags;
    final date = release.createdAt.split('T').first;
    final metaParts = [
      if (release.provider.isNotEmpty) release.provider,
      if (release.size > 0)
        '${(release.size / 1048576).toStringAsFixed(1)} MiB',
      if (date.isNotEmpty) date,
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPreferred
              ? scheme.primary.withValues(alpha: 0.55)
              : scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: page == null ? null : () => openPage(page),
        onLongPress: busy ? null : () => correct(release, releaseKey),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      release.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (page != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 2),
                      child: Icon(
                        Icons.open_in_new,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (tags.any((t) => t != '-')) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < tags.length; i++)
                      if (tags[i] != '-')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: i == 0
                                ? scheme.secondaryContainer
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            tags[i],
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: i == 0
                                  ? scheme.onSecondaryContainer
                                  : scheme.onSurfaceVariant,
                              fontWeight: i == 0
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (DownloadCapability.isSupported &&
                      download != null &&
                      (download.kind == ResourceTargetKind.magnet ||
                          download.kind == ResourceTargetKind.httpMedia))
                    _buildReleaseDownloadButton(
                      theme,
                      release: release,
                      releaseKey: releaseKey,
                      download: download,
                    ),
                  if (download != null &&
                      download.kind == ResourceTargetKind.magnet)
                    IconButton(
                      tooltip: tr('复制磁力链接', 'Copy magnet link'),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.link,
                        size: 19,
                        color: scheme.onSurfaceVariant,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: download.uri.toString()),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.maybeOf(context)
                          ?..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                tr('已复制磁力链接', 'Magnet link copied'),
                              ),
                            ),
                          );
                      },
                    ),
                  IconButton(
                    tooltip: tr('记住来源偏好', 'Remember source preferences'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 34,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      isPreferred ? Icons.star : Icons.star_outline,
                      size: 19,
                      color: isPreferred
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            setState(() => busy = true);
                            try {
                              await save({
                                'preferences': isPreferred
                                    ? null
                                    : release.tags,
                              });
                            } catch (_) {
                              failed = true;
                            } finally {
                              if (mounted) setState(() => busy = false);
                            }
                          },
                  ),
                  IconButton(
                    tooltip: tr('指定剧集', 'Assign episode'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 34,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed: busy ? null : () => correct(release, releaseKey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Purpose: Build an inline download / progress / play action for one release card.
  /// Inputs: Theme, release item, stable key and resolved `ResourceTarget`.
  /// Returns: Compact icon button reflecting live download state.
  /// Side effects: Starts, resumes, opens queue, or launches offline playback.
  /// Notes: Only rendered when `DownloadCapability.isSupported`.
  Widget _buildReleaseDownloadButton(
    ThemeData theme, {
    required Release release,
    required String releaseKey,
    required ResourceTarget download,
  }) {
    final scheme = theme.colorScheme;
    final dlService = MyAnimeDownloadService.instance;
    final task = dlService.state.findTask(
      releaseKey: releaseKey,
      uri: download.uri.toString(),
    );
    final completedEntry =
        (task != null && task.status == DownloadTaskStatus.completed
            ? dlService
                  .allLibraryEntries()
                  .where((e) => e.taskId == task.id)
                  .firstOrNull
            : null) ??
        dlService
            .entriesForAnime(a.id)
            .where((e) => e.releaseKey == releaseKey)
            .firstOrNull;

    if (completedEntry != null) {
      return IconButton(
        tooltip: tr('离线播放', 'Play offline'),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        icon: Icon(Icons.play_circle_filled, size: 20, color: scheme.primary),
        onPressed: () => dlService.openLocalEntryInPlayer(
          context,
          entry: completedEntry,
          anime: a,
          playlistEntries: dlService.entriesForAnime(a.id),
        ),
      );
    }

    if (task != null && task.isActive) {
      return IconButton(
        tooltip: tr('下载中（点击查看）', 'Downloading (view queue)'),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        icon: SizedBox(
          width: 17,
          height: 17,
          child: CircularProgressIndicator(
            value: task.progress,
            strokeWidth: 2.2,
          ),
        ),
        onPressed: () => Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute<void>(builder: (_) => const DownloadsPage())),
      );
    }

    if (task != null && task.status == DownloadTaskStatus.paused) {
      return IconButton(
        tooltip: tr('继续下载', 'Resume download'),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        icon: Icon(Icons.play_arrow_rounded, size: 20, color: scheme.primary),
        onPressed: () => dlService.resume(task.id),
      );
    }

    return IconButton(
      key: ValueKey('downloadRelease-$releaseKey'),
      tooltip: tr('下载本集', 'Download episode'),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      padding: EdgeInsets.zero,
      icon: Icon(Icons.download_outlined, size: 19, color: scheme.primary),
      onPressed: () => _enqueueDownload(release, releaseKey, download),
    );
  }

  /// Purpose: Build clean offline-ready local playback cards for the selected episode.
  /// Inputs: Theme, selected episode local entries and full anime playlist entries.
  /// Returns: List of tonal playback cards.
  /// Side effects: Tapping Play opens `AnimePlayerPage` with auto-discovered sidecar subtitles.
  /// Notes: Works completely offline even when no online resource provider is bound.
  List<Widget> _buildLocalReadyCards(
    ThemeData theme,
    List<LocalLibraryEntry> selectedEntries,
    List<LocalLibraryEntry> allAnimeEntries,
  ) {
    if (selectedEntries.isEmpty) return const [];
    final scheme = theme.colorScheme;
    final dlService = MyAnimeDownloadService.instance;
    return [
      for (final entry in selectedEntries)
        Builder(
          builder: (context) {
            final lib = dlService.hub?.libraryById(entry.libraryId);
            final isSmb = lib?.profile.kind == MediaLibraryKind.smb;
            final zh = Localizations.localeOf(context).languageCode == 'zh';
            final display = formatLibraryEntryDisplay(entry, anime: a, zh: zh);
            final resume = MyAnimeDownloadService.effectivePlaybackProgress(
              entry,
              _playbackProgress,
            );
            final otherTargets = dlService.writableTargetLibraries(
              excludeLibraryId: entry.libraryId,
            );
            final needsCacheToShare = dlService.requiresTempCopyToShare(entry);
            final sourceTag = isSmb
                ? (entry.libraryName.isNotEmpty
                      ? '${entry.libraryName} (SMB)'
                      : 'SMB')
                : (entry.libraryName.isNotEmpty &&
                          entry.libraryId != 'local_default'
                      ? entry.libraryName
                      : tr('本地就绪', 'Ready offline'));
            return Card(
              key: ValueKey('localReady-${entry.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              color: scheme.secondaryContainer.withValues(alpha: 0.55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isSmb
                              ? Icons.dns_outlined
                              : Icons.offline_pin_rounded,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                display.headline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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
                              ],
                              const SizedBox(height: 2),
                              Text(
                                [
                                  sourceTag,
                                  if (entry.media.sizeBytes > 0)
                                    '${(entry.media.sizeBytes / 1048576).toStringAsFixed(1)} MB',
                                  if (entry.media.subtitles.isNotEmpty)
                                    tr(
                                      '${entry.media.subtitles.length} 外挂字幕',
                                      '${entry.media.subtitles.length} sidecar subs',
                                    ),
                                  if (resume != null)
                                    tr(
                                      '上次看到 ${formatPlaybackClock(resume.position)}',
                                      'Resume ${formatPlaybackClock(resume.position)}',
                                    ),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilledButton.icon(
                          key: ValueKey('playLocal-${entry.id}'),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () async {
                            await dlService.openLocalEntryInPlayer(
                              context,
                              entry: entry,
                              anime: a,
                              playlistEntries: allAnimeEntries,
                            );
                            await _reloadPlaybackProgress();
                          },
                          icon: Icon(
                            resume != null
                                ? Icons.play_circle
                                : Icons.play_arrow_rounded,
                            size: 18,
                          ),
                          label: Text(
                            resume != null
                                ? tr('续播', 'Resume')
                                : tr('播放', 'Play'),
                          ),
                        ),
                        PopupMenuButton<String>(
                          iconSize: 20,
                          onSelected: (act) async {
                            if (act == 'copyToLibrary') {
                              final canDelete =
                                  entry.managedCopy &&
                                  !(lib?.profile.readOnly ?? false);
                              final res = await showCopyToLibraryPickerDialog(
                                context,
                                title: '${a.displayTitle} · ${display.headline}',
                                itemCount: 1,
                                targets: otherTargets,
                                canDeleteSource: canDelete,
                              );
                              if (res == null || !context.mounted) return;
                              await dlService.enqueueLibraryTransfer(
                                entry: entry,
                                targetLibraryId: res.targetId,
                                deleteSourceAfterCopy: res.deleteSource,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.maybeOf(context)
                                ?..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.deleteSource
                                          ? tr(
                                              '已开始后台移动到目标媒体库',
                                              'Moving to target library in background',
                                            )
                                          : tr(
                                              '已开始后台复制到目标媒体库',
                                              'Copying to target library in background',
                                            ),
                                    ),
                                    action: SnackBarAction(
                                      label: tr('查看进度', 'Progress'),
                                      onPressed: () {
                                        if (!context.mounted) return;
                                        Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).push<void>(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const MediaLibraryPage(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                            } else if (act == 'reveal') {
                              await dlService.revealOrShareEntry(
                                entry,
                                context: context,
                              );
                            } else if (act == 'unlink') {
                              await dlService.deleteLibraryEntry(
                                entry.id,
                                entry: entry,
                                deleteFiles: false,
                              );
                            } else if (act == 'delete') {
                              await dlService.deleteLibraryEntry(
                                entry.id,
                                entry: entry,
                                deleteFiles: true,
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            if (otherTargets.isNotEmpty)
                              PopupMenuItem(
                                value: 'copyToLibrary',
                                child: Text(
                                  tr('复制到其他媒体库…', 'Copy to another library…'),
                                ),
                              ),
                            PopupMenuItem(
                              value: 'reveal',
                              child: Text(
                                needsCacheToShare
                                    ? tr(
                                        '分享 / 发送副本（需先缓存）',
                                        'Share copy (caches first)',
                                      )
                                    : tr('打开位置 / 分享', 'Reveal / Share'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'unlink',
                              child: Text(tr('仅取消关联', 'Unlink only')),
                            ),
                            if (entry.managedCopy &&
                                !(lib?.profile.readOnly ?? false))
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  isSmb
                                      ? tr('删除 SMB 副本', 'Delete SMB copy')
                                      : tr('删除本地副本', 'Delete local copy'),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (resume != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: resume.fraction,
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
    ];
  }

  /// Purpose: Build a compact rounded metadata or action tag in the Watch header.
  /// Inputs: Theme, label, background color, optional foreground color, icon and tap callback.
  /// Returns: Compact pill widget.
  /// Side effects: Calls `onTap` when interactive.
  /// Notes: Houses the active resource source pill and compact custom HTTP(S) watch link pill.
  Widget _headerTag(
    ThemeData theme,
    String text,
    Color background, {
    Color? foreground,
    IconData? icon,
    IconData? trailingIcon,
    VoidCallback? onTap,
  }) {
    final fg = foreground ?? theme.colorScheme.onSurfaceVariant;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 4),
            Icon(trailingIcon, size: 13, color: fg),
          ],
        ],
      ),
    );
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }

  /// Purpose: Render the clean Watch screen with episode grid and filtered release list.
  /// Inputs: Build context.
  /// Returns: Adaptive single-column or narrower-left two-pane Watch screen.
  /// Side effects: User taps select episodes, open links, copy magnets or open settings.
  /// Notes: Store builds return `SizedBox.shrink()`.
  @override
  Widget build(BuildContext context) {
    if (!AppFlavor.isFull) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bindingOffsets = {for (final b in activeBindings) b.id: b.offset};
    final explicitTeamOffsets = ResourceRefresh.teamOffsets(data);
    final inferredTeamOffsets = inferTeamOffsets(
      rows,
      start: a.startEpisode,
      end: a.endEpisode,
      offset: savedOffset,
      season: savedSeason,
      firstAirDate: a.firstAirDate,
    );

    final groups = <int, List<Release>>{};
    final seen = <String>{};
    final keys = <Release, String>{};
    for (final r in rows) {
      if (r.hash != null && !seen.add(r.hash!)) continue;
      final key = r.hash ?? jsonEncode([r.provider, r.providerId, r.title]);
      keys[r] = key;
      final correction = data['corrections'] is Json
          ? data['corrections'][key]
          : null;
      final mapped = r.mapEpisodes(
        a.startEpisode,
        a.endEpisode,
        offset: ResourceRefresh.resolveOffset(
          r,
          bindingOffsets: bindingOffsets,
          teamOffsets: explicitTeamOffsets,
          inferredTeamOffsets: inferredTeamOffsets,
          fallbackOffset: savedOffset,
        ),
        season: savedSeason,
      );
      if (mapped.isEmpty) continue;
      for (final ep
          in correction is int &&
                  correction >= a.startEpisode &&
                  correction <= (a.endEpisode ?? 99999)
              ? [correction]
              : mapped) {
        (groups[ep] ??= []).add(r);
      }
    }

    final all = groups[selected] ?? <Release>[];
    final prefs = data['preferences'];
    final visible = all
        .where((r) => filters.entries.every((f) => r.tags[f.key] == f.value))
        .toList();
    if (sizeSort) {
      visible.sort((x, y) => x.size.compareTo(y.size));
    } else if (prefs is List) {
      final scores = {
        for (final r in visible)
          r: r.tags.where((v) => v != '-' && prefs.contains(v)).length,
      };
      visible.sort((x, y) => scores[y]!.compareTo(scores[x]!));
    }

    final labels = [
      tr('字幕组', 'Team'),
      tr('语言', 'Language'),
      tr('画质', 'Quality'),
      tr('编码', 'Codec'),
    ];
    final dlService = MyAnimeDownloadService.instance;
    final localAnimeEntries = DownloadCapability.isSupported
        ? dlService.entriesForAnime(a.id)
        : const <LocalLibraryEntry>[];
    final localEpisodes = <int>{
      for (final e in localAnimeEntries)
        if (e.isExtra) 0 else if (e.episode != null) e.episode!,
    };
    final selectedLocalEntries = DownloadCapability.isSupported
        ? dlService.entriesForEpisode(a.id, selected)
        : const <LocalLibraryEntry>[];
    final activeDownloadsCount = DownloadCapability.isSupported
        ? dlService.state.activeTaskCount
        : 0;

    final episodes = <int>{
      if (a.endEpisode != null && a.endEpisode! - a.startEpisode < 500)
        for (var i = a.startEpisode; i <= a.endEpisode!; i++) i,
      ...groups.keys,
      ...localEpisodes,
      selected,
    }.toList()..sort();

    final watchPage = AnimeEpisodeService.watchPage(a.watchUrl);
    final hasQuery = activeBindings.isNotEmpty;
    final hasAnyContent = hasQuery || localAnimeEntries.isNotEmpty;
    final sourceBadge = activeBindings.length > 1
        ? '${widget.sources[source]!.name} (${activeBindings.length})'
        : widget.sources[source]!.name;
    final distinctOffsets = {for (final b in activeBindings) b.offset};
    final alignCaption = [
      if (savedSeason != null) 'S$savedSeason',
      if (distinctOffsets.length > 1)
        tr('独立偏移', 'Per-binding')
      else if ((distinctOffsets.firstOrNull ?? savedOffset) != 0)
        tr(
          '偏移 ${distinctOffsets.firstOrNull ?? savedOffset}',
          'Offset ${distinctOffsets.firstOrNull ?? savedOffset}',
        ),
    ].join(' · ');

    final controls = <Widget>[
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            a.displayTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (a.season.trim().isNotEmpty)
            _headerTag(theme, a.season.trim(), scheme.surfaceContainerHigh),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _headerTag(
            theme,
            sourceBadge,
            scheme.primaryContainer,
            foreground: scheme.onPrimaryContainer,
          ),
          if (watchPage != null)
            _headerTag(
              theme,
              watchPage.host,
              scheme.secondaryContainer,
              foreground: scheme.onSecondaryContainer,
              icon: Icons.language,
              trailingIcon: Icons.open_in_new,
              onTap: () => openPage(watchPage),
            ),
          if (alignCaption.isNotEmpty)
            _headerTag(
              theme,
              alignCaption,
              scheme.surfaceContainerHigh,
              onTap: busy ? null : () => openConfigure(),
            ),
        ],
      ),
      if (busy) ...[
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: const LinearProgressIndicator(),
        ),
      ],
      if (stale) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(Icons.schedule, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('缓存已过期', 'Cached results have expired'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
      if (failed) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                size: 18,
                color: scheme.onErrorContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(
                    '操作失败，请检查网络。若记录已变更，请重新打开。',
                    'Check network. Reopen if the record changed.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      if (!hasQuery && !busy) ...[
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('尚未匹配资源来源', 'No resource source matched yet'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    '前往配置页选择匹配条目、按标题多选或调整集数偏移。',
                    'Open match settings to bind subjects, add keyword searches or align episodes.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () => openConfigure(),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(tr('去匹配与配置', 'Match & configure')),
                ),
                if (DownloadCapability.isSupported) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _importLocalEpisode,
                    icon: const Icon(Icons.video_file_outlined, size: 18),
                    label: Text(tr('导入本地视频文件', 'Import local video')),
                  ),
                ],
                if (choices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final c in choices.take(4))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          'ID ${c.id}',
                          if (c.date.isNotEmpty) c.date,
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: busy ? null : () => load(quickBind: c),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
      if (hasAnyContent) ...[
        const SizedBox(height: 12),
        _buildEpisodeSelector(theme, groups, episodes, localEpisodes),
      ],
    ];

    final results = <Widget>[
      ..._buildLocalReadyCards(theme, selectedLocalEntries, localAnimeEntries),
      if (hasQuery) ...[
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${visible.length} ${tr('个来源', visible.length == 1 ? 'source' : 'sources')}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (filters.isNotEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => setState(filters.clear),
                      child: Text(tr('清除筛选', 'Clear')),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            FilterChip(
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              avatar: const Icon(Icons.swap_vert, size: 16),
              label: Text(tr('按大小', 'Size')),
              selected: sizeSort,
              onSelected: (v) => setState(() => sizeSort = v),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PopupMenuButton<String>(
                    onSelected: (v) => setState(() {
                      if (v.isEmpty) {
                        filters.remove(i);
                      } else {
                        filters[i] = v;
                      }
                    }),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: '', child: Text(tr('全部', 'All'))),
                      for (final v in all.map((r) => r.tags[i]).toSet())
                        PopupMenuItem(value: v, child: Text(v)),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: filters.containsKey(i)
                            ? scheme.secondaryContainer
                            : scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            filters[i] ?? labels[i],
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: filters.containsKey(i)
                                  ? scheme.onSecondaryContainer
                                  : scheme.onSurface,
                              fontWeight: filters.containsKey(i)
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_drop_down,
                            size: 18,
                            color: filters.containsKey(i)
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty && !busy)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                all.isEmpty
                    ? tr('本集暂无可用来源', 'No sources found for this episode')
                    : (filters.isNotEmpty
                          ? tr(
                              '没有符合筛选条件的来源',
                              'No sources match the active filters',
                            )
                          : tr('本集暂无可用来源', 'No sources found for this episode')),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final r in visible)
            _buildReleaseCard(
              theme,
              release: r,
              releaseKey: keys[r]!,
              prefs: prefs,
            ),
        if (cursor != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: OutlinedButton(
              onPressed: busy ? null : () => load(more: true),
              child: Text(tr('加载更多', 'Load more')),
            ),
          ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: widget.sources.length == 1
            ? Text(tr('观看', 'Watch'))
            : DropdownButton<String>(
                value: source,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: [
                  for (final item in widget.sources.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(item.value.name),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (key) {
                        if (key != null && key != source) {
                          api.close();
                          setState(() => openSource(key));
                        }
                      },
              ),
        actions: [
          if (DownloadCapability.isSupported)
            IconButton(
              key: const ValueKey('watchDownloadsButton'),
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(builder: (_) => const DownloadsPage()),
              ),
              tooltip: tr('下载与本地库', 'Downloads & local library'),
              icon: Badge(
                isLabelVisible: activeDownloadsCount > 0,
                label: Text('$activeDownloadsCount'),
                child: const Icon(Icons.download_outlined),
              ),
            ),
          IconButton(
            key: const ValueKey('watchMatchSettings'),
            onPressed: busy ? null : () => openConfigure(),
            icon: const Icon(Icons.tune_rounded),
            tooltip: tr('匹配与对齐', 'Match & alignment'),
          ),
          IconButton(
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
            tooltip: tr('刷新', 'Refresh'),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final screen = MediaQuery.sizeOf(context);
            const padding = EdgeInsets.all(14);
            if (!hasAnyContent ||
                !useDetailTwoPane(box.maxWidth, screen.height)) {
              return ListView(
                padding: padding,
                children: [
                  ...controls,
                  if (results.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1),
                    ),
                  ...results,
                ],
              );
            }
            // Narrower episode pane gives long release titles ample horizontal room.
            final leftWidth = (box.maxWidth * 0.30).clamp(220.0, 280.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: leftWidth,
                  child: ListView(
                    key: const ValueKey('resourceEpisodes'),
                    primary: false,
                    padding: padding,
                    children: controls,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: ListView(
                    key: ValueKey('resourceResults-$source-$selected'),
                    primary: false,
                    padding: padding,
                    children: results,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
