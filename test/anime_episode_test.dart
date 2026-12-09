import 'package:flutter_test/flutter_test.dart';
import 'package:my_anime/features/anime/models/anime.dart';
import 'package:my_anime/features/anime/models/anime_episode.dart';
import 'package:my_anime/features/anime/services/anime_episode_service.dart';
import 'package:my_anime/features/anime/services/anime_search_service.dart';
import 'package:my_anime/shared/services/file_open_service.dart';

const source = 'https://example.com/series/7';

/// Purpose: Build public page fixtures with arbitrary numbering and season groups.
/// Inputs: Site label, title group and optional unique id.
/// Returns: Episode page.
/// Side effects: None.
/// Notes: No live URLs or tokens are requested by these tests.
AnimeEpisodePage page(
  String number, {
  String group = 'Example 第二季',
  String? id,
}) => AnimeEpisodePage(
  url: 'https://example.com/ep/${id ?? number}',
  title: '$group [$number]',
  label: number,
  group: group,
);

/// Purpose: Build a season with cached directory evidence.
/// Inputs: Pages, completeness and optional trusted index range.
/// Returns: Anime fixture.
/// Side effects: None.
/// Notes: Uses a sequel so unmarked titles cannot accidentally pass as season evidence.
Anime record(
  List<AnimeEpisodePage> pages, {
  bool complete = true,
  String? range,
  int start = 1,
  AnimeEpisodeMapping? mapping,
}) => Anime(
  id: 'season',
  title: 'Example 第二季',
  season: 'Season 2',
  startEpisode: start,
  endEpisode: start + 11,
  watchUrl: source,
  episodeMapping: mapping,
  externalMeta: AnimeExternalMeta(
    episodeCatalog: AnimeEpisodeCatalog(
      sourceUrl: source,
      categoryUrl: source,
      title: 'Example 第二季',
      catId: 7,
      indexTitle: 'Example 第二季',
      indexEpisodes: range,
      complete: complete,
      checkedAt: DateTime.utc(2026),
      pages: pages,
    ),
  ),
  createdAt: DateTime.utc(2025),
  modifiedAt: DateTime.utc(2025),
);

/// Purpose: Exercise season boundaries, gap preservation, title folding and unknown-JSON preservation.
/// Inputs: None.
/// Returns: None.
/// Side effects: None.
/// Notes: Tests observable mappings and serialization rather than network code.
void main() {
  test(
    'sync keeps future nested fields without restoring removed manual overrides',
    () {
      final older = record([
        page('1'),
      ], mapping: const AnimeEpisodeMapping(sourceUrl: source));
      final json = older.toJson();
      (json['episodeMapping'] as Map)['futureSetting'] = true;
      (json['episodeMapping']['overrides'] as Map)['3'] =
          'https://example.com/ep/old';
      (json['externalMeta']['episodeCatalog'] as Map)['futureDirectory'] =
          'keep';
      (json['externalMeta']['episodeCatalog']['pages'][0]
              as Map)['futurePage'] =
          'keep';
      final merged = older.withPreservedUnknownJson([
        Anime.fromJson(json),
      ]).toJson();
      expect(merged['episodeMapping']['futureSetting'], true);
      expect(merged['episodeMapping']['overrides'], isEmpty);
      expect(
        merged['externalMeta']['episodeCatalog']['futureDirectory'],
        'keep',
      );
      expect(
        merged['externalMeta']['episodeCatalog']['pages'][0]['futurePage'],
        'keep',
      );
    },
  );

  test(
    'unrecognized optional field formats round trip without breaking legacy records',
    () {
      final json = record([page('1')]).toJson();
      json['episodeMapping'] = 'future-version-format';
      json['externalMeta']['episodeCatalog'] = ['future-version-format'];
      expect(Anime.fromJson(json).toJson(), json);
    },
  );

  test(
    'confirmed arbitrary start maps without assuming a twelve-episode prequel',
    () {
      final anime = record([page('27'), page('29')], range: '27-38', start: 5);
      final result = AnimeEpisodeService.resolve(anime);
      expect(result.links[5]?.number, 27);
      expect(result.links.containsKey(6), false);
      expect(result.links[7]?.number, 29);
    },
  );

  test(
    'smallest observed sequel number cannot establish its first episode',
    () {
      final result = AnimeEpisodeService.resolve(
        record([page('15'), page('24')]),
      );
      expect(result.needsConfirmation, true);
      expect(result.links, isEmpty);
    },
  );

  test('a confirmed range preserves missing first episodes', () {
    final result = AnimeEpisodeService.resolve(
      record([page('15'), page('24')], range: '13-24'),
    );
    expect(result.links.keys, [3, 12]);
    expect(result.links[1], isNull);
  });

  test('partial pagination cannot establish even an apparent episode one', () {
    final result = AnimeEpisodeService.resolve(
      record([page('1')], complete: false, range: '1-12'),
    );
    expect(result.links, isEmpty);
    expect(result.needsConfirmation, true);
  });

  test(
    'mixed season collection chooses explicit current season with reset numbering',
    () {
      final result = AnimeEpisodeService.resolve(
        record([
          page('1', group: 'Example 第一季', id: 'old'),
          page('1'),
          page('2'),
        ]),
      );
      expect(result.links[1]?.group, 'Example 第二季');
      expect(result.links[2]?.number, 2);
    },
  );

  test(
    'mixed continuous numbering requires current-season start confirmation',
    () {
      final anime = record([
        page('1', group: 'Example 第一季'),
        page('13'),
        page('15'),
      ], range: '1-24');
      expect(AnimeEpisodeService.resolve(anime).links, isEmpty);
      final mapped = AnimeEpisodeService.resolve(
        anime,
        choices: const AnimeEpisodeMapping(
          sourceUrl: source,
          group: 'Example 第二季',
          first: 13,
          last: 24,
        ),
      );
      expect(mapped.links.keys, [1, 3]);
    },
  );

  test(
    'duplicate numbers and specials never silently substitute for regular episodes',
    () {
      final anime = record([
        page('1'),
        page('2'),
        page('2', id: 'duplicate'),
        page('2.5'),
        page('OVA'),
      ]);
      final result = AnimeEpisodeService.resolve(anime);
      expect(result.links.keys, [1]);
      expect(result.needsConfirmation, true);
      final corrected = AnimeEpisodeService.resolve(
        anime,
        choices: const AnimeEpisodeMapping(
          sourceUrl: source,
          overrides: {
            2: 'https://example.com/ep/duplicate',
            3: 'https://example.com/ep/OVA',
          },
        ),
      );
      expect(corrected.links[2]?.url, 'https://example.com/ep/duplicate');
      expect(corrected.links[3]?.label, 'OVA');
    },
  );

  test('new source invalidates directory and manual choices', () {
    final anime = record(
      [page('1')],
      mapping: const AnimeEpisodeMapping(
        sourceUrl: source,
        first: 1,
        overrides: {1: 'https://example.com/ep/1'},
      ),
    );
    expect(
      AnimeEpisodeService.resolve(
        anime.copyWith(watchUrl: 'https://example.com/series/8'),
      ).links,
      isEmpty,
    );
  });

  test('title/season disagreement cannot be overridden by counts or dates', () {
    final anime = record([
      page('1', group: 'Example 第三季'),
    ]).copyWith(firstAirDate: DateTime(2026, 1));
    expect(AnimeEpisodeService.resolve(anime).links, isEmpty);
  });

  test('new metadata and corrections round trip and survive share import', () {
    final anime = record(
      [page('13')],
      range: '13-24',
      mapping: const AnimeEpisodeMapping(
        sourceUrl: source,
        first: 13,
        extraJson: {'futureMapping': true},
      ),
    );
    final json = anime.toJson();
    (json['externalMeta']['episodeCatalog'] as Map)['futureCatalog'] = {
      'enabled': true,
    };
    final copy = Anime.fromJson(json);
    expect(copy.toJson(), json);
    expect(copy.copyWith(title: 'Edited').episodeMapping?.first, 13);
    expect(
      FileOpenService.importedCopy(
        copy,
        id: 'import',
        now: DateTime.utc(2026),
      ).episodeMapping?.first,
      13,
    );
    expect(
      copy
          .copyWith(clearEpisodeMapping: true)
          .toJson()
          .containsKey('episodeMapping'),
      false,
    );
  });

  test('foldTitle normalizes width, case, punctuation and script', () {
    expect(
      AnimeSearchService.foldTitle('【孤獨搖滾！】'),
      AnimeSearchService.foldTitle('孤独摇滚'),
    );
    expect(
      AnimeSearchService.foldTitle('ＳＰＹ×ＦＡＭＩＬＹ'),
      AnimeSearchService.foldTitle('spy family'),
    );
    expect(
      AnimeSearchService.foldTitle('鬼滅の刃'),
      contains('鬼灭'),
    );
  });

  test('legacy externalMeta.watchProgress round-trips via extraJson', () {
    final json = record([page('1')]).toJson();
    (json['externalMeta'] as Map)['watchProgress'] = {
      'sourceUrl': source,
      'latestEpisode': 9,
      'ongoing': true,
      'checkedAt': '2026-09-01T12:00:00.000Z',
    };
    final roundTripped = Anime.fromJson(json).toJson();
    expect(
      (roundTripped['externalMeta'] as Map)['watchProgress'],
      (json['externalMeta'] as Map)['watchProgress'],
    );
  });

  /// Purpose: Build a record whose local title differs from the site name.
  /// Inputs: Local title and season, the collection's site name, pages,
  /// optional index range, id and extra library records.
  /// Returns: Anime fixture.
  /// Side effects: None.
  /// Notes: Exercises cross-translation and English-prefix matching.
  Anime named(
    String title,
    String season,
    String siteName,
    List<AnimeEpisodePage> pages, {
    String? range,
    String id = 'local',
  }) => Anime(
    id: id,
    title: title,
    season: season,
    startEpisode: 1,
    endEpisode: 12,
    watchUrl: source,
    externalMeta: AnimeExternalMeta(
      episodeCatalog: AnimeEpisodeCatalog(
        sourceUrl: source,
        categoryUrl: source,
        title: siteName,
        catId: 7,
        indexTitle: siteName,
        indexEpisodes: range,
        complete: true,
        checkedAt: DateTime.utc(2026),
        pages: pages,
      ),
    ),
    createdAt: DateTime.utc(2025),
    modifiedAt: DateTime.utc(2025),
  );

  test('the collection\'s site name maps a differently translated title', () {
    const name = '與妳相戀到生命盡頭';
    final result = AnimeEpisodeService.resolve(
      named('还要与你相恋到生命尽头', 'Season 1', name, [
        page('01', group: name),
        page('02', group: name),
      ], range: '連載中(02)'),
    );
    expect(result.needsConfirmation, false);
    expect(result.group, name);
    expect(result.links[1]?.number, 1);
    expect(result.links[2]?.number, 2);
  });

  test('a prefixed site name maps when the season numbers agree', () {
    const name = 'GRAND BLUE 碧藍之海 第三季';
    final pages = [page('01', group: name), page('12', group: name)];
    final result = AnimeEpisodeService.resolve(
      named('碧蓝之海 第三季', 'Season 3', name, pages, range: '1-12'),
    );
    expect(result.first, 1);
    expect(result.links.keys, [1, 12]);
    // The same collection cannot stand in for a different season.
    expect(
      AnimeEpisodeService.resolve(
        named('碧蓝之海 第二季', 'Season 2', name, pages, range: '1-12'),
      ).links,
      isEmpty,
    );
  });

  test('an unmarked site name cannot map a sequel', () {
    const name = '與妳相戀到生命盡頭';
    final result = AnimeEpisodeService.resolve(
      named('还要与你相恋到生命尽头 第二季', 'Season 2', name, [page('01', group: name)]),
    );
    expect(result.links, isEmpty);
    expect(result.needsConfirmation, true);
  });

  test('a sibling on the same collection keeps an unmarked name ambiguous', () {
    const name = '與妳相戀到生命盡頭';
    final pages = [page('01', group: name), page('13', group: name)];
    final first = named('还要与你相恋到生命尽头', 'Season 1', name, pages);
    final second = named(
      '还要与你相恋到生命尽头 第二季',
      'Season 2',
      name,
      pages,
      id: 'sequel',
    );
    final result = AnimeEpisodeService.resolve(first, library: [first, second]);
    expect(result.links, isEmpty);
    expect(result.needsConfirmation, true);
  });
}
