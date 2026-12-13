import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:myapps_resources/myapps_resources.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/flavor.dart';
import '../../../shared/utils/season_label.dart';
import '../models/anime.dart';
import '../services/anime_storage.dart';

class ResourcePicker extends StatefulWidget {
  final Anime anime;
  final Map<String, Source> sources;

  /// Purpose: Open resource selection for a single anime.
  /// Inputs: Current record.
  /// Returns: Resource page.
  /// Side effects: None.
  /// Notes: No globally addressable route.
  const ResourcePicker({
    super.key,
    required this.anime,
    this.sources = resourceSources,
  });

  /// Purpose: Allocate an isolated search session.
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

  /// Purpose: Namespace synchronized fields by adapter.
  /// Inputs: Selected source.
  /// Returns: Stable extension key.
  /// Side effects: None.
  /// Notes: Never use display names for persistence.
  String get storageKey => 'resource:$source';

  /// Purpose: Detect metadata edits that invalidate an automatic match.
  /// Inputs: Current anime.
  /// Returns: Stable lookup identity.
  /// Side effects: None.
  /// Notes: Explicit bindings survive title edits.
  String get identity => jsonEncode([
    a.title,
    a.titleJa,
    a.season,
    a.firstAirDate?.toIso8601String(),
    a.externalMeta?.titleEn,
    a.externalMeta?.titleRomaji,
    a.externalMeta?.synonyms,
  ]);

  late int selected = a.startEpisode;
  Json data = {};
  String query = '';

  bool busy = false, failed = false, stale = false, sizeSort = false;
  List<Subject> choices = [];
  List<Release> rows = [];
  final filters = <int, String>{};
  final search = TextEditingController();
  final offset = TextEditingController();
  final season = TextEditingController();

  /// Purpose: Select the localized label.
  /// Inputs: Chinese and English text.
  /// Returns: Display string.
  /// Side effects: Reads locale.
  /// Notes: English fallback.
  String tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  /// Purpose: Restore binding and fresh cache before network access.
  /// Inputs: Anime extension and metadata.
  /// Returns: None.
  /// Side effects: Starts lookup in full builds.
  /// Notes: Unrecognized cache formats are ignored.
  @override
  void initState() {
    super.initState();
    if (!AppFlavor.isFull) return;
    openSource(source);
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
    final id = api.identify(
      [
        a.infoUrl,
        a.watchUrl,
        ...?a.externalMeta?.ratings.map((e) => e.sourceUrl),
      ].nonNulls,
    );
    query = data['binding'] is String ? data['binding'] : id ?? '';
    if (data['cache'] case {
      'identity': String savedIdentity,
      'query': String cachedQuery,
    } when query.isEmpty && savedIdentity == identity) {
      query = cachedQuery;
    }
    search.text = query.isEmpty ? a.displayTitle : query;
    offset.text = '${data['offset'] ?? 0}';
    season.text = '${data['season'] ?? seasonOrdinal(a.season) ?? ''}';
    if (data['cache'] case {
      'query': String key,
      'at': String at,
      'items': List items,
      'next': final next,
    } when key == query && query.isNotEmpty) {
      final time = DateTime.tryParse(at);
      if (time != null) {
        rows = items
            .whereType<Json>()
            .where((r) => r['title'] is String)
            .take(100)
            .map(Release.new)
            .toList();

        cursor = next is String ? next : null;
        final age = DateTime.now().toUtc().difference(time);
        stale = age.isNegative || age >= const Duration(hours: 1);
        if (!stale) return;
      }
    }
    load();
  }

  /// Purpose: Cancel work on navigation away.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Closes network and text controllers.
  /// Notes: Pending callbacks guard mounted state.
  @override
  void dispose() {
    if (AppFlavor.isFull) api.close();
    search.dispose();
    offset.dispose();
    season.dispose();
    super.dispose();
  }

  /// Purpose: Merge edits into the current stored anime.
  /// Inputs: Changed extension fields.
  /// Returns: Completion or stale-write error.
  /// Side effects: Queued storage write.
  /// Notes: Reject concurrent binding changes and retain unknown fields.
  Future<void> save(Json changes) async {
    if (!AppFlavor.isFull) return;
    final written = await AnimeStorage.updateRecord(a.id, (fresh) {
      final existing = fresh.extraJson[storageKey];
      if (existing != null && existing is! Json) return null;
      final old = existing as Json? ?? {};
      for (final key in [
        'binding',
        'offset',
        'season',
        'preferences',
        'corrections',
      ]) {
        if (jsonEncode(old[key]) != jsonEncode(data[key])) return null;
      }
      final next = {...old, ...changes};
      return fresh.copyWith().withExtraJson({
        ...fresh.extraJson,
        storageKey: next,
      });
    });
    if (!written) throw StateError('Stale record');
    data = {...data, ...changes};
    a = a.withExtraJson({...a.extraJson, storageKey: data});
  }

  /// Purpose: Resolve aliases, bind explicitly or fetch a resource page.
  /// Inputs: Optional user confirmation and pagination flag.
  /// Returns: Completion.
  /// Side effects: API calls, cache writes and UI updates.
  /// Notes: Failed refresh retains stale rows. Ambiguous candidates require selection.
  Future<void> load({String? bind, bool more = false}) async {
    if (!AppFlavor.isFull || busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (bind != null) {
        final value = bind.trim();
        final shift = int.tryParse(offset.text);
        final number = int.tryParse(season.text);
        if (value.isEmpty ||
            shift == null ||
            (season.text.isNotEmpty && (number == null || number < 1))) {
          throw const FormatException();
        }
        await save({
          'binding': value,
          'offset': shift,
          'season': number,
          if (value != query) 'corrections': {},
          'cache': null,
        });
        if (!mounted) return;
        query = value;
        search.text = value;
        rows = [];
        cursor = null;
        choices = [];
        filters.clear();

        stale = false;
      }
      if (query.isEmpty) {
        final meta = a.externalMeta;
        choices = await api.match(
          [
            a.title,
            a.titleJa,
            meta?.titleEn,
            meta?.titleRomaji,
            ...?meta?.synonyms,
          ].nonNulls,
          a.firstAirDate,
        );
        if (!mounted ||
            choices.isEmpty ||
            choices.first.score < 100 ||
            choices.where((e) => e.score == 100).length != 1) {
          return;
        }
        query = choices.first.id;
        search.text = query;
      }

      final response = await api.fetch(query, more ? cursor : null);
      if (!mounted) return;
      rows = [if (more) ...rows, ...response.items];

      cursor = response.next;
      stale = false;
      if (!more) {
        filters.clear();
        final cache = {
          'identity': identity,
          'query': query,
          'at': DateTime.now().toUtc().toIso8601String(),
          'next': cursor,
          'items': rows.map((r) => r.toJson()).toList(),
        };
        if (utf8.encode(jsonEncode(cache)).length <= 262144) {
          await save({'cache': cache});
        }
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

  /// Purpose: Confirm an ambiguous release or undo a manual correction.
  /// Inputs: Stable release key.
  /// Returns: Completion.
  /// Side effects: Prompts for and persists the canonical episode.
  /// Notes: Corrections belong to the active source and binding.
  Future<void> correct(String key) async {
    String input = '';
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('指定剧集', 'Assign episode')),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.number,
          onChanged: (v) => input = v,
          decoration: InputDecoration(
            hintText: '${a.startEpisode} – ${a.endEpisode ?? '…'}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, -1),
            child: Text(tr('恢复自动', 'Reset')),
          ),
          FilledButton(
            onPressed: () {
              final ep = int.tryParse(input);
              if (ep != null &&
                  ep >= a.startEpisode &&
                  ep <= (a.endEpisode ?? 99999)) {
                Navigator.pop(ctx, ep);
              }
            },
            child: Text(tr('确认', 'Confirm')),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    final changes = <String, dynamic>{
      if (data['corrections'] is Json) ...data['corrections'] as Json,
    };
    if (result == -1) {
      changes.remove(key);
    } else {
      changes[key] = result;
    }
    setState(() => busy = true);
    try {
      await save({'corrections': changes});
      if (result > 0) {
        selected = result;
        filters.clear();
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Purpose: Render episode coverage and independently selectable releases.
  /// Inputs: Current binding, cache, filters and selection.
  /// Returns: Scrollable picker.
  /// Side effects: User actions update preferences or open validated links.
  /// Notes: Store builds never expose controls.
  @override
  Widget build(BuildContext context) {
    if (!AppFlavor.isFull) return const SizedBox.shrink();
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
        offset: data['offset'] is int ? data['offset'] : 0,
        season: data['season'] is int
            ? data['season']
            : seasonOrdinal(a.season),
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
    final episodes = <int>{
      if (a.endEpisode != null && a.endEpisode! - a.startEpisode < 500)
        for (int i = a.startEpisode; i <= a.endEpisode!; i++) i,
      ...groups.keys,
      selected,
    }.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: widget.sources.length == 1
            ? Text(widget.sources[source]!.name)
            : DropdownButton<String>(
                value: source,
                isExpanded: true,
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
          IconButton(
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
            tooltip: tr('刷新', 'Refresh'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  a.displayTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  '${a.season} · ${query.isEmpty ? tr('请选择条目', 'Choose a subject') : '${data['binding'] == query ? tr('已绑定', 'Bound') : tr('自动匹配', 'Automatic')} · $query'}',
                ),
                ExpansionTile(
                  initiallyExpanded: query.isEmpty,
                  title: Text(tr('番剧绑定与集数修正', 'Binding and episode numbering')),
                  children: [
                    TextField(
                      controller: search,
                      enabled: !busy,
                      decoration: InputDecoration(
                        labelText: tr('ID 或搜索别名', 'ID or search alias'),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: season,
                            decoration: InputDecoration(
                              labelText: tr('季号（可选）', 'Season (optional)'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: offset,
                            decoration: InputDecoration(
                              labelText: tr(
                                '集数偏移（如 -12）',
                                'Episode offset (e.g. -12)',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    FilledButton(
                      onPressed: busy ? null : () => load(bind: search.text),
                      child: Text(tr('确认绑定并搜索', 'Confirm and search')),
                    ),
                    for (final c in choices)
                      ListTile(
                        title: Text(c.name),
                        subtitle: Text('${c.id} · ${c.date}'),
                        onTap: busy ? null : () => load(bind: c.id),
                      ),
                  ],
                ),
                if (busy) const LinearProgressIndicator(),
                if (stale) Text(tr('缓存已过期', 'Cached results have expired')),
                if (failed)
                  Text(
                    tr(
                      '操作失败，请检查输入和网络。若记录已变更，请重新打开。',
                      'Check input and network. Reopen if the record changed.',
                    ),
                  ),
                if (query.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final ep in episodes)
                        ChoiceChip(
                          selected: selected == ep,
                          onSelected: (_) => setState(() {
                            selected = ep;
                            filters.clear();
                          }),
                          label: Text(
                            ep == -1
                                ? tr('待确认', 'Review')
                                : ep == 0
                                ? tr('特别篇', 'Extras')
                                : '${a.episodeStatuses[ep] == EpisodeStatus.watched ? '✓ ' : ''}$ep${groups.containsKey(ep) ? '' : ' –'}',
                          ),
                        ),
                    ],
                  ),
                  const Divider(),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${visible.length} ${tr('个来源', visible.length == 1 ? 'source' : 'sources')}',
                      ),
                      ChoiceChip(
                        label: Text(tr('按大小', 'Size')),
                        selected: sizeSort,
                        onSelected: (v) => setState(() => sizeSort = v),
                      ),
                      for (int i = 0; i < labels.length; i++)
                        PopupMenuButton<String>(
                          onSelected: (v) => setState(() {
                            if (v.isEmpty) {
                              filters.remove(i);
                            } else {
                              filters[i] = v;
                            }
                          }),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: '',
                              child: Text(tr('全部', 'All')),
                            ),
                            for (final v in all.map((r) => r.tags[i]).toSet())
                              PopupMenuItem(value: v, child: Text(v)),
                          ],
                          child: Chip(
                            label: Text(filters[i] ?? labels[i]),
                            avatar: const Icon(Icons.arrow_drop_down),
                          ),
                        ),
                    ],
                  ),
                  for (final r in visible)
                    Card(
                      child: ListTile(
                        title: Text(
                          '${r.title}${api.pageLink(r) == null ? '' : ' ↗'}',
                        ),
                        subtitle: Text(
                          '${r.tags.join(' · ')}\n${r.provider} · ${(r.size / 1048576).toStringAsFixed(1)} MiB · ${r.createdAt.split('T').first}',
                        ),
                        isThreeLine: true,
                        leading: IconButton(
                          tooltip: tr('记住来源偏好', 'Remember source preferences'),
                          icon: Icon(
                            jsonEncode(prefs) == jsonEncode(r.tags)
                                ? Icons.star
                                : Icons.star_outline,
                          ),
                          onPressed: busy
                              ? null
                              : () async {
                                  setState(() => busy = true);
                                  try {
                                    await save({
                                      'preferences':
                                          jsonEncode(prefs) ==
                                              jsonEncode(r.tags)
                                          ? null
                                          : r.tags,
                                    });
                                  } catch (_) {
                                    failed = true;
                                  } finally {
                                    if (mounted) setState(() => busy = false);
                                  }
                                },
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: tr('指定剧集', 'Assign episode'),
                          onPressed: busy ? null : () => correct(keys[r]!),
                        ),
                        onLongPress: busy ? null : () => correct(keys[r]!),
                        onTap: api.pageLink(r) == null
                            ? null
                            : () async {
                                try {
                                  if (await launchUrl(
                                    api.pageLink(r)!,
                                    mode: LaunchMode.externalApplication,
                                  )) {
                                    return;
                                  }
                                } catch (_) {}
                                if (mounted) setState(() => failed = true);
                              },
                      ),
                    ),
                  if (cursor != null)
                    OutlinedButton(
                      onPressed: busy ? null : () => load(more: true),
                      child: Text(tr('加载更多', 'Load more')),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
