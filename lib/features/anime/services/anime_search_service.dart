import 'package:myapps_resources/myapps_resources.dart';
import '../../../shared/utils/chinese_convert.dart';
import '../models/anime.dart';
export 'package:myapps_resources/myapps_resources.dart'
    show
        AnimeSearchResult,
        AnimeSearchSource,
        AnimeSearchProgress,
        MergedAnimeCandidate;

class AnimeSearchService {
  static const userAgent = 'MyAnime/2.1.10 (anime tracker)';
  static final client = MetadataClient(
    userAgent: userAgent,
    toSimplified: ChineseConvert.toSimplified,
    toTraditional: ChineseConvert.toTraditional,
  );

  /// Purpose: Supply source order to UI consumers.
  /// Inputs: None.
  /// Returns: Registered database names.
  /// Side effects: None.
  /// Notes: Excludes disabled adapters.
  static List<String> get sources =>
      client.adapters.map((a) => a.name).toList();

  /// Purpose: Install offline transport substitutes for aggregation tests.
  /// Inputs: Lookup overrides keyed by source.
  /// Returns: None.
  /// Side effects: Updates the client test seam.
  /// Notes: Clear after tests.
  static set debugSourceOverrides(
    Map<String, Future<List<AnimeSearchResult>> Function(String)>? value,
  ) => client.debugSourceOverrides = value;
  static final searchAll = client.searchAll;
  static final mergeResults = client.mergeResults;
  static final refreshAll = client.refreshAll;
  static final queryVariants = client.queryVariants;
  static final relevance = client.relevance;
  static final fetchByUrl = client.fetchByUrl;
  static final foldTitle = client.foldTitle;
  static final mapAniListMedia = client.mapAniListMedia;
  static final mapAniListRelations = client.mapAniListRelations;
  static final mapBangumiRelations = client.mapBangumiRelations;
  static final mapBangumiSubject = client.mapBangumiSubject;
  static final mapJikanAnime = client.mapJikanAnime;
  static final mapJikanRelations = client.mapJikanRelations;
  static final orderedSimilarity = client.orderedSimilarity;
  static final parseAcgsecretsPage = client.parseAcgsecretsPage;
  static final parseBangumiWeekday = client.parseBangumiWeekday;
  static final parseDayOfWeek = client.parseDayOfWeek;
  static final parseJikanDuration = client.parseJikanDuration;
  static final similarityRaw = client.similarityRaw;
  static final acgsecretsSeasons = client.acgsecretsSeasons;
  static final bestSimilarity = client.bestSimilarity;
  static final decodeHtmlEntities = client.decodeHtmlEntities;

  /// Purpose: Convert a search result into the persisted external-metadata record.
  /// Inputs: `result`; `fetchedAt` — override for the timestamp, for tests.
  /// Returns: `AnimeExternalMeta`.
  /// Side effects: None.
  /// Notes: The source's own score becomes an `AnimeExternalRating` entry that
  /// remembers `sourceUrl`, which is what a later refresh re-queries. The
  /// user's personal `AnimeRating` is never involved.
  static AnimeExternalMeta toExternalMeta(
    AnimeSearchResult result, {
    DateTime? fetchedAt,
  }) {
    final now = (fetchedAt ?? DateTime.now()).toUtc();
    final hasScore =
        result.score != null ||
        result.scoreVotes != null ||
        result.scoreRank != null;
    return AnimeExternalMeta(
      synonyms: result.synonyms,
      titleRomaji: result.titleRomaji,
      titleEn: result.titleEn,
      format: result.format,
      status: result.status,
      durationMinutes: result.durationMinutes,
      genres: result.genres,
      studios: result.studios,
      endDate: result.endDate,
      ratings: hasScore
          ? [
              AnimeExternalRating(
                source: result.source,
                sourceUrl: result.sourceUrl,
                score: result.score,
                scoreMax: result.scoreMax,
                votes: result.scoreVotes,
                rank: result.scoreRank,
                fetchedAt: now,
              ),
            ]
          : const [],
      relations: result.relations,
      refreshedAt: now,
    );
  }
}
