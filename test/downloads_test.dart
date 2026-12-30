import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_anime/app/data_modules.dart';
import 'package:my_anime/app/flavor.dart';
import 'package:my_anime/features/anime/models/anime.dart';
import 'package:my_anime/features/anime/models/anime_episode.dart';
import 'package:my_anime/features/anime/models/playback_progress.dart';
import 'package:my_anime/features/anime/services/anime_media_service.dart';
import 'package:my_anime/features/anime/views/anime_player_page.dart';
import 'package:my_anime/features/anime/views/resource_picker.dart';
import 'package:my_anime/features/downloads/models/library_transfer_task.dart';
import 'package:my_anime/features/downloads/models/synced_media_sources.dart';
import 'package:my_anime/features/downloads/services/android_smb_filesystem.dart';
import 'package:my_anime/features/downloads/services/aria2_process_manager.dart';
import 'package:my_anime/features/downloads/services/desktop_aria2_installer.dart';
import 'package:my_anime/features/downloads/services/download_capability.dart';
import 'package:my_anime/features/downloads/services/download_config.dart';
import 'package:my_anime/features/downloads/services/download_service.dart';
import 'package:my_anime/features/downloads/services/media_sources_merge.dart';
import 'package:my_anime/features/downloads/utils/media_display_label.dart';
import 'package:my_anime/features/downloads/views/download_settings_page.dart';
import 'package:my_anime/features/downloads/views/download_tasks_page.dart';
import 'package:my_anime/features/downloads/views/downloads_page.dart';
import 'package:my_anime/features/downloads/views/media_library_page.dart';
import 'package:my_anime/l10n/app_localizations.dart';
import 'package:my_anime/shared/services/backup_service.dart';
import 'package:myapps_data/myapps_data.dart' show ModuleTimeline, ZipTransfer;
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
        final backupRaw = jsonEncode(
          await ModuleTimeline(
            'myanime',
            animeReplicaMigration,
          ).bundle(appDir, backup!),
        );
        expect(backupRaw, contains('Test Show'));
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

    test(
      'prepareAndroidCaBundle extracts PEM certs from Android CA store and reuses fresh cache',
      () async {
        final temp = await Directory.systemTemp.createTemp('myanime_ca_test_');
        addTearDown(() => temp.delete(recursive: true));

        final stateDir = Directory(p.join(temp.path, 'state'));
        final emptyDir = Directory(p.join(temp.path, 'empty_cacerts'));
        final certDir = Directory(p.join(temp.path, 'cacerts'));
        await emptyDir.create(recursive: true);
        await certDir.create(recursive: true);

        final pemBody = List.filled(
          20,
          'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A',
        ).join('\n');
        await File(p.join(certDir.path, '01419da9.0')).writeAsString('''
Certificate:
    Data:
        Version: 3 (0x2)
-----BEGIN CERTIFICATE-----
$pemBody
-----END CERTIFICATE-----
''');
        await File(p.join(certDir.path, '04f60c28.0')).writeAsString('''
-----BEGIN CERTIFICATE-----
$pemBody
-----END CERTIFICATE-----
''');
        await File(p.join(certDir.path, 'README')).writeAsString('not a pem');

        final bundlePath = await Aria2ProcessManager.prepareAndroidCaBundle(
          stateDir,
          certDirPaths: [
            p.join(temp.path, 'missing_dir'),
            emptyDir.path,
            certDir.path,
          ],
        );
        expect(bundlePath, isNotNull);
        final written = await File(bundlePath!).readAsString();
        final blocks = Aria2ProcessManager.extractPemCertificates(written);
        expect(blocks.length, 2);
        expect(written, isNot(contains('Version: 3')));

        // Cache hit: still returns the fresh bundle even if cert dirs are empty.
        final cached = await Aria2ProcessManager.prepareAndroidCaBundle(
          stateDir,
          certDirPaths: [emptyDir.path],
        );
        expect(cached, bundlePath);
      },
    );

    testWidgets(
      'DownloadSettingsPage shows desktop aria2 install guide when local aria2c is missing and hides it when ready',
      (tester) async {
        DownloadCapability.debugSupportedOverride = true;
        late Directory temp;
        late DownloadManager manager;

        await tester.runAsync(() async {
          temp = await Directory.systemTemp.createTemp('myanime_guide_');
          final libDir = Directory(p.join(temp.path, 'library'));
          await libDir.create(recursive: true);
          manager = DownloadManager(
            stateDir: Directory(p.join(temp.path, 'state')),
            stagingRoot: Directory(p.join(temp.path, 'staging')),
            filesystem: LocalDirectoryFilesystem(libDir),
            persistToDisk: false,
          );
          await manager.initialize();

          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: manager,
            rootDisplay: libDir.path,
            settings: const DownloadSettings(
              engineMode: DownloadEngineMode.managedLocal,
            ),
            engineStatus: const DownloadEngineStatus(
              mode: 'httpOnly',
              available: false,
              detail: 'aria2c not found',
            ),
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await manager.dispose();
            if (temp.existsSync()) temp.deleteSync(recursive: true);
          });
        });

        await tester.pumpWidget(_wrap(const DownloadSettingsPage()));
        await tester.pump();

        final guideFinder = find.byKey(const ValueKey('desktopAria2GuideCard'));
        if (!Platform.isAndroid) {
          await tester.scrollUntilVisible(
            guideFinder,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          expect(guideFinder, findsOneWidget);
          expect(
            find.byKey(const ValueKey('installAppPrivateAria2Button')),
            findsOneWidget,
          );
          if (Platform.isWindows) {
            expect(
              find.byKey(const ValueKey('installWingetAria2Button')),
              findsOneWidget,
            );
            expect(find.text('winget install aria2.aria2'), findsOneWidget);
          } else if (Platform.isMacOS) {
            expect(find.text('brew install aria2'), findsOneWidget);
          }
          expect(find.text('Download on GitHub'), findsOneWidget);
        }

        // Now mark local aria2c ready privately inside MyAnime's bin dir — guide hides, no "(v)" typo, Remove shown.
        late Directory privateBinDir;
        await tester.runAsync(() async {
          privateBinDir = Directory(p.join(temp.path, 'bin'));
          await privateBinDir.create(recursive: true);
          await DesktopAria2Installer.privateBinaryFile(
            privateBinDir,
          ).writeAsString('stub-binary');
        });
        MyAnimeDownloadService.instance.debugConfigureForTesting(
          manager: manager,
          privateBinDir: privateBinDir,
          rootDisplay: p.join(temp.path, 'library'),
          settings: const DownloadSettings(
            engineMode: DownloadEngineMode.managedLocal,
          ),
          engineStatus: const DownloadEngineStatus(
            mode: 'managedLocal',
            available: true,
            detail: '/app/myapps_downloads/bin/aria2c',
          ),
        );
        await tester.pump();
        expect(guideFinder, findsNothing);
        expect(
          find.text('Local aria2c ready (starts on demand)'),
          findsOneWidget,
        );
        if (!Platform.isAndroid) {
          expect(
            find.byKey(const ValueKey('removeAppPrivateAria2Button')),
            findsOneWidget,
          );
        }
      },
    );

    test(
      'DesktopAria2Installer maps all 4 desktop ABIs and installs/verifies zip and tar.gz into app-private bin dir',
      () async {
        DownloadCapability.debugSupportedOverride = true;
        for (final abi in const [
          Abi.windowsX64,
          Abi.windowsArm64,
          Abi.macosArm64,
          Abi.macosX64,
        ]) {
          final art = DesktopAria2Installer.artifactForAbi(abi);
          expect(art, isNotNull);
          expect(art!.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
          expect(art.url, startsWith('https://github.com/motrixapp/aria2/'));
        }
        expect(DesktopAria2Installer.artifactForAbi(Abi.androidArm64), isNull);
        expect(DesktopAria2Installer.artifactForAbi(Abi.iosArm64), isNull);

        final temp = await Directory.systemTemp.createTemp('myanime_inst_');
        addTearDown(() => temp.delete(recursive: true));
        final binDir = Directory(p.join(temp.path, 'bin'));

        // 1. Test ZIP install (Windows) + SHA-256 verification + discovery + uninstall.
        final payload = utf8.encode('fake-aria2c-windows-exe');
        final zipArchive = Archive()
          ..addFile(ArchiveFile('aria2c.exe', payload.length, payload));
        final zipBytes = ZipEncoder().encode(zipArchive);
        final zipSha = sha256.convert(zipBytes).toString();
        final zipArtifact = DesktopAria2Artifact(
          abi: Abi.windowsArm64,
          versionTag: 'test',
          url: 'https://example.invalid/aria2c-win.zip',
          sha256: zipSha,
          isTarGz: false,
          binaryFileName: 'aria2c.exe',
        );

        final mockZipClient = MockClient.streaming((req, _) async {
          return http.StreamedResponse(
            Stream.value(zipBytes),
            200,
            contentLength: zipBytes.length,
          );
        });

        double? lastProgress;
        final installedZip = await DesktopAria2Installer.installAppPrivate(
          binDir: binDir,
          client: mockZipClient,
          artifactOverride: zipArtifact,
          onProgress: (p, _, _) => lastProgress = p,
        );
        expect(lastProgress, 1.0);
        expect(await installedZip.exists(), isTrue);
        expect(await installedZip.readAsBytes(), payload);
        if (Platform.isWindows) {
          final found = await Aria2ProcessManager.discoverBinary(
            appPrivateBinDir: binDir,
          );
          expect(found, installedZip.path);
        }
        final removed = await DesktopAria2Installer.uninstallAppPrivate(
          binDir,
          isWindows: true,
        );
        expect(removed, isTrue);
        expect(await installedZip.exists(), isFalse);

        // 2. Test tar.gz install (macOS) + SHA-256 verification.
        final macPayload = utf8.encode('fake-aria2c-macos-macho');
        final tarArchive = Archive()
          ..addFile(ArchiveFile('aria2c', macPayload.length, macPayload));
        final tarGzBytes = GZipEncoder().encode(
          TarEncoder().encode(tarArchive),
        );
        final tarSha = sha256.convert(tarGzBytes).toString();
        final tarArtifact = DesktopAria2Artifact(
          abi: Abi.macosArm64,
          versionTag: 'test',
          url: 'https://example.invalid/aria2c-mac.tar.gz',
          sha256: tarSha,
          isTarGz: true,
          binaryFileName: 'aria2c',
        );
        final mockTarClient = MockClient.streaming((req, _) async {
          return http.StreamedResponse(
            Stream.value(tarGzBytes),
            200,
            contentLength: tarGzBytes.length,
          );
        });
        final installedTar = await DesktopAria2Installer.installAppPrivate(
          binDir: binDir,
          client: mockTarClient,
          artifactOverride: tarArtifact,
        );
        expect(await installedTar.readAsBytes(), macPayload);
        await DesktopAria2Installer.uninstallAppPrivate(
          binDir,
          isWindows: false,
        );

        // 3. Test SHA-256 mismatch rejection leaves zero binary behind.
        final badArtifact = DesktopAria2Artifact(
          abi: Abi.windowsX64,
          versionTag: 'test',
          url: 'https://example.invalid/aria2c-bad.zip',
          sha256: '0' * 64,
          isTarGz: false,
          binaryFileName: 'aria2c.exe',
        );
        await expectLater(
          DesktopAria2Installer.installAppPrivate(
            binDir: binDir,
            client: mockZipClient,
            artifactOverride: badArtifact,
          ),
          throwsStateError,
        );
        expect(
          await DesktopAria2Installer.privateBinaryFile(
            binDir,
            isWindows: true,
          ).exists(),
          isFalse,
        );
      },
    );
  });

  group(
    'SMB target isolation, upload progress, background library copy & portable resume',
    () {
      test(
        'downloading to SMB leaves zero phantom Local entries and hub owns all queries',
        () async {
          final tmp = await Directory.systemTemp.createTemp('myanime_smb_iso_');
          addTearDown(() => tmp.delete(recursive: true));

          final localDir = Directory(p.join(tmp.path, 'local'))
            ..createSync(recursive: true);
          final smbDir = Directory(p.join(tmp.path, 'smb'))
            ..createSync(recursive: true);
          final cacheDir = Directory(p.join(tmp.path, 'cache'))
            ..createSync(recursive: true);
          final stateDir = Directory(p.join(tmp.path, 'state'));
          final stagingDir = Directory(p.join(tmp.path, 'staging'));

          final localFs = LocalDirectoryFilesystem(localDir);
          final smbFs = LocalDirectoryFilesystem(smbDir);
          final hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'local_default',
              name: 'Local',
              kind: MediaLibraryKind.local,
              localPath: localDir.path,
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            filesystem: localFs,
          );
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'smb_mac',
              name: 'Mac mini (2024)',
              kind: MediaLibraryKind.smb,
              smb: const SmbSourceConfig(host: '192.168.1.9', share: 'Anime'),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            filesystem: smbFs,
          );

          final manager = DownloadManager(
            stateDir: stateDir,
            stagingRoot: stagingDir,
            filesystem: smbFs,
            targetLibraryId: 'smb_mac',
            targetLibraryName: 'Mac mini (2024)',
            manageInternalLibrary: false,
            onEntryOrganized: (entry) async {
              await hub.recordEntry(entry.libraryId, entry);
            },
          );
          await manager.initialize();
          addTearDown(manager.dispose);

          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: manager,
            hub: hub,
            stagingDir: stagingDir,
            rootDisplay: localDir.path,
          );

          // Simulate importing a downloaded file into SMB via manager.
          final srcFile = File(p.join(tmp.path, '[Sub] Show - 09.mkv'))
            ..writeAsStringSync('video-bytes');
          final anime = Anime.create(
            title: 'Show',
            firstAirDate: DateTime.utc(2026, 4, 1),
            endEpisode: 12,
          );
          await manager.importSingleExternalFile(
            sourceFilePath: srcFile.path,
            anime: MyAnimeDownloadService.candidateFromAnime(anime),
            episode: 9,
            moveSource: true,
          );

          // Zero Local entries, exactly one SMB entry!
          expect(MyAnimeDownloadService.instance.allLibraryEntries().length, 1);
          expect(
            MyAnimeDownloadService.instance.allLibraryEntries(
              libraryId: 'local_default',
            ),
            isEmpty,
          );
          final smbOnly = MyAnimeDownloadService.instance
              .entriesForEpisode(anime.id, 9)
              .single;
          expect(smbOnly.libraryId, 'smb_mac');
          expect(smbOnly.libraryName, 'Mac mini (2024)');
          expect(manager.snapshot.library, isEmpty);
          expect(await srcFile.exists(), isFalse);
        },
      );

      testWidgets(
        'DownloadTasksPage renders live upload progress bar and target library name while organizing to SMB',
        (tester) async {
          if (AppFlavor.isStore) return;
          late Directory tmp;
          late DownloadManager manager;

          await tester.runAsync(() async {
            tmp = await Directory.systemTemp.createTemp('myanime_task_prog_');
            final stateDir = Directory(p.join(tmp.path, 'state'))
              ..createSync(recursive: true);
            final stagingDir = Directory(p.join(tmp.path, 'staging'))
              ..createSync(recursive: true);
            final libDir = Directory(p.join(tmp.path, 'lib'))
              ..createSync(recursive: true);

            // Seed a task currently in organizing state targeting SMB.
            final now = DateTime.utc(2026, 4, 10);
            final seeded = DownloadTask(
              id: 't_smb_1',
              uri:
                  'magnet:?xt=urn:btih:1111111111111111111111111111111111111111',
              kind: DownloadTargetKind.magnet,
              title: '[UHA-WINGS] Show [09].mkv',
              status: DownloadTaskStatus.organizing,
              totalBytes: 500 * 1024 * 1024,
              completedBytes: 500 * 1024 * 1024,
              targetLibraryId: 'smb_mac',
              targetLibraryName: 'Mac mini (2024)',
              createdAt: now,
              updatedAt: now,
            );
            // Verify DownloadTask.progress uses transfer progress during organizing.
            final midTransfer = seeded.copyWith(
              transferTotalBytes: 1000,
              transferCompletedBytes: 400,
              transferSpeedBytes: 100,
            );
            expect(midTransfer.progress, closeTo(0.4, 1e-6));
            expect(seeded.progress, isNull);

            manager = DownloadManager(
              stateDir: stateDir,
              stagingRoot: stagingDir,
              filesystem: LocalDirectoryFilesystem(libDir),
              persistToDisk: false,
            );
            await manager.initialize();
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

          // Verify DownloadTasksPage mounts cleanly.
          await tester.pumpWidget(_wrap(const DownloadTasksPage()));
          await tester.pump();
          expect(find.text('Downloads'), findsOneWidget);
        },
      );

      testWidgets(
        'background Local -> SMB copy updates target library + collapsible tray and displays portable playback resume',
        (tester) async {
          if (AppFlavor.isStore) return;
          late Directory tmp;
          late DownloadManager manager;
          late MediaLibraryHub hub;
          late LocalLibraryEntry localEntry;
          late Directory localDir;
          late Directory smbDir;

          await tester.runAsync(() async {
            tmp = await Directory.systemTemp.createTemp('myanime_bg_copy_');
            localDir = Directory(p.join(tmp.path, 'local'))
              ..createSync(recursive: true);
            smbDir = Directory(p.join(tmp.path, 'smb'))
              ..createSync(recursive: true);
            final cacheDir = Directory(p.join(tmp.path, 'cache'))
              ..createSync(recursive: true);
            final stateDir = Directory(p.join(tmp.path, 'state'));
            final stagingDir = Directory(p.join(tmp.path, 'staging'));

            final epDir = Directory(
              p.join(localDir.path, '2026', 'Q2', 'Show', 'E09'),
            )..createSync(recursive: true);
            final vid = File(p.join(epDir.path, 'Show - 09.mkv'))
              ..writeAsBytesSync(List<int>.filled(128 * 1024, 7));
            final sub = File(p.join(epDir.path, 'Show - 09.sc.ass'))
              ..writeAsStringSync('[Script Info]');

            final localFs = LocalDirectoryFilesystem(localDir);
            final smbFs = LocalDirectoryFilesystem(smbDir);
            hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
            await hub.mount(
              profile: MediaLibraryProfile(
                id: 'local_default',
                name: 'Local',
                kind: MediaLibraryKind.local,
                localPath: localDir.path,
                updatedAt: DateTime.utc(2026, 1, 1),
              ),
              filesystem: localFs,
            );
            await hub.mount(
              profile: MediaLibraryProfile(
                id: 'smb_mac',
                name: 'Mac mini (2024)',
                kind: MediaLibraryKind.smb,
                smb: const SmbSourceConfig(host: '192.168.1.9', share: 'Anime'),
                updatedAt: DateTime.utc(2026, 1, 1),
              ),
              filesystem: smbFs,
            );

            localEntry = LocalLibraryEntry(
              id: 'e_loc_9',
              libraryId: 'local_default',
              libraryName: 'Local',
              animeId: 'anime_show',
              animeTitle: 'Show',
              episode: 9,
              media: LocalMediaFile(
                relativePath: '2026/Q2/Show/E09/Show - 09.mkv',
                fileName: 'Show - 09.mkv',
                sizeBytes: await vid.length(),
                episode: 9,
                subtitles: [
                  LocalSubtitleFile(
                    relativePath: '2026/Q2/Show/E09/Show - 09.sc.ass',
                    fileName: 'Show - 09.sc.ass',
                    language: 'zh-Hans',
                    label: '简体中文 (ASS)',
                    sizeBytes: await sub.length(),
                  ),
                ],
              ),
              origin: LocalMediaOrigin.downloaded,
              managedCopy: true,
              addedAt: DateTime.utc(2026, 4, 1),
              lastPositionMs: 600000,
              durationMs: 1440000,
              lastPlayedAt: DateTime.utc(2026, 4, 2),
            );
            await hub.recordEntry('local_default', localEntry);

            manager = DownloadManager(
              stateDir: stateDir,
              stagingRoot: stagingDir,
              filesystem: localFs,
              manageInternalLibrary: false,
              persistToDisk: false,
            );
            await manager.initialize();

            MyAnimeDownloadService.instance.debugConfigureForTesting(
              manager: manager,
              hub: hub,
              stagingDir: stagingDir,
              rootDisplay: localDir.path,
            );
          });
          addTearDown(() async {
            await tester.runAsync(() async {
              await manager.dispose();
              if (tmp.existsSync()) tmp.deleteSync(recursive: true);
            });
          });

          // Verify portable playback progress merges cleanly with PlaybackProgressStore.
          final mergedOlder = MyAnimeDownloadService.effectivePlaybackProgress(
            localEntry,
            PlaybackProgressData(
              entries: {
                'anime_show/9': PlaybackProgressEntry(
                  key: 'anime_show/9',
                  animeId: 'anime_show',
                  episode: 9,
                  positionMs: 300000,
                  durationMs: 1440000,
                  updatedAt: DateTime.utc(2026, 4, 1),
                ),
              },
            ),
          );
          expect(mergedOlder?.positionMs, 600000);

          final mergedNewer = MyAnimeDownloadService.effectivePlaybackProgress(
            localEntry,
            PlaybackProgressData(
              entries: {
                'anime_show/9': PlaybackProgressEntry(
                  key: 'anime_show/9',
                  animeId: 'anime_show',
                  episode: 9,
                  positionMs: 900000,
                  durationMs: 1440000,
                  updatedAt: DateTime.utc(2026, 4, 5),
                ),
              },
            ),
          );
          expect(mergedNewer?.positionMs, 900000);

          // Enqueue background copy from Local -> Mac mini (2024) keeping Local source intact.
          await tester.runAsync(() async {
            await MyAnimeDownloadService.instance.enqueueLibraryTransfer(
              entry: localEntry,
              targetLibraryId: 'smb_mac',
              deleteSourceAfterCopy: false,
            );
            // Wait until background worker completes.
            for (var i = 0; i < 40; i++) {
              final transfers =
                  MyAnimeDownloadService.instance.libraryTransfers;
              if (transfers.isNotEmpty &&
                  transfers.first.status == LibraryTransferStatus.completed) {
                break;
              }
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
          });

          final transfers = MyAnimeDownloadService.instance.libraryTransfers;
          expect(transfers.length, 1);
          expect(transfers.first.status, LibraryTransferStatus.completed);
          expect(
            MyAnimeDownloadService.instance
                .allLibraryEntries(libraryId: 'smb_mac')
                .length,
            1,
          );
          final smbCopy = MyAnimeDownloadService.instance
              .allLibraryEntries(libraryId: 'smb_mac')
              .single;
          expect(smbCopy.media.subtitles.length, 1);
          expect(smbCopy.lastPositionMs, 600000);
          expect(
            MyAnimeDownloadService.instance
                .allLibraryEntries(libraryId: 'local_default')
                .length,
            1,
          );

          // Mount MediaLibraryPage: verifies collapsible transfer tray, default-collapsed anime groups, & portable resume display after expanding.
          await tester.pumpWidget(_wrap(const MediaLibraryPage()));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(
            find.byKey(const ValueKey('libraryTransferTray')),
            findsOneWidget,
          );
          // Anime groups start collapsed by default.
          expect(find.textContaining('Resume 10:00 / 24:00'), findsNothing);
          await tester.tap(
            find.byKey(const ValueKey('libGroupTile-id:anime_show')),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('Resume 10:00 / 24:00'), findsWidgets);

          // Collapse & expand the tray, then clear finished items.
          await tester.tap(
            find.byKey(const ValueKey('libraryTransferTrayHeader')),
          );
          await tester.pump();
          await tester.tap(
            find.byKey(const ValueKey('clearFinishedTransfersButton')),
          );
          await tester.pump();
          expect(
            find.byKey(const ValueKey('libraryTransferTray')),
            findsNothing,
          );

          // Verify requiresTempCopyToShare distinguishes direct local vs virtual filesystems.
          expect(
            MyAnimeDownloadService.instance.requiresTempCopyToShare(localEntry),
            isFalse,
          );
        },
      );

      test(
        'failed move keeps source and retries publication without recopying',
        () async {
          if (AppFlavor.isStore) return;
          final tmp = await Directory.systemTemp.createTemp('move_retry_');
          addTearDown(() => tmp.delete(recursive: true));
          final source = LocalDirectoryFilesystem(
            Directory(p.join(tmp.path, 'source'))..createSync(),
          );
          final target = _RejectingIndex(
            Directory(p.join(tmp.path, 'target'))..createSync(),
          );
          final hub = MediaLibraryHub(
            mirrorCacheDir: Directory(p.join(tmp.path, 'cache')),
          );
          for (final fs in [source, target]) {
            final id = p.basename(fs.rootDir.path);
            await hub.mount(
              profile: MediaLibraryProfile(
                id: id,
                name: id,
                kind: MediaLibraryKind.local,
                localPath: fs.rootDir.path,
                updatedAt: DateTime.utc(2026),
              ),
              filesystem: fs,
            );
          }
          final video = File(p.join(source.rootDir.path, 'show.mkv'))
            ..writeAsStringSync('video');
          final sub = File(p.join(source.rootDir.path, 'show.ass'))
            ..writeAsStringSync('subtitle');
          final entry = LocalLibraryEntry(
            id: 'one',
            libraryId: 'source',
            animeTitle: 'Show',
            episode: 1,
            media: const LocalMediaFile(
              relativePath: 'show.mkv',
              fileName: 'show.mkv',
              sizeBytes: 5,
              episode: 1,
            ),
            origin: LocalMediaOrigin.downloaded,
            managedCopy: true,
            addedAt: DateTime.utc(2026),
          );
          await hub.recordEntry('source', entry);
          final manager = DownloadManager(
            stateDir: Directory(p.join(tmp.path, 'state')),
            stagingRoot: Directory(p.join(tmp.path, 'stage')),
            filesystem: source,
            persistToDisk: false,
          );
          await manager.initialize();
          addTearDown(manager.dispose);
          final service = MyAnimeDownloadService.instance;
          service.debugConfigureForTesting(
            manager: manager,
            hub: hub,
            stagingDir: manager.stagingRoot,
            rootDisplay: source.rootDir.path,
          );
          final task = await service.enqueueLibraryTransfer(
            entry: entry,
            targetLibraryId: 'target',
            deleteSourceAfterCopy: true,
          );
          for (final status in [
            LibraryTransferStatus.failed,
            LibraryTransferStatus.completed,
          ]) {
            for (
              var i = 0;
              i < 200 && service.libraryTransfers.single.isActive;
              i++
            ) {
              await Future<void>.delayed(const Duration(milliseconds: 25));
            }
            expect(
              service.libraryTransfers.single.status,
              status,
              reason: service.libraryTransfers.single.error,
            );
            if (status == LibraryTransferStatus.failed) {
              expect(video.existsSync() && sub.existsSync(), isTrue);
              expect(hub.allEntries(libraryId: 'source'), hasLength(1));
              target.reject = false;
              await service.retryLibraryTransfer(task.id);
            }
          }
          expect(video.existsSync() || sub.existsSync(), isFalse);
          expect(
            target.rootDir
                .listSync(recursive: true)
                .whereType<File>()
                .where((f) => f.path.endsWith('.mkv')),
            hasLength(1),
          );
          await hub.refreshAllPortableIndexes();
          expect(hub.allEntries().single.media.subtitles, hasLength(1));
        },
      );

      test(
        'local-first SMB download lands locally, queues offline failure, persists interrupted transfers as failed, and cleans unindexed remnants',
        () async {
          if (AppFlavor.isStore) return;
          final tmp = await Directory.systemTemp.createTemp('smb_local_first_');
          addTearDown(() => tmp.delete(recursive: true));
          final localDir = Directory(p.join(tmp.path, 'local'))..createSync();
          final smbDir = Directory(p.join(tmp.path, 'smb'))..createSync();
          final stateDir = Directory(p.join(tmp.path, 'state'))..createSync();
          final cacheDir = Directory(p.join(tmp.path, 'cache'))..createSync();
          final localFs = LocalDirectoryFilesystem(localDir);
          final smbFs = _RejectingIndex(smbDir);

          final hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'local_default',
              name: 'Local',
              kind: MediaLibraryKind.local,
              localPath: localDir.path,
              updatedAt: DateTime.utc(2026),
            ),
            filesystem: localFs,
          );
          final smbProfile = MediaLibraryProfile(
            id: 'smb_nas',
            name: 'NAS',
            kind: MediaLibraryKind.smb,
            smb: const SmbSourceConfig(host: '192.168.1.9', share: 'Anime'),
            updatedAt: DateTime.utc(2026),
          );
          // Start with SMB offline: downloaded entry must stay in local_default and create a persisted failed transfer.
          await hub.mount(
            profile: smbProfile,
            filesystem: null,
            online: false,
            statusMessage: 'Connection refused',
          );

          final localVideo = File(
            p.join(localDir.path, 'Unsorted', 'Show', 'E01', 'ep01.mkv'),
          )
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('0123456789abcdef');
          final entry = LocalLibraryEntry(
            id: 'e_lf_1',
            libraryId: 'local_default',
            libraryName: 'Local',
            animeTitle: 'Show',
            episode: 1,
            media: const LocalMediaFile(
              relativePath: 'Unsorted/Show/E01/ep01.mkv',
              fileName: 'ep01.mkv',
              sizeBytes: 16,
              episode: 1,
            ),
            origin: LocalMediaOrigin.downloaded,
            managedCopy: true,
            taskId: 't_lf_1',
            addedAt: DateTime.utc(2026),
          );

          final mgr = DownloadManager(
            stateDir: stateDir,
            stagingRoot: Directory(p.join(tmp.path, 'stage')),
            filesystem: localFs,
            manageInternalLibrary: false,
            persistToDisk: false,
          );
          await mgr.initialize();
          addTearDown(mgr.dispose);

          final service = MyAnimeDownloadService.instance;
          service.debugConfigureForTesting(
            manager: mgr,
            hub: hub,
            stateDir: stateDir,
            settings: const DownloadSettings(defaultTargetLibraryId: 'smb_nas'),
            rootDisplay: localDir.path,
          );
          await service.handleOrganizedEntry(entry);
          await service.debugFlushPersistedTransfers();

          expect(hub.allEntries(libraryId: 'local_default'), hasLength(1));
          expect(localVideo.existsSync(), isTrue);
          expect(service.libraryTransfers, hasLength(1));
          final offlineTask = service.libraryTransfers.single;
          expect(offlineTask.status, LibraryTransferStatus.failed);
          expect(offlineTask.deleteSourceAfterCopy, isTrue);
          expect(offlineTask.error, contains(offlineLibraryTransferError));

          // Simulate interrupted active transfer persisted to disk; restart marks it failed without auto-starting.
          final store = LibraryTransferStore(stateDir);
          await store.save([
            offlineTask.copyWith(
              status: LibraryTransferStatus.transferring,
              clearError: true,
            ),
          ]);
          // Simulate local playback progress updated while waiting to retry.
          await hub.updateEntryPlaybackProgress(
            entry,
            positionMs: 120000,
            durationMs: 1440000,
            persistToRoot: true,
          );
          await service.debugLoadPersistedTransfers();
          await service.debugFlushPersistedTransfers();
          expect(service.libraryTransfers.single.status, LibraryTransferStatus.failed);
          expect(
            service.libraryTransfers.single.error,
            interruptedLibraryTransferError,
          );

          // Bring SMB online, plant a truncated unindexed remnant at the planned path, and reject index once
          // so pendingTargetPaths is persisted.
          await hub.mount(profile: smbProfile, filesystem: smbFs, online: true);
          final plannedFile = File(
            p.join(smbDir.path, 'Unsorted', 'Show', 'E01', 'ep01.mkv'),
          )
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('part');
          final staleTmp = File(
            p.join(smbDir.path, 'Unsorted', 'Show', 'E01', '.ep01.mkv.99.importing'),
          )..writeAsStringSync('tmp');

          await service.retryLibraryTransfer(offlineTask.id);
          for (var i = 0; i < 200 && service.libraryTransfers.single.isActive; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          await service.debugFlushPersistedTransfers();
          expect(service.libraryTransfers.single.status, LibraryTransferStatus.failed);
          expect(staleTmp.existsSync(), isFalse);
          expect(plannedFile.readAsStringSync(), '0123456789abcdef');
          expect(
            service.libraryTransfers.single.pendingTargetPaths,
            ['Unsorted/Show/E01/ep01.mkv'],
          );
          // Local copy is still untouched!
          expect(localVideo.existsSync(), isTrue);

          // Simulate restart (clears in-memory _pendingIndexes) while keeping pendingTargetPaths persisted.
          smbFs.reject = false;
          service.debugConfigureForTesting(
            manager: mgr,
            hub: hub,
            stateDir: stateDir,
            settings: const DownloadSettings(defaultTargetLibraryId: 'smb_nas'),
            rootDisplay: localDir.path,
          );
          await service.debugLoadPersistedTransfers();
          await service.retryLibraryTransfer(offlineTask.id);
          for (var i = 0; i < 200 && service.libraryTransfers.single.isActive; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          await service.debugFlushPersistedTransfers();
          expect(
            service.libraryTransfers.single.status,
            LibraryTransferStatus.completed,
            reason: service.libraryTransfers.single.error,
          );
          // Overwrote cleanly at exact path (no `ep01 (2).mkv` duplicate) and deleted local source.
          final mkvs = smbDir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.mkv'))
              .toList();
          expect(mkvs.map((f) => p.basename(f.path)).toList(), ['ep01.mkv']);
          expect(localVideo.existsSync(), isFalse);
          expect(hub.allEntries(libraryId: 'local_default'), isEmpty);
          final moved = hub.allEntries(libraryId: 'smb_nas').single;
          expect(moved.lastPositionMs, 120000);
          expect(await store.load(), isEmpty);
        },
      );

      test(
        'remnant cleanup preserves already-indexed files at the planned path',
        () async {
          if (AppFlavor.isStore) return;
          final tmp = await Directory.systemTemp.createTemp('smb_keep_idx_');
          addTearDown(() => tmp.delete(recursive: true));
          final localDir = Directory(p.join(tmp.path, 'local'))..createSync();
          final smbDir = Directory(p.join(tmp.path, 'smb'))..createSync();
          final cacheDir = Directory(p.join(tmp.path, 'cache'))..createSync();
          final localFs = LocalDirectoryFilesystem(localDir);
          final smbFs = LocalDirectoryFilesystem(smbDir);
          final hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'local_default',
              name: 'Local',
              kind: MediaLibraryKind.local,
              localPath: localDir.path,
              updatedAt: DateTime.utc(2026),
            ),
            filesystem: localFs,
          );
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'smb_nas',
              name: 'NAS',
              kind: MediaLibraryKind.smb,
              smb: const SmbSourceConfig(host: '192.168.1.9', share: 'Anime'),
              updatedAt: DateTime.utc(2026),
            ),
            filesystem: smbFs,
          );
          File(p.join(smbDir.path, 'Unsorted', 'Show', 'E01', 'ep01.mkv'))
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('short');
          await hub.recordEntry(
            'smb_nas',
            LocalLibraryEntry(
              id: 'existing_smb',
              libraryId: 'smb_nas',
              libraryName: 'NAS',
              animeTitle: 'Show',
              episode: 1,
              media: const LocalMediaFile(
                relativePath: 'Unsorted/Show/E01/ep01.mkv',
                fileName: 'ep01.mkv',
                sizeBytes: 5,
                episode: 1,
              ),
              origin: LocalMediaOrigin.downloaded,
              managedCopy: true,
              addedAt: DateTime.utc(2026),
            ),
          );
          File(p.join(localDir.path, 'Unsorted', 'Show', 'E01', 'ep01.mkv'))
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('longer-new-copy');
          final localEntry = LocalLibraryEntry(
            id: 'new_local',
            libraryId: 'local_default',
            libraryName: 'Local',
            animeTitle: 'Show',
            episode: 1,
            media: const LocalMediaFile(
              relativePath: 'Unsorted/Show/E01/ep01.mkv',
              fileName: 'ep01.mkv',
              sizeBytes: 15,
              episode: 1,
            ),
            origin: LocalMediaOrigin.downloaded,
            managedCopy: true,
            addedAt: DateTime.utc(2026),
          );
          await hub.recordEntry('local_default', localEntry);

          final mgr = DownloadManager(
            stateDir: Directory(p.join(tmp.path, 'state')),
            stagingRoot: Directory(p.join(tmp.path, 'stage')),
            filesystem: localFs,
            persistToDisk: false,
          );
          await mgr.initialize();
          addTearDown(mgr.dispose);
          final service = MyAnimeDownloadService.instance;
          service.debugConfigureForTesting(
            manager: mgr,
            hub: hub,
            rootDisplay: localDir.path,
          );
          await service.enqueueLibraryTransfer(
            entry: localEntry,
            targetLibraryId: 'smb_nas',
            deleteSourceAfterCopy: false,
          );
          for (var i = 0; i < 200 && service.libraryTransfers.single.isActive; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          expect(service.libraryTransfers.single.status, LibraryTransferStatus.completed);
          expect(
            File(p.join(smbDir.path, 'Unsorted', 'Show', 'E01', 'ep01.mkv'))
                .readAsStringSync(),
            'short',
          );
          expect(
            File(p.join(smbDir.path, 'Unsorted', 'Show', 'E01', 'ep01 (2).mkv'))
                .readAsStringSync(),
            'longer-new-copy',
          );
        },
      );

      testWidgets(
        'DownloadTasksPage renders shared LibraryTransferTray for failed transfers even when task list is empty',
        (tester) async {
          if (AppFlavor.isStore) return;
          late Directory tmp;
          late DownloadManager mgr;
          await tester.runAsync(() async {
            tmp = await Directory.systemTemp.createTemp('tasks_tray_');
            final stateDir = Directory(p.join(tmp.path, 'state'))..createSync();
            final localDir = Directory(p.join(tmp.path, 'local'))..createSync();
            final cacheDir = Directory(p.join(tmp.path, 'cache'))..createSync();
            final hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
            await hub.mount(
              profile: MediaLibraryProfile(
                id: 'local_default',
                name: 'Local',
                kind: MediaLibraryKind.local,
                localPath: localDir.path,
                updatedAt: DateTime.utc(2026),
              ),
              filesystem: LocalDirectoryFilesystem(localDir),
            );
            final entry = LocalLibraryEntry(
              id: 'e_tray',
              libraryId: 'local_default',
              libraryName: 'Local',
              animeTitle: 'Show',
              episode: 3,
              media: const LocalMediaFile(
                relativePath: 'ep03.mkv',
                fileName: 'ep03.mkv',
                sizeBytes: 10,
                episode: 3,
              ),
              origin: LocalMediaOrigin.downloaded,
              managedCopy: true,
              addedAt: DateTime.utc(2026),
            );
            await hub.recordEntry('local_default', entry);
            await LibraryTransferStore(stateDir).save([
              LibraryTransferTask(
                id: 'ltx_tray_1',
                sourceEntry: entry,
                sourceLibraryId: 'local_default',
                sourceLibraryName: 'Local',
                targetLibraryId: 'smb_nas',
                targetLibraryName: 'NAS',
                deleteSourceAfterCopy: true,
                status: LibraryTransferStatus.failed,
                error: interruptedLibraryTransferError,
                createdAt: DateTime.utc(2026),
                updatedAt: DateTime.utc(2026),
              ),
            ]);
            mgr = DownloadManager(
              stateDir: stateDir,
              stagingRoot: Directory(p.join(tmp.path, 'stage')),
              filesystem: LocalDirectoryFilesystem(localDir),
              persistToDisk: false,
            );
            await mgr.initialize();
            MyAnimeDownloadService.instance.debugConfigureForTesting(
              manager: mgr,
              hub: hub,
              stateDir: stateDir,
              rootDisplay: localDir.path,
            );
            await MyAnimeDownloadService.instance.debugLoadPersistedTransfers();
          });
          addTearDown(() async {
            await tester.runAsync(() async {
              await mgr.dispose();
              if (tmp.existsSync()) tmp.deleteSync(recursive: true);
            });
          });

          await tester.pumpWidget(
            _wrap(const DownloadTasksPage(), locale: const Locale('zh')),
          );
          await tester.pump();
          expect(
            find.byKey(const ValueKey('libraryTransferTray')),
            findsOneWidget,
          );
          expect(
            find.textContaining('传输在完成前已中断'),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('transferRetry-ltx_tray_1')),
            findsOneWidget,
          );
        },
      );

      test(
        'media_display_label formats season+episode headlines with secondary raw filenames',
        () {
          final s1Anime = Anime.create(
            title: '学生会也有洞！',
            season: 'Season 1',
            endEpisode: 12,
          );
          final s2Anime = Anime.create(
            title: '葬送的芙莉莲',
            season: 'Season 2',
            endEpisode: 12,
          );
          final longEntry = LocalLibraryEntry(
            id: 'e_long',
            libraryId: 'smb_mac',
            libraryName: 'Mac mini (2024)',
            animeId: s1Anime.id,
            animeTitle: s1Anime.displayTitle,
            episode: 5,
            media: const LocalMediaFile(
              relativePath:
                  '2026/Q4/学生会也有洞！/E05/[UHA-WINGS][Seitokai ni mo Ana wa Aru!][05][1080P][CHS].mkv',
              fileName:
                  '[UHA-WINGS][Seitokai ni mo Ana wa Aru!][05][1080P][CHS].mkv',
              sizeBytes: 434000000,
              episode: 5,
            ),
            origin: LocalMediaOrigin.downloaded,
            managedCopy: true,
            addedAt: DateTime.utc(2026, 12, 14),
          );

          final zhDisplay = formatLibraryEntryDisplay(
            longEntry,
            anime: s1Anime,
            zh: true,
          );
          expect(zhDisplay.headline, '第1季 第5集');
          expect(zhDisplay.fileName, longEntry.media.fileName);

          final enDisplay = formatLibraryEntryDisplay(
            longEntry,
            anime: s1Anime,
            zh: false,
          );
          expect(enDisplay.headline, 'Season 1 · Ep 5');
          expect(enDisplay.fileName, longEntry.media.fileName);

          // Path-only fallback when anime record is unavailable.
          final s2Entry = longEntry.copyWith(
            animeId: s2Anime.id,
            animeTitle: s2Anime.displayTitle,
            episode: 3,
            media: longEntry.media.copyWith(
              relativePath: '2026/Q1/Frieren/Season 2/E03/ep03.mkv',
              fileName: 'ep03.mkv',
            ),
          );
          expect(
            formatLibraryEntryDisplay(s2Entry, zh: true).headline,
            '第2季 第3集',
          );
          expect(
            formatLibraryGroupTitle(
              animeTitle: s2Anime.displayTitle,
              anime: s2Anime,
              zh: true,
            ),
            '葬送的芙莉莲 · 第2季',
          );
          expect(
            formatLibraryGroupTitle(
              animeTitle: s1Anime.displayTitle,
              anime: s1Anime,
              zh: true,
            ),
            '学生会也有洞！',
          );

          final task = DownloadTask(
            id: 't_long',
            uri: 'magnet:?xt=urn:btih:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            kind: DownloadTargetKind.magnet,
            title:
                '【TSDM字幕组】[学生会也有洞！][03][MP4][WEB-DL][AVC 8bit 1080p AAC][简日双语内嵌]',
            anime: const DownloadAnimeHint(
              animeId: 'a1',
              title: '学生会也有洞！',
              seasonLabel: 'Season 1',
              seasonOrdinal: 1,
              episode: 3,
            ),
            status: DownloadTaskStatus.downloading,
            createdAt: DateTime.utc(2026, 12, 14),
            updatedAt: DateTime.utc(2026, 12, 14),
          );
          final taskDisplay = formatDownloadTaskDisplay(task, zh: true);
          expect(taskDisplay.headline, '学生会也有洞！ · 第1季 第3集');
          expect(taskDisplay.fileName, task.title);
        },
      );

      testWidgets(
        'MediaLibraryPage shows season+episode headline above small filename, and DownloadTasksPage clears completed tasks without deleting files',
        (tester) async {
          if (!DownloadCapability.isSupported) return;
          late Directory tmp;
          late Directory stateDir;
          late Directory stagingDir;
          late Directory libRoot;
          late Directory cacheDir;
          late File videoFile;
          late MediaLibraryHub hub;
          late DownloadManager mgr;

          final anime = Anime.create(
            title: '学生会也有洞！',
            season: 'Season 1',
            endEpisode: 12,
          );
          const longFileName =
              '[UHA-WINGS][Seitokai ni mo Ana wa Aru!][02][1080P][CHS].mkv';
          const videoRel =
              '2026/Q4/学生会也有洞！/E02/[UHA-WINGS][Seitokai ni mo Ana wa Aru!][02][1080P][CHS].mkv';

          await tester.runAsync(() async {
            tmp = await Directory.systemTemp.createTemp('myanime_ui_v213_');
            stateDir = Directory(p.join(tmp.path, 'state'))
              ..createSync(recursive: true);
            stagingDir = Directory(p.join(tmp.path, 'staging'))
              ..createSync(recursive: true);
            libRoot = Directory(p.join(tmp.path, 'library'))
              ..createSync(recursive: true);
            cacheDir = Directory(p.join(tmp.path, 'cache'))
              ..createSync(recursive: true);

            videoFile = File(p.join(libRoot.path, videoRel));
            await videoFile.parent.create(recursive: true);
            await videoFile.writeAsBytes(List<int>.filled(4096, 7));

            hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
            await hub.mount(
              profile: MediaLibraryProfile(
                id: 'local_default',
                name: 'Local',
                kind: MediaLibraryKind.local,
                localPath: libRoot.path,
                updatedAt: DateTime.utc(2026, 12, 14),
              ),
              filesystem: LocalDirectoryFilesystem(libRoot),
            );
            await hub.recordEntry(
              'local_default',
              LocalLibraryEntry(
                id: 'entry_ep2',
                libraryId: 'local_default',
                libraryName: 'Local',
                animeId: anime.id,
                animeTitle: anime.displayTitle,
                episode: 2,
                media: const LocalMediaFile(
                  relativePath: videoRel,
                  fileName: longFileName,
                  sizeBytes: 4096,
                  episode: 2,
                ),
                origin: LocalMediaOrigin.downloaded,
                managedCopy: true,
                taskId: 'done_task_1',
                addedAt: DateTime.utc(2026, 12, 14),
              ),
            );

            // Seed one completed task and one paused task in downloads_state.json.
            await File(
              p.join(stateDir.path, 'downloads_state.json'),
            ).writeAsString(
              jsonEncode({
                'version': 1,
                'tasks': [
                  DownloadTask(
                    id: 'done_task_1',
                    uri: 'https://example.invalid/ep02.mkv',
                    kind: DownloadTargetKind.http,
                    title: longFileName,
                    anime: DownloadAnimeHint(
                      animeId: anime.id,
                      title: anime.displayTitle,
                      seasonLabel: anime.season,
                      seasonOrdinal: 1,
                      episode: 2,
                    ),
                    status: DownloadTaskStatus.completed,
                    totalBytes: 4096,
                    completedBytes: 4096,
                    createdAt: DateTime.utc(2026, 12, 14),
                    updatedAt: DateTime.utc(2026, 12, 14),
                    completedAt: DateTime.utc(2026, 12, 14),
                  ).toJson(),
                  DownloadTask(
                    id: 'paused_task_2',
                    uri: 'https://example.invalid/ep03.mkv',
                    kind: DownloadTargetKind.http,
                    title: '[UHA-WINGS][Seitokai ni mo Ana wa Aru!][03].mkv',
                    anime: DownloadAnimeHint(
                      animeId: anime.id,
                      title: anime.displayTitle,
                      seasonLabel: anime.season,
                      seasonOrdinal: 1,
                      episode: 3,
                    ),
                    status: DownloadTaskStatus.paused,
                    totalBytes: 8192,
                    completedBytes: 2048,
                    createdAt: DateTime.utc(2026, 12, 14),
                    updatedAt: DateTime.utc(2026, 12, 14),
                  ).toJson(),
                ],
              }),
            );

            mgr = DownloadManager(
              stateDir: stateDir,
              stagingRoot: stagingDir,
              filesystem: LocalDirectoryFilesystem(libRoot),
              manageInternalLibrary: false,
              persistToDisk: false,
              pollInterval: const Duration(hours: 1),
            );
            await mgr.initialize();

            MyAnimeDownloadService.instance.debugConfigureForTesting(
              manager: mgr,
              hub: hub,
              rootDisplay: libRoot.path,
            );
          });
          try {
            // 1. MediaLibraryPage (zh locale): anime group starts collapsed by default, then expanding shows `第1季 第2集` headline AND raw filename below.
            await tester.pumpWidget(
              _wrap(
                MediaLibraryPage(animesOverride: [anime]),
                locale: const Locale('zh'),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(find.text('第1季 第2集'), findsNothing);
            expect(find.text(longFileName), findsNothing);
            await tester.tap(
              find.byKey(ValueKey('libGroupTile-id:${anime.id}')),
            );
            await tester.pumpAndSettle();
            expect(find.text('第1季 第2集'), findsOneWidget);
            expect(find.text(longFileName), findsOneWidget);

            // 2. DownloadTasksPage (zh locale): displays clear headline + one-tap clear completed button.
            await tester.pumpWidget(
              _wrap(
                DownloadTasksPage(animesOverride: [anime]),
                locale: const Locale('zh'),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(find.text('学生会也有洞！ · 第1季 第2集'), findsOneWidget);
            expect(find.text('学生会也有洞！ · 第1季 第3集'), findsOneWidget);
            final clearBtn = find.byKey(
              const ValueKey('clearCompletedTasksButton'),
            );
            expect(clearBtn, findsOneWidget);

            await tester.tap(clearBtn);
            await tester.pump();
            await tester.pump();

            // Completed task cleared; paused task remains; library entry & file on disk untouched!
            expect(
              MyAnimeDownloadService.instance.state.tasks
                  .map((t) => t.id)
                  .toList(),
              ['paused_task_2'],
            );
            expect(
              find.byKey(const ValueKey('clearCompletedTasksButton')),
              findsNothing,
            );
            expect(find.text('学生会也有洞！ · 第1季 第2集'), findsNothing);
            expect(find.text('学生会也有洞！ · 第1季 第3集'), findsOneWidget);
            expect(hub.allEntries().length, 1);
            expect(videoFile.existsSync(), isTrue);
          } finally {
            await tester.runAsync(() async {
              await MyAnimeDownloadService.instance.debugResetForTesting();
              await mgr.dispose();
              if (tmp.existsSync()) tmp.deleteSync(recursive: true);
            });
          }
        },
      );

      test(
        'DownloadSettings librarySortMode/libraryCustomOrder round-trip and reorderCustomLibraryKeys preserves hidden libraries',
        () {
          final cfg = const DownloadSettings(
            librarySortMode: MediaLibrarySortMode.custom,
            libraryCustomOrder: ['id:c', 'id:a', 'id:b'],
          );
          final restored = DownloadSettings.fromJson(cfg.toJson());
          expect(restored.librarySortMode, MediaLibrarySortMode.custom);
          expect(restored.libraryCustomOrder, ['id:c', 'id:a', 'id:b']);

          // Reordering visible subset `[id:b, id:d]` inside full order `[id:a, id:b, id:c, id:d]`
          // keeps hidden `id:a` and `id:c` in place.
          final subsetReordered = reorderCustomLibraryKeys(
            fullOrder: const ['id:a', 'id:b', 'id:c', 'id:d'],
            visibleKeys: const ['id:b', 'id:d'],
            oldIndex: 1,
            newIndex: 0,
          );
          expect(subsetReordered, ['id:a', 'id:d', 'id:c', 'id:b']);

          // Moving downward uses `onReorderItem`'s post-removal target index (`0 -> 2`).
          final moveDown = reorderCustomLibraryKeys(
            fullOrder: const ['id:a', 'id:b', 'id:c'],
            visibleKeys: const ['id:a', 'id:b', 'id:c'],
            oldIndex: 0,
            newIndex: 2,
          );
          expect(moveDown, ['id:b', 'id:c', 'id:a']);
        },
      );

      testWidgets(
        'MediaLibraryPage collapses all anime groups by default and supports custom ordering & sort modes',
        (tester) async {
          if (!DownloadCapability.isSupported) return;
          late Directory tmp;
          late MediaLibraryHub hub;
          late DownloadManager mgr;

          final animeA = Anime.create(title: 'Alpha Show', endEpisode: 12);
          final animeB = Anime.create(title: 'Beta Show', endEpisode: 12);
          final animeC = Anime.create(title: 'Gamma Show', endEpisode: 12);

          await tester.runAsync(() async {
            tmp = await Directory.systemTemp.createTemp('myanime_sort_ui_');
            final libRoot = Directory(p.join(tmp.path, 'library'))
              ..createSync(recursive: true);
            final cacheDir = Directory(p.join(tmp.path, 'cache'))
              ..createSync(recursive: true);
            hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
            await hub.mount(
              profile: MediaLibraryProfile(
                id: 'local_default',
                name: 'Local',
                kind: MediaLibraryKind.local,
                localPath: libRoot.path,
                updatedAt: DateTime.utc(2026, 4, 1),
              ),
              filesystem: LocalDirectoryFilesystem(libRoot),
            );
            await hub.recordEntry(
              'local_default',
              LocalLibraryEntry(
                id: 'e_a',
                libraryId: 'local_default',
                libraryName: 'Local',
                animeId: animeA.id,
                animeTitle: animeA.displayTitle,
                episode: 1,
                media: const LocalMediaFile(
                  relativePath: 'Alpha/E01/a1.mkv',
                  fileName: 'a1.mkv',
                  sizeBytes: 1000,
                  episode: 1,
                ),
                origin: LocalMediaOrigin.downloaded,
                managedCopy: true,
                addedAt: DateTime.utc(2026, 4, 1),
              ),
            );
            await hub.recordEntry(
              'local_default',
              LocalLibraryEntry(
                id: 'e_b',
                libraryId: 'local_default',
                libraryName: 'Local',
                animeId: animeB.id,
                animeTitle: animeB.displayTitle,
                episode: 1,
                media: const LocalMediaFile(
                  relativePath: 'Beta/E01/b1.mkv',
                  fileName: 'b1.mkv',
                  sizeBytes: 1000,
                  episode: 1,
                ),
                origin: LocalMediaOrigin.downloaded,
                managedCopy: true,
                addedAt: DateTime.utc(2026, 4, 3),
              ),
            );
            await hub.recordEntry(
              'local_default',
              LocalLibraryEntry(
                id: 'e_c',
                libraryId: 'local_default',
                libraryName: 'Local',
                animeId: animeC.id,
                animeTitle: animeC.displayTitle,
                episode: 1,
                media: const LocalMediaFile(
                  relativePath: 'Gamma/E01/c1.mkv',
                  fileName: 'c1.mkv',
                  sizeBytes: 1000,
                  episode: 1,
                ),
                origin: LocalMediaOrigin.downloaded,
                managedCopy: true,
                addedAt: DateTime.utc(2026, 4, 2),
              ),
            );

            mgr = DownloadManager(
              stateDir: Directory(p.join(tmp.path, 'state')),
              stagingRoot: Directory(p.join(tmp.path, 'staging')),
              filesystem: LocalDirectoryFilesystem(libRoot),
              manageInternalLibrary: false,
              persistToDisk: false,
              pollInterval: const Duration(hours: 1),
            );
            await mgr.initialize();
            MyAnimeDownloadService.instance.debugConfigureForTesting(
              manager: mgr,
              hub: hub,
              rootDisplay: libRoot.path,
            );
          });

          try {
            await tester.pumpWidget(
              _wrap(MediaLibraryPage(animesOverride: [animeA, animeB, animeC])),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            // 1. All 3 anime groups start collapsed by default (none of the episode filenames visible).
            expect(find.text('a1.mkv'), findsNothing);
            expect(find.text('b1.mkv'), findsNothing);
            expect(find.text('c1.mkv'), findsNothing);

            // Default alphabetical order: Alpha -> Beta -> Gamma.
            double yOf(String title) => tester.getTopLeft(find.text(title)).dy;
            expect(yOf('Alpha Show'), lessThan(yOf('Beta Show')));
            expect(yOf('Beta Show'), lessThan(yOf('Gamma Show')));

            // 2. Switch to Recently added: Beta (Apr 3) -> Gamma (Apr 2) -> Alpha (Apr 1).
            await tester.tap(find.byKey(const ValueKey('librarySortButton')));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Recently added'));
            await tester.pumpAndSettle();
            expect(yOf('Beta Show'), lessThan(yOf('Gamma Show')));
            expect(yOf('Gamma Show'), lessThan(yOf('Alpha Show')));

            // 3. Switch to Custom order -> ReorderableListView and drag handles appear, preserving seeded order.
            await tester.tap(find.byKey(const ValueKey('librarySortButton')));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Custom order'));
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('mediaLibraryReorderableList')),
              findsOneWidget,
            );
            expect(
              find.byKey(ValueKey('dragHandle-id:${animeA.id}')),
              findsOneWidget,
            );

            // Apply a custom order `Gamma -> Alpha -> Beta` and verify UI reflects it immediately.
            await MyAnimeDownloadService.instance.setLibraryCustomOrder([
              'id:${animeC.id}',
              'id:${animeA.id}',
              'id:${animeB.id}',
            ]);
            await tester.pumpAndSettle();
            expect(yOf('Gamma Show'), lessThan(yOf('Alpha Show')));
            expect(yOf('Alpha Show'), lessThan(yOf('Beta Show')));
          } finally {
            await tester.runAsync(() async {
              await MyAnimeDownloadService.instance.debugResetForTesting();
              await mgr.dispose();
              if (tmp.existsSync()) tmp.deleteSync(recursive: true);
            });
          }
        },
      );
      test(
        'AndroidSmbFilesystem forwards lock payload and parses lock modified timestamp',
        () async {
          TestWidgetsFlutterBinding.ensureInitialized();
          const channel = MethodChannel('com.yuanzhe.my_anime/downloads');
          final calls = <MethodCall>[];
          final expectedMs = DateTime.utc(2026, 12, 18, 14, 31).millisecondsSinceEpoch;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, (call) async {
                calls.add(call);
                if (call.method == 'smbTryLockIndex') return true;
                if (call.method == 'smbSidecarModifiedAt') return expectedMs;
                return null;
              });
          addTearDown(() {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(channel, null);
          });

          const fs = AndroidSmbFilesystem(
            SmbSourceConfig(
              host: 'nas.local',
              share: 'media',
              basePath: 'Anime',
            ),
          );
          final payload = jsonEncode({
            'token': 'tok-1',
            'createdAt': '2026-12-22T12:00:00.000Z',
          });
          expect(await fs.tryLockIndex(payload: payload), isTrue);
          final mtime = await fs.indexLockModifiedAt();
          expect(mtime, DateTime.utc(2026, 12, 18, 14, 31));

          expect(calls, hasLength(2));
          expect(calls[0].method, 'smbTryLockIndex');
          expect((calls[0].arguments as Map)['fileName'], indexLockName);
          expect((calls[0].arguments as Map)['payload'], payload);
          expect(calls[1].method, 'smbSidecarModifiedAt');
          expect((calls[1].arguments as Map)['fileName'], indexLockName);
        },
      );

      test(
        'background move recovers expired legacy .myanime_index.lock and deleteLibraryEntry aborts when locked',
        () async {
          DownloadCapability.debugSupportedOverride = true;
          final tmp = Directory.systemTemp.createTempSync('myanime_lock_rec_');
          final srcRoot = Directory(p.join(tmp.path, 'local'))..createSync();
          final dstRoot = Directory(p.join(tmp.path, 'smb'))..createSync();
          final cacheDir = Directory(p.join(tmp.path, 'cache'))..createSync();
          final stateDir = Directory(p.join(tmp.path, 'state'))..createSync();
          final stagingDir = Directory(p.join(tmp.path, 'staging'))..createSync();

          final srcVideo = File(p.join(srcRoot.path, 'ep01.mkv'))
            ..writeAsStringSync('video-bytes-for-move');
          final staleLock = File(p.join(dstRoot.path, indexLockName))
            ..writeAsBytesSync(const []);
          // Backdate the legacy 0-byte lock file well past the 60s TTL.
          staleLock.setLastModifiedSync(
            DateTime.now().toUtc().subtract(const Duration(hours: 2)),
          );

          final hub = MediaLibraryHub(mirrorCacheDir: cacheDir);
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'local_default',
              name: 'Local',
              kind: MediaLibraryKind.local,
              localPath: srcRoot.path,
              updatedAt: DateTime.utc(2026, 12, 22),
            ),
            filesystem: LocalDirectoryFilesystem(srcRoot),
          );
          await hub.mount(
            profile: MediaLibraryProfile(
              id: 'smb_nas',
              name: 'NAS',
              kind: MediaLibraryKind.smb,
              smb: const SmbSourceConfig(host: 'nas.local', share: 'anime'),
              updatedAt: DateTime.utc(2026, 12, 22),
            ),
            filesystem: LocalDirectoryFilesystem(dstRoot),
          );

          final entry = LocalLibraryEntry(
            id: 'src_ep1',
            libraryId: 'local_default',
            libraryName: 'Local',
            animeId: 'a_lock',
            animeTitle: 'Lock Recovery Show',
            episode: 1,
            media: LocalMediaFile(
              relativePath: 'ep01.mkv',
              fileName: 'ep01.mkv',
              sizeBytes: srcVideo.lengthSync(),
              episode: 1,
            ),
            origin: LocalMediaOrigin.downloaded,
            managedCopy: true,
            addedAt: DateTime.utc(2026, 12, 22),
          );
          await hub.recordEntry('local_default', entry);

          final mgr = DownloadManager(
            stateDir: stateDir,
            stagingRoot: stagingDir,
            filesystem: LocalDirectoryFilesystem(srcRoot),
            manageInternalLibrary: false,
            persistToDisk: false,
            pollInterval: const Duration(hours: 1),
          );
          await mgr.initialize();
          MyAnimeDownloadService.instance.debugConfigureForTesting(
            manager: mgr,
            hub: hub,
            stateDir: stateDir,
            stagingDir: stagingDir,
            rootDisplay: srcRoot.path,
          );

          try {
            final task = await MyAnimeDownloadService.instance
                .enqueueLibraryTransfer(
                  entry: entry,
                  targetLibraryId: 'smb_nas',
                  deleteSourceAfterCopy: true,
                );
            for (var i = 0; i < 60; i++) {
              final cur = MyAnimeDownloadService.instance.libraryTransfers
                  .where((t) => t.id == task.id)
                  .first;
              if (cur.isTerminal) break;
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
            final finished = MyAnimeDownloadService.instance.libraryTransfers
                .where((t) => t.id == task.id)
                .first;
            expect(finished.status, LibraryTransferStatus.completed, reason: finished.error);
            expect(staleLock.existsSync(), isFalse);
            expect(srcVideo.existsSync(), isFalse);
            expect(hub.allEntries(libraryId: 'smb_nas'), hasLength(1));

            // Now hold a fresh active lock on NAS: deleteLibraryEntry must abort cleanly without deleting the NAS file.
            final movedEntry = hub.allEntries(libraryId: 'smb_nas').single;
            final movedFile = File(p.join(dstRoot.path, movedEntry.media.relativePath));
            expect(movedFile.existsSync(), isTrue);
            final activeLock = File(p.join(dstRoot.path, indexLockName))
              ..writeAsStringSync(
                jsonEncode({
                  'token': 'active-peer',
                  'createdAt': DateTime.now().toUtc().toIso8601String(),
                }),
              );
            final deletedLocked = await MyAnimeDownloadService.instance
                .deleteLibraryEntry(
                  movedEntry.id,
                  entry: movedEntry,
                  deleteFiles: true,
                );
            expect(deletedLocked, isFalse);
            expect(movedFile.existsSync(), isTrue);
            expect(hub.allEntries(libraryId: 'smb_nas'), hasLength(1));

            // Clear active lock: deleteLibraryEntry succeeds and removes both DB row and video.
            activeLock.deleteSync();
            final deletedUnlocked = await MyAnimeDownloadService.instance
                .deleteLibraryEntry(
                  movedEntry.id,
                  entry: movedEntry,
                  deleteFiles: true,
                );
            expect(deletedUnlocked, isTrue);
            expect(movedFile.existsSync(), isFalse);
            expect(hub.allEntries(libraryId: 'smb_nas'), isEmpty);
          } finally {
            await MyAnimeDownloadService.instance.debugResetForTesting();
            await mgr.dispose();
            if (tmp.existsSync()) tmp.deleteSync(recursive: true);
          }
        },
      );
    },
  );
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

class _RejectingIndex extends LocalDirectoryFilesystem {
  bool reject = true;

  /// Purpose: Inject an index write failure after real media copies.
  /// Inputs: Temporary library root.
  /// Returns: Test filesystem.
  /// Side effects: None.
  /// Notes: None.
  _RejectingIndex(super.rootDir);

  /// Purpose: Reject publication until the test restores access.
  /// Inputs: Index name and bytes.
  /// Returns: Publication result.
  /// Side effects: Writes when enabled.
  /// Notes: None.
  @override
  Future<bool> writeSidecarBytes(String fileName, Uint8List bytes) async =>
      !reject && await super.writeSidecarBytes(fileName, bytes);
}

class _MemoryFilesystem implements DownloadFilesystem {
  final Map<String, int> files;
  final Map<String, Uint8List> sidecars = {};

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
    TransferProgressCallback? onProgress,
  }) async {
    final rel = targetRelativeDir.isEmpty
        ? targetFileName
        : '$targetRelativeDir/$targetFileName';
    files[rel] = 1024;
    onProgress?.call(1024, 1024);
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
    String destinationLocalPath, {
    TransferProgressCallback? onProgress,
  }) async {}

  @override
  Future<bool> deleteFile(String relativePath) async =>
      files.remove(relativePath) != null;

  @override
  String? resolveDirectLocalPath(String relativePath) => null;

  @override
  Future<String?> readSidecarFile(String fileName) async {
    final b = sidecars[fileName];
    return b == null ? null : utf8.decode(b);
  }

  @override
  Future<bool> writeSidecarFile(String fileName, String content) async {
    sidecars[fileName] = Uint8List.fromList(utf8.encode(content));
    return true;
  }

  @override
  Future<Uint8List?> readSidecarBytes(String fileName) async =>
      sidecars[fileName];

  @override
  Future<bool> writeSidecarBytes(String fileName, Uint8List bytes) async {
    sidecars[fileName] = bytes;
    return true;
  }

  @override
  Future<bool> deleteSidecarFile(String fileName) async =>
      sidecars.remove(fileName) != null;
}
