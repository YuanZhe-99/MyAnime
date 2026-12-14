import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_anime/app/data_modules.dart';
import 'package:my_anime/app/flavor.dart';
import 'package:my_anime/features/anime/models/anime.dart';
import 'package:my_anime/features/anime/models/anime_episode.dart';
import 'package:my_anime/features/anime/services/anime_media_service.dart';
import 'package:my_anime/features/anime/views/anime_player_page.dart';
import 'package:my_anime/features/anime/views/resource_picker.dart';
import 'package:my_anime/features/downloads/models/synced_media_sources.dart';
import 'package:my_anime/features/downloads/services/download_capability.dart';
import 'package:my_anime/features/downloads/services/download_config.dart';
import 'package:my_anime/features/downloads/services/download_service.dart';
import 'package:my_anime/features/downloads/services/media_sources_merge.dart';
import 'package:my_anime/features/downloads/views/download_settings_page.dart';
import 'package:my_anime/features/downloads/views/downloads_page.dart';
import 'package:my_anime/l10n/app_localizations.dart';
import 'package:my_anime/shared/services/backup_service.dart';
import 'package:myapps_data/myapps_data.dart' show ZipTransfer;
import 'package:myapps_downloads/myapps_downloads.dart';
import 'package:myapps_resources/myapps_resources.dart';
import 'package:path/path.dart' as p;

import 'support/fake_anime_player.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: locale,
  home: child,
);

void main() {
  tearDown(() async {
    DownloadCapability.debugSupportedOverride = null;
    await MyAnimeDownloadService.instance.debugResetForTesting();
  });

  group('Phase 2 capability & store gating', () {
    test('store builds disable downloads completely', () {
      if (AppFlavor.isStore) {
        expect(DownloadCapability.isSupported, isFalse);
        expect(DownloadCapability.supportsLocalAria2Process, isFalse);
      } else {
        expect(DownloadCapability.isSupported, isTrue);
      }
    });

    testWidgets('DownloadSettingsPage hides content when unsupported', (
      tester,
    ) async {
      DownloadCapability.debugSupportedOverride = false;
      await tester.pumpWidget(_wrap(const DownloadSettingsPage()));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('downloadLayoutPreview')), findsNothing);
    });
  });

  group('Local playback, auto sidecar subtitles & path-free sync progress', () {
    test(
      'buildPlayableMediaSource populates externalSubtitles and logicalUrlFor leaks zero paths',
      () async {
        final tmp = await Directory.systemTemp.createTemp('myanime_p2_play_');
        addTearDown(() => tmp.delete(recursive: true));

        final stateDir = Directory(p.join(tmp.path, 'state'));
        final stagingDir = Directory(p.join(tmp.path, 'staging'));
        final libDir = Directory(p.join(tmp.path, 'library'));
        final fs = LocalDirectoryFilesystem(libDir);

        final epDir = Directory(
          p.join(libDir.path, '2026', 'Q1', 'Frieren', 'E01'),
        );
        await epDir.create(recursive: true);
        final videoFile = File(p.join(epDir.path, 'Frieren - 01.mkv'));
        final subFile = File(p.join(epDir.path, 'Frieren - 01.sc.ass'));
        await videoFile.writeAsString('mkv-data');
        await subFile.writeAsString('[Script Info]');

        final manager = DownloadManager(
          stateDir: stateDir,
          stagingRoot: stagingDir,
          filesystem: fs,
        );
        await manager.initialize();
        addTearDown(manager.dispose);

        final anime = Anime.create(
          title: 'Frieren',
          firstAirDate: DateTime.utc(2026, 1, 10),
          endEpisode: 12,
        );
        final proposals = await manager.scanForMatches([
          MyAnimeDownloadService.candidateFromAnime(anime),
        ]);
        expect(proposals.length, 1);
        final entries = await manager.applyOrganizeProposals(
          proposals,
          catalog: [MyAnimeDownloadService.candidateFromAnime(anime)],
          moveFiles: false,
        );
        final entry = entries.single;

        MyAnimeDownloadService.instance.debugConfigureForTesting(
          manager: manager,
          rootDisplay: libDir.path,
        );

        final source = await MyAnimeDownloadService.instance
            .buildPlayableMediaSource(entry);
        expect(source, isNotNull);
        expect(source!.url, videoFile.path);
        expect(source.externalSubtitles.length, 1);
        expect(source.externalSubtitles.single.uri, subFile.path);
        expect(source.externalSubtitles.single.language, 'zh-Hans');

        // Synthetic URL used for PlaybackProgressService must contain zero host paths.
        final logicalUrl = MyAnimeDownloadService.logicalUrlFor(
          anime.id,
          entry,
        );
        expect(logicalUrl, 'local://episode/${anime.id}/1');
        expect(logicalUrl.contains(tmp.path), isFalse);
        expect(logicalUrl.contains('Frieren'), isFalse);
      },
    );

    testWidgets(
      'AnimePlayerPage passes sidecar subtitles to native player and offers external fallback without WebView for local://',
      (tester) async {
        if (AppFlavor.isStore) return;
        final fakePlayer = FakeAnimePlayer();
        var externalCalled = false;

        await tester.pumpWidget(
          _wrap(
            AnimePlayerPage(
              page: const AnimeEpisodePage(
                url: 'local://episode/a1/1',
                title: 'Frieren · E01',
                label: '1',
                group: 'Frieren',
              ),
              episode: 1,
              playerFactory: () => fakePlayer,
              resolveMedia: (_) async => const AnimeMediaSource(
                '/tmp/Frieren - 01.mkv',
                {},
                externalSubtitles: [
                  AnimeExternalSubtitle(
                    '/tmp/Frieren - 01.sc.ass',
                    title: '简体中文 (ASS)',
                    language: 'zh-Hans',
                  ),
                ],
              ),
              onOpenExternal: (_) async => externalCalled = true,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        fakePlayer.emitPosition(const Duration(seconds: 1));
        await tester.pump();

        expect(fakePlayer.opened, 1);
        expect(fakePlayer.loadedExternalSubtitles, [
          '/tmp/Frieren - 01.sc.ass',
        ]);
        // No WebView button for `local://` offline playback.
        expect(find.byIcon(Icons.web), findsNothing);
        expect(find.byIcon(Icons.open_in_browser), findsNothing);
        expect(find.byIcon(Icons.open_in_new), findsOneWidget);

        // Trigger native decoder error -> local:// skips WebView and exposes external player CTA.
        fakePlayer.failures.add('decode-error');
        await tester.pump();
        await tester.pump();
        expect(find.text('Open in external player'), findsOneWidget);
        await tester.tap(find.text('Open in external player'));
        await tester.pump();
        expect(externalCalled, isTrue);
      },
    );
  });

  group('Watch screen & Manual-copy Scan & Organize UI', () {
    testWidgets(
      'Watch page shows local offline ready card and download action for magnet targets',
      (tester) async {
        if (AppFlavor.isStore) return;
        late Directory tmp;
        late DownloadManager manager;
        late Anime anime;
        late LocalLibraryEntry entry;

        await tester.runAsync(() async {
          tmp = await Directory.systemTemp.createTemp('myanime_p2_watch_');
          final libDir = Directory(p.join(tmp.path, 'library'));
          final epDir = Directory(
            p.join(libDir.path, '2026', 'Q1', 'Frieren', 'E01'),
          );
          await epDir.create(recursive: true);
          await File(
            p.join(epDir.path, 'Frieren - 01.mkv'),
          ).writeAsString('vid');
          await File(
            p.join(epDir.path, 'Frieren - 01.sc.ass'),
          ).writeAsString('sub');

          final fs = LocalDirectoryFilesystem(libDir);
          manager = DownloadManager(
            stateDir: Directory(p.join(tmp.path, 'state')),
            stagingRoot: Directory(p.join(tmp.path, 'staging')),
            filesystem: fs,
          );
          await manager.initialize();

          anime =
              Anime.create(
                title: 'Frieren',
                firstAirDate: DateTime.utc(2026, 1, 10),
                endEpisode: 12,
              ).withExtraJson({
                'resource:mock': {
                  'binding': '100',
                  'cache': {
                    'query': '100',
                    'at': DateTime.now().toUtc().toIso8601String(),
                    'next': null,
                    'items': [
                      {
                        'title': '[Sub] Frieren - 01 [1080p]',
                        'provider': 'dmhy',
                        'providerId': 'r1',
                        'team': 'Sub',
                        'createdAt': '2026-01-11T00:00:00Z',
                        'episode': '1',
                        'size': 524288000,
                        'hash': '0123456789abcdef0123456789abcdef01234567',
                      },
                    ],
                  },
                },
              });

          final cand = MyAnimeDownloadService.candidateFromAnime(anime);
          final proposals = await manager.scanForMatches([cand]);
          final entries = await manager.applyOrganizeProposals(
            proposals,
            catalog: [cand],
            moveFiles: false,
          );
          entry = entries.single;

          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: manager,
            rootDisplay: libDir.path,
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await manager.dispose();
            if (tmp.existsSync()) tmp.deleteSync(recursive: true);
          });
        });

        await tester.pumpWidget(
          _wrap(
            ResourcePicker(
              anime: anime,
              episode: 1,
              sources: {
                'mock': (name: 'Mock Source', create: _MockAdapter.new),
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.byKey(const ValueKey('watchDownloadsButton')),
          findsOneWidget,
        );
        expect(find.byKey(ValueKey('localReady-${entry.id}')), findsOneWidget);
        expect(find.textContaining('1 sidecar subs'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey(
              'downloadRelease-0123456789abcdef0123456789abcdef01234567',
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'DownloadsPage Scan & Organize tab matches manually copied files and moves them cleanly',
      (tester) async {
        if (AppFlavor.isStore) return;
        late Directory tmp;
        late DownloadManager manager;
        final memFs = _MemoryFilesystem({
          'Drop/[LoliHouse] Sousou no Frieren S02E04 [1080p].mkv': 500000000,
          'Drop/[LoliHouse] Sousou no Frieren S02E04 [1080p].sc.ass': 65000,
        });

        await tester.runAsync(() async {
          tmp = await Directory.systemTemp.createTemp('myanime_p2_org_');
          manager = DownloadManager(
            stateDir: Directory(p.join(tmp.path, 'state')),
            stagingRoot: Directory(p.join(tmp.path, 'staging')),
            filesystem: memFs,
            persistToDisk: false,
          );
          await manager.initialize();

          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: manager,
            rootDisplay: '/virtual/library',
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await manager.dispose();
            if (tmp.existsSync()) tmp.deleteSync(recursive: true);
          });
        });

        final frierenS2 = Anime.create(
          title: '葬送的芙莉莲',
          titleJa: '葬送のフリーレン 第2期',
          season: 'Season 2',
          firstAirDate: DateTime.utc(2026, 1, 16),
          endEpisode: 12,
          externalMeta: const AnimeExternalMeta(
            titleRomaji: 'Sousou no Frieren',
            synonyms: ['Sousou no Frieren Season 2'],
          ),
        );

        await tester.pumpWidget(
          _wrap(DownloadsPage(initialTab: 2, animesOverride: [frierenS2])),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump();

        // Auto-matched proposal appears with destination path & subtitle badge, plus AppBar jump to Settings.
        expect(
          find.byKey(const ValueKey('libraryToSettingsButton')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('libraryToTasksButton')),
          findsOneWidget,
        );
        expect(find.textContaining('E04'), findsWidgets);
        expect(find.textContaining('+1 subs'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('organizeAndMoveButton')));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        await tester.pump();

        expect(
          memFs.files.containsKey(
            'Drop/[LoliHouse] Sousou no Frieren S02E04 [1080p].mkv',
          ),
          isFalse,
        );
        final indexed = manager.snapshot.entriesForEpisode(frierenS2.id, 4);
        expect(indexed.length, 1);
        expect(
          indexed.single.media.relativePath,
          '2026/Q1/葬送的芙莉莲/Season 2/E04/[LoliHouse] Sousou no Frieren S02E04 [1080p].mkv',
        );
        expect(indexed.single.media.subtitles.length, 1);
      },
    );

    testWidgets(
      'DownloadSettingsPage updates live layout preview when changing templates',
      (tester) async {
        if (AppFlavor.isStore) return;
        late Directory tmp;
        late DownloadManager manager;

        await tester.runAsync(() async {
          tmp = await Directory.systemTemp.createTemp('myanime_p2_cfg_');
          manager = DownloadManager(
            stateDir: Directory(p.join(tmp.path, 'state')),
            stagingRoot: Directory(p.join(tmp.path, 'staging')),
            filesystem: LocalDirectoryFilesystem(
              Directory(p.join(tmp.path, 'lib')),
            ),
          );
          await manager.initialize();

          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: manager,
            rootDisplay: tmp.path,
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await manager.dispose();
            if (tmp.existsSync()) tmp.deleteSync(recursive: true);
          });
        });

        await tester.pumpWidget(_wrap(const DownloadSettingsPage()));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('addSmbLibraryButton')),
          findsOneWidget,
        );

        // Scroll to Organization Rules section and verify live preview updates.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('downloadLayoutPreview')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        var previewText = tester
            .widget<Text>(find.byKey(const ValueKey('downloadLayoutPreview')))
            .data!;
        expect(previewText, contains('2026/Q1/'));
        expect(previewText, contains('/E03/'));

        // Switch quarter format to `2026Q1` and episode layout to `Flat prefixed`.
        await tester.ensureVisible(find.text('2026Q1'));
        await tester.pump();
        await tester.tap(find.text('2026Q1'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        await tester.ensureVisible(find.text('Flat prefixed (E03 - file)'));
        await tester.pump();
        await tester.tap(find.text('Flat prefixed (E03 - file)'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();

        previewText = tester
            .widget<Text>(find.byKey(const ValueKey('downloadLayoutPreview')))
            .data!;
        expect(previewText, contains('2026Q1/'));
        expect(previewText, contains('E03 - '));
      },
    );
  });

  group('Strict sync, backup, and ZIP isolation', () {
    test(
      'download state, configs, staging and local media are excluded from module registry, backups and ZIP exports',
      () async {
        // 1. ModuleRegistry never registers any download file.
        final moduleFiles = animeModuleRegistry.modules
            .map((m) => m.fileName)
            .toList();
        expect(
          moduleFiles.any((f) => f.toLowerCase().contains('download')),
          isFalse,
        );

        // 2. Even if download artifacts sit near appDir, Backup & ZIP export exclude them.
        final tmp = await Directory.systemTemp.createTemp('myanime_p2_iso_');
        addTearDown(() => tmp.delete(recursive: true));

        final appDir = Directory(p.join(tmp.path, 'app'));
        await appDir.create(recursive: true);
        final anime = Anime.create(title: 'Test Show');
        await File(p.join(appDir.path, 'anime_data.json')).writeAsString(
          const JsonEncoder.withIndent('  ').convert({
            'animes': [anime.toJson()],
          }),
        );
        await File(p.join(appDir.path, 'downloads_config.json')).writeAsString(
          jsonEncode({
            'remoteRpcSecret': 'super-secret',
            'rootPath': '/secret',
          }),
        );
        await File(
          p.join(appDir.path, 'downloads_state.json'),
        ).writeAsString(jsonEncode({'tasks': []}));
        await File(
          p.join(appDir.path, 'downloads_library.json'),
        ).writeAsString(jsonEncode({'entries': []}));
        final mediaDir = Directory(p.join(appDir.path, 'downloads', '2026'));
        await mediaDir.create(recursive: true);
        await File(p.join(mediaDir.path, 'ep01.mkv')).writeAsString('video');

        final prevProvider = BackupService.appDirProvider;
        BackupService.appDirProvider = () async => appDir;
        addTearDown(() => BackupService.appDirProvider = prevProvider);

        final backup = await BackupService.createBackup();
        expect(backup, isNotNull);
        final backupRaw = await backup!.readAsString();
        expect(backupRaw, isNot(contains('downloads_config')));
        expect(backupRaw, isNot(contains('downloads_state')));
        expect(backupRaw, isNot(contains('downloads_library')));
        expect(backupRaw, isNot(contains('super-secret')));
        expect(backupRaw, isNot(contains('ep01.mkv')));

        final zipEngine = ZipTransfer(
          storage: AnimeStorageAdapter(appDir: () async => appDir),
          modules: animeModuleRegistry,
          archiveNamePrefix: animeArchiveNamePrefix,
        );
        final exportedZipPath = await zipEngine.exportZip(tmp.path);
        expect(exportedZipPath, isNotNull);
        final archive = ZipDecoder().decodeBytes(
          await File(exportedZipPath!).readAsBytes(),
        );
        final zipNames = [for (final f in archive.files) f.name];
        expect(zipNames.any((n) => n.contains('download')), isFalse);
        expect(zipNames.any((n) => n.endsWith('.mkv')), isFalse);
      },
    );

    test(
      'media_sources.json merges SMB settings conflict-free without passwords or media DBs',
      () {
        final base = SyncedMediaSourcesData(
          sources: {
            'nas1': SyncedSmbSource(
              id: 'nas1',
              name: 'Old NAS',
              smb: const SmbSourceConfig(host: '192.168.1.10', share: 'Anime'),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            'nas2': SyncedSmbSource(
              id: 'nas2',
              name: 'Removed NAS',
              smb: const SmbSourceConfig(host: '192.168.1.11', share: 'BD'),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
          },
        );
        // Local renamed nas1 later and removed nas2; remote kept old nas1 and added nas3.
        final local = SyncedMediaSourcesData(
          sources: {
            'nas1': SyncedSmbSource(
              id: 'nas1',
              name: 'Living Room NAS',
              smb: const SmbSourceConfig(
                host: '192.168.1.10',
                share: 'Anime',
                basePath: 'Current',
                username: 'yuan',
              ),
              updatedAt: DateTime.utc(2026, 2, 1),
              extraJson: const {
                'password': 'must-never-serialize',
                'future': 1,
              },
            ),
          },
        );
        final remote = SyncedMediaSourcesData(
          sources: {
            'nas1': SyncedSmbSource(
              id: 'nas1',
              name: 'Old NAS',
              smb: const SmbSourceConfig(host: '192.168.1.10', share: 'Anime'),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            'nas2': SyncedSmbSource(
              id: 'nas2',
              name: 'Removed NAS',
              smb: const SmbSourceConfig(host: '192.168.1.11', share: 'BD'),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            'nas3': SyncedSmbSource(
              id: 'nas3',
              name: 'Archive NAS',
              smb: const SmbSourceConfig(
                host: '192.168.1.20',
                share: 'Archive',
              ),
              readOnly: true,
              updatedAt: DateTime.utc(2026, 1, 15),
            ),
          },
        );

        final mergedJson = mergeMediaSourcesJson(
          encodeMediaSources(local),
          encodeMediaSources(remote),
          encodeMediaSources(base),
        );
        expect(mergedJson, isNot(contains('must-never-serialize')));
        expect(mergedJson, isNot(contains('"password"')));

        final merged = SyncedMediaSourcesData.fromJson(jsonDecode(mergedJson));
        expect(merged.sources.keys.toSet(), {'nas1', 'nas3'});
        expect(merged.sources['nas1']!.name, 'Living Room NAS');
        expect(merged.sources['nas1']!.smb.username, 'yuan');
        expect(merged.sources['nas1']!.extraJson['future'], 1);
        expect(merged.sources['nas3']!.readOnly, isTrue);
      },
    );

    test(
      'aria2 tuning settings round-trip locally and parse GitHub tracker lists cleanly',
      () {
        const rawList = '''
# ngosang trackerslist
udp://tracker.opentrackr.org:1337/announce

https://tracker.tamersunion.org:443/announce
invalid-line
ftp://ignored.example/announce
udp://tracker.opentrackr.org:1337/announce
''';
        final parsed = MyAnimeDownloadService.parseTrackerListText(rawList);
        expect(parsed, [
          'udp://tracker.opentrackr.org:1337/announce',
          'https://tracker.tamersunion.org:443/announce',
        ]);

        final cfg = DownloadSettings(
          maxConcurrentDownloads: 4,
          maxOverallDownloadLimitKbps: 5120,
          maxOverallUploadLimitKbps: 1024,
          seedTimeMinutes: 60,
          seedRatio: 1.0,
          btMaxPeers: 100,
          cachedTrackers: parsed,
          customTrackers: const ['udp://custom.example:6969/announce'],
        );
        expect(cfg.trackerListUrl, defaultAria2TrackerListUrl);
        final restored = DownloadSettings.fromJson(cfg.toJson());
        expect(restored.maxOverallDownloadLimitKbps, 5120);
        expect(restored.maxOverallUploadLimitKbps, 1024);
        expect(restored.seedTimeMinutes, 60);
        expect(restored.seedRatio, 1.0);
        expect(restored.btMaxPeers, 100);
        expect(
          restored.effectiveTrackers.first,
          'udp://custom.example:6969/announce',
        );
        expect(restored.effectiveTrackers.length, 3);
      },
    );
  });
}

class _MockAdapter implements ResourceAdapter {
  @override
  String? identify(Iterable<String> links) => null;

  @override
  Future<List<Subject>> match(Iterable<String> names, DateTime? air) async =>
      const [];

  @override
  Future<List<ResourceMatch>> search(String query) async => const [];

  @override
  Future<ResourcePage> fetch(String binding, String? cursor) async =>
      (items: const <Release>[], next: null);

  @override
  Uri? pageLink(Release row) => Uri.parse('https://example.com/item');

  @override
  ResourceTarget? downloadTarget(Release row) => row.magnetUri == null
      ? null
      : (kind: ResourceTargetKind.magnet, uri: row.magnetUri!);

  @override
  void close() {}
}

class _MemoryFilesystem implements DownloadFilesystem {
  final Map<String, int> files;
  final Map<String, String> sidecars = {};

  _MemoryFilesystem(Map<String, int> initial) : files = Map.of(initial);

  @override
  Future<List<FsEntry>> listFilesRecursive({
    String? underRelativeDir,
  }) async => [
    for (final e in files.entries)
      if (underRelativeDir == null || e.key.startsWith('$underRelativeDir/'))
        FsEntry(relativePath: e.key, sizeBytes: e.value),
  ];

  @override
  Future<bool> exists(String relativePath) async =>
      files.containsKey(relativePath);

  @override
  Future<int> fileSize(String relativePath) async => files[relativePath] ?? 0;

  @override
  Future<String> importLocalFile(
    String localSourcePath,
    String targetRelativeDir,
    String targetFileName, {
    bool moveSource = true,
  }) async {
    final rel = targetRelativeDir.isEmpty
        ? targetFileName
        : '$targetRelativeDir/$targetFileName';
    files[rel] = 1024;
    return rel;
  }

  @override
  Future<String> moveFile(
    String fromRelativePath,
    String toRelativeDir,
    String toFileName,
  ) async {
    final size = files.remove(fromRelativePath) ?? 0;
    final rel = toRelativeDir.isEmpty
        ? toFileName
        : '$toRelativeDir/$toFileName';
    files[rel] = size;
    return rel;
  }

  @override
  Future<void> copyOut(
    String relativePath,
    String destinationLocalPath,
  ) async {}

  @override
  Future<bool> deleteFile(String relativePath) async =>
      files.remove(relativePath) != null;

  @override
  String? resolveDirectLocalPath(String relativePath) => null;

  @override
  Future<String?> readSidecarFile(String fileName) async => sidecars[fileName];

  @override
  Future<bool> writeSidecarFile(String fileName, String content) async {
    sidecars[fileName] = content;
    return true;
  }
}
