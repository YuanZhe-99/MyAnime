import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flavor.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_settings.dart';
import '../../../shared/services/auto_sync_service.dart';
import '../../../shared/utils/adaptive_layout.dart';
import '../../../shared/widgets/adaptive_tile_grid.dart';
import '../../../shared/widgets/anime_actions_sheet.dart';
import '../../../shared/widgets/import_bundle_dialog.dart';
import '../../../shared/services/image_service.dart';
import '../../../shared/widgets/delete_confirm.dart';
import '../../ai/services/ai_insights_cache.dart';
import '../../categories/services/category_service.dart';
import '../../downloads/services/download_capability.dart';
import '../../downloads/services/download_service.dart';
import '../models/anime.dart';
import '../models/anime_category.dart';
import '../services/anime_storage.dart';
import '../services/manage_grouping.dart';
import '../services/series_service.dart';
import '../services/metadata_update_service.dart';
import 'category_widgets.dart';
import 'quarter_picker_dialog.dart';

class ManagementPage extends ConsumerStatefulWidget {
  /// Purpose: Create a management page instance.
  /// Inputs: None.
  /// Returns: A new `ManagementPage` instance.
  /// Side effects: None.
  /// Notes: None.
  const ManagementPage({super.key});

  /// Purpose: Create the mutable state object for this widget.
  /// Inputs: None.
  /// Returns: A new state object.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  ConsumerState<ManagementPage> createState() => _ManagementPageState();
}

class _ManagementPageState extends ConsumerState<ManagementPage> {
  List<Anime> _allAnime = [];
  String _searchQuery = '';
  _ArchiveFilter _archiveFilter = _ArchiveFilter.all;

  /// The category to show, or null for all. View state only, like the
  /// archive filter; offered only while automatic categories are on.
  String? _categoryFilter;

  /// The AI category cache, read only while on-device AI is on, so
  /// AI-suggested categories stop matching once it is turned off.
  AiInsights? _insights;

  /// Series-view groups the user has expanded, by group key. Session only.
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _expandedGroups = {};
  late PageController _pageController;
  late int _currentQuarterIndex;

  // Quarter list: wide range for PageView (lazy, so no perf issue)
  // Last page (_quarters.length) is the "Other" page for anime without firstAirDate.
  static final List<_Quarter> _quarters = [
    for (var y = 2000; y <= 2040; y++)
      for (var q = 1; q <= 4; q++) _Quarter(y, q),
  ];

  /// Purpose: Provide the internal is other page helper for this file.
  /// Inputs: None.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  bool get _isOtherPage => _currentQuarterIndex == _quarters.length;

  /// Purpose: Initialize listeners, controllers, and first-load work for this state object.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Initializes owned state, listeners, or async work.
  /// Notes: Flutter lifecycle override.
  @override
  void initState() {
    super.initState();
    AutoSyncService.instance.addOnLocalDataChanged(_load);
    MetadataUpdateService.instance.addListener(_onMetadataUpdatesChanged);
    if (DownloadCapability.isSupported) {
      MyAnimeDownloadService.instance.addListener(_onDownloadsChanged);
    }
    _load();
    final now = DateTime.now();
    final currentQ = _Quarter(now.year, ((now.month - 1) ~/ 3) + 1);
    _currentQuarterIndex = _quarters.indexWhere(
      (q) => q.year == currentQ.year && q.q == currentQ.q,
    );
    if (_currentQuarterIndex < 0) _currentQuarterIndex = 0;
    _pageController = PageController(initialPage: _currentQuarterIndex);
  }

  /// Purpose: Release listeners, controllers, and other owned resources.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Disposes controllers, listeners, and other owned resources.
  /// Notes: Flutter lifecycle override. Unregisters the sync reload callback.
  @override
  void dispose() {
    AutoSyncService.instance.removeOnLocalDataChanged(_load);
    MetadataUpdateService.instance.removeListener(_onMetadataUpdatesChanged);
    if (DownloadCapability.isSupported) {
      MyAnimeDownloadService.instance.removeListener(_onDownloadsChanged);
    }
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  /// Purpose: Refresh Management AppBar download badge when active tasks change.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Rebuilds ManagementPage when mounted.
  /// Notes: Subscribed only when `DownloadCapability.isSupported`.
  void _onDownloadsChanged() {
    if (mounted) setState(() {});
  }

  /// Purpose: Refresh the available-updates badge when the queue changes.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Triggers a rebuild.
  /// Notes: Internal helper used within this file only. The background service
  /// fires this off-frame, so the mounted check is required.
  void _onMetadataUpdatesChanged() {
    if (mounted) setState(() {});
  }

  /// Purpose: Report how many records are waiting for an update decision.
  /// Inputs: None.
  /// Returns: `int`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Zero hides the badge
  /// entirely, so the action never appears without something behind it.
  int get _pendingUpdateCount => MetadataUpdateService.instance.pendingCount;

  /// Purpose: List the anime the user is currently looking at.
  /// Inputs: None.
  /// Returns: `List<String>` of anime ids.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Defines what "update
  /// this page" means: the search results while searching, otherwise the
  /// quarter page (or the "Other" page) currently in view.
  List<String> get _currentPageAnimeIds {
    final settings = ref.read(appSettingsProvider);
    if (_searchQuery.isEmpty &&
        settings.manageViewMode == ManageViewMode.series) {
      return [
        for (final g in _seriesGroups(settings.manageSeriesSort))
          for (final a in g.members) a.id,
      ];
    }
    final visible = _searchQuery.isNotEmpty
        ? _searchResults()
        : (_isOtherPage
              ? _otherAnime
              : _animeForQuarter(_quarters[_currentQuarterIndex]));
    return [for (final anime in visible) anime.id];
  }

  /// Purpose: Open the available-updates review screen.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Pushes a route and reloads data when it closes.
  /// Notes: Internal helper used within this file only. Gated on
  /// `AppFlavor.isFull` at the call site, since it leads to online lookups.
  /// Routed through go_router rather than an imperative `MaterialPageRoute`:
  /// the review screen can itself push the edit page, and a declarative page
  /// added under an imperative route lands *below* it in the navigator stack.
  Future<void> _openMetadataUpdates() async {
    await context.push<void>('/metadata-updates', extra: _currentPageAnimeIds);
    if (mounted) await _load();
  }

  /// Purpose: Provide the internal load helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _load() async {
    final data = await AnimeStorage.loadFixingSeasonLabels(seasonLabelFixups);
    final insights = await AnimeStorage.getOnDeviceAiEnabled()
        ? await AiInsightsCache.load()
        : null;
    if (mounted) {
      setState(() {
        _allAnime = data.animeList;
        _insights = insights;
      });
    }
  }

  /// Purpose: Provide the internal anime for quarter helper for this file.
  /// Inputs: `quarter`.
  /// Returns: `List<Anime>`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  List<Anime> _animeForQuarter(_Quarter quarter) {
    return _applyArchiveFilter(_allAnime).where((a) {
      return a.airsInQuarter(quarter.year, quarter.q);
    }).toList()..sort((a, b) {
      // Sort by air day of week
      final aDow = a.airDayOfWeek ?? 8;
      final bDow = b.airDayOfWeek ?? 8;
      if (aDow != bDow) return aDow.compareTo(bDow);
      return a.displayTitle.compareTo(b.displayTitle);
    });
  }

  /// Purpose: Anime without a firstAirDate — shown on the "Other" page.
  /// Inputs: None.
  /// Returns: `List<Anime>`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Anime without a firstAirDate — shown on the "Other" page.
  List<Anime> get _otherAnime {
    return _applyArchiveFilter(
        _allAnime,
      ).where((a) => a.firstAirDate == null).toList()
      ..sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
  }

  /// Purpose: Narrow a list to the selected local-archive and category filters.
  /// Inputs: `animes`.
  /// Returns: `List<Anime>`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. "Not archived" folds
  /// together records never recorded and records explicitly marked as not
  /// downloaded, which is what "what still needs downloading" means. The
  /// category filter applies only while automatic categories are on, and
  /// matches a record's effective categories (its own, mapped or AI).
  List<Anime> _applyArchiveFilter(List<Anime> animes) {
    final byArchive = switch (_archiveFilter) {
      _ArchiveFilter.all => animes,
      _ArchiveFilter.archived =>
        animes.where((a) => a.localArchive?.archived == true).toList(),
      _ArchiveFilter.notArchived =>
        animes.where((a) => a.localArchive?.archived != true).toList(),
    };
    final category = _categoryFilter;
    if (category == null ||
        !ref.read(appSettingsProvider).autoCategoriesEnabled) {
      return byArchive;
    }
    return byArchive
        .where(
          (a) =>
              resolveCategories(a, insights: _insights).ids.contains(category),
        )
        .toList();
  }

  /// Purpose: Provide the internal archive filter label helper for this file.
  /// Inputs: `filter`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _archiveFilterLabel(_ArchiveFilter filter, AppLocalizations l10n) {
    switch (filter) {
      case _ArchiveFilter.all:
        return l10n.manageFilterAll;
      case _ArchiveFilter.archived:
        return l10n.manageFilterArchived;
      case _ArchiveFilter.notArchived:
        return l10n.manageFilterNotArchived;
    }
  }

  /// Purpose: Provide the internal search results helper for this file.
  /// Inputs: None.
  /// Returns: `List<Anime>`.
  /// Side effects: May perform network or file-system operations.
  /// Notes: Internal helper used within this file only.
  List<Anime> _searchResults() {
    final q = _searchQuery.toLowerCase();
    return _applyArchiveFilter(_allAnime).where((a) {
      return (a.title?.toLowerCase().contains(q) ?? false) ||
          (a.titleJa?.toLowerCase().contains(q) ?? false);
    }).toList()..sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
  }

  /// Purpose: Provide the internal quarter label helper for this file.
  /// Inputs: `q`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _quarterLabel(_Quarter q) {
    final l10n = AppLocalizations.of(context)!;
    final seasons = [
      '',
      l10n.seasonWinter,
      l10n.seasonSpring,
      l10n.seasonSummer,
      l10n.seasonFall,
    ];
    return '${q.year} ${seasons[q.q]}';
  }

  /// Purpose: Provide the internal day label helper for this file.
  /// Inputs: `dow`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _dayLabel(int? dow) {
    if (dow == null) return '?';
    final l10n = AppLocalizations.of(context)!;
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
    return days[dow.clamp(1, 7)];
  }

  /// Purpose: Provide the internal delete anime helper for this file.
  /// Inputs: `anime`.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  Future<void> _deleteAnime(Anime anime) async {
    final ok = await confirmDelete(context, anime.displayTitle);
    if (!ok) return;
    await AnimeStorage.deleteAnime(anime.id);
    await _load();
  }

  /// Purpose: Provide the internal show add options helper for this file.
  /// Inputs: `context`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Future<void> _showAddOptions(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.animeAdd),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'create'),
            child: ListTile(
              leading: const Icon(Icons.add),
              title: Text(l10n.addAnimeCreate),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'import'),
            child: ListTile(
              leading: const Icon(Icons.file_open),
              title: Text(l10n.addAnimeImport),
            ),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'create') {
      final newId = await context.push<String>('/anime/edit');
      await _load();
      if (newId != null && context.mounted) {
        await context.push('/anime/detail/$newId');
        await _load();
        _jumpToAnimeQuarter(newId);
      }
    } else {
      final result = await showImportBundleFlow(context);
      await _load();
      if (result != null && result.importedIds.isNotEmpty && context.mounted) {
        await context.push('/anime/detail/${result.importedIds.first}');
        await _load();
        _jumpToAnimeQuarter(result.importedIds.first);
      }
    }
  }

  /// Purpose: Provide the internal jump to anime quarter helper for this file.
  /// Inputs: `animeId`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  void _jumpToAnimeQuarter(String animeId) {
    // The series view has no pages to jump between.
    if (!_pageController.hasClients) return;
    final anime = _allAnime.where((a) => a.id == animeId).firstOrNull;
    if (anime == null) return;
    final sq = anime.startQuarter;
    if (sq == null) {
      // No date — jump to "Other" page
      final otherIdx = _quarters.length;
      if (otherIdx != _currentQuarterIndex) {
        _pageController.jumpToPage(otherIdx);
      }
      return;
    }
    // sq.$2 is already the quarter number (1-4)
    final idx = _quarters.indexWhere((q) => q.year == sq.$1 && q.q == sq.$2);
    if (idx >= 0 && idx != _currentQuarterIndex) {
      _pageController.jumpToPage(idx);
    }
  }

  /// Purpose: Provide the internal show quarter picker helper for this file.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Future<void> _showQuarterPicker() async {
    final l10n = AppLocalizations.of(context)!;
    final current = _isOtherPage ? null : _quarters[_currentQuarterIndex];

    final dataYears = <int>{};
    for (final anime in _allAnime) {
      final sq = anime.startQuarter;
      if (sq != null) dataYears.add(sq.$1);
    }
    final now = DateTime.now();
    dataYears.add(now.year);
    dataYears.add(now.year + 1);
    final minYear = dataYears.reduce((a, b) => a < b ? a : b);
    final maxYear = dataYears.reduce((a, b) => a > b ? a : b);

    final result = await showQuarterPickerDialog(
      context: context,
      title: l10n.manageJumpToQuarter,
      minYear: minYear,
      maxYear: maxYear,
      current: current != null
          ? QuarterSelection(current.year, current.q)
          : null,
      countBuilder: (year, q) =>
          _allAnime.where((a) => a.airsInQuarter(year, q)).length,
      includeOther: true,
      otherLabel: l10n.manageOther,
      otherCount: _otherAnime.length,
      isOtherSelected: _isOtherPage,
    );

    if (result != null) {
      if (result.isOther) {
        final otherIdx = _quarters.length;
        if (otherIdx != _currentQuarterIndex) {
          _pageController.jumpToPage(otherIdx);
        }
      } else {
        final idx = _quarters.indexWhere(
          (q) => q.year == result.year && q.q == result.quarter,
        );
        if (idx >= 0 && idx != _currentQuarterIndex) {
          _pageController.jumpToPage(idx);
        }
      }
    }
  }

  /// Purpose: Count active list filters for badge and reset visibility.
  /// Inputs: `settings` — current app settings (checks `autoCategoriesEnabled`).
  /// Returns: `int` in `0..2`.
  /// Side effects: None.
  /// Notes: Category filter counts only while automatic categories are enabled.
  int _activeFilterCount(AppSettings settings) {
    var count = 0;
    if (_archiveFilter != _ArchiveFilter.all) count++;
    if (_categoryFilter != null && settings.autoCategoriesEnabled) count++;
    return count;
  }

  /// Purpose: Clear active local-archive and category filters.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Resets `_archiveFilter` and `_categoryFilter` via `setState`.
  /// Notes: Leaves view mode and series sort untouched.
  void _clearFilters() {
    setState(() {
      _archiveFilter = _ArchiveFilter.all;
      _categoryFilter = null;
    });
  }

  /// Purpose: Open the unified view, sort, and filter controls as a centered
  /// dialog on split layouts or a root-navigator bottom sheet on compact ones.
  /// Inputs: `canSplit` — result of `canSplitLayout` for the current window.
  /// Returns: `Future<void>`.
  /// Side effects: Presents a modal sheet or dialog that updates page view and
  /// filter state live.
  /// Notes: Reuses `canSplitLayout` with no custom width breakpoint; the bottom
  /// sheet uses `useRootNavigator: true` so it covers the floating nav bar.
  Future<void> _showViewFilterSheet({required bool canSplit}) {
    Widget buildContent(BuildContext modalContext) {
      return StatefulBuilder(
        builder: (ctx, setModalState) => Consumer(
          builder: (ctx, modalRef, _) {
            final l10n = AppLocalizations.of(ctx)!;
            final theme = Theme.of(ctx);
            final settings = modalRef.watch(appSettingsProvider);
            final isSeries = settings.manageViewMode == ManageViewMode.series;
            final filterCount = _activeFilterCount(settings);
            final sectionStyle = theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            );
            final title = canSplit
                ? (isSeries ? l10n.manageFiltersAndSort : l10n.manageFilters)
                : l10n.manageViewAndFilters;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, canSplit ? 20 : 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleMedium),
                      ),
                      if (filterCount > 0)
                        TextButton(
                          onPressed: () {
                            _clearFilters();
                            setModalState(() {});
                          },
                          child: Text(l10n.manageClearFilters),
                        ),
                    ],
                  ),
                  if (!canSplit) ...[
                    const SizedBox(height: 12),
                    Text(l10n.manageViewMode, style: sectionStyle),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ManageViewMode>(
                        segments: [
                          ButtonSegment(
                            value: ManageViewMode.quarter,
                            icon: const Icon(
                              Icons.calendar_view_month_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.manageViewQuarter),
                          ),
                          ButtonSegment(
                            value: ManageViewMode.series,
                            icon: const Icon(
                              Icons.account_tree_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.manageViewSeries),
                          ),
                        ],
                        selected: {settings.manageViewMode},
                        onSelectionChanged: (selected) {
                          _setViewMode(selected.first);
                          setModalState(() {});
                        },
                      ),
                    ),
                  ],
                  if (isSeries) ...[
                    const SizedBox(height: 16),
                    Text(l10n.manageSeriesSort, style: sectionStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final sort in ManageSeriesSort.values)
                          ChoiceChip(
                            label: Text(_seriesSortLabel(sort, l10n)),
                            selected: settings.manageSeriesSort == sort,
                            onSelected: (_) {
                              modalRef
                                  .read(appSettingsProvider.notifier)
                                  .setManageSeriesSort(sort);
                              setModalState(() {});
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(l10n.manageFilterArchive, style: sectionStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in _ArchiveFilter.values)
                        ChoiceChip(
                          label: Text(_archiveFilterLabel(filter, l10n)),
                          selected: _archiveFilter == filter,
                          onSelected: (_) {
                            setState(() => _archiveFilter = filter);
                            setModalState(() {});
                          },
                        ),
                    ],
                  ),
                  if (settings.autoCategoriesEnabled) ...[
                    const SizedBox(height: 16),
                    Text(l10n.manageFilterCategory, style: sectionStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.manageFilterAllCategories),
                          selected: _categoryFilter == null,
                          onSelected: (_) {
                            setState(() => _categoryFilter = null);
                            setModalState(() {});
                          },
                        ),
                        for (final c in animeCategories)
                          ChoiceChip(
                            label: Text(categoryLabel(c.id, l10n)),
                            selected: _categoryFilter == c.id,
                            onSelected: (_) {
                              setState(() => _categoryFilter = c.id);
                              setModalState(() {});
                            },
                          ),
                      ],
                    ),
                  ],
                  if (canSplit) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(l10n.manageDone),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    }

    if (canSplit) {
      return showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: buildContent(ctx),
          ),
        ),
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: buildContent,
    );
  }

  /// Purpose: Build the search bar together with adaptive view and filter
  /// controls.
  /// Inputs: `theme`, `l10n`, `settings`, `canSplit`.
  /// Returns: `Widget`.
  /// Side effects: Updates `_searchQuery`, switches view mode inline on split
  /// layouts, or opens `_showViewFilterSheet`.
  /// Notes: On split layouts (`canSplit == true`), renders an inline
  /// quarter/series segmented switch beside a labeled filter button; on compact
  /// layouts, pairs the search field with a single tonal filter icon button.
  Widget _buildSearchBar(
    ThemeData theme,
    AppLocalizations l10n,
    AppSettings settings, {
    required bool canSplit,
  }) {
    final filterCount = _activeFilterCount(settings);
    final isSeries = settings.manageViewMode == ManageViewMode.series;
    final tuneActive = filterCount > 0 || (!canSplit && isSeries);
    final scheme = theme.colorScheme;
    final tuneBg = tuneActive
        ? scheme.secondaryContainer
        : scheme.surfaceContainerHighest;
    final tuneFg = tuneActive
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.animeSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 42,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        key: const ValueKey('manageClearSearchButton'),
                        tooltip: l10n.manageClearSearch,
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 42,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          if (canSplit) ...[
            const SizedBox(width: 8),
            SegmentedButton<ManageViewMode>(
              key: const ValueKey('manageInlineViewSwitch'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              segments: [
                ButtonSegment(
                  value: ManageViewMode.quarter,
                  icon: const Icon(
                    Icons.calendar_view_month_outlined,
                    size: 18,
                  ),
                  label: Text(l10n.manageViewQuarterShort),
                  tooltip: l10n.manageViewQuarter,
                ),
                ButtonSegment(
                  value: ManageViewMode.series,
                  icon: const Icon(Icons.account_tree_outlined, size: 18),
                  label: Text(l10n.manageViewSeriesShort),
                  tooltip: l10n.manageViewSeries,
                ),
              ],
              selected: {settings.manageViewMode},
              onSelectionChanged: (selected) => _setViewMode(selected.first),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: isSeries ? l10n.manageFiltersAndSort : l10n.manageFilters,
              child: FilledButton.tonalIcon(
                key: const ValueKey('manageViewFilterButton'),
                style: FilledButton.styleFrom(
                  backgroundColor: tuneBg,
                  foregroundColor: tuneFg,
                  minimumSize: const Size(0, 42),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _showViewFilterSheet(canSplit: true),
                icon: Badge(
                  isLabelVisible: filterCount > 0,
                  label: Text('$filterCount'),
                  child: const Icon(Icons.tune, size: 18),
                ),
                label: Text(l10n.manageFilters),
              ),
            ),
          ] else ...[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: const ValueKey('manageViewFilterButton'),
              tooltip: l10n.manageViewAndFilters,
              style: IconButton.styleFrom(
                backgroundColor: tuneBg,
                foregroundColor: tuneFg,
                fixedSize: const Size(42, 42),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _showViewFilterSheet(canSplit: false),
              icon: Badge(
                isLabelVisible: filterCount > 0,
                label: Text('$filterCount'),
                child: const Icon(Icons.tune, size: 20),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Purpose: Build the dynamic status strip showing active filters or series
  /// sort, taking zero height when in default quarter view with no filters.
  /// Inputs: `l10n`, `settings`, `canSplit`, `isSearching`.
  /// Returns: `Widget?` — `null` when nothing active needs displaying.
  /// Side effects: Chips clear individual filters or reopen the view/filter
  /// modal.
  /// Notes: Keeps default quarter browsing at zero extra vertical height while
  /// making active filters transparent and one-tap removable.
  Widget? _buildActiveControlsBar(
    AppLocalizations l10n,
    AppSettings settings, {
    required bool canSplit,
    required bool isSearching,
  }) {
    final hasCategory =
        _categoryFilter != null && settings.autoCategoriesEnabled;
    final hasArchive = _archiveFilter != _ArchiveFilter.all;
    final showSeriesChip =
        !isSearching && settings.manageViewMode == ManageViewMode.series;
    if (!showSeriesChip && !hasCategory && !hasArchive) return null;

    final chips = <Widget>[];
    if (showSeriesChip) {
      final sortLabel = _seriesSortLabel(settings.manageSeriesSort, l10n);
      chips.add(
        ActionChip(
          avatar: Icon(
            canSplit ? Icons.sort : Icons.account_tree_outlined,
            size: 16,
          ),
          label: Text(
            canSplit ? sortLabel : '${l10n.manageViewSeriesShort} · $sortLabel',
          ),
          tooltip: l10n.manageSeriesSort,
          visualDensity: VisualDensity.compact,
          onPressed: () => _showViewFilterSheet(canSplit: canSplit),
        ),
      );
    }
    if (hasCategory) {
      chips.add(
        InputChip(
          selected: true,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          label: Text(categoryLabel(_categoryFilter!, l10n)),
          onPressed: () => _showViewFilterSheet(canSplit: canSplit),
          onDeleted: () => setState(() => _categoryFilter = null),
        ),
      );
    }
    if (hasArchive) {
      chips.add(
        InputChip(
          selected: true,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          label: Text(_archiveFilterLabel(_archiveFilter, l10n)),
          onPressed: () => _showViewFilterSheet(canSplit: canSplit),
          onDeleted: () => setState(() => _archiveFilter = _ArchiveFilter.all),
        ),
      );
    }
    if (hasCategory && hasArchive) {
      chips.add(
        TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: _clearFilters,
          child: Text(l10n.manageClearFilters),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                chips[i],
              ],
            ],
          ),
        ),
      ),
    );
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
    final isSearching = _searchQuery.isNotEmpty;
    final settings = ref.watch(appSettingsProvider);
    final screen = MediaQuery.sizeOf(context);
    // The shell's navigation rail, when it is showing, is not part of the
    // width this list gets, so the capacity must be measured without it.
    final contentWidth = shellContentWidth(screen.width, context: context);
    final canSplit = canSplitLayout(screen.width, screen.height);
    final capacity = canSplit ? listColumnCapacity(contentWidth) : 1;
    final columns = listColumnCount(
      screenWidth: screen.width,
      screenHeight: screen.height,
      contentWidth: contentWidth,
      preference: settings.manageListColumns,
    );
    final activeControlsBar = _buildActiveControlsBar(
      l10n,
      settings,
      canSplit: canSplit,
      isSearching: isSearching,
    );
    final content = isSearching
        ? _buildSearchResults(theme, l10n, columns)
        : settings.manageViewMode == ManageViewMode.series
        ? _buildSeriesView(theme, l10n, columns, settings.manageSeriesSort)
        : _buildQuarterView(theme, l10n, columns);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navManage),
        actions: [
          // Always offered, badge or not: with no pending proposals there would
          // otherwise be no way into the review screen at all, and that screen
          // is where the user starts a check of their own.
          if (AppFlavor.isFull)
            IconButton(
              tooltip: l10n.metaUpdatesTooltip,
              onPressed: _openMetadataUpdates,
              icon: Badge(
                isLabelVisible: _pendingUpdateCount > 0,
                label: Text('$_pendingUpdateCount'),
                child: const Icon(Icons.cloud_sync_outlined),
              ),
            ),
          if (DownloadCapability.isSupported) ...[
            IconButton(
              key: const ValueKey('manageDownloadsButton'),
              tooltip: l10n.manageDownloadsTooltip,
              onPressed: () => context.push('/downloads'),
              icon: Badge(
                isLabelVisible:
                    MyAnimeDownloadService.instance.state.activeTaskCount > 0,
                label: Text(
                  '${MyAnimeDownloadService.instance.state.activeTaskCount}',
                ),
                child: const Icon(Icons.download_outlined),
              ),
            ),
            IconButton(
              key: const ValueKey('manageMediaLibraryButton'),
              tooltip: l10n.manageMediaLibraryTooltip,
              onPressed: () => context.push('/media-library'),
              icon: const Icon(Icons.perm_media_outlined),
            ),
          ],
          listColumnsButton(
            context,
            preference: settings.manageListColumns,
            capacity: capacity,
            onChanged: (value) => ref
                .read(appSettingsProvider.notifier)
                .setManageListColumns(value),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: _buildSearchBar(theme, l10n, settings, canSplit: canSplit),
        ),
      ),
      body: activeControlsBar == null
          ? content
          : Column(
              children: [
                activeControlsBar,
                Expanded(child: content),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddOptions(context),
        tooltip: l10n.animeAdd,
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Purpose: Provide the internal build search results helper for this file.
  /// Inputs: `theme`, `l10n`.
  /// Returns: `Widget`.
  /// Side effects: May perform network or file-system operations.
  /// Notes: Internal helper used within this file only.
  Widget _buildSearchResults(
    ThemeData theme,
    AppLocalizations l10n,
    int columns,
  ) {
    final results = _searchResults();
    if (results.isEmpty) {
      return Center(
        child: Text(
          l10n.manageNoSearchResults,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: navBarAwarePadding(
        context,
        EdgeInsets.only(
          bottom: shellListBottomInset(
            MediaQuery.sizeOf(context).width,
            context: context,
          ),
        ),
      ),
      itemCount: listRowCount(results.length, columns),
      itemBuilder: (context, row) => adaptiveTileRow(
        rowIndex: row,
        columns: columns,
        itemCount: results.length,
        itemBuilder: (i) => _buildAnimeTile(results[i], theme, l10n, columns),
      ),
    );
  }

  /// Purpose: Provide the internal build quarter view helper for this file.
  /// Inputs: `theme`, `l10n`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildQuarterView(
    ThemeData theme,
    AppLocalizations l10n,
    int columns,
  ) {
    return Column(
      children: [
        // Quarter navigation
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentQuarterIndex > 0
                    ? () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: _showQuarterPicker,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isOtherPage
                              ? l10n.manageOther
                              : _quarterLabel(_quarters[_currentQuarterIndex]),
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_drop_down,
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentQuarterIndex < _quarters.length
                    ? () {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
            ],
          ),
        ),
        // Quarter pages + "Other" page
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _quarters.length + 1,
            onPageChanged: (index) {
              setState(() => _currentQuarterIndex = index);
            },
            itemBuilder: (context, index) {
              // "Other" page (last)
              if (index == _quarters.length) {
                final animeList = _otherAnime;
                if (animeList.isEmpty) {
                  return Center(
                    child: Text(
                      l10n.animeNoResults,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: navBarAwarePadding(
                    context,
                    EdgeInsets.only(
                      bottom: shellListBottomInset(
                        MediaQuery.sizeOf(context).width,
                        context: context,
                      ),
                    ),
                  ),
                  itemCount: listRowCount(animeList.length, columns),
                  itemBuilder: (context, row) => adaptiveTileRow(
                    rowIndex: row,
                    columns: columns,
                    itemCount: animeList.length,
                    itemBuilder: (i) =>
                        _buildAnimeTile(animeList[i], theme, l10n, columns),
                  ),
                );
              }

              final quarter = _quarters[index];
              final animeList = _animeForQuarter(quarter);

              if (animeList.isEmpty) {
                return Center(
                  child: Text(
                    l10n.animeNoResults,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: navBarAwarePadding(
                  context,
                  EdgeInsets.only(
                    bottom: shellListBottomInset(
                      MediaQuery.sizeOf(context).width,
                      context: context,
                    ),
                  ),
                ),
                itemCount: listRowCount(animeList.length, columns),
                itemBuilder: (context, row) => adaptiveTileRow(
                  rowIndex: row,
                  columns: columns,
                  itemCount: animeList.length,
                  itemBuilder: (i) =>
                      _buildAnimeTile(animeList[i], theme, l10n, columns),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Purpose: Switch between the quarter and series views (1.6.2).
  /// Inputs: `mode`.
  /// Returns: None.
  /// Side effects: Persists the mode device-locally; recreates the page
  /// controller when returning to the quarter view.
  /// Notes: Internal helper used within this file only. A fresh controller
  /// starts on the quarter the user last looked at, because the old one was
  /// detached while the series view showed.
  void _setViewMode(ManageViewMode mode) {
    if (mode == ManageViewMode.quarter) {
      _pageController.dispose();
      _pageController = PageController(initialPage: _currentQuarterIndex);
    }
    ref.read(appSettingsProvider.notifier).setManageViewMode(mode);
  }

  /// Purpose: Group the filtered library for the series view (1.6.2).
  /// Inputs: `sort`.
  /// Returns: `List<ManageSeriesGroup>`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Series are computed
  /// over the whole library; the archive and category filters only decide
  /// which members show. See `groupForSeriesView`.
  List<ManageSeriesGroup> _seriesGroups(ManageSeriesSort sort) {
    final kept = {for (final a in _applyArchiveFilter(_allAnime)) a.id};
    return groupForSeriesView(
      _allAnime,
      keep: (a) => kept.contains(a.id),
      sort: sort,
    );
  }

  /// Purpose: Localize a series-view sort for its menu.
  /// Inputs: `sort`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  String _seriesSortLabel(ManageSeriesSort sort, AppLocalizations l10n) =>
      switch (sort) {
        ManageSeriesSort.latest => l10n.manageSeriesSortLatest,
        ManageSeriesSort.title => l10n.manageSeriesSortTitle,
        ManageSeriesSort.modified => l10n.manageSeriesSortModified,
      };

  /// Purpose: Render the series view (1.6.2).
  /// Inputs: `theme`, `l10n`, `columns`, `sort`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. A series is an
  /// expandable row whose members are the ordinary tiles, laid out with the
  /// page's column count; a record in no series is its ordinary tile.
  Widget _buildSeriesView(
    ThemeData theme,
    AppLocalizations l10n,
    int columns,
    ManageSeriesSort sort,
  ) {
    final groups = _seriesGroups(sort);
    if (groups.isEmpty) {
      return Center(
        child: Text(
          l10n.manageNoSearchResults,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: navBarAwarePadding(
        context,
        EdgeInsets.only(
          bottom: shellListBottomInset(
            MediaQuery.sizeOf(context).width,
            context: context,
          ),
        ),
      ),
      itemCount: groups.length,
      itemBuilder: (context, i) {
        final g = groups[i];
        if (!g.isGroup) {
          return _buildAnimeTile(g.members.single, theme, l10n, columns);
        }
        final completed = g.members
            .where((m) => m.viewingStatus == AnimeViewingStatus.completed)
            .length;
        return ExpansionTile(
          key: PageStorageKey<String>('series-${g.key}'),
          initiallyExpanded: _expandedGroups.contains(g.key),
          onExpansionChanged: (open) =>
              open ? _expandedGroups.add(g.key) : _expandedGroups.remove(g.key),
          leading: const Icon(Icons.account_tree_outlined),
          title: Text(g.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(l10n.manageSeriesMembers(g.members.length, completed)),
          childrenPadding: const EdgeInsetsDirectional.only(start: 16),
          children: adaptiveTileRows(
            columns: columns,
            itemCount: g.members.length,
            itemBuilder: (j) =>
                _buildAnimeTile(g.members[j], theme, l10n, columns),
          ),
        );
      },
    );
  }

  /// Purpose: Show the long-press action sheet for one anime and reload.
  /// Inputs: `anime`.
  /// Returns: None.
  /// Side effects: Shows a modal sheet; may edit or delete the anime and
  /// reloads the page when it did.
  /// Notes: Internal helper used within this file only.
  Future<void> _showActions(Anime anime) async {
    final changed = await showAnimeActionsSheet(context, anime);
    if (changed && mounted) await _load();
  }

  /// Purpose: Provide the internal build anime tile helper for this file.
  /// Inputs: `anime`, `theme`, `l10n`, `columns`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildAnimeTile(
    Anime anime,
    ThemeData theme,
    AppLocalizations l10n,
    int columns,
  ) {
    final watchedCount = anime.episodeStatuses.values
        .where((s) => s == EpisodeStatus.watched)
        .length;
    final totalEps =
        (anime.endEpisode ?? anime.startEpisode) - anime.startEpisode + 1;
    final progress = totalEps > 0 ? watchedCount / totalEps : 0.0;
    final dayStr = _dayLabel(anime.airDayOfWeek);

    final tile = GestureDetector(
      onSecondaryTapUp: (_) => _showActions(anime),
      child: ListTile(
        leading: anime.coverImage != null
            ? FutureBuilder<File>(
                future: ImageService.resolve(anime.coverImage!),
                builder: (context, snap) {
                  if (snap.hasData && snap.data!.existsSync()) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.file(
                        snap.data!,
                        width: 40,
                        height: 56,
                        cacheHeight:
                            (56 * MediaQuery.devicePixelRatioOf(context))
                                .ceil(),
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return const SizedBox(
                    width: 40,
                    height: 56,
                    child: Icon(Icons.movie),
                  );
                },
              )
            : const SizedBox(width: 40, height: 56, child: Icon(Icons.movie)),
        title: Text(
          anime.displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Row(
          children: [
            Text('$dayStr · $watchedCount/$totalEps'),
            const SizedBox(width: 8),
            Expanded(
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
        onLongPress: () => _showActions(anime),
        onTap: () async {
          await context.push('/anime/detail/${anime.id}');
          await _load();
        },
      ),
    );

    // Swipe-to-edit and swipe-to-delete only make sense while a row spans the
    // full width. In a multi-column grid a horizontal drag inside one narrow
    // cell is ambiguous, so the long-press sheet carries both actions instead.
    if (columns > 1) return tile;

    return Dismissible(
      key: ValueKey(anime.id),
      background: Container(
        color: theme.colorScheme.primaryContainer,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: Icon(Icons.edit, color: theme.colorScheme.primary),
      ),
      secondaryBackground: Container(
        color: theme.colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete, color: theme.colorScheme.error),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await context.push('/anime/edit/${anime.id}');
          await _load();
          return false;
        } else {
          await _deleteAnime(anime);
          return false;
        }
      },
      child: tile,
    );
  }
}

class _Quarter {
  final int year;
  final int q;

  /// Purpose: Create a quarter instance.
  /// Inputs: `year`, `q`.
  /// Returns: A new `_Quarter` instance.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  const _Quarter(this.year, this.q);
}

/// Local-archive filter applied to every list on the management page.
enum _ArchiveFilter {
  /// No filtering.
  all,

  /// Only anime with a local copy recorded.
  archived,

  /// Anime without a local copy — never recorded, or recorded as not kept.
  notArchived,
}
