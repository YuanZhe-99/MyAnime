import 'dart:convert';
import 'package:myapps_resources/myapps_resources.dart';
import '../../../app/flavor.dart';
import '../../../shared/utils/season_label.dart';
import '../models/anime.dart';
import 'anime_storage.dart';

/// One provider-specific binding selected by the user (subject ID or keyword),
/// together with its independent episode numbering offset.
typedef ResourceBinding = ({String id, String label, int offset});

abstract final class ResourceRefresh {
  static const setting = 'autoFetchResources';

  /// Maximum releases retained per provider cache snapshot.
  static const int maxCachedItems = 1000;

  /// Maximum UTF-8 byte budget per provider cache snapshot inside `anime_data.json`.
  static const int maxCacheBytes = 524288;

  /// Purpose: Build a stable deduplication key for one release.
  /// Inputs: `Release` instance.
  /// Returns: Normalized lowercase infoHash or provider/providerId/title JSON tuple.
  /// Side effects: None.
  /// Notes: Shared across pagination, cache merging, and UI grouping.
  static String releaseKey(Release r) =>
      r.hash ?? jsonEncode([r.provider, r.providerId, r.title]);

  /// Purpose: Merge two release lists without duplicates, preserving primary order first.
  /// Inputs: Higher-priority `primary` iterable and fallback `secondary` iterable.
  /// Returns: Deduplicated `List<Release>`.
  /// Side effects: None.
  /// Notes: Used when appending paginated pages and when refreshing page 1 over cached pages.
  static List<Release> mergeReleases(
    Iterable<Release> primary,
    Iterable<Release> secondary,
  ) {
    final out = <Release>[];
    final seen = <String>{};
    for (final r in primary) {
      if (seen.add(releaseKey(r))) out.add(r);
    }
    for (final r in secondary) {
      if (seen.add(releaseKey(r))) out.add(r);
    }
    return out;
  }

  /// Purpose: Merge a fresh first page on top of previously cached pages for the same binding.
  /// Inputs: Fresh page 1 `fresh`, previously cached `existingRows`, and `existingCursor`.
  /// Returns: Combined `ResourcePage` retaining previously paginated older releases.
  /// Side effects: None.
  /// Notes: Preserves `existingCursor` (including `null` for exhausted feeds) when page 1 overlaps with existing cached items so refreshes never drop older episodes loaded via "Load more".
  static ResourcePage mergeWithExistingCache(
    ResourcePage fresh,
    List<Release> existingRows,
    String? existingCursor,
  ) {
    final freshDedup = mergeReleases(fresh.items, const []);
    if (existingRows.isEmpty) return (items: freshDedup, next: fresh.next);
    final existingKeys = {for (final r in existingRows) releaseKey(r)};
    final overlaps = freshDedup.any((r) => existingKeys.contains(releaseKey(r)));
    final merged = mergeReleases(freshDedup, existingRows);
    String? next = fresh.next;
    if (overlaps) {
      if (existingCursor == null) {
        next = null;
      } else {
        final prevPage = int.tryParse(existingCursor);
        final freshPage = int.tryParse(fresh.next ?? '');
        if (prevPage != null && freshPage != null && prevPage > freshPage) {
          next = existingCursor;
        }
      }
    }
    return (items: merged, next: next);
  }

  /// Purpose: Decode cached release rows from a saved provider cache map.
  /// Inputs: Optional raw `cache` JSON map.
  /// Returns: Validated `List<Release>` capped at `maxCachedItems`.
  /// Side effects: None.
  /// Notes: Avoids the legacy 100-item truncation so multi-page caches restore intact.
  static List<Release> cachedReleases(Object? cache) {
    if (cache is! Json || cache['items'] is! List) return const [];
    return (cache['items'] as List)
        .whereType<Json>()
        .where((r) => r['title'] is String)
        .take(maxCachedItems)
        .map(Release.new)
        .toList();
  }

  /// Purpose: Read all configured bindings for a provider, with single-binding fallback.
  /// Inputs: Adapter, anime record and source extension map.
  /// Returns: Ordered deduplicated list of active bindings (empty when lookup is needed).
  /// Side effects: None.
  /// Notes: Supports multi-select `bindings` with per-binding `offset` while remaining backward-compatible with v2.0.0 `binding`.
  static List<ResourceBinding> bindings(
    ResourceAdapter api,
    Anime a,
    Json data,
  ) {
    final fallbackOffset = data['offset'] is int ? data['offset'] as int : 0;
    final out = <ResourceBinding>[];
    final seen = <String>{};
    if (data['bindings'] case List raw when raw.isNotEmpty) {
      for (final entry in raw) {
        if (entry is Json && entry['id'] is String) {
          final id = (entry['id'] as String).trim();
          if (id.isEmpty || !seen.add(id)) continue;
          final label = entry['label'] is String
              ? (entry['label'] as String).trim()
              : '';
          final offset = entry['offset'] is int
              ? entry['offset'] as int
              : fallbackOffset;
          out.add((id: id, label: label.isEmpty ? id : label, offset: offset));
        } else if (entry is String && entry.trim().isNotEmpty) {
          final id = entry.trim();
          if (seen.add(id)) {
            out.add((id: id, label: id, offset: fallbackOffset));
          }
        }
      }
      if (out.isNotEmpty) return out;
    }
    final single = query(api, a, data);
    if (single.isEmpty) return const [];
    final savedLabel = data['bindingLabel'];
    final label = savedLabel is String && savedLabel.trim().isNotEmpty
        ? savedLabel.trim()
        : single;
    return [(id: single, label: label, offset: fallbackOffset)];
  }

  /// Purpose: Read explicit per-team offset overrides saved on a provider extension.
  /// Inputs: Source extension map.
  /// Returns: Normalized `team -> offset` map.
  /// Side effects: None.
  /// Notes: Empty by default unless the user overrides a specific fansub team.
  static Map<String, int> teamOffsets(Json data) {
    final raw = data['teamOffsets'];
    if (raw is! Json) return const {};
    return {
      for (final e in raw.entries)
        if (e.key.trim().isNotEmpty && e.value is int)
          e.key.trim(): e.value as int,
    };
  }

  /// Purpose: Resolve the effective episode offset for one release.
  /// Inputs: Release, per-binding offset map, explicit team offsets, auto-inferred team offsets and default fallback.
  /// Returns: Integer offset to pass into `Release.mapEpisodes`.
  /// Side effects: None.
  /// Notes: Priority: explicit team override > inferred team 1:1 > per-binding offset > provider fallback.
  static int resolveOffset(
    Release r, {
    required Map<String, int> bindingOffsets,
    required Map<String, int> teamOffsets,
    required Map<String, int> inferredTeamOffsets,
    required int fallbackOffset,
  }) {
    final team = r.team.trim();
    if (team.isNotEmpty && team != '-') {
      if (teamOffsets.containsKey(team)) return teamOffsets[team]!;
    }
    final base =
        r.sourceBinding.isNotEmpty &&
            bindingOffsets.containsKey(r.sourceBinding)
        ? bindingOffsets[r.sourceBinding]!
        : fallbackOffset;
    if (base < 0 &&
        team.isNotEmpty &&
        team != '-' &&
        inferredTeamOffsets.containsKey(team)) {
      return inferredTeamOffsets[team]!;
    }
    return base;
  }

  /// Purpose: Build a canonical cache key for one or more bindings.
  /// Inputs: Active binding list.
  /// Returns: Empty string, single ID (v2.0.0 compatible) or deterministic multi-binding signature.
  /// Side effects: None.
  /// Notes: Adding or removing any selected binding invalidates the previous cache.
  static String cacheKey(List<ResourceBinding> list) {
    if (list.isEmpty) return '';
    if (list.length == 1) return list.single.id;
    return 'multi:${jsonEncode([for (final b in list) b.id])}';
  }

  /// Purpose: Encode selected bindings into extension fields compatible with both multi and single readers.
  /// Inputs: Selected bindings list.
  /// Returns: Map patch containing `bindings`, `binding`, `bindingLabel` and mirrored `offset`.
  /// Side effects: None.
  /// Notes: Mirrors the primary selection into `binding` and `offset` so older builds degrade cleanly.
  static Json bindingFields(List<ResourceBinding> list) {
    final clean = <ResourceBinding>[];
    final seen = <String>{};
    for (final b in list) {
      final id = b.id.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      final label = b.label.trim();
      clean.add((id: id, label: label.isEmpty ? id : label, offset: b.offset));
    }
    if (clean.isEmpty) {
      return {'bindings': null, 'binding': null, 'bindingLabel': null};
    }
    return {
      'bindings': [
        for (final b in clean)
          {'id': b.id, 'label': b.label, 'offset': b.offset},
      ],
      'binding': clean.first.id,
      'bindingLabel': clean.first.label,
      'offset': clean.first.offset,
    };
  }

  /// Purpose: Fetch and deduplicate releases across one or multiple bindings for a provider.
  /// Inputs: Active adapter, bindings and optional pagination cursor.
  /// Returns: Combined `ResourcePage` deduplicated by normalized infoHash and tagged by binding.
  /// Side effects: Network calls via `api.fetch`.
  /// Notes: Preserves pagination for single-binding fetches; tags releases with `sourceBinding` when merging multiple bindings.
  static Future<ResourcePage> fetchMerged(
    ResourceAdapter api,
    List<ResourceBinding> list, {
    String? cursor,
  }) async {
    if (list.isEmpty) return (items: const <Release>[], next: null);
    if (list.length == 1) return api.fetch(list.single.id, cursor);
    final pages = await Future.wait([
      for (final b in list) api.fetch(b.id, null),
    ]);
    final merged = <Release>[];
    final seenHash = <String>{};
    final seenFallback = <String>{};
    for (var i = 0; i < pages.length; i++) {
      final bindingId = list[i].id;
      for (final r in pages[i].items) {
        if (r.hash != null) {
          if (!seenHash.add(r.hash!)) continue;
        } else {
          final fallback = jsonEncode([r.provider, r.providerId, r.title]);
          if (!seenFallback.add(fallback)) continue;
        }
        merged.add(r.withSourceBinding(bindingId));
      }
    }
    merged.sort((x, y) => y.createdAt.compareTo(x.createdAt));
    return (items: merged, next: null);
  }

  /// Purpose: Detect changes to automatic matching inputs.
  /// Inputs: Current record.
  /// Returns: Stable identity shared by UI and automatic refresh.
  /// Side effects: None.
  /// Notes: Explicit bindings take precedence.
  static String identity(Anime a) => jsonEncode([
    a.title,
    a.titleJa,
    a.season,
    a.firstAirDate?.toIso8601String(),
    a.externalMeta?.titleEn,
    a.externalMeta?.titleRomaji,
    a.externalMeta?.synonyms,
  ]);

  /// Purpose: Resolve a binding without issuing requests.
  /// Inputs: Adapter, anime and source extension.
  /// Returns: Query or empty string when matching is needed.
  /// Side effects: None.
  /// Notes: Prefer explicit bindings, linked IDs and then valid cached matches.
  static String query(ResourceAdapter api, Anime a, Json data) {
    if (data['binding'] case String value when value.isNotEmpty) return value;
    final id = api.identify(
      [
        a.infoUrl,
        a.watchUrl,
        ...?a.externalMeta?.ratings.map((e) => e.sourceUrl),
      ].nonNulls,
    );
    if (id != null) return id;
    if (data['cache'] case {
      'identity': String saved,
      'query': String cached,
    } when saved == identity(a)) {
      return cached;
    }
    return '';
  }

  /// Purpose: Find subject candidates from multilingual titles.
  /// Inputs: Adapter and anime.
  /// Returns: Ranked candidates.
  /// Side effects: Provider requests in full builds.
  /// Notes: No implicit binding is persisted.
  static Future<List<Subject>> candidates(ResourceAdapter api, Anime a) async {
    if (!AppFlavor.isFull) return [];
    final m = a.externalMeta;
    return api.match(
      [
        a.title,
        a.titleJa,
        m?.titleEn,
        m?.titleRomaji,
        ...?m?.synonyms,
      ].nonNulls,
      a.firstAirDate,
    );
  }

  /// Purpose: Admit only unambiguous automatic matches.
  /// Inputs: Ranked candidates.
  /// Returns: Provider ID or null.
  /// Side effects: None.
  /// Notes: A tie requires user selection.
  static String? confident(List<Subject> choices) =>
      choices.isNotEmpty &&
          choices.first.score == 100 &&
          choices.where((e) => e.score == 100).length == 1
      ? choices.first.id
      : null;

  /// Purpose: Build a bounded synchronized cache snapshot covering one or multiple loaded pages.
  /// Inputs: Record, canonical query key, and normalized `ResourcePage` (accumulated items + next cursor).
  /// Returns: Bounded JSON map fitting within `maxCacheBytes`, or null if metadata alone exceeds budget.
  /// Side effects: Reads UTC time.
  /// Notes: Deduplicates items and trims only oldest tail entries when exceeding `maxCacheBytes` instead of discarding the whole cache.
  static Json? snapshot(Anime a, String query, ResourcePage response) {
    final deduped = mergeReleases(
      response.items,
      const [],
    ).take(maxCachedItems).toList();
    final encodedItems = [for (final r in deduped) r.toJson()];
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final idStr = identity(a);

    Json buildMap(List<Json> items, String? nextCursor) => {
      'identity': idStr,
      'query': query,
      'at': nowIso,
      'next': nextCursor,
      'items': items,
    };

    final full = buildMap(encodedItems, response.next);
    if (utf8.encode(jsonEncode(full)).length <= maxCacheBytes) return full;

    // Binary search for the longest prefix fitting within `maxCacheBytes`.
    var lo = 0;
    var hi = encodedItems.length;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      final candidate = buildMap(encodedItems.sublist(0, mid), response.next);
      if (utf8.encode(jsonEncode(candidate)).length <= maxCacheBytes) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    final trimmed = buildMap(encodedItems.sublist(0, lo), response.next);
    return utf8.encode(jsonEncode(trimmed)).length <= maxCacheBytes
        ? trimmed
        : null;
  }

  /// Purpose: Apply a resource patch without marking cached data as an edit.
  /// Inputs: Fresh record, namespace, original extension and changed fields.
  /// Returns: Updated record or null on a stale write.
  /// Side effects: None.
  /// Notes: User edits advance modifiedAt. Cache-only writes preserve it and allow newer timestamps to supersede older caches when bindings match.
  static Anime? patch(Anime fresh, String key, Json original, Json changes) {
    final existing = fresh.extraJson[key];
    if (existing != null && existing is! Json) return null;
    final old = existing as Json? ?? {};
    for (final field in [
      'bindings',
      'binding',
      'bindingLabel',
      'offset',
      'teamOffsets',
      'season',
      'preferences',
      'corrections',
    ]) {
      if (jsonEncode(old[field]) != jsonEncode(original[field])) return null;
    }
    final cacheOnly = changes.length == 1 && changes.containsKey('cache');
    if (cacheOnly &&
        jsonEncode(old['cache']) != jsonEncode(original['cache'])) {
      final oldCache = old['cache'];
      final newCache = changes['cache'];
      final oldAt = oldCache is Json
          ? DateTime.tryParse('${oldCache['at'] ?? ''}')?.toUtc()
          : null;
      final newAt = newCache is Json
          ? DateTime.tryParse('${newCache['at'] ?? ''}')?.toUtc()
          : null;
      final allowNewer =
          oldAt != null && newAt != null && !newAt.isBefore(oldAt);
      if (!allowNewer) return null;
    }
    return (cacheOnly ? fresh : fresh.copyWith()).withExtraJson({
      ...fresh.extraJson,
      key: {...old, ...changes},
    });
  }

  /// Purpose: Determine whether a production has finished airing.
  /// Inputs: Record and current UTC time.
  /// Returns: Broadcast completion estimate.
  /// Side effects: None.
  /// Notes: Prefer provider dates and status over schedule estimates.
  static bool ended(Anime a, DateTime now) {
    final meta = a.externalMeta;
    if (meta?.endDate case final DateTime end) return !end.isAfter(now);
    final status = meta?.status?.toUpperCase();
    if ({'FINISHED', 'FINISHED AIRING'}.contains(status)) return true;
    if ({
      'RELEASING',
      'CURRENTLY AIRING',
      'NOT_YET_RELEASED',
    }.contains(status)) {
      return false;
    }
    final last = a.endEpisode == null
        ? null
        : a.getEpisodeAirDate(a.endEpisode!);
    return last == null ? a.isCompleted : !last.isAfter(now);
  }

  /// Purpose: Compute resource priority from the latest aired episode and cached coverage.
  /// Inputs: Record, adapter key and clock.
  /// Returns: A background job or null for dropped or upcoming shows.
  /// Side effects: None.
  /// Notes: Unknown schedules use conservative intervals.
  static FetchJob? job(Anime a, String source, DateTime now) {
    if (a.viewingStatus == AnimeViewingStatus.dropped ||
        a.firstAirDate?.isAfter(now) == true) {
      return null;
    }
    final data = a.extraJson['resource:$source'];
    final cache = data is Json ? data['cache'] : null;
    final at = cache is Json ? DateTime.tryParse('${cache['at']}') : null;
    final done = ended(a, now);
    int? latest;
    DateTime? aired;
    final first = a.firstAirDate;
    if (first != null) {
      final estimate = a.startEpisode + now.difference(first).inDays ~/ 7 + 2;
      final limit = a.endEpisode ?? estimate;
      for (var ep = limit; ep >= a.startEpisode && ep > limit - 2000; ep--) {
        final date = a.getEpisodeAirDate(ep);
        if (date == null) break;
        if (!date.isAfter(now)) {
          latest = ep;
          aired = date;
          break;
        }
      }
    }
    final covered = <int>{};
    if (cache is Json && data is Json && cache['items'] is List) {
      final fallbackOffset = data['offset'] is int ? data['offset'] as int : 0;
      final bindingOffsets = <String, int>{
        if (data['bindings'] case List raw)
          for (final e in raw)
            if (e is Json && e['id'] is String && e['offset'] is int)
              (e['id'] as String).trim(): e['offset'] as int,
      };
      final explicitTeams = teamOffsets(data);
      final season = data['season'] is int
          ? data['season'] as int
          : seasonOrdinal(a.season);
      final releases = cachedReleases(cache);
      final inferredTeams = inferTeamOffsets(
        releases,
        start: a.startEpisode,
        end: a.endEpisode,
        offset: fallbackOffset,
        season: season,
        firstAirDate: a.firstAirDate,
      );
      for (final r in releases) {
        covered.addAll(
          r
              .mapEpisodes(
                a.startEpisode,
                a.endEpisode,
                offset: resolveOffset(
                  r,
                  bindingOffsets: bindingOffsets,
                  teamOffsets: explicitTeams,
                  inferredTeamOffsets: inferredTeams,
                  fallbackOffset: fallbackOffset,
                ),
                season: season,
              )
              .where((n) => n > 0),
        );
      }
    }
    final missing =
        covered.isEmpty ||
        (done && a.endEpisode != null
            ? covered.length < a.endEpisode! - a.startEpisode + 1
            : latest != null && !covered.contains(latest));
    final recent =
        aired != null && now.difference(aired) < const Duration(hours: 3);
    return FetchJob(
      a.id,
      FetchKind.resources,
      source: source,
      lastSuccess: at,
      gaps: a.isCompleted
          ? 0
          : missing
          ? (recent ? 4 : 2)
          : 0,
      interval: FetchPlanner.interval(
        FetchKind.resources,
        ended: done,
        watched: a.isCompleted,
        missing: missing,
        justAired: recent,
      ),
    );
  }

  /// Purpose: Refresh one source without opening the picker.
  /// Inputs: Record snapshot and registry key.
  /// Returns: True for a valid response including an ambiguous match.
  /// Side effects: Network and queued cache write.
  /// Notes: Never replace a binding or write through a concurrent edit.
  static Future<bool> run(Anime a, String source) async {
    if (!AppFlavor.isFull) return false;
    final key = 'resource:$source';
    final data = a.extraJson[key];
    if (data != null && data is! Json) return false;
    final original = data as Json? ?? {};
    final api = resourceSources[source]!.create();
    try {
      var list = bindings(api, a, original);
      if (list.isEmpty) {
        final id = confident(await candidates(api, a));
        if (id == null) return true;
        final off = original['offset'] is int ? original['offset'] as int : 0;
        list = [(id: id, label: id, offset: off)];
      }
      final keyName = cacheKey(list);
      final freshPage = await fetchMerged(api, list);
      final existingCache = original['cache'];
      final mergedPage =
          existingCache is Json && existingCache['query'] == keyName
          ? mergeWithExistingCache(
              freshPage,
              cachedReleases(existingCache),
              existingCache['next'] is String
                  ? existingCache['next'] as String
                  : null,
            )
          : freshPage;
      final cache = snapshot(a, keyName, mergedPage);
      if (cache == null) return false;
      return await AnimeStorage.updateRecord(
        a.id,
        (fresh) => identity(fresh) != identity(a) || fresh.infoUrl != a.infoUrl
            ? null
            : patch(fresh, key, original, {'cache': cache}),
      );
    } catch (_) {
      return false;
    } finally {
      api.close();
    }
  }
}
