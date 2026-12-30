import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:myapps_resources/myapps_resources.dart';

import '../../../app/flavor.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/services/image_service.dart';
import '../../../shared/utils/detail_layout.dart';
import '../../../shared/utils/season_label.dart';
import '../models/anime.dart';
import '../services/anime_episode_service.dart';
import '../services/anime_search_service.dart';
import '../services/anime_storage.dart';
import '../services/metadata_update_service.dart';
import '../services/resource_refresh.dart';
import '../services/series_service.dart';
import 'anime_edit_page.dart';
import 'episode_offset_aligner.dart';

/// Active step inside [AnimeMatchPage].
enum AnimeMatchStep { search, configure }

/// Mutable draft state for one registered resource provider (e.g. Anime Garden).
class _ProviderDraft {
  final String key;
  final String name;
  final ResourceAdapter api;
  final List<ResourceBinding> selected = [];
  final List<ResourceMatch> discovered = [];
  final TextEditingController searchCtrl = TextEditingController();
  final Map<String, int> teamOffsets = {};
  final Set<String> manualOffsetBindings = {};
  String? activeBindingId;
  int offset = 0;
  int? season;
  bool loadingMatches = false;
  bool loadingPreview = false;
  bool dirty = false;
  bool previewFetched = false;
  String? previewNext;
  List<Release> previewRows = [];

  /// Purpose: Hold editable multi-binding, per-binding offset and team override state for one provider.
  /// Inputs: Registry key, display name and active adapter instance.
  /// Returns: Provider draft.
  /// Side effects: Allocates a text controller owned by the page state.
  /// Notes: Disposed together with `_AnimeMatchPageState`.
  _ProviderDraft({required this.key, required this.name, required this.api});

  /// Purpose: Return the binding currently focused in the alignment slider.
  /// Inputs: None.
  /// Returns: Active `ResourceBinding?` or null when no binding is selected.
  /// Side effects: None.
  /// Notes: Defaults to the first selected binding.
  ResourceBinding? get focusedBinding {
    if (selected.isEmpty) return null;
    if (activeBindingId != null) {
      final hit = selected.where((b) => b.id == activeBindingId).firstOrNull;
      if (hit != null) return hit;
    }
    return selected.first;
  }

  /// Purpose: Read the offset of the focused binding or provider default.
  /// Inputs: None.
  /// Returns: Integer offset.
  /// Side effects: None.
  /// Notes: None.
  int get activeOffset => focusedBinding?.offset ?? offset;

  /// Purpose: Update the offset of the focused binding (or provider default if none selected).
  /// Inputs: New integer offset and whether this change was user-initiated.
  /// Returns: None.
  /// Side effects: Updates `selected`, `offset` and marks dirty.
  /// Notes: Marks the binding manually edited so auto-alignment does not overwrite it.
  void setActiveOffset(int next, {bool manual = true}) {
    final target = focusedBinding;
    if (target == null) {
      offset = next;
    } else {
      final idx = selected.indexWhere((b) => b.id == target.id);
      if (idx >= 0) {
        selected[idx] = (id: target.id, label: target.label, offset: next);
        if (idx == 0) offset = next;
      }
      if (manual) manualOffsetBindings.add(target.id);
    }
    dirty = true;
  }

  /// Purpose: Release network adapter and text controller.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Closes adapter and disposes controller.
  /// Notes: Called once when leaving the page.
  void dispose() {
    api.close();
    searchCtrl.dispose();
  }
}

/// Full-screen unified search, fused metadata merge/edit and multi-provider
/// resource binding & episode alignment workflow.
class AnimeMatchPage extends StatefulWidget {
  final String? animeId;
  final NextSeasonPrefill? prefill;
  final AnimeMatchStep initialStep;
  final int initialTab;
  final bool autoSearch;
  final MergedAnimeCandidate? initialCandidate;
  final Map<String, Source> sources;

  /// Purpose: Open the unified full-screen search, edit and resource configuration workflow.
  /// Inputs: Optional `animeId`, `prefill`, `initialStep`, `initialTab` (`0` metadata, `1` resources), `autoSearch`, pre-fetched `initialCandidate` and provider registry.
  /// Returns: Full-screen adaptive page.
  /// Side effects: None until mounted.
  /// Notes: Store builds automatically render `AnimeEditPage` without online search or resource adapters.
  const AnimeMatchPage({
    super.key,
    this.animeId,
    this.prefill,
    this.initialStep = AnimeMatchStep.search,
    this.initialTab = 0,
    this.autoSearch = false,
    this.initialCandidate,
    this.sources = resourceSources,
  });

  /// Purpose: Create mutable state for the unified match page.
  /// Inputs: None.
  /// Returns: State instance.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  State<AnimeMatchPage> createState() => _AnimeMatchPageState();
}

class _AnimeMatchPageState extends State<AnimeMatchPage> {
  late AnimeMatchStep _step = widget.initialStep;
  late int _tab = widget.initialTab.clamp(0, 1);

  late bool _loadingRecord = widget.animeId != null || widget.prefill != null;
  bool _saving = false;
  Anime? _existing;
  int? _prevSeasonOffset;

  // Step 1 — Online metadata search state
  final _searchCtrl = TextEditingController();
  bool _searching = false;
  bool _mergedView = true;
  AnimeSearchProgress? _progress;
  String? _searchError;
  int _searchGen = 0;
  List<AnimeSearchResult> _rawResults = [];
  List<String> _queryVariants = const [];
  String? _searchLang;

  // Step 2 — Merged metadata candidate & fused form state
  MergedAnimeCandidate? _picked;
  bool _mergeExternalMeta = true;
  bool _externalMetaTouched = false;
  AnimeExternalMeta? _externalMeta;
  String? _infoUrl;

  // Editable field controllers (used both for direct manual edit and custom option)
  final _titleCtrl = TextEditingController();
  final _titleJaCtrl = TextEditingController();
  final _seasonCtrl = TextEditingController(text: defaultSeasonLabel);
  final _startEpCtrl = TextEditingController(text: '1');
  final _endEpCtrl = TextEditingController();
  final _airTimeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _watchUrlCtrl = TextEditingController();

  int? _airDayOfWeek;
  DateTime? _firstAirDate;
  String? _localCoverPath;
  String? _selectedCoverUrl; // Network cover URL to download on save

  // Tracks which fields have inline custom input expanded in conflict view
  final Set<String> _customExpanded = {};

  // Step 2 — Per-provider multi-select resource & alignment drafts
  final List<_ProviderDraft> _providers = [];
  bool _resourcesInitialized = false;

  /// Purpose: Select localized Chinese or English UI string.
  /// Inputs: Simplified Chinese and English labels.
  /// Returns: Localized string.
  /// Side effects: Reads locale from context.
  /// Notes: English fallback for non-Chinese locales.
  String tr(String zh, String en) =>
      Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

  /// Purpose: Load existing anime record, series continuation hints and provider drafts.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Reads storage and optionally triggers initial search or resource discovery.
  /// Notes: Store builds bypass all network and provider initialization.
  @override
  void initState() {
    super.initState();
    if (!AppFlavor.isFull) return;
    for (final entry in widget.sources.entries) {
      _providers.add(
        _ProviderDraft(
          key: entry.key,
          name: entry.value.name,
          api: entry.value.create(),
        ),
      );
    }
    _initData();
  }

  /// Purpose: Release owned controllers and resource adapters.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Closes network transports and disposes controllers.
  /// Notes: Flutter lifecycle override.
  @override
  void dispose() {
    _searchCtrl.dispose();
    _titleCtrl.dispose();
    _titleJaCtrl.dispose();
    _seasonCtrl.dispose();
    _startEpCtrl.dispose();
    _endEpCtrl.dispose();
    _airTimeCtrl.dispose();
    _notesCtrl.dispose();
    _watchUrlCtrl.dispose();
    for (final p in _providers) {
      p.dispose();
    }
    super.dispose();
  }

  /// Purpose: Hydrate record fields, prior-season episode count and saved provider bindings.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Reads `AnimeStorage`; may start online search or resource discovery.
  /// Notes: Safely tolerates missing records or prefill links.
  Future<void> _initData() async {
    if (widget.animeId == null && widget.prefill == null) {
      if (widget.initialCandidate case final preloaded?) {
        _selectMergedCandidate(preloaded);
      } else if (_step == AnimeMatchStep.configure && _tab == 1) {
        unawaited(_discoverResources());
      } else if (_step == AnimeMatchStep.search &&
          widget.autoSearch &&
          _searchCtrl.text.trim().isNotEmpty) {
        unawaited(_runMetadataSearch());
      }
      return;
    }
    try {
      final data = await AnimeStorage.load();
      final index = SeriesIndex.build(data.animes);
      Anime? found;
      if (widget.animeId != null) {
        found = data.animes.where((a) => a.id == widget.animeId).firstOrNull;
      }
      if (found != null) {
        _existing = found;
        _titleCtrl.text = found.title ?? '';
        _titleJaCtrl.text = found.titleJa ?? '';
        _seasonCtrl.text = found.season;
        _startEpCtrl.text = '${found.startEpisode}';
        _endEpCtrl.text = found.endEpisode?.toString() ?? '';
        _airDayOfWeek = found.airDayOfWeek;
        _airTimeCtrl.text = found.airTime ?? '';
        _firstAirDate = found.firstAirDate;
        _localCoverPath = found.coverImage;
        _notesCtrl.text = found.notes ?? '';
        _watchUrlCtrl.text = found.watchUrl ?? '';
        _infoUrl = found.infoUrl;
        _externalMeta = found.externalMeta;
        _searchCtrl.text = found.displayTitle;

        final prev = index.seriesOf(found.id)?.previousOf(found.id);
        if (prev?.endEpisode case final int prevEnd when prevEnd > 0) {
          final suggested = found.startEpisode - (prevEnd + 1);
          if (suggested != 0) _prevSeasonOffset = suggested;
        }
        _hydrateProvidersFrom(found);
      } else if (widget.prefill case final prefill?) {
        _titleCtrl.text = prefill.title ?? '';
        _titleJaCtrl.text = prefill.titleJa ?? '';
        _seasonCtrl.text = prefill.season;
        _searchCtrl.text = prefill.title ?? prefill.titleJa ?? '';
        final prev = index.animeById(prefill.linkToAnimeId);
        if (prev?.endEpisode case final int prevEnd when prevEnd > 0) {
          final suggested = 1 - (prevEnd + 1);
          if (suggested != 0) _prevSeasonOffset = suggested;
        }
      }
    } catch (_) {
      // Allow isolated widget tests without storage initialization.
    }

    if (!mounted) return;
    setState(() => _loadingRecord = false);

    if (widget.initialCandidate case final preloaded?) {
      _selectMergedCandidate(preloaded);
    } else if (_step == AnimeMatchStep.configure && _tab == 1) {
      unawaited(_discoverResources());
    } else if (_step == AnimeMatchStep.search &&
        (widget.autoSearch || (widget.prefill?.autoSearch ?? false)) &&
        _searchCtrl.text.trim().isNotEmpty) {
      unawaited(_runMetadataSearch());
    }
  }

  /// Purpose: Restore saved multi-bindings, offset, season and cached preview rows per provider.
  /// Inputs: Existing anime record.
  /// Returns: None.
  /// Side effects: Populates `_providers` drafts.
  /// Notes: Compatible with both v2.0.0 single `binding` and new multi-select `bindings`.
  void _hydrateProvidersFrom(Anime record) {
    final defaultSeason = seasonOrdinal(record.season);
    for (final p in _providers) {
      final raw = record.extraJson['resource:${p.key}'];
      final data = raw is Json ? raw : const <String, dynamic>{};
      p.offset = data['offset'] is int ? data['offset'] as int : 0;
      p.season = data['season'] is int ? data['season'] as int : defaultSeason;
      p.teamOffsets
        ..clear()
        ..addAll(ResourceRefresh.teamOffsets(data));
      p.selected
        ..clear()
        ..addAll(ResourceRefresh.bindings(p.api, record, data));
      p.activeBindingId = p.selected.firstOrNull?.id;
      for (final b in p.selected) {
        if (b.offset != 0) p.manualOffsetBindings.add(b.id);
      }
      if (data['cache'] case Json cached when cached['items'] is List) {
        p.previewRows = ResourceRefresh.cachedReleases(cached);
        p.previewNext = cached['next'] is String
            ? cached['next'] as String
            : null;
      }
      final base = stripSeasonMarkers(record.displayTitle);
      p.searchCtrl.text = base.isNotEmpty ? base : record.displayTitle;
    }
  }

  /// Purpose: Query all metadata sources in parallel and stream merged candidates.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Network calls via `AnimeSearchService.searchAll`; updates UI state.
  /// Notes: Ignores callbacks from superseded searches.
  Future<void> _runMetadataSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty || _searching) return;
    final lang = Localizations.localeOf(context).toLanguageTag();
    final gen = ++_searchGen;
    bool alive() => mounted && gen == _searchGen;

    setState(() {
      _searching = true;
      _progress = null;
      _searchError = null;
      _rawResults = [];
      _queryVariants = AnimeSearchService.queryVariants(q);
      _searchLang = lang;
    });

    try {
      final results = await AnimeSearchService.searchAll(
        q,
        preferredLanguage: lang,
        onProgress: (p) {
          if (alive()) setState(() => _progress = p);
        },
        onResults: (soFar) {
          if (alive()) setState(() => _rawResults = soFar);
        },
      );
      if (!alive()) return;
      setState(() {
        _rawResults = results;
        _progress = null;
        _searching = false;
        if (results.isEmpty) {
          _searchError = tr(
            '未找到匹配结果，可直接自定义手填。',
            'No results found. You can enter details manually.',
          );
        }
      });
    } catch (e) {
      if (!alive()) return;
      setState(() {
        _searching = false;
        _progress = null;
        if (_rawResults.isEmpty) _searchError = '$e';
      });
    }
  }

  /// Purpose: Return ranked high-confidence merged candidates for Step 1.
  /// Inputs: None.
  /// Returns: List of `MergedAnimeCandidate`.
  /// Side effects: None.
  /// Notes: Delegates to `AnimeSearchService.mergeResults`.
  List<MergedAnimeCandidate> get _mergedCandidates =>
      AnimeSearchService.mergeResults(
        _rawResults,
        queryVariants: _queryVariants,
        preferredLanguage: _searchLang,
      );

  /// Purpose: Enter Step 2 after selecting a merged candidate (or a single result).
  /// Inputs: Chosen `MergedAnimeCandidate`.
  /// Returns: None.
  /// Side effects: Pre-fills consensus/best metadata defaults and starts resource discovery.
  /// Notes: User can override any field or pick any alternative source in Tab 1.
  void _selectMergedCandidate(MergedAnimeCandidate candidate) {
    _picked = candidate;
    _customExpanded.clear();

    // Seed fields with best consensus/first value (only overwriting blank or when picked).
    final titleOpts = _stringChoices((r) => r.title);
    if (titleOpts.isNotEmpty) {
      _titleCtrl.text = titleOpts.first.value;
    } else if (_titleCtrl.text.trim().isEmpty) {
      _titleCtrl.text = candidate.displayTitle;
    }
    final jaOpts = _stringChoices((r) => r.titleJa);
    if (jaOpts.isNotEmpty) _titleJaCtrl.text = jaOpts.first.value;

    final inferredSeason =
        titleSeasonOrdinal(candidate.displayTitle) ??
        (candidate.titleJa == null
            ? null
            : titleSeasonOrdinal(candidate.titleJa!));
    if (inferredSeason != null &&
        inferredSeason > 1 &&
        (_existing == null || _seasonCtrl.text.trim() == defaultSeasonLabel)) {
      _seasonCtrl.text = 'Season $inferredSeason';
    }

    final epOpts = _intChoices(
      (r) => r.episodes != null && r.episodes! > 0 ? r.episodes : null,
    );
    if (epOpts.isNotEmpty) {
      _endEpCtrl.text = '${epOpts.first.value}';
    }

    final dateOpts = _dateChoices();
    if (dateOpts.isNotEmpty) _firstAirDate = dateOpts.first.value;

    final dayOpts = _intChoices((r) => r.airDayOfWeek);
    if (dayOpts.isNotEmpty) {
      _airDayOfWeek = dayOpts.first.value;
    } else if (_firstAirDate != null && _airDayOfWeek == null) {
      _airDayOfWeek = _firstAirDate!.weekday;
    }

    final timeOpts = _stringChoices((r) => r.airTime);
    if (timeOpts.isNotEmpty) _airTimeCtrl.text = timeOpts.first.value;

    final notesOpts = _stringChoices((r) => r.summary);
    if (notesOpts.isNotEmpty && _notesCtrl.text.trim().isEmpty) {
      _notesCtrl.text = notesOpts.first.value;
    }

    // Prefer keeping existing local cover if editing; otherwise preselect best poster.
    final covers = _coverChoices();
    if (_localCoverPath == null && covers.isNotEmpty) {
      _selectedCoverUrl = covers.first.url;
    }

    // Pick best infoUrl (preferring bangumi.tv, then first non-empty).
    String? bestUrl;
    for (final item in candidate.items) {
      if (item.source == AnimeSearchSource.bangumi &&
          (item.sourceUrl?.isNotEmpty ?? false)) {
        bestUrl = item.sourceUrl;
        break;
      }
      bestUrl ??= item.sourceUrl?.isNotEmpty == true ? item.sourceUrl : null;
    }
    if (bestUrl != null) _infoUrl = bestUrl;

    _mergeExternalMeta = true;
    _externalMetaTouched = true;

    // Update provider default season & search keyword, then auto-discover.
    final nextSeason =
        seasonOrdinal(_seasonCtrl.text) ??
        inferredSeason ??
        _providers.firstOrNull?.season;
    final base = stripSeasonMarkers(_titleCtrl.text.trim());
    final seed = base.isNotEmpty ? base : _titleCtrl.text.trim();
    for (final p in _providers) {
      p.season ??= nextSeason;
      if (seed.isNotEmpty) p.searchCtrl.text = seed;
      // Auto-select trusted provider ID from merged candidate URLs if nothing bound yet.
      final id = p.api.identify(candidate.sourceUrls);
      if (id != null && !p.selected.any((b) => b.id == id)) {
        p.selected.insert(0, (
          id: id,
          label: candidate.displayTitle,
          offset: p.offset,
        ));
        p.activeBindingId ??= id;
        p.dirty = true;
      }
    }

    setState(() {
      _step = AnimeMatchStep.configure;
      _tab = 0;
    });
    _resourcesInitialized = false;
    unawaited(_discoverResources());
  }

  /// Purpose: Skip Step 1 search and enter Step 2 in direct manual-edit mode.
  /// Inputs: Optional target tab (`0` metadata, `1` resources).
  /// Returns: None.
  /// Side effects: Switches active step and triggers resource discovery when entering Tab 2.
  /// Notes: Copies typed search text into title for brand-new records.
  void _enterManualConfigure({int tab = 0}) {
    if (_existing == null &&
        _titleCtrl.text.trim().isEmpty &&
        _searchCtrl.text.trim().isNotEmpty) {
      _titleCtrl.text = _searchCtrl.text.trim();
    }
    final base = stripSeasonMarkers(_titleCtrl.text.trim());
    final seed = base.isNotEmpty ? base : _titleCtrl.text.trim();
    for (final p in _providers) {
      if (p.searchCtrl.text.trim().isEmpty && seed.isNotEmpty) {
        p.searchCtrl.text = seed;
      }
    }
    setState(() {
      _step = AnimeMatchStep.configure;
      _tab = tab;
    });
    if (tab == 1) unawaited(_discoverResources());
  }

  /// Purpose: Discover exact and suspected matches across every registered resource adapter.
  /// Inputs: Optional single provider to refresh with its search box text.
  /// Returns: Completion.
  /// Side effects: Calls `api.search(...)` on resource adapters and fetches alignment previews.
  /// Notes: Never contacts metadata databases.
  Future<void> _discoverResources([_ProviderDraft? only]) async {
    final targets = only != null ? [only] : _providers;
    if (only == null) {
      if (_resourcesInitialized) return;
      _resourcesInitialized = true;
    }
    for (final p in targets) {
      final rawQuery = p.searchCtrl.text.trim().isNotEmpty
          ? p.searchCtrl.text.trim()
          : stripSeasonMarkers(_titleCtrl.text.trim());
      if (rawQuery.isEmpty) continue;
      if (mounted) setState(() => p.loadingMatches = true);
      try {
        final hits = await p.api.search(rawQuery);
        if (!mounted) return;
        // Also ensure any trusted ID from merged URLs or existing record appears at top.
        final trustedLinks = <String>[
          ?_infoUrl,
          ...?_picked?.sourceUrls,
          ?_existing?.infoUrl,
        ];
        final trustedId = p.api.identify(trustedLinks);
        final list = <ResourceMatch>[...hits];
        if (trustedId != null && !list.any((m) => m.binding == trustedId)) {
          list.insert(0, (
            binding: trustedId,
            name: _titleCtrl.text.trim().isNotEmpty
                ? _titleCtrl.text.trim()
                : 'ID $trustedId',
            date: _firstAirDate?.toIso8601String().split('T').first ?? '',
            count: 0,
            sample: '',
            isKeyword: false,
          ));
        }
        // Sort exact trusted ID first, then keyword/subjects by release count.
        list.sort((a, b) {
          final aExact = trustedId != null && a.binding == trustedId ? 1 : 0;
          final bExact = trustedId != null && b.binding == trustedId ? 1 : 0;
          if (aExact != bExact) return bExact.compareTo(aExact);
          return b.count.compareTo(a.count);
        });
        setState(() {
          p.discovered
            ..clear()
            ..addAll(list);
          p.loadingMatches = false;
        });
        // Fetch live alignment preview if bindings are selected and preview is empty.
        if (p.selected.isNotEmpty && p.previewRows.isEmpty) {
          unawaited(_refreshPreview(p));
        }
      } catch (_) {
        if (mounted) setState(() => p.loadingMatches = false);
      }
    }
  }

  /// Purpose: Fetch merged sample releases and auto-align each unedited binding when a prior-season offset clearly fits better.
  /// Inputs: Provider draft.
  /// Returns: Completion.
  /// Side effects: Calls `ResourceRefresh.fetchMerged` and may auto-update per-binding offsets.
  /// Notes: Never overwrites a binding whose offset the user manually adjusted.
  Future<void> _refreshPreview(_ProviderDraft p) async {
    if (p.selected.isEmpty) {
      setState(() => p.previewRows = []);
      return;
    }
    setState(() => p.loadingPreview = true);
    try {
      final page = await ResourceRefresh.fetchMerged(p.api, p.selected);
      if (!mounted) return;
      final startEp = int.tryParse(_startEpCtrl.text.trim()) ?? 1;
      final endEp = int.tryParse(_endEpCtrl.text.trim());
      setState(() {
        p.previewRows = page.items;
        p.previewNext = page.next;
        p.previewFetched = true;
        p.loadingPreview = false;
        // Algorithm-first per-binding offset: if a prior season suggests an offset
        // and it matches strictly more releases for a binding than 1:1, adopt it automatically.
        final candidateOff = _prevSeasonOffset;
        if (candidateOff != null && candidateOff < 0) {
          for (var i = 0; i < p.selected.length; i++) {
            final b = p.selected[i];
            if (p.manualOffsetBindings.contains(b.id) || b.offset != 0) {
              continue;
            }
            final subset = p.selected.length == 1
                ? page.items
                : page.items.where((r) => r.sourceBinding == b.id).toList();
            if (subset.isEmpty) continue;
            int score(int off) => subset
                .where(
                  (r) => r
                      .mapEpisodes(
                        startEp,
                        endEp,
                        offset: off,
                        season: p.season,
                      )
                      .any((ep) => ep > 0),
                )
                .length;
            if (score(candidateOff) > score(0)) {
              p.selected[i] = (id: b.id, label: b.label, offset: candidateOff);
              if (i == 0) p.offset = candidateOff;
              p.dirty = true;
            }
          }
        }
      });
    } catch (_) {
      if (mounted) setState(() => p.loadingPreview = false);
    }
  }

  /// Purpose: Toggle one resource candidate in a provider's multi-select binding list.
  /// Inputs: Provider draft and candidate match.
  /// Returns: None.
  /// Side effects: Updates `p.selected`, focuses the newly checked binding and refreshes preview.
  /// Notes: Each newly checked binding starts at 0 and lets `_refreshPreview` auto-align if continuous.
  void _toggleProviderMatch(_ProviderDraft p, ResourceMatch match) {
    setState(() {
      final idx = p.selected.indexWhere((b) => b.id == match.binding);
      if (idx >= 0) {
        p.selected.removeAt(idx);
        p.manualOffsetBindings.remove(match.binding);
        if (p.activeBindingId == match.binding) {
          p.activeBindingId = p.selected.firstOrNull?.id;
        }
      } else {
        p.selected.add((id: match.binding, label: match.name, offset: 0));
        p.activeBindingId = match.binding;
      }
      p.dirty = true;
    });
    unawaited(_refreshPreview(p));
  }

  /// Purpose: Collect distinct string options for one metadata field across merged sources.
  /// Inputs: Field extractor callback.
  /// Returns: Deduplicated `(value, sources)` choices in order of appearance.
  /// Side effects: None.
  /// Notes: Used to distinguish consensus (1 choice) from divergence (2+ choices).
  List<({String value, List<String> sources})> _stringChoices(
    String? Function(AnimeSearchResult) pick,
  ) {
    final picked = _picked;
    if (picked == null) return const [];
    final map = <String, List<String>>{};
    for (final item in picked.items) {
      final raw = pick(item)?.trim() ?? '';
      if (raw.isEmpty) continue;
      (map[raw] ??= []).add(item.source);
    }
    return [for (final e in map.entries) (value: e.key, sources: e.value)];
  }

  /// Purpose: Collect distinct integer options for one metadata field across merged sources.
  /// Inputs: Field extractor callback.
  /// Returns: Deduplicated `(value, sources)` choices.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  List<({int value, List<String> sources})> _intChoices(
    int? Function(AnimeSearchResult) pick,
  ) {
    final picked = _picked;
    if (picked == null) return const [];
    final map = <int, List<String>>{};
    for (final item in picked.items) {
      final v = pick(item);
      if (v == null) continue;
      (map[v] ??= []).add(item.source);
    }
    return [for (final e in map.entries) (value: e.key, sources: e.value)];
  }

  /// Purpose: Collect distinct date options across merged sources.
  /// Inputs: None.
  /// Returns: Deduplicated `(value, sources)` date choices keyed by calendar day.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  List<({DateTime value, List<String> sources})> _dateChoices() {
    final picked = _picked;
    if (picked == null) return const [];
    final map = <String, ({DateTime value, List<String> sources})>{};
    for (final item in picked.items) {
      final d = item.firstAirDate;
      if (d == null) continue;
      final key = d.toIso8601String().split('T').first;
      final existing = map[key];
      if (existing != null) {
        existing.sources.add(item.source);
      } else {
        map[key] = (value: d, sources: [item.source]);
      }
    }
    return map.values.toList();
  }

  /// Purpose: Collect distinct cover URL options across merged sources.
  /// Inputs: None.
  /// Returns: Deduplicated `(url, source)` list.
  /// Side effects: None.
  /// Notes: Drives the side-by-side cover gallery in Tab 1.
  List<({String url, String source})> _coverChoices() {
    final picked = _picked;
    if (picked == null) return const [];
    final seen = <String>{};
    final out = <({String url, String source})>[];
    for (final item in picked.items) {
      final url = item.coverImageUrl?.trim() ?? '';
      if (url.isNotEmpty && seen.add(url)) {
        out.add((url: url, source: item.source));
      }
    }
    return out;
  }

  /// Purpose: Fold all merged sources' external metadata onto any existing metadata.
  /// Inputs: Base `AnimeExternalMeta?`.
  /// Returns: Combined external metadata or null.
  /// Side effects: None.
  /// Notes: Combines ratings, studios, genres, synonyms and relations from every merged source.
  AnimeExternalMeta? _buildMergedExternalMeta(AnimeExternalMeta? base) {
    final picked = _picked;
    if (picked == null || !_mergeExternalMeta) return base;
    var acc = base;
    for (final item in picked.items) {
      final next = AnimeSearchService.toExternalMeta(item);
      acc = acc?.mergedWith(next) ?? next;
    }
    return acc;
  }

  /// Purpose: Persist metadata edits, cover, watchUrl and all provider multi-bindings atomically.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Optionally downloads selected cover image and writes to `AnimeStorage`.
  /// Notes: Uses `AnimeEpisodeService.editWatchPage` so clearing `watchUrl` removes old mappings cleanly.
  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : _titleJaCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(tr('请先填写番剧标题', 'Please enter an anime title')),
          ),
        );
      setState(() => _tab = 0);
      return;
    }

    setState(() => _saving = true);
    try {
      var cover = _localCoverPath;
      if (_selectedCoverUrl != null) {
        final downloaded = await ImageService.saveImageFromUrl(
          _selectedCoverUrl!,
        );
        if (downloaded != null) cover = downloaded;
      }

      final startEp = int.tryParse(_startEpCtrl.text.trim()) ?? 1;
      final parsedEnd = int.tryParse(_endEpCtrl.text.trim());
      final endEp = parsedEnd != null && parsedEnd >= startEp
          ? parsedEnd
          : null;
      final season = _seasonCtrl.text.trim().isEmpty
          ? defaultSeasonLabel
          : _seasonCtrl.text.trim();
      final watchText = _watchUrlCtrl.text.trim();

      // Build resource extension patches for any configured provider.
      Map<String, dynamic> applyResources(Anime target) {
        final extra = <String, dynamic>{...target.extraJson};
        for (final p in _providers) {
          final storageKey = 'resource:${p.key}';
          final old = extra[storageKey] is Json
              ? Map<String, dynamic>.from(extra[storageKey] as Json)
              : <String, dynamic>{};
          if (!p.dirty &&
              !extra.containsKey(storageKey) &&
              p.selected.isEmpty) {
            continue;
          }
          if (!p.dirty) continue;
          final bindingPatch = ResourceRefresh.bindingFields(p.selected);
          final nextKey = ResourceRefresh.cacheKey(p.selected);
          final prevKey = ResourceRefresh.cacheKey(
            ResourceRefresh.bindings(p.api, target, old),
          );
          final updated = <String, dynamic>{
            ...old,
            ...bindingPatch,
            if (p.selected.isEmpty) 'offset': p.offset,
            'teamOffsets': p.teamOffsets.isEmpty ? null : p.teamOffsets,
            'season': p.season,
            if (nextKey != prevKey) 'corrections': <String, dynamic>{},
            if (nextKey != prevKey) 'cache': null,
          };
          if (p.previewRows.isNotEmpty &&
              nextKey.isNotEmpty &&
              (nextKey != prevKey || p.previewFetched || old['cache'] == null)) {
            final snap = ResourceRefresh.snapshot(target, nextKey, (
              items: p.previewRows,
              next: p.previewNext,
            ));
            if (snap != null) updated['cache'] = snap;
          }
          extra[storageKey] = updated;
        }
        return extra;
      }

      if (_existing != null) {
        final watchEdited = watchText != (_existing!.watchUrl?.trim() ?? '');
        Anime apply(Anime base) {
          final withWatch = watchEdited
              ? AnimeEpisodeService.editWatchPage(base, watchText)
              : base;
          final mergedMeta = _externalMetaTouched
              ? _buildMergedExternalMeta(base.externalMeta)
              : base.externalMeta;
          final next = withWatch.copyWith(
            title: title,
            titleJa: _titleJaCtrl.text.trim().isEmpty
                ? null
                : _titleJaCtrl.text.trim(),
            season: season,
            startEpisode: startEp,
            endEpisode: endEp,
            clearEndEpisode: endEp == null,
            airDayOfWeek: _airDayOfWeek,
            clearAirDayOfWeek: _airDayOfWeek == null,
            airTime: _airTimeCtrl.text.trim().isEmpty
                ? null
                : _airTimeCtrl.text.trim(),
            clearAirTime: _airTimeCtrl.text.trim().isEmpty,
            firstAirDate: _firstAirDate,
            clearFirstAirDate: _firstAirDate == null,
            coverImage: cover,
            infoUrl: _infoUrl,
            notes: _notesCtrl.text.trim().isEmpty
                ? null
                : _notesCtrl.text.trim(),
            clearNotes: _notesCtrl.text.trim().isEmpty,
            externalMeta: mergedMeta,
            modifiedAt: DateTime.now().toUtc(),
          );
          return next.withExtraJson(applyResources(next));
        }

        Anime? saved;
        final written = await AnimeStorage.updateRecord(_existing!.id, (base) {
          final result = apply(base);
          saved = result;
          return result;
        });
        if (!written) {
          saved = apply(_existing!);
          await AnimeStorage.addOrUpdate(saved!);
        }
        await MetadataUpdateService.instance.markResolved(_existing!.id);
        if (saved != null) {
          unawaited(
            MetadataUpdateService.instance.refreshRelationsInBackground(saved!),
          );
        }
        if (mounted) Navigator.of(context).pop(true);
      } else {
        final created = Anime.create(
          title: title,
          titleJa: _titleJaCtrl.text.trim().isEmpty
              ? null
              : _titleJaCtrl.text.trim(),
          season: season,
          startEpisode: startEp,
          endEpisode: endEp,
          airDayOfWeek: _airDayOfWeek,
          airTime: _airTimeCtrl.text.trim().isEmpty
              ? null
              : _airTimeCtrl.text.trim(),
          firstAirDate: _firstAirDate,
          coverImage: cover,
          infoUrl: _infoUrl,
          watchUrl: watchText.isEmpty ? null : watchText,
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          externalMeta: _buildMergedExternalMeta(_externalMeta),
        );
        final withResources = created.withExtraJson(applyResources(created));
        await _saveNewWithSeries(withResources);
        unawaited(
          MetadataUpdateService.instance.refreshRelationsInBackground(
            withResources,
          ),
        );
        if (mounted) context.pop(withResources.id);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(tr('保存失败，请检查网络或输入后重试', 'Save failed'))),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Purpose: Save a newly created anime and link it to its series when prefilled.
  /// Inputs: Newly constructed `Anime`.
  /// Returns: Completion.
  /// Side effects: Writes to `AnimeStorage`.
  /// Notes: Mirrors `AnimeEditPage._saveNew` so "Add next season" preserves series curation.
  Future<void> _saveNewWithSeries(Anime anime) async {
    final prefill = widget.prefill;
    if (prefill == null) {
      await AnimeStorage.addOrUpdate(anime);
      return;
    }
    final data = await AnimeStorage.load();
    final index = SeriesIndex.build(data.animes);
    final source = index.animeById(prefill.linkToAnimeId);
    if (source == null) {
      await AnimeStorage.addOrUpdate(anime);
      return;
    }
    final writes = SeriesEditor(index).link(anime, source);
    await AnimeStorage.addOrUpdateAll(writes.isEmpty ? [anime] : writes);
  }

  /// Purpose: Prompt for an exact starting source episode for a provider's alignment.
  /// Inputs: Provider draft.
  /// Returns: Completion.
  /// Side effects: Updates `p.offset` and marks dirty.
  /// Notes: Supports long-running series with large offsets.
  Future<void> _editExactOffset(_ProviderDraft p) async {
    final startEp = int.tryParse(_startEpCtrl.text.trim()) ?? 1;
    final ctrl = TextEditingController(text: '${startEp - p.activeOffset}');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('指定首集对应关系', 'Set starting source episode')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(
            labelText: tr(
              '对应本季第 $startEp 集的资源集号',
              'Source episode for local #$startEp',
            ),
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('取消', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final ep = int.tryParse(ctrl.text.trim());
              if (ep != null) Navigator.pop(ctx, startEp - ep);
            },
            child: Text(tr('应用', 'Apply')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || result == null) return;
    setState(() => p.setActiveOffset(result));
  }

  /// Purpose: Build the full-screen Step 1 (search) or Step 2 (fused 2-tab / 2-pane editor).
  /// Inputs: Build context.
  /// Returns: Scaffold widget.
  /// Side effects: None.
  /// Notes: Store builds delegate directly to `AnimeEditPage`.
  @override
  Widget build(BuildContext context) {
    if (!AppFlavor.isFull) {
      return AnimeEditPage(animeId: widget.animeId, prefill: widget.prefill);
    }
    if (_loadingRecord) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('加载中…', 'Loading…'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return _step == AnimeMatchStep.search
        ? _buildStep1Search(context)
        : _buildStep2Configure(context);
  }

  // ───────────────────── STEP 1: MERGED SEARCH ─────────────────────

  /// Purpose: Render full-screen Step 1 with high-confidence merged candidates and direct manual entry.
  /// Inputs: Build context.
  /// Returns: Step 1 Scaffold.
  /// Side effects: Launches search or advances to Step 2.
  /// Notes: Parallel "Direct manual edit" option ensures offline and custom flows stay one tap away.
  Widget _buildStep1Search(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final merged = _mergedCandidates;
    final isEdit = _existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? tr('搜索与匹配番剧', 'Search & match anime')
              : tr('添加番剧 · 搜索匹配', 'Add anime · Search'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: () => _enterManualConfigure(tab: 0),
              child: Text(
                isEdit
                    ? tr('直接编辑', 'Edit directly')
                    : tr('直接手填', 'Manual entry'),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: tr(
                              '输入番剧名称（支持中 / 日 / 英文）',
                              'Enter anime title (CN / JP / EN)',
                            ),
                            prefixIcon: const Icon(Icons.search),
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                          onSubmitted: (_) => _runMetadataSearch(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _searching ? null : _runMetadataSearch,
                        child: Text(tr('搜索', 'Search')),
                      ),
                    ],
                  ),
                ),
                // Live multi-source progress strip
                if (_searching && _progress != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(value: _progress!.fraction),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final src in _progress!.sources)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _progress!.counts.containsKey(src)
                                      ? '$src · ${_progress!.counts[src]}'
                                      : _progress!.failed.contains(src)
                                      ? '$src ✕'
                                      : '$src…',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  )
                else if (_searching)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: LinearProgressIndicator(),
                  ),

                // Results toolbar (Merged vs Raw toggle)
                if (_rawResults.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _mergedView
                                ? tr(
                                    '已合并 ${_rawResults.length} 条结果 → ${merged.length} 部候选作品',
                                    'Merged ${_rawResults.length} hits → ${merged.length} candidates',
                                  )
                                : tr(
                                    '单源视图 · 共 ${_rawResults.length} 条结果',
                                    'Single-source view · ${_rawResults.length} hits',
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(
                            _mergedView
                                ? tr('展开单源', 'Show raw')
                                : tr('合并同番', 'Merge'),
                          ),
                          selected: !_mergedView,
                          onSelected: (_) =>
                              setState(() => _mergedView = !_mergedView),
                        ),
                      ],
                    ),
                  ),

                // Candidate list + parallel manual entry option
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    children: [
                      if (_searchError != null && _rawResults.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            _searchError!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (_mergedView)
                        for (final c in merged)
                          _buildMergedCandidateCard(theme, c)
                      else
                        for (final r in _rawResults)
                          _buildMergedCandidateCard(
                            theme,
                            MergedAnimeCandidate([r]),
                          ),
                      const SizedBox(height: 8),
                      // Parallel custom manual entry / direct edit card
                      Card(
                        margin: EdgeInsets.zero,
                        elevation: 0,
                        color: scheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Text(
                                isEdit
                                    ? tr('无需重新搜索？', 'Skip online search?')
                                    : tr('没找到或想手动录入？', 'Prefer manual entry?'),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr(
                                  '直接进入编辑与资源配置页，可手填信息或单独配置资源来源与集数对齐。',
                                  'Go straight to the editor to fill details or configure resource bindings and episode alignment.',
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _enterManualConfigure(tab: 0),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      isEdit
                                          ? tr('编辑番剧资料', 'Edit metadata')
                                          : tr('自定义手填', 'Manual entry'),
                                    ),
                                  ),
                                  if (isEdit)
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _enterManualConfigure(tab: 1),
                                      icon: const Icon(Icons.tune, size: 18),
                                      label: Text(
                                        tr('仅配置资源与对齐', 'Resources & alignment'),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Purpose: Build one merged anime candidate card for Step 1.
  /// Inputs: Theme and `MergedAnimeCandidate`.
  /// Returns: Selectable card widget.
  /// Side effects: Tapping selects the candidate and advances to Step 2.
  /// Notes: Displays cover thumbnail, combined metadata summary and all merged source badges.
  Widget _buildMergedCandidateCard(
    ThemeData theme,
    MergedAnimeCandidate candidate,
  ) {
    final scheme = theme.colorScheme;
    final cover = candidate.coverImageUrl;
    final date = candidate.firstAirDate?.toIso8601String().split('T').first;
    final eps = candidate.episodes;
    final metaParts = [
      if (candidate.titleJa != null &&
          candidate.titleJa != candidate.displayTitle)
        candidate.titleJa!,
      ?date,
      if (eps != null && eps > 0) tr('$eps 集', '$eps eps'),
    ];
    final multi = candidate.items.length > 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: multi
              ? scheme.primary.withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectMergedCandidate(candidate),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: cover != null
                    ? Image.network(
                        cover,
                        width: 48,
                        height: 68,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _coverPlaceholder(scheme),
                      )
                    : _coverPlaceholder(scheme),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            candidate.displayTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (multi)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tr(
                                '${candidate.items.length} 源合并',
                                '${candidate.items.length} sources',
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final item in candidate.items)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              item.score != null
                                  ? '${item.source} ★${item.score!.toStringAsFixed(1)}'
                                  : item.source,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Purpose: Build a fallback placeholder box for candidates without a cover thumbnail.
  /// Inputs: Active color scheme.
  /// Returns: 48x68 placeholder container.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _coverPlaceholder(ColorScheme scheme) => Container(
    width: 48,
    height: 68,
    color: scheme.surfaceContainerHigh,
    child: Icon(Icons.movie_outlined, color: scheme.onSurfaceVariant, size: 22),
  );

  // ───────────────────── STEP 2: TWO-TAB / TWO-PANE CONFIGURE ─────────────────────

  /// Purpose: Render Step 2 with crisp 2-tab switching on phones and two panes on wide/foldable displays.
  /// Inputs: Build context.
  /// Returns: Step 2 Scaffold.
  /// Side effects: Save writes metadata and all provider configurations atomically.
  /// Notes: Reuses `useDetailTwoPane` for adaptive foldable layout.
  Widget _buildStep2Configure(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totalSelectedBindings = _providers.fold<int>(
      0,
      (sum, p) => sum + p.selected.length,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _existing != null
              ? tr('编辑与匹配', 'Edit & match')
              : tr('新建与匹配', 'Create & match'),
        ),
        actions: [
          IconButton(
            tooltip: tr('重新搜索番剧', 'Search again'),
            icon: const Icon(Icons.search),
            onPressed: _saving
                ? null
                : () => setState(() => _step = AnimeMatchStep.search),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr('保存', 'Save')),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final screen = MediaQuery.sizeOf(context);
            final split = useDetailTwoPane(box.maxWidth, screen.height);
            if (split) {
              // Ensure resources are discovered when both panes are simultaneously visible.
              if (!_resourcesInitialized) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _discoverResources();
                });
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 11,
                    child: ListView(
                      key: const ValueKey('matchMetadataPane'),
                      padding: const EdgeInsets.all(16),
                      children: _buildMetadataTabChildren(theme),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    flex: 12,
                    child: ListView(
                      key: const ValueKey('matchResourcesPane'),
                      padding: const EdgeInsets.all(16),
                      children: _buildResourcesTabChildren(theme),
                    ),
                  ),
                ],
              );
            }

            // Compact / phone: crisp 2-tab segmented switcher at top
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        _tabButton(
                          theme,
                          index: 0,
                          label: _picked != null
                              ? tr(
                                  '① 番剧资料 (${_picked!.items.length} 源)',
                                  '1. Metadata (${_picked!.items.length})',
                                )
                              : tr('① 番剧资料', '1. Metadata'),
                        ),
                        const SizedBox(width: 4),
                        _tabButton(
                          theme,
                          index: 1,
                          label: totalSelectedBindings > 0
                              ? tr(
                                  '② 资源与对齐 (已选 $totalSelectedBindings)',
                                  '2. Resources ($totalSelectedBindings)',
                                )
                              : tr('② 资源与对齐', '2. Resources & align'),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: ValueKey('matchTab-$_tab'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: _tab == 0
                        ? _buildMetadataTabChildren(theme)
                        : _buildResourcesTabChildren(theme),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Purpose: Build one segment of the Step 2 tab switcher.
  /// Inputs: Theme, tab index and display label.
  /// Returns: Expanded tactile tab button.
  /// Side effects: Switching to tab 1 triggers lazy resource discovery.
  /// Notes: Internal helper used within this file only.
  Widget _tabButton(
    ThemeData theme, {
    required int index,
    required String label,
  }) {
    final scheme = theme.colorScheme;
    final active = _tab == index;
    return Expanded(
      child: Material(
        color: active ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            setState(() => _tab = index);
            if (index == 1) unawaited(_discoverResources());
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: active
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────── TAB 1: FUSED METADATA MERGE & EDIT ─────────────────────

  /// Purpose: Build Tab 1 widgets: cover gallery, consensus/divergent field pickers and inline manual fields.
  /// Inputs: Active theme.
  /// Returns: List of section widgets.
  /// Side effects: User selections update controllers and cover selection.
  /// Notes: When no online candidate is active, renders clean direct manual fields.
  List<Widget> _buildMetadataTabChildren(ThemeData theme) {
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final titleChoices = _stringChoices((r) => r.title);
    final jaChoices = _stringChoices((r) => r.titleJa);
    final epChoices = _intChoices(
      (r) => r.episodes != null && r.episodes! > 0 ? r.episodes : null,
    );
    final dateChoices = _dateChoices();
    final dayChoices = _intChoices((r) => r.airDayOfWeek);
    final timeChoices = _stringChoices((r) => r.airTime);
    final notesChoices = _stringChoices((r) => r.summary);

    return [
      _buildCoverGallery(theme),
      const SizedBox(height: 12),
      _buildStringFieldBlock(
        theme,
        fieldKey: 'title',
        label: tr('标题', 'Title'),
        controller: _titleCtrl,
        choices: titleChoices,
        existingValue: _existing?.title,
      ),
      const SizedBox(height: 10),
      _buildStringFieldBlock(
        theme,
        fieldKey: 'titleJa',
        label: tr('日文标题', 'Japanese title'),
        controller: _titleJaCtrl,
        choices: jaChoices,
        existingValue: _existing?.titleJa,
      ),
      const SizedBox(height: 10),
      // Season & Episode range row
      Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('季度与集数', 'Season & episodes'),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: TextField(
                      controller: _seasonCtrl,
                      decoration: InputDecoration(
                        labelText: tr('季度', 'Season'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _startEpCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('起始集', 'Start'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _endEpCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('总集数', 'End'),
                        hintText: '?',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              if (epChoices.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final opt in epChoices)
                      ChoiceChip(
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        selected: _endEpCtrl.text.trim() == '${opt.value}',
                        label: Text(
                          '${opt.value} ${tr('集', 'eps')} (${opt.sources.join(', ')})',
                        ),
                        onSelected: (_) =>
                            setState(() => _endEpCtrl.text = '${opt.value}'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      // Schedule block (First air date, weekday, air time)
      _buildScheduleBlock(
        theme,
        dateChoices: dateChoices,
        dayChoices: dayChoices,
        timeChoices: timeChoices,
      ),
      const SizedBox(height: 10),
      _buildStringFieldBlock(
        theme,
        fieldKey: 'notes',
        label: tr('简介 / 备注', 'Notes / summary'),
        controller: _notesCtrl,
        choices: notesChoices,
        existingValue: _existing?.notes,
        maxLines: 3,
      ),
      if (_picked != null) ...[
        const SizedBox(height: 10),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          child: SwitchListTile(
            value: _mergeExternalMeta,
            onChanged: (v) => setState(() {
              _mergeExternalMeta = v;
              _externalMetaTouched = true;
            }),
            title: Text(
              tr(
                '合并资料库评分与标签（${_picked!.items.length} 个来源）',
                'Merge database ratings & tags (${_picked!.items.length} sources)',
              ),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              _picked!.sources.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
      if (_existing != null) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AnimeEditPage(animeId: _existing!.id),
              ),
            );
            if (mounted) await _initData();
          },
          icon: const Icon(Icons.tune_outlined, size: 18),
          label: Text(
            l10n != null
                ? tr('完整表单（个人评分与本地归档）', 'Full form (ratings & local archive)')
                : 'Full form',
          ),
        ),
      ],
    ];
  }

  /// Purpose: Build the side-by-side cover gallery supporting current, online source posters and local file picker.
  /// Inputs: Active theme.
  /// Returns: Cover picker card widget.
  /// Side effects: Tapping a poster selects it; tapping gallery opens local image picker.
  /// Notes: Network covers download only when the user taps Save.
  Widget _buildCoverGallery(ThemeData theme) {
    final scheme = theme.colorScheme;
    final online = _coverChoices();

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('封面图', 'Cover art'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tr('点选即采用', 'Tap to select'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_localCoverPath != null)
                    _coverTile(
                      theme,
                      label: tr('当前封面', 'Current'),
                      selected: _selectedCoverUrl == null,
                      onTap: () => setState(() => _selectedCoverUrl = null),
                      child: FutureBuilder<File>(
                        future: ImageService.resolve(_localCoverPath!),
                        builder: (_, snap) =>
                            snap.hasData && snap.data!.existsSync()
                            ? Image.file(snap.data!, fit: BoxFit.cover)
                            : _coverPlaceholder(scheme),
                      ),
                    ),
                  for (final c in online)
                    _coverTile(
                      theme,
                      label: c.source,
                      selected: _selectedCoverUrl == c.url,
                      onTap: () => setState(() => _selectedCoverUrl = c.url),
                      child: Image.network(
                        c.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _coverPlaceholder(scheme),
                      ),
                    ),
                  _coverTile(
                    theme,
                    label: tr('本地相册', 'Local'),
                    selected: false,
                    onTap: () async {
                      final saved = await ImageService.pickAndSaveImage();
                      if (saved != null && mounted) {
                        setState(() {
                          _localCoverPath = saved;
                          _selectedCoverUrl = null;
                        });
                      }
                    },
                    child: Container(
                      color: scheme.surfaceContainerHigh,
                      child: Icon(
                        Icons.add_photo_alternate_outlined,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Purpose: Build one selectable thumbnail card inside the cover gallery.
  /// Inputs: Theme, caption, selected flag, tap handler and thumbnail child.
  /// Returns: Styled cover option card.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _coverTile(
    ThemeData theme, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) {
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Material(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.4)
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 82,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: SizedBox(width: 70, height: 96, child: child),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    selected ? '$label ✓' : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Purpose: Render one metadata text field as consensus toggle (1 value), conflict picker (2+ values) or direct input.
  /// Inputs: Theme, unique field key, display label, controller, discovered choices and existing value.
  /// Returns: Styled field block card.
  /// Side effects: Tapping choices updates controller text; tapping Custom expands inline input.
  /// Notes: Unifies online merge picking and manual editing in one control.
  Widget _buildStringFieldBlock(
    ThemeData theme, {
    required String fieldKey,
    required String label,
    required TextEditingController controller,
    required List<({String value, List<String> sources})> choices,
    required String? existingValue,
    int maxLines = 1,
  }) {
    final scheme = theme.colorScheme;
    final cleanExisting = existingValue?.trim() ?? '';
    final showDirectInput =
        choices.isEmpty || _customExpanded.contains(fieldKey);

    // Consensus: all fetched sources agree on a single value.
    final isConsensus =
        choices.length == 1 &&
        (cleanExisting.isEmpty || cleanExisting == choices.single.value);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (choices.length == 1 && isConsensus)
                        _miniPill(
                          theme,
                          tr('来源一致', 'Agreed'),
                          scheme.secondaryContainer,
                          scheme.onSecondaryContainer,
                        )
                      else if (choices.length > 1 ||
                          (choices.length == 1 &&
                              cleanExisting.isNotEmpty &&
                              cleanExisting != choices.single.value))
                        _miniPill(
                          theme,
                          tr('可选来源', 'Choose'),
                          scheme.tertiaryContainer,
                          scheme.onTertiaryContainer,
                        ),
                    ],
                  ),
                ),
                if (choices.isNotEmpty)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    onPressed: () => setState(() {
                      if (_customExpanded.contains(fieldKey)) {
                        _customExpanded.remove(fieldKey);
                      } else {
                        _customExpanded.add(fieldKey);
                      }
                    }),
                    child: Text(
                      _customExpanded.contains(fieldKey)
                          ? tr('收起手填', 'Hide')
                          : tr('✎ 自定义', '✎ Custom'),
                    ),
                  ),
              ],
            ),
            if (choices.length == 1 && isConsensus && !showDirectInput) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choices.single.value,
                          maxLines: maxLines,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          choices.single.sources.join(' · '),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: controller.text.trim() == choices.single.value,
                    onChanged: (use) => setState(() {
                      controller.text = use
                          ? choices.single.value
                          : cleanExisting;
                    }),
                  ),
                ],
              ),
            ] else if (choices.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (cleanExisting.isNotEmpty &&
                      !choices.any((c) => c.value == cleanExisting))
                    _choiceChipCard(
                      theme,
                      source: tr('保持当前', 'Current'),
                      value: cleanExisting,
                      selected:
                          !_customExpanded.contains(fieldKey) &&
                          controller.text.trim() == cleanExisting,
                      onTap: () => setState(() {
                        _customExpanded.remove(fieldKey);
                        controller.text = cleanExisting;
                      }),
                    ),
                  for (final opt in choices)
                    _choiceChipCard(
                      theme,
                      source: opt.sources.join(' · '),
                      value: opt.value,
                      selected:
                          !_customExpanded.contains(fieldKey) &&
                          controller.text.trim() == opt.value,
                      onTap: () => setState(() {
                        _customExpanded.remove(fieldKey);
                        controller.text = opt.value;
                      }),
                    ),
                ],
              ),
            ],
            if (showDirectInput) ...[
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                maxLines: maxLines,
                decoration: InputDecoration(
                  hintText: label,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Purpose: Build one selectable source-value card inside a divergent metadata block.
  /// Inputs: Theme, source label, candidate value, selected state and tap handler.
  /// Returns: Tactile option card.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _choiceChipCard(
    ThemeData theme, {
    required String source,
    required String value,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = theme.colorScheme;
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.6)
          : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                source,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Purpose: Build the broadcast schedule card (premiere date, weekday and air time) with source picks.
  /// Inputs: Theme and deduplicated date/weekday/time choices.
  /// Returns: Schedule card widget.
  /// Side effects: Updates `_firstAirDate`, `_airDayOfWeek` and `_airTimeCtrl`.
  /// Notes: Internal helper used within this file only.
  Widget _buildScheduleBlock(
    ThemeData theme, {
    required List<({DateTime value, List<String> sources})> dateChoices,
    required List<({int value, List<String> sources})> dayChoices,
    required List<({String value, List<String> sources})> timeChoices,
  }) {
    final scheme = theme.colorScheme;
    final dayNames = [
      '',
      tr('周一', 'Mon'),
      tr('周二', 'Tue'),
      tr('周三', 'Wed'),
      tr('周四', 'Thu'),
      tr('周五', 'Fri'),
      tr('周六', 'Sat'),
      tr('周日', 'Sun'),
    ];
    final dateStr = _firstAirDate?.toIso8601String().split('T').first;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('播出时间', 'Broadcast schedule'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(dateStr ?? tr('选择首播日期', 'First air date')),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _firstAirDate ?? DateTime.now(),
                        firstDate: DateTime(1960),
                        lastDate: DateTime(2040),
                      );
                      if (picked != null && mounted) {
                        setState(() {
                          _firstAirDate = picked;
                          _airDayOfWeek ??= picked.weekday;
                        });
                      }
                    },
                  ),
                ),
                if (_firstAirDate != null)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    tooltip: tr('清除日期', 'Clear date'),
                    onPressed: () => setState(() => _firstAirDate = null),
                  ),
              ],
            ),
            if (dateChoices.length > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in dateChoices)
                    ChoiceChip(
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      selected:
                          dateStr ==
                          opt.value.toIso8601String().split('T').first,
                      label: Text(
                        '${opt.value.toIso8601String().split('T').first} (${opt.sources.join(', ')})',
                      ),
                      onSelected: (_) =>
                          setState(() => _firstAirDate = opt.value),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _airDayOfWeek,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('播出日', 'Weekday'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(tr('未设置', 'Unset')),
                      ),
                      for (var d = 1; d <= 7; d++)
                        DropdownMenuItem<int?>(
                          value: d,
                          child: Text(dayNames[d]),
                        ),
                    ],
                    onChanged: (v) => setState(() => _airDayOfWeek = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _airTimeCtrl,
                    decoration: InputDecoration(
                      labelText: tr('时间 (JST)', 'Air time (JST)'),
                      hintText: '23:30',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            if (dayChoices.length > 1 || timeChoices.length > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in timeChoices)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${opt.value} (${opt.sources.join(', ')})'),
                      onPressed: () =>
                          setState(() => _airTimeCtrl.text = opt.value),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ───────────────────── TAB 2: MULTI-PROVIDER RESOURCES & ALIGNMENT ─────────────────────

  /// Purpose: Build Tab 2 widgets: per-provider multi-select resource cards, alignment slider and custom watchUrl.
  /// Inputs: Active theme.
  /// Returns: List of section widgets.
  /// Side effects: User taps toggle bindings, query providers or adjust offset/season.
  /// Notes: Extensible to any number of `ResourceAdapter`s with distinct ID formats.
  List<Widget> _buildResourcesTabChildren(ThemeData theme) {
    final scheme = theme.colorScheme;
    final startEp = int.tryParse(_startEpCtrl.text.trim()) ?? 1;
    final endEp = int.tryParse(_endEpCtrl.text.trim());

    return [
      for (final p in _providers) ...[
        _buildProviderCard(theme, p, startEp: startEp, endEp: endEp),
        const SizedBox(height: 12),
      ],
      // Custom HTTP(S) Watch URL card with explicit clear button
      Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('自定义观看链接（HTTP / HTTPS）', 'Custom watch link (HTTP / HTTPS)'),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  '可选填写常用网页观看地址；已停服的 anime1.me 链接会被自动忽略，点右侧 ✕ 可彻底清空。',
                  'Optional web watch link. Retired anime1.me hosts are ignored; tap ✕ to clear.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _watchUrlCtrl,
                builder: (_, val, _) => TextField(
                  controller: _watchUrlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    hintText: 'https://example.com/...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: val.text.isNotEmpty
                        ? IconButton(
                            tooltip: tr('清空链接', 'Clear watch URL'),
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => _watchUrlCtrl.clear(),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  /// Purpose: Render one resource provider's multi-select discovery, season selector and alignment slider card.
  /// Inputs: Theme, provider draft and local start/end episode bounds.
  /// Returns: Provider card widget.
  /// Side effects: Toggles bindings, runs inline search and updates alignment state.
  /// Notes: Shows readable names + IDs + release counts and deduplicates multi-selected releases.
  Widget _buildProviderCard(
    ThemeData theme,
    _ProviderDraft p, {
    required int startEp,
    required int? endEp,
  }) {
    final scheme = theme.colorScheme;
    final trustedId = p.api.identify([
      ?_infoUrl,
      ...?_picked?.sourceUrls,
      ?_existing?.infoUrl,
    ]);

    // Compute live alignment preview stats for the focused binding (or all previewRows when single/unbound).
    final focused = p.focusedBinding;
    final activeOffset = p.activeOffset;
    final focusedRows = focused != null && p.selected.length > 1
        ? p.previewRows.where((r) => r.sourceBinding == focused.id).toList()
        : p.previewRows;
    final evalRows = focusedRows.isNotEmpty ? focusedRows : p.previewRows;
    final inferredTeams = inferTeamOffsets(
      evalRows,
      start: startEp,
      end: endEp,
      offset: activeOffset,
      season: p.season,
      firstAirDate: _firstAirDate,
    );
    final rawEpisodes = <int>{};
    var hasSeasonRelative = false;
    var matchedReleases = 0;
    var totalReleases = 0;
    var reviewCount = 0;
    for (final r in evalRows) {
      final parsed = r.parseEpisode();
      if (parsed != null) {
        if (parsed.seasonRelative) {
          if (parsed.season == p.season) hasSeasonRelative = true;
        } else if (parsed.season == null || parsed.season == p.season) {
          for (
            var ep = parsed.start;
            ep <= parsed.end && ep <= parsed.start + 50;
            ep++
          ) {
            rawEpisodes.add(ep);
          }
        }
      }
      final effectiveOff = ResourceRefresh.resolveOffset(
        r,
        bindingOffsets: {for (final b in p.selected) b.id: b.offset},
        teamOffsets: p.teamOffsets,
        inferredTeamOffsets: inferredTeams,
        fallbackOffset: activeOffset,
      );
      final mapped = r.mapEpisodes(
        startEp,
        endEp,
        offset: effectiveOff,
        season: p.season,
      );
      if (mapped.isEmpty) continue;
      totalReleases++;
      if (mapped.any((ep) => ep > 0)) {
        matchedReleases++;
      } else if (mapped.contains(-1)) {
        reviewCount++;
      }
    }
    final minRaw = rawEpisodes.isEmpty ? null : rawEpisodes.reduce(math.min);
    final overflowRaw =
        rawEpisodes.where((e) => e > (endEp ?? startEp)).toList()..sort();
    final detectedStart = minRaw != null && minRaw > startEp
        ? minRaw
        : (overflowRaw.isNotEmpty && reviewCount > matchedReleases
              ? overflowRaw.first
              : null);
    final detectedOffset = detectedStart != null
        ? startEp - detectedStart
        : null;

    // Combine selected bindings that aren't currently in discovered list so user can uncheck them.
    final extraSelected = [
      for (final b in p.selected)
        if (!p.discovered.any((m) => m.binding == b.id))
          (
            binding: b.id,
            name: b.label,
            date: '',
            count: 0,
            sample: '',
            isKeyword: int.tryParse(b.id) == null,
          ),
    ];
    final allOptions = [...extraSelected, ...p.discovered];

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_outlined, size: 19, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _miniPill(
                  theme,
                  p.selected.isEmpty
                      ? tr('未绑定', 'Unbound')
                      : tr(
                          '已选 ${p.selected.length} 项 · 多选',
                          '${p.selected.length} selected',
                        ),
                  p.selected.isEmpty
                      ? scheme.surfaceContainerHigh
                      : scheme.primaryContainer,
                  p.selected.isEmpty
                      ? scheme.onSurfaceVariant
                      : scheme.onPrimaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Inline provider search box
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: p.searchCtrl,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: tr(
                        '在 ${p.name} 中检索条目或关键词',
                        'Search in ${p.name}',
                      ),
                      border: const OutlineInputBorder(),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _discoverResources(p),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: p.loadingMatches
                      ? null
                      : () => _discoverResources(p),
                  child: Text(tr('检索', 'Search')),
                ),
              ],
            ),
            if (p.loadingMatches || p.loadingPreview) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 10),
            if (allOptions.isEmpty && !p.loadingMatches)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          '点击“检索”查找匹配与疑似来源。',
                          'Tap Search to discover matches.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (p.searchCtrl.text.trim().isNotEmpty)
                      TextButton(
                        onPressed: () {
                          final q = p.searchCtrl.text.trim();
                          _toggleProviderMatch(p, (
                            binding: q,
                            name: q,
                            date: '',
                            count: 0,
                            sample: '',
                            isKeyword: true,
                          ));
                        },
                        child: Text(tr('直接按此词绑定', 'Bind text')),
                      ),
                  ],
                ),
              )
            else
              for (final item in allOptions.take(8))
                _buildProviderOptionTile(
                  theme,
                  p,
                  item,
                  isTrusted: trustedId != null && item.binding == trustedId,
                ),

            const SizedBox(height: 10),
            // Season selector strip
            _buildProviderSeasonRow(theme, p),
            if (p.selected.length > 1) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final b in p.selected)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          selected: focused?.id == b.id,
                          label: Text(
                            '${b.label} (${b.offset == 0 ? '1:1' : b.offset})',
                          ),
                          onSelected: (_) =>
                              setState(() => p.activeBindingId = b.id),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            // Interactive Get / Real alignment ruler + slider + previous-season auto-offset
            EpisodeOffsetAligner(
              startEpisode: startEp,
              endEpisode: endEp,
              offset: activeOffset,
              season: p.season,
              rawEpisodes: rawEpisodes,
              hasSeasonRelative: hasSeasonRelative,
              matchedReleases: matchedReleases,
              totalReleases: totalReleases,
              suggestedPrevOffset: _prevSeasonOffset,
              suggestedDetectedOffset: detectedOffset,
              minRawEpisode: detectedStart,
              busy: _saving,
              tr: tr,
              onOffsetChanged: (next) =>
                  setState(() => p.setActiveOffset(next)),
              onEditExact: () => _editExactOffset(p),
            ),
            if (p.teamOffsets.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in p.teamOffsets.entries)
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: Text(
                        '${e.key}: ${e.value == 0 ? '1:1' : e.value}',
                        style: theme.textTheme.labelSmall,
                      ),
                      onDeleted: () => setState(() {
                        p.teamOffsets.remove(e.key);
                        p.dirty = true;
                      }),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Purpose: Build one multi-select checkbox option row for a discovered provider match.
  /// Inputs: Theme, provider draft, match descriptor and trusted-ID flag.
  /// Returns: Selectable card row widget.
  /// Side effects: Tapping toggles this binding in `p.selected`.
  /// Notes: Always pairs readable names with IDs/keywords and release counts.
  Widget _buildProviderOptionTile(
    ThemeData theme,
    _ProviderDraft p,
    ResourceMatch item, {
    required bool isTrusted,
  }) {
    final scheme = theme.colorScheme;
    final selectedBinding = p.selected
        .where((b) => b.id == item.binding)
        .firstOrNull;
    final checked = selectedBinding != null;
    final isNumeric = int.tryParse(item.binding) != null;
    final badgeText = item.isKeyword
        ? tr('关键词 · 含未归类', 'Keyword · untagged')
        : isTrusted
        ? '${tr('精准', 'Exact')} · ID ${item.binding}'
        : isNumeric
        ? 'ID ${item.binding}'
        : item.binding;
    final meta = [
      if (item.count > 0) tr('${item.count} 条资源', '${item.count} releases'),
      if (item.date.isNotEmpty) item.date,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: checked
            ? scheme.primaryContainer.withValues(alpha: 0.42)
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: checked ? scheme.primary : scheme.outlineVariant,
            width: checked ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _toggleProviderMatch(p, item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  checked ? Icons.check_box : Icons.check_box_outline_blank,
                  size: 20,
                  color: checked ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.isKeyword
                                ? tr(
                                    '关键词：${item.name}',
                                    'Keyword: ${item.name}',
                                  )
                                : item.name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          _miniPill(
                            theme,
                            badgeText,
                            isTrusted || item.isKeyword
                                ? scheme.secondaryContainer
                                : scheme.surfaceContainerHighest,
                            isTrusted || item.isKeyword
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                          if (selectedBinding != null && p.selected.length > 1)
                            _miniPill(
                              theme,
                              selectedBinding.offset == 0
                                  ? '1:1'
                                  : tr(
                                      '偏移 ${selectedBinding.offset}',
                                      'Offset ${selectedBinding.offset}',
                                    ),
                              scheme.primaryContainer,
                              scheme.onPrimaryContainer,
                            ),
                        ],
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (item.sample.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${tr('最新', 'Latest')}: ${item.sample}',
                          maxLines: 1,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Purpose: Build the season selector chip strip for one resource provider.
  /// Inputs: Theme and provider draft.
  /// Returns: Compact season selection row.
  /// Side effects: Updates `p.season` and marks dirty.
  /// Notes: Internal helper used within this file only.
  Widget _buildProviderSeasonRow(ThemeData theme, _ProviderDraft p) {
    final scheme = theme.colorScheme;
    final options = <int?>[
      null,
      1,
      2,
      3,
      4,
      if (p.season != null && p.season! > 4) p.season!,
    ];
    return Row(
      children: [
        Text(
          tr('季号', 'Season'),
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in options)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      selected: p.season == s,
                      label: Text(s == null ? tr('不限', 'Any') : 'S$s'),
                      onSelected: (_) => setState(() {
                        p.season = s;
                        p.dirty = true;
                      }),
                    ),
                  ),
                if (p.season != null)
                  IconButton(
                    icon: const Icon(Icons.add, size: 16),
                    tooltip: tr('增加季号', 'Next season'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() {
                      p.season = (p.season ?? 0) + 1;
                      p.dirty = true;
                    }),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Purpose: Render a compact rounded status badge.
  /// Inputs: Theme, label, background color and foreground color.
  /// Returns: Small badge container.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _miniPill(ThemeData theme, String text, Color bg, Color fg) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          text,
          style: theme.textTheme.labelSmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
