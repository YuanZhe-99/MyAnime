import 'dart:convert';
import 'dart:io';
import 'package:my_anime/app/data_modules.dart';
import 'package:my_anime/shared/services/backup_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_anime/app/flavor.dart';
import 'package:my_anime/features/anime/models/anime.dart';
import 'package:my_anime/features/anime/models/anime_episode.dart';
import 'package:my_anime/features/anime/services/anime_episode_service.dart';
import 'package:my_anime/features/anime/services/anime_search_service.dart';
import 'package:my_anime/features/anime/services/anime_storage.dart';
import 'package:my_anime/features/anime/services/resource_refresh.dart';
import 'package:my_anime/features/anime/views/anime_match_page.dart';
import 'package:my_anime/features/anime/views/episode_offset_aligner.dart';
import 'package:my_anime/features/anime/views/resource_picker.dart';
import 'package:my_anime/features/downloads/services/download_capability.dart';
import 'package:my_anime/l10n/app_localizations.dart';
import 'package:my_anime/shared/services/sync_merge.dart';
import 'package:myapps_resources/myapps_resources.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Other implements ResourceAdapter {
  bool closed = false;
  bool offline = false;
  final requests = <String>[];
  @override
  void close() {
    closed = true;
  }

  @override
  String? identify(Iterable<String> links) => 'other:opaque';
  @override
  Future<List<Subject>> match(Iterable<String> names, DateTime? air) async =>
      throw StateError('Unexpected lookup');
  @override
  Future<List<ResourceMatch>> search(String query) async => [
    (
      binding: query,
      name: query,
      date: '2026-12-13',
      count: 1,
      sample: 'Other [01]',
      isKeyword: true,
    ),
  ];
  @override
  Uri? pageLink(Release row) => Uri.https('example.org', '/item');
  @override
  ResourceTarget? downloadTarget(Release row) {
    final uri = row.magnetUri;
    return uri == null ? null : (kind: ResourceTargetKind.magnet, uri: uri);
  }

  @override
  Future<ResourcePage> fetch(String binding, String? cursor) async {
    requests.add('$binding/$cursor');
    if (offline) throw const FormatException('offline');
    return (
      items: [
        Release.normalized(
          title: 'Other [01]',
          provider: 'alt',
          providerId: 'slug',
        ),
      ],
      next: null,
    );
  }
}

/// Purpose: Verify cache projection, flavor gates and sync conflicts.
/// Inputs: Synthetic anime and cached resources.
/// Returns: None.
/// Side effects: Pumps an isolated picker.
/// Notes: Run in both full and store modes.
void main() {
  late Directory testDocsRoot;
  late PathProviderPlatform originalPathProvider;

  setUpAll(() async {
    testDocsRoot = await Directory.systemTemp.createTemp('garden_test_docs_');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _TestPathProvider(testDocsRoot.path);
  });

  tearDownAll(() async {
    await AnimeStorage.flushPendingWrites();
    PathProviderPlatform.instance = originalPathProvider;
    if (testDocsRoot.existsSync()) testDocsRoot.deleteSync(recursive: true);
  });

  final a = Anime.create(title: 'Example', endEpisode: 4);
  test(
    'cache-only refresh neither revives a deletion nor overwrites a new binding',
    () {
      const key = 'resource:animeGarden';
      final before = a.copyWith(modifiedAt: DateTime.utc(2025));
      final patch = ResourceRefresh.patch(before, key, {}, {
        'cache': {'query': '12'},
      })!;
      expect(patch.modifiedAt, before.modifiedAt);
      final edit = ResourceRefresh.patch(before, key, {}, {'binding': '43'})!;
      expect(edit.modifiedAt.isAfter(before.modifiedAt), isTrue);
      expect(
        ResourceRefresh.patch(edit, key, {}, {
          'cache': {'query': '12'},
        }),
        isNull,
      );
      String encode(Anime record) =>
          jsonEncode(AnimeData(animes: [record]).toJson());
      final result = mergeAnimeData(
        encode(patch),
        '{"animes":[]}',
        encode(before),
      );
      expect(result.hasConflicts, isFalse);
      expect(result.merged, isEmpty);
    },
  );
  testWidgets(
    'expired cache survives offline refresh and explicit binding wins',
    (tester) async {
      final other = _Other()..offline = true;
      final anime = a.withExtraJson({
        'resource:other': {
          'binding': 'manual',
          'cache': {
            'query': 'manual',
            'at': '2020-01-01T00:00:00Z',
            'next': null,
            'items': [
              {'title': 'Cached [01]'},
            ],
          },
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ResourcePicker(
            anime: anime,
            sources: {'other': (name: 'Other', create: () => other)},
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (AppFlavor.isStore) {
        expect(other.requests, isEmpty);
        return;
      }
      expect(other.requests, ['manual/null']);
      expect(find.textContaining('Cached [01]'), findsOneWidget);
      expect(find.text('Cached results have expired'), findsOneWidget);
    },
  );
  final cached = a.withExtraJson({
    'resource:animeGarden': {
      'binding': '12',
      'cache': {
        'query': '12',
        'at': DateTime.now().toUtc().toIso8601String(),
        'next': null,
        'items': [
          for (final name in ['One [01]', 'Two [01]', 'Four [04]'])
            {'title': name},
          {'title': 'Duplicate [01]', 'hash': 'a' * 40},
          {'title': 'Mirror [01]', 'hash': 'a' * 40},
        ],
      },
    },
  });
  test('backup restores source cache and binding together', () async {
    final directory = await Directory.systemTemp.createTemp('resource_backup_');
    BackupService.appDirProvider = () async => directory;
    addTearDown(() async {
      BackupService.appDirProvider = null;
      await directory.delete(recursive: true);
    });
    final file = File('${directory.path}/$animeDataFileName');
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(
      encoder.convert(AnimeData(animes: [cached]).toJson()),
    );
    final backup = await BackupService.createBackup();
    await file.writeAsString(encoder.convert(AnimeData(animes: [a]).toJson()));
    await BackupService.restoreBackup(backup!);
    final restored = AnimeData.fromJson(jsonDecode(await file.readAsString()));
    expect(restored.animes.single.extraJson, cached.extraJson);
  });
  testWidgets('folding preserves episode and filter across independent panes', (
    tester,
  ) async {
    if (AppFlavor.isStore) return;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(933, 704);
    await tester.pumpWidget(MaterialApp(home: ResourcePicker(anime: cached)));
    expect(find.byKey(const ValueKey('resourceEpisodes')), findsOneWidget);
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('-').last);
    await tester.pumpAndSettle();
    for (final size in [
      const Size(704, 933),
      const Size(360, 800),
      const Size(800, 360),
      const Size(600, 700),
      const Size(900, 700),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('resourceEpisodes')),
        size.width == 600 || size.width == 900 ? findsOneWidget : findsNothing,
        reason: '$size',
      );
      expect(find.text('Four [04]'), findsOneWidget);
      expect(find.text('Team'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('cache, deduplication, missing episode and flavor gate', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ResourcePicker(anime: Anime.fromJson(cached.toJson()))),
    );
    if (AppFlavor.isStore) {
      expect(find.text('Anime Garden'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      return;
    }
    expect(find.text('3 sources'), findsOneWidget);
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.text('0 sources'), findsOneWidget);
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    expect(find.text('Four [04]'), findsOneWidget);
  });
  testWidgets(
    'independent adapter restores opaque cursor and closes on switch',
    (tester) async {
      final other = _Other();
      final record = cached.withExtraJson({
        ...cached.extraJson,
        'resource:other': {
          'cache': {
            'query': 'other:opaque',
            'at': DateTime.now().toUtc().toIso8601String(),
            'next': 'token:xyz',
            'items': [],
          },
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ResourcePicker(
            anime: record,
            sources: {
              ...resourceSources,
              'other': (name: 'Other', create: () => other),
            },
          ),
        ),
      );
      if (AppFlavor.isStore) {
        expect(find.byType(DropdownButton<String>), findsNothing);
        return;
      }
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other').last);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Load more'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await AnimeStorage.flushPendingWrites();
      });
      await tester.pumpAndSettle();
      expect(other.requests, ['other:opaque/token:xyz']);
      expect(find.textContaining('Other [01]'), findsOneWidget);
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anime Garden').last);
      await tester.pumpAndSettle();
      expect(other.closed, isTrue);
      expect(find.text('3 sources'), findsOneWidget);
    },
  );
  test(
    'old records receive cached bindings while competing edits conflict',
    () {
      String encode(Anime item) =>
          jsonEncode(AnimeData(animes: [item]).toJson());
      final old = encode(a);
      final remote = encode(cached.copyWith(modifiedAt: DateTime.utc(2030)));
      expect(
        mergeAnimeData(old, remote, old).merged.single.extraJson,
        cached.extraJson,
      );
      final other = encode(
        a
            .withExtraJson({
              'resource:animeGarden': {'binding': '99'},
            })
            .copyWith(modifiedAt: DateTime.utc(2031)),
      );
      expect(mergeAnimeData(other, remote, old).hasConflicts, isTrue);
    },
  );
  test(
    'watchPage ignores retired anime1 hosts and editWatchPage clears URLs cleanly',
    () {
      expect(
        AnimeEpisodeService.watchPage('https://anime1.me/cat/123'),
        isNull,
      );
      expect(AnimeEpisodeService.watchPage('https://v.anime1.me/x'), isNull);
      expect(AnimeEpisodeService.watchPage('https://anime1.me./cat/1'), isNull);
      expect(
        AnimeEpisodeService.watchPage('https://example.com/watch/1')?.host,
        'example.com',
      );
      expect(AnimeEpisodeService.watchPage('javascript:alert(1)'), isNull);

      final withOld =
          Anime.create(
            title: 'Example',
            watchUrl: 'https://anime1.me/cat/123',
            episodeMapping: const AnimeEpisodeMapping(
              sourceUrl: 'https://anime1.me/cat/123',
              first: 1,
            ),
          ).withExtraJson({
            'resource:animeGarden': {'binding': '665390'},
          });

      final cleared = AnimeEpisodeService.editWatchPage(withOld, '   ');
      expect(cleared.watchUrl, isNull);
      expect(cleared.episodeMapping, isNull);
      expect(cleared.extraJson['resource:animeGarden'], {'binding': '665390'});

      final unchanged = AnimeEpisodeService.editWatchPage(cleared, '');
      expect(identical(unchanged, cleared), isTrue);

      final replaced = AnimeEpisodeService.editWatchPage(
        withOld,
        'https://example.com/new',
      );
      expect(replaced.watchUrl, 'https://example.com/new');
      expect(replaced.episodeMapping, isNull);
    },
  );
  test(
    'multi-binding encoding preserves v2.0.0 compatibility, per-binding offsets and team resolution',
    () async {
      final fields = ResourceRefresh.bindingFields([
        (id: '665390', label: '冰之城墙 第二季', offset: 0),
        (id: '冰之城墙', label: '冰之城墙', offset: -14),
      ]);
      expect(fields['binding'], '665390');
      expect(fields['bindingLabel'], '冰之城墙 第二季');
      expect(fields['offset'], 0);
      expect((fields['bindings'] as List).length, 2);

      final adapter = _MultiAdapter();
      final record = Anime.create(
        title: '冰之城墙 第二季',
        season: 'Season 2',
        endEpisode: 12,
        firstAirDate: DateTime.utc(2026, 10, 1),
      );
      final parsed = ResourceRefresh.bindings(adapter, record, fields);
      expect(parsed.map((b) => b.id).toList(), ['665390', '冰之城墙']);
      expect(parsed.map((b) => b.offset).toList(), [0, -14]);
      expect(ResourceRefresh.cacheKey(parsed), startsWith('multi:'));

      final merged = await ResourceRefresh.fetchMerged(adapter, parsed);
      // Duplicate InfoHash across subject + keyword is deduplicated cleanly and tagged by binding.
      expect(merged.items.length, 3);
      final bindingOffsets = {for (final b in parsed) b.id: b.offset};
      final resolvedTeam = ResourceRefresh.resolveOffset(
        Release.normalized(
          title: '[XSub] Show [03]',
          provider: 'dmhy',
          providerId: '9',
          team: 'XSub',
          sourceBinding: '冰之城墙',
        ),
        bindingOffsets: bindingOffsets,
        teamOffsets: const {'XSub': 0},
        inferredTeamOffsets: const {},
        fallbackOffset: -14,
      );
      expect(resolvedTeam, 0);
      final resolvedBinding = ResourceRefresh.resolveOffset(
        Release.normalized(
          title: '[OtherSub] Show [25]',
          provider: 'dmhy',
          providerId: '10',
          team: 'OtherSub',
          sourceBinding: '冰之城墙',
        ),
        bindingOffsets: bindingOffsets,
        teamOffsets: const {'XSub': 0},
        inferredTeamOffsets: const {},
        fallbackOffset: 0,
      );
      expect(resolvedBinding, -14);
      expect(
        merged.items
            .map((r) => r.mapEpisodes(1, 12, offset: -14, season: 2))
            .toList(),
        [
          [11],
          [11],
          [10],
        ],
      );
      adapter.close();
    },
  );
  testWidgets('long episode lists collapse above 24 and expand on tap', (
    tester,
  ) async {
    if (AppFlavor.isStore) return;
    final longAnime = Anime.create(title: 'Long Runner', endEpisode: 60)
        .withExtraJson({
          'resource:animeGarden': {
            'binding': '77',
            'cache': {
              'query': '77',
              'at': DateTime.now().toUtc().toIso8601String(),
              'next': null,
              'items': [
                {'title': 'Long Runner [01]'},
                {'title': 'Long Runner [45]'},
              ],
            },
          },
        });
    await tester.pumpWidget(
      MaterialApp(home: ResourcePicker(anime: longAnime)),
    );
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('45'), findsNothing);
    expect(find.byKey(const ValueKey('toggleEpisodesExpand')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('toggleEpisodesExpand')));
    await tester.pumpAndSettle();
    expect(find.text('45'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Get/Real episode alignment slider shifts Real row live', (
    tester,
  ) async {
    var offset = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EpisodeOffsetAligner(
              startEpisode: 1,
              endEpisode: 12,
              offset: offset,
              season: 2,
              rawEpisodes: const {15, 16, 24, 25},
              hasSeasonRelative: true,
              matchedReleases: offset == -14 ? 4 : 0,
              totalReleases: 4,
              suggestedPrevOffset: -14,
              suggestedDetectedOffset: -14,
              minRawEpisode: 15,
              tr: (zh, en) => en,
              onOffsetChanged: (next) => setState(() => offset = next),
              onEditExact: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Get'), findsOneWidget);
    expect(find.text('Real'), findsOneWidget);
    // Tap shift-right 3 times: offset becomes -3 (Get 4 -> Real 1).
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('offsetStepRight')));
      await tester.pump();
    }
    expect(offset, -3);
    expect(find.text('Source #4 → Ep 1'), findsOneWidget);
    // Tap previous-season quick suggestion (-14).
    await tester.tap(find.textContaining('Continue prev: start #15 (-14)'));
    await tester.pump();
    expect(offset, -14);
    expect(find.text('4/4 matched'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'unified match page merges cross-source hits in full builds and hides online search in store builds',
    (tester) async {
      AnimeSearchService.debugSourceOverrides = {
        for (final s in AnimeSearchSource.all) s: (_) async => const [],
        AnimeSearchSource.bangumi: (_) async => [
          AnimeSearchResult(
            source: AnimeSearchSource.bangumi,
            title: '冰之城墙 第二季',
            titleJa: '氷の城壁 第2期',
            episodes: 0,
            firstAirDate: DateTime(2026, 10, 1),
            sourceUrl: 'https://bgm.tv/subject/665390',
          ),
        ],
        AnimeSearchSource.anilist: (_) async => [
          AnimeSearchResult(
            source: AnimeSearchSource.anilist,
            titleJa: '氷の城壁 第2期',
            titleRomaji: 'Koori no Jouheki 2nd Season',
            episodes: 12,
            firstAirDate: DateTime(2026, 10, 1),
            sourceUrl: 'https://anilist.co/anime/999',
          ),
        ],
      };
      addTearDown(() => AnimeSearchService.debugSourceOverrides = null);

      final adapter = _MultiAdapter();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: AnimeMatchPage(
            sources: {
              'animeGarden': (name: 'Anime Garden', create: () => adapter),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      if (AppFlavor.isStore) {
        expect(find.text('Add anime · Search'), findsNothing);
        return;
      }

      await tester.enterText(find.byType(TextField).first, '冰之城墙 第二季');
      await tester.tap(find.widgetWithText(FilledButton, 'Search'));
      await tester.pumpAndSettle();

      // Both Bangumi and AniList merged into one candidate.
      expect(find.text('2 sources'), findsOneWidget);
      await tester.tap(find.text('冰之城墙 第二季').last);
      await tester.pumpAndSettle();

      // Entered Step 2 with merged episodes and provider discovery.
      expect(find.text('Create & match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'unified match page opens Step 2 directly when handed pre-fetched merged candidates',
    (tester) async {
      if (AppFlavor.isStore) return;
      final merged = MergedAnimeCandidate([
        AnimeSearchResult(
          source: AnimeSearchSource.bangumi,
          title: '冰之城墙 第二季',
          titleJa: '氷の城壁 第2期',
          episodes: 0,
          sourceUrl: 'https://bgm.tv/subject/665390',
        ),
        AnimeSearchResult(
          source: AnimeSearchSource.anilist,
          title: 'The Ramparts of Ice Season 2',
          titleJa: '氷の城壁 第2期',
          episodes: 12,
          sourceUrl: 'https://anilist.co/anime/999',
        ),
      ]);
      final adapter = _MultiAdapter();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: AnimeMatchPage(
            initialStep: AnimeMatchStep.configure,
            initialCandidate: merged,
            sources: {
              'animeGarden': (name: 'Anime Garden', create: () => adapter),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Landed directly on Step 2 with both sources visible and zero search step.
      expect(find.text('Create & match'), findsOneWidget);
      expect(find.text('冰之城墙 第二季'), findsWidgets);
      expect(find.text('The Ramparts of Ice Season 2'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('matchMetadataPane')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.text('12 eps (AniList)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'ResourcePicker recognizes Chinese-bracket fansub groups and keeps compatible filters across episode switches',
    (tester) async {
      if (AppFlavor.isStore) return;
      final anime = Anime.create(title: '学生会也有洞！', endEpisode: 5).withExtraJson(
        {
          'resource:animeGarden': {
            'binding': '88',
            'cache': {
              'query': '88',
              'at': DateTime.now().toUtc().toIso8601String(),
              'next': null,
              'items': [
                // Episode 1: TSDM (HEVC + AVC) and 喵萌奶茶屋 (HEVC), using Chinese brackets & legacy cached team '-'.
                {
                  'title': '【TSDM字幕组】[学生会也有洞！][01][1080P][HEVC][简日双语]',
                  'team': '-',
                },
                {
                  'title': '【TSDM字幕组】[学生会也有洞！][01][1080P][AVC][简日双语]',
                  'team': '-',
                },
                {
                  'title': '［喵萌奶茶屋］[学生会也有洞！][01][1080P][HEVC][简日双语]',
                  'team': '-',
                },
                // Episode 2: TSDM still has HEVC -> all active filters survive!
                {
                  'title': '【TSDM字幕组】[学生会也有洞！][02][1080P][HEVC][简日双语]',
                  'team': '-',
                },
                {
                  'title': '［喵萌奶茶屋］[学生会也有洞！][02][1080P][HEVC][简日双语]',
                  'team': '-',
                },
                // Episode 3: TSDM only has AVC, while 喵萌奶茶屋 has HEVC -> only Codec filter clears!
                {
                  'title': '【TSDM字幕组】[学生会也有洞！][03][1080P][AVC][简日双语]',
                  'team': '-',
                },
                {
                  'title': '［喵萌奶茶屋］[学生会也有洞！][03][1080P][HEVC][简日双语]',
                  'team': '-',
                },
                // Episode 4: has zero releases (unaired) -> filters preserved until returning to an aired ep.
              ],
            },
          },
        },
      );

      await tester.pumpWidget(MaterialApp(home: ResourcePicker(anime: anime)));
      await tester.pumpAndSettle();

      // Chinese brackets are parsed as real fansub teams (not '-').
      expect(find.text('3 sources'), findsOneWidget);
      expect(find.text('TSDM字幕组'), findsNWidgets(2));
      expect(find.text('喵萌奶茶屋'), findsOneWidget);

      // Select Team = TSDM字幕组 and Codec = HEVC on Episode 1.
      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TSDM字幕组').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Codec'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HEVC').last);
      await tester.pumpAndSettle();

      expect(find.text('1 source'), findsOneWidget);
      expect(
        find.text('【TSDM字幕组】[学生会也有洞！][01][1080P][HEVC][简日双语]'),
        findsOneWidget,
      );

      // Switch to Episode 2: both Team=TSDM字幕组 and Codec=HEVC match, so BOTH remain active!
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(find.text('1 source'), findsOneWidget);
      expect(
        find.text('【TSDM字幕组】[学生会也有洞！][02][1080P][HEVC][简日双语]'),
        findsOneWidget,
      );
      expect(find.text('Team'), findsNothing);
      expect(find.text('Codec'), findsNothing);

      // Switch to Episode 3: TSDM has AVC only, so ONLY Codec clears while Team=TSDM字幕组 remains active!
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      expect(find.text('1 source'), findsOneWidget);
      expect(
        find.text('【TSDM字幕组】[学生会也有洞！][03][1080P][AVC][简日双语]'),
        findsOneWidget,
      );
      expect(find.text('Team'), findsNothing);
      expect(find.text('Codec'), findsOneWidget);

      // Switch to Episode 4 (no sources at all): Team=TSDM字幕组 stays selected and shows no-sources message.
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(find.text('0 sources'), findsOneWidget);
      expect(find.text('No sources found for this episode'), findsOneWidget);
      expect(find.text('Team'), findsNothing);

      // Switching back to Episode 1 still applies retained Team=TSDM字幕组 filter (2 TSDM releases, not 喵萌).
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      expect(find.text('2 sources'), findsOneWidget);
      expect(
        find.text('［喵萌奶茶屋］[学生会也有洞！][01][1080P][HEVC][简日双语]'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Load more persists all paginated pages (>100 items) into cache and survives exit/re-enter & stale refresh',
    (tester) async {
      if (AppFlavor.isStore) return;
      late Directory tempDir;
      late PathProviderPlatform prevPathProvider;
      late Anime storedAnime;
      DownloadCapability.debugSupportedOverride = false;

      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('resource_more_cache_');
        prevPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = _TestPathProvider(tempDir.path);
        storedAnime = Anime.create(title: 'Paginated Show', endEpisode: 12)
            .withExtraJson({
              'resource:paged': {'binding': '555'},
            });
        await AnimeStorage.save(AnimeData(animes: [storedAnime]));
      });
      addTearDown(() async {
        DownloadCapability.debugSupportedOverride = null;
        await tester.runAsync(() async {
          await AnimeStorage.flushPendingWrites();
          PathProviderPlatform.instance = prevPathProvider;
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
      });

      final adapter1 = _PagedAdapter();
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: ResourcePicker(
              anime: storedAnime,
              episode: 1,
              sources: {'paged': (name: 'Paged', create: () => adapter1)},
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await AnimeStorage.flushPendingWrites();
      });
      await tester.pumpAndSettle();

      // Page 1 has 100 releases (99 for Ep 2 + 1 for Ep 1), so Ep 1 initially shows 1 source.
      expect(adapter1.requests, ['555/null']);
      expect(find.text('1 source'), findsOneWidget);
      expect(find.text('Load more'), findsOneWidget);

      // Tap Load more: Page 2 adds 29 more releases for Ep 1 (total 129 items cached, 30 for Ep 1).
      await tester.runAsync(() async {
        await tester.tap(find.text('Load more'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await AnimeStorage.flushPendingWrites();
      });
      await tester.pumpAndSettle();

      expect(adapter1.requests, ['555/null', '555/2']);
      expect(find.text('30 sources'), findsOneWidget);
      expect(find.text('Load more'), findsNothing);

      // Exit ResourcePicker completely and reload Anime from disk as re-entering Watch does.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
      late Anime reloaded;
      await tester.runAsync(() async {
        await AnimeStorage.flushPendingWrites();
        reloaded = (await AnimeStorage.load()).animes.single;
      });
      final savedCache =
          (reloaded.extraJson['resource:paged'] as Map)['cache'] as Map;
      expect((savedCache['items'] as List).length, 129);
      expect(savedCache['next'], isNull);

      // Re-open ResourcePicker with a brand-new adapter: restores all 30 Ep 1 sources with ZERO network calls!
      final adapter2 = _PagedAdapter();
      await tester.pumpWidget(
        MaterialApp(
          home: ResourcePicker(
            anime: reloaded,
            episode: 1,
            sources: {'paged': (name: 'Paged', create: () => adapter2)},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(adapter2.requests, isEmpty);
      expect(find.text('30 sources'), findsOneWidget);

      // Verify refreshing a stale cache merges Page 1 on top of Page 2 without dropping those 29 older releases!
      final existingRows = ResourceRefresh.cachedReleases(savedCache);
      final staleMerged = ResourceRefresh.mergeWithExistingCache(
        (
          items: [
            Release.normalized(
              title: '[NewSub] Paginated Show [02] Brand New',
              provider: 'dmhy',
              providerId: 'new-ep2',
              infoHash: '9' * 40,
            ),
            ...existingRows.take(50),
          ],
          next: '2',
        ),
        existingRows,
        null,
      );
      expect(staleMerged.items.length, 130);
      expect(staleMerged.next, isNull);
    },
  );
  test('ResourceRefresh.patch permits newer cache timestamp and rejects older or binding conflicts', () {
    const key = 'resource:animeGarden';
    final olderCache = {
      'query': '12',
      'at': '2026-01-01T00:00:00.000Z',
      'items': <Object>[],
      'next': '2',
    };
    final newerCache = {
      'query': '12',
      'at': '2026-01-01T00:05:00.000Z',
      'items': [
        {'title': 'Show [01]'},
      ],
      'next': null,
    };
    final diskWithNewer = a.withExtraJson({
      key: {'binding': '12', 'cache': newerCache},
    });
    final diskWithOlder = a.withExtraJson({
      key: {'binding': '12', 'cache': olderCache},
    });
    // Newer cache succeeds even if original snapshot had an older cache.
    final ok = ResourceRefresh.patch(
      diskWithOlder,
      key,
      {'binding': '12'},
      {'cache': newerCache},
    );
    expect(ok, isNotNull);
    // Older cache is rejected when disk already has a newer cache.
    final rejected = ResourceRefresh.patch(
      diskWithNewer,
      key,
      {'binding': '12'},
      {'cache': olderCache},
    );
    expect(rejected, isNull);
  });
}

class _TestPathProvider extends PathProviderPlatform {
  final String dir;
  _TestPathProvider(this.dir);

  @override
  Future<String?> getApplicationDocumentsPath() async => dir;

  @override
  Future<String?> getApplicationSupportPath() async => dir;

  @override
  Future<String?> getTemporaryPath() async => dir;
}

class _PagedAdapter implements ResourceAdapter {
  final requests = <String>[];

  @override
  void close() {}

  @override
  String? identify(Iterable<String> links) => null;

  @override
  Future<List<Subject>> match(Iterable<String> names, DateTime? air) async =>
      const [];

  @override
  Future<List<ResourceMatch>> search(String query) async => const [];

  @override
  Uri? pageLink(Release row) => Uri.https('example.org', '/item');

  @override
  ResourceTarget? downloadTarget(Release row) => row.magnetUri == null
      ? null
      : (kind: ResourceTargetKind.magnet, uri: row.magnetUri!);

  @override
  Future<ResourcePage> fetch(String binding, String? cursor) async {
    requests.add('$binding/$cursor');
    if (cursor == null) {
      return (
        items: [
          for (var i = 0; i < 99; i++)
            Release.normalized(
              title: '[Team$i] Paginated Show [02]',
              provider: 'dmhy',
              providerId: 'p1-$i',
              infoHash: i.toRadixString(16).padLeft(40, 'a'),
            ),
          Release.normalized(
            title: '[FirstSub] Paginated Show [01]',
            provider: 'dmhy',
            providerId: 'ep1-0',
            infoHash: '1'.padLeft(40, 'b'),
          ),
        ],
        next: '2',
      );
    }
    if (cursor == '2') {
      return (
        items: [
          for (var i = 1; i <= 29; i++)
            Release.normalized(
              title: '[MoreSub$i] Paginated Show [01]',
              provider: 'dmhy',
              providerId: 'ep1-$i',
              infoHash: i.toRadixString(16).padLeft(40, 'c'),
            ),
        ],
        next: null,
      );
    }
    return (items: const <Release>[], next: null);
  }
}

class _MultiAdapter implements ResourceAdapter {
  @override
  void close() {}
  @override
  String? identify(Iterable<String> links) =>
      links.any((u) => u.contains('665390')) ? '665390' : null;
  @override
  Future<List<Subject>> match(Iterable<String> names, DateTime? air) async =>
      const [];
  @override
  Future<List<ResourceMatch>> search(String query) async => [
    (
      binding: '665390',
      name: '冰之城墙 第二季',
      date: '2026-09-30',
      count: 2,
      sample: '[桜都] 冰之城墙 [24]',
      isKeyword: false,
    ),
    (
      binding: query,
      name: query,
      date: '2026-12-11',
      count: 3,
      sample: '[SweetSub] 冰之城墙 [25]',
      isKeyword: true,
    ),
  ];
  @override
  Uri? pageLink(Release row) => Uri.https('share.dmhy.org', '/topics/1');
  @override
  ResourceTarget? downloadTarget(Release row) => row.magnetUri == null
      ? null
      : (kind: ResourceTargetKind.magnet, uri: row.magnetUri!);
  @override
  Future<ResourcePage> fetch(String binding, String? cursor) async {
    final hash24 = 'a' * 40;
    final hash25 = 'b' * 40;
    final hashS2 = 'c' * 40;
    if (binding == '665390') {
      return (
        items: [
          Release.normalized(
            title: '[桜都] 冰之城墙 [24][1080P]',
            provider: 'dmhy',
            providerId: '1',
            createdAt: '2026-12-05T00:00:00Z',
            infoHash: hash24,
          ),
        ],
        next: null,
      );
    }
    return (
      items: [
        Release.normalized(
          title: '[SweetSub] 冰之城墙 [25][1080P]',
          provider: 'dmhy',
          providerId: '2',
          createdAt: '2026-12-11T00:00:00Z',
          infoHash: hash25,
        ),
        Release.normalized(
          title: '冰之城牆 The Ramparts of Ice S02E11 1080p',
          provider: 'dmhy',
          providerId: '3',
          createdAt: '2026-12-10T00:00:00Z',
          infoHash: hashS2,
        ),
        Release.normalized(
          title: '[桜都] 冰之城墙 [24][1080P]',
          provider: 'dmhy',
          providerId: '1',
          createdAt: '2026-12-05T00:00:00Z',
          infoHash: hash24,
        ),
      ],
      next: null,
    );
  }
}
