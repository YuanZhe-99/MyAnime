import 'dart:convert';
import 'dart:io';
import 'package:my_anime/app/data_modules.dart';
import 'package:my_anime/shared/services/backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_anime/app/flavor.dart';
import 'package:my_anime/features/anime/models/anime.dart';
import 'package:my_anime/features/anime/views/resource_picker.dart';
import 'package:my_anime/shared/services/sync_merge.dart';
import 'package:myapps_resources/myapps_resources.dart';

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
  Uri? pageLink(Release row) => Uri.https('example.org', '/item');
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
  final a = Anime.create(title: 'Example', endEpisode: 4);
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
    await tester.tap(find.text('3 –'));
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
      await tester.tap(find.text('Load more'));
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
}
