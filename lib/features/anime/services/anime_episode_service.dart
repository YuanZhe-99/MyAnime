import '../../../shared/utils/season_label.dart';
import '../models/anime.dart';
import '../models/anime_episode.dart';
import 'anime_search_service.dart';

/// Resolved links are deliberately derived, so changing local ranges cannot leave stale keys.
class AnimeEpisodeResolution {
  final Map<int, AnimeEpisodePage> links;
  final bool needsConfirmation;
  final String? group;
  final int? first;

  /// Purpose: Return one season's mapping together with its uncertainty.
  /// Inputs: Resolved links, season title group and first site number.
  /// Returns: Resolution result.
  /// Side effects: None.
  /// Notes: Missing links are not proof that an episode has not aired.
  const AnimeEpisodeResolution(
    this.links, {
    required this.needsConfirmation,
    this.group,
    this.first,
  });
}

class AnimeEpisodeService {
  /// Purpose: Validate a manually saved viewing page.
  /// Inputs: Optional URL from a record.
  /// Returns: HTTP(S) destination or null.
  /// Side effects: None.
  /// Notes: Ignore retired Anime1 hosts without deleting imported values.
  static Uri? watchPage(String? raw) {
    final uri = Uri.tryParse(raw?.trim() ?? '');
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.+$'), '');
    return host == 'anime1.me' || host.endsWith('.anime1.me') ? null : uri;
  }

  /// Purpose: Apply an explicit watch URL edit to the latest record.
  /// Inputs: Current record and submitted text.
  /// Returns: Record with obsolete URL-specific mapping removed.
  /// Side effects: None.
  /// Notes: The resource provider bindings are independent of this URL.
  static Anime editWatchPage(Anime current, String input) {
    final url = input.trim();
    final normalized = url.isEmpty ? null : url;
    if (normalized == current.watchUrl?.trim()) return current;
    return current.copyWith(
      watchUrl: normalized,
      clearWatchUrl: normalized == null,
      clearEpisodeMapping: true,
    );
  }

  /// Purpose: Report whether a complete cached directory is already available.
  /// Inputs: Current record and optional explicit refresh flag.
  /// Returns: `true` when `force` is false and a complete directory is cached for the current watch URL; otherwise `false`.
  /// Side effects: None.
  /// Notes: The Anime1.me directory crawler was removed in 1.9.9, so this performs no network requests while keeping offline/cached directory rendering intact.
  static Future<bool> ensure(Anime anime, {bool force = false}) =>
      Future.value(!force && (catalogFor(anime)?.complete ?? false));

  /// Purpose: Report whether a URL belongs to a supported in-app episode-directory site.
  /// Inputs: Absolute URL.
  /// Returns: `false` while no online episode-directory site is configured.
  /// Side effects: None.
  /// Notes: The unified picker handles full builds independently of legacy directories.
  static bool isPageUrl(String url) => false;

  /// Purpose: Read a cached directory only for the current viewing source.
  /// Inputs: Anime record.
  /// Returns: Valid directory or null.
  /// Side effects: None.
  /// Notes: Editing a watch URL immediately invalidates its former directory.
  static AnimeEpisodeCatalog? catalogFor(Anime anime) {
    final catalog = anime.externalMeta?.episodeCatalog;
    return catalog?.sourceUrl == anime.watchUrl?.trim() ? catalog : null;
  }

  /// Purpose: Read a positive starting episode number from an index range string such as `13-24` or `1-12+OVA`.
  /// Inputs: `text` — raw index episode range text.
  /// Returns: The positive starting episode number, or `null` when `text` is not a numeric range.
  /// Side effects: None.
  /// Notes: Accepts `N-M` (with optional fractional/extra suffix) and bare `N`; ongoing or non-numeric labels return `null`.
  static int? _rangeFirst(String text) {
    final match = RegExp(
      r'^(\d+)(?:\s*-\s*\d+(?:\.\d+)?.*)?$',
    ).firstMatch(text.trim());
    if (match == null) return null;
    final first = int.tryParse(match.group(1)!);
    return first != null && first > 0 ? first : null;
  }

  /// Purpose: Compare season-bearing titles across script and punctuation variations.
  /// Inputs: Two titles.
  /// Returns: Whether their folded full titles match.
  /// Side effects: None.
  /// Notes: Does not erase season numbers or accept mere franchise resemblance.
  static bool _sameTitle(String a, String b) =>
      a.isNotEmpty &&
      b.isNotEmpty &&
      AnimeSearchService.foldTitle(a) == AnimeSearchService.foldTitle(b);

  /// Purpose: Select the current season and map its real numbers without closing gaps.
  /// Inputs: Anime, optional preview choices and library context.
  /// Returns: Per-local-episode links plus confirmation state.
  /// Side effects: None.
  /// Notes: Dates, counts and relationship order never manufacture a missing starting number.
  /// The chosen collection's own site names (index title and page title) also
  /// identify its groups when translations or prefixes differ locally; every
  /// season guard still applies, and a different-season sibling on the same URL
  /// shares those names so it keeps an unmarked group ambiguous.
  static AnimeEpisodeResolution resolve(
    Anime anime, {
    AnimeEpisodeMapping? choices,
    List<Anime> library = const [],
  }) {
    final catalog = catalogFor(anime);
    if (catalog == null) {
      return const AnimeEpisodeResolution({}, needsConfirmation: true);
    }
    final saved = choices ?? anime.episodeMapping;
    final manual = saved?.sourceUrl == anime.watchUrl?.trim() ? saved : null;
    final aliases = [
      anime.title,
      anime.titleJa,
      anime.externalMeta?.titleEn,
      anime.externalMeta?.titleRomaji,
      ...?anime.externalMeta?.synonyms,
    ].whereType<String>().toList();
    // The collection's own names on the watch site: the user chose this URL, so
    // they identify the work even when its translation differs locally.
    final siteNames = [
      catalog.indexTitle,
      catalog.title,
    ].whereType<String>().where((t) => t.trim().isNotEmpty).toList();
    final ordinal =
        titleSeasonOrdinal(anime.displayTitle) ?? seasonOrdinal(anime.season);
    final groups = catalog.pages
        .where((p) => p.number != null)
        .map((p) => p.group)
        .toSet();
    var group = manual?.group;
    if (group == null) {
      final candidates = groups.where((g) {
        final number = titleSeasonOrdinal(g);
        if (number != null && ordinal != null && number != ordinal) {
          return false;
        }
        // An unnumbered franchise title cannot identify a sequel on its own.
        if (number == null && ordinal != null && ordinal > 1) return false;
        bool names(List<String> titles) =>
            titles.any((a) => _sameTitle(a, g)) ||
            (number != null &&
                number == ordinal &&
                titles.any(
                  (a) =>
                      _sameTitle(stripSeasonMarkers(a), stripSeasonMarkers(g)),
                ));
        final viaSite = names(siteNames);
        if (!names(aliases) && !viaSite) return false;
        // A sibling sharing this unmarked title makes the season boundary ambiguous.
        return number != null ||
            !library.any(
              (a) =>
                  a.id != anime.id &&
                  a.watchUrl == anime.watchUrl &&
                  a.season != anime.season &&
                  // A sibling on the same URL shares the collection's names.
                  (viaSite ||
                      _sameTitle(
                        stripSeasonMarkers(a.displayTitle),
                        stripSeasonMarkers(g),
                      )),
            );
      }).toList();
      if (candidates.length == 1) group = candidates.single;
    }
    final scoped = catalog.pages
        .where((p) => group != null && p.group == group)
        .toList();
    var first = manual?.first;
    if (first == null && catalog.complete && group != null) {
      final raw = catalog.indexEpisodes;
      if (raw != null &&
          _sameTitle(catalog.indexTitle ?? '', group) &&
          groups.length == 1) {
        first = _rangeFirst(raw);
      }
      if (first == null && scoped.where((p) => p.number == 1).length == 1) {
        first = 1;
      }
    }
    final links = <int, AnimeEpisodePage>{};
    var ambiguous = group == null || first == null;
    if (first != null && group != null) {
      final numbered = <int, List<AnimeEpisodePage>>{};
      for (final p in scoped) {
        final n = p.number;
        if (n != null &&
            n >= first &&
            (manual?.last == null || n <= manual!.last!)) {
          numbered.putIfAbsent(n, () => []).add(p);
        }
      }
      for (final e in numbered.entries) {
        final local = anime.startEpisode + e.key - first;
        if (anime.endEpisode != null && local > anime.endEpisode!) continue;
        if (e.value.length == 1) {
          links[local] = e.value.single;
        } else {
          ambiguous = true;
        }
      }
    }
    for (final e in manual?.overrides.entries ?? <MapEntry<int, String>>[]) {
      links.remove(e.key);
      if (e.key < anime.startEpisode ||
          (anime.endEpisode != null && e.key > anime.endEpisode!)) {
        continue;
      }
      final page = catalog.pages.where((p) => p.url == e.value).firstOrNull;
      if (page != null) links[e.key] = page;
    }
    return AnimeEpisodeResolution(
      links,
      needsConfirmation: ambiguous,
      group: group,
      first: first,
    );
  }
}
