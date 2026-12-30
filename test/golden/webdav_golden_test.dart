// Golden (characterization) harness for MyAnime.
//
// Drives the REAL, unmodified `WebDAVService` / `BackupService` /
// `ImportExportService` against an in-memory fake WebDAV server, recording the
// exact request sequence and on-disk formats into golden files. This is PLAN
// task P0.2: post-extraction (Phase 3), the new shared engine must reproduce
// these identical sequences (invariants I1-I3). Re-run / re-record with:
//   flutter test test/golden/webdav_golden_test.dart            (verify)
//   flutter test --dart-define=GOLDEN_RECORD=true test/golden/webdav_golden_test.dart  (record)
// (must be literally `true` — bool.fromEnvironment treats `1` as false, so the
// run silently stays in verify mode.)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:myapps_data/myapps_data.dart' as shared;

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_anime/l10n/app_localizations.dart';
import 'package:my_anime/app/flavor.dart';
import 'package:my_anime/features/anime/services/metadata_update_service.dart';
import 'package:my_anime/features/anime/models/anime.dart'
    show AnimeExternalMeta;
import 'package:my_anime/features/anime/services/anime_storage.dart';
import 'package:my_anime/features/profile/services/profile_store.dart';
import 'package:my_anime/shared/views/webdav_config_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show StreamedResponse;
import 'package:http/src/client.dart' show runWithClient;
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:my_anime/shared/services/backup_service.dart';
import 'package:my_anime/app/data_modules.dart';
import 'package:myapps_data/myapps_data.dart'
    show
        Replica,
        ReplicaTimeline,
        ReplicaSource,
        ReplicaSetupException,
        ReplicaSetupIssue,
        ReplicaActivation,
        MyAppsWebDavSyncActions;
import 'package:my_anime/shared/services/import_export_service.dart';
import 'package:my_anime/shared/services/webdav_service.dart';
import 'package:my_anime/shared/services/webdav_privacy.dart';

import 'fake_webdav_server.dart';
import 'request_recorder.dart';

/// Whether to rewrite goldens instead of verifying them.
const bool _record = bool.fromEnvironment('GOLDEN_RECORD', defaultValue: false);

/// Fake application-documents provider (pattern from existing app tests).
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.documentsPath);
  final String documentsPath;
  @override
  Future<String?> getApplicationDocumentsPath() async => documentsPath;
}

/// Fixed WebDAV config pointing at the fake server.
WebDAVConfig _config() => const WebDAVConfig(
  serverUrl: 'https://golden.test/dav/files/u',
  username: 'u',
  password: 'p',
  remotePath: '/MyAnime',
);

/// One scenario sandbox: a fresh temp dir + fresh fake server + recorder.
class _Sandbox {
  _Sandbox(this.dir, this.server, this.recorder);
  final Directory dir;
  final FakeWebDAVServer server;
  final RequestRecorder recorder;

  String get appDir => p.join(dir.path, 'MyAnime');

  /// Remote path for a data file (server keys on full request path).
  String remote(String name) => '/dav/files/u/MyAnime/$name';

  Future<File> dataFile() async => File(p.join(appDir, 'anime_data.json'));

  Future<void> writeLocalData(String json) async {
    await Directory(appDir).create(recursive: true);
    await (await dataFile()).writeAsString(json);
  }

  String transcript() => GoldenTranscript(recorder.exchanges).render();
}

/// Minimal valid anime_data.json with [animes] as raw record maps.
String _animeData(List<Map<String, dynamic>> animes) =>
    const JsonEncoder.withIndent('  ').convert({'animes': animes});

Map<String, dynamic> _anime(
  String id,
  String title,
  String modifiedAt, {
  String? coverImage,
}) => {
  'id': id,
  'title': title,
  'createdAt': modifiedAt,
  'modifiedAt': modifiedAt,
  'coverImage': ?coverImage,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final goldensDir = Directory(p.join('test', 'golden', 'goldens', 'myanime'));

  Future<_Sandbox> newSandbox() async {
    final dir = await Directory.systemTemp.createTemp('myanime_golden_');
    PathProviderPlatform.instance = _FakePathProvider(dir.path);
    await WebDavPrivacy.store.acknowledge(WebDavPrivacy.noticeVersion);
    final server = FakeWebDAVServer();
    final recorder = RequestRecorder(server);
    return _Sandbox(dir, server, recorder);
  }

  Future<void> expectGolden(_Sandbox sb, String name) async {
    final file = File(p.join(goldensDir.path, '$name.txt'));
    final mismatch = await GoldenMatcher(
      file,
      record: _record,
    ).check(sb.transcript());
    expect(mismatch, isNull, reason: 'golden "$name" mismatch:\n$mismatch');
  }

  /// Run `body` against the fake server inside the recording zone.
  Future<T> zone<T>(_Sandbox sb, Future<T> Function() body) =>
      runWithClient(body, () => sb.recorder);

  test(
    'v2 activates the live stores, synchronizes a real edit and restarts offline',
    () async {
      final sb = await newSandbox();
      addTearDown(() => sb.dir.delete(recursive: true));
      final workspace = animeWorkspace;
      addTearDown(workspace.close);
      final config = _config();
      final data = {
        animeDataFileName: _animeData([
          _anime('a1', 'Example', '2026-01-01T00:00:00Z'),
        ]),
        playbackProgressFileName: '{"entries":{},"version":1}',
        recommendationsFileName: '{"hidden":[],"related":{}}',
        profileFileName: '{"displayName":"Example"}',
        mediaSourcesFileName: '{"sources":{}}',
      };
      await Directory(sb.appDir).create(recursive: true);
      for (final entry in data.entries) {
        await File(p.join(sb.appDir, entry.key)).writeAsString(entry.value);
      }
      await WebDAVService.saveConfig(config.copyWith(autoSync: true));
      await zone(sb, () async {
        expect(
          await workspace.inspect(config, authorized: WebDavPrivacy.allowed),
          isNull,
        );
        final preview = await workspace.prepare(
          config,
          ReplicaSource.local,
          authorized: WebDavPrivacy.allowed,
        );
        try {
          expect(
            preview.counts.keys.toSet(),
            animeModuleRegistry.byModuleId.keys.toSet(),
          );
          await preview.activate();
        } finally {
          await preview.dispose();
        }
        expect((await WebDAVService.loadConfig())!.autoSync, isFalse);
        expect(sb.server.files.containsKey(sb.remote('v2/ROOT.json')), isTrue);
        expect((await WebDAVService.forceUpload(config)).success, isFalse);
        expect((await WebDAVService.forceDownload(config)).success, isFalse);
        final before = workspace.state.value!.revision;
        await AnimeStorage.updateRecord(
          'a1',
          (record) => record.copyWith(title: 'Edited'),
        );
        expect(workspace.state.value!.revision, before + 1);
        await ProfileStore.setName('Offline name');
        expect(workspace.state.value!.pending, greaterThan(0));
        await workspace.close();
        expect((await ProfileStore.load()).displayName, 'Offline name');
        expect((await AnimeStorage.load()).animes.single.title, 'Edited');
        final sync = await WebDAVService.sync(config);
        expect(sync.success, isTrue, reason: sync.error);
        expect(workspace.state.value!.pending, 0);
        final previous = sb.recorder.exchanges.length;
        expect((await WebDAVService.sync(config)).success, isTrue);
        expect(sb.recorder.exchanges.length, previous + 1);
        expect(sb.recorder.exchanges.last.path, endsWith('CURRENT.json'));
        for (final entry in data.entries) {
          expect(
            await File(p.join(sb.appDir, entry.key)).readAsString(),
            entry.value,
          );
        }
        expect(
          sb.server.files.keys.every(
            (path) => path.startsWith(sb.remote('v2/')),
          ),
          isTrue,
        );
      });
    },
  );

  test(
    'a metadata save during review is detected even with the same modifiedAt',
    () async {
      final sb = await newSandbox();
      addTearDown(() => sb.dir.delete(recursive: true));
      addTearDown(animeWorkspace.close);
      const stamp = '2026-01-01T00:00:00Z';
      await sb.writeLocalData(_animeData([_anime('one', 'Fixture', stamp)]));
      await zone(sb, () async {
        final config = _config();
        await animeWorkspace.inspect(config, authorized: WebDavPrivacy.allowed);
        final draft = await animeWorkspace.prepare(
          config,
          ReplicaSource.local,
          authorized: WebDavPrivacy.allowed,
        );
        try {
          expect(
            await AnimeStorage.patchExternalMeta({
              'one': const AnimeExternalMeta(
                titleEn: 'Updated by the metadata service',
              ),
            }),
            isTrue,
          );
          expect(
            (await AnimeStorage.load()).animes.single.modifiedAt,
            DateTime.parse(stamp),
          );
          await expectLater(
            draft.activate(),
            throwsA(
              isA<ReplicaSetupException>()
                  .having(
                    (e) => e.issue,
                    'reason',
                    ReplicaSetupIssue.localChanged,
                  )
                  .having((e) => e.module, 'module', animeModuleId),
            ),
          );
          expect(sb.server.files, isEmpty);
          expect(animeWorkspace.state.value, isNull);
        } finally {
          await draft.dispose();
        }
        final latest = await animeWorkspace.prepare(
          config,
          ReplicaSource.local,
          authorized: WebDavPrivacy.allowed,
        );
        try {
          await latest.activate();
          expect(
            (await AnimeStorage.load()).animes.single.externalMeta?.titleEn,
            'Updated by the metadata service',
          );
        } finally {
          await latest.dispose();
        }
      });
    },
  );

  test(
    'metadata resumes after the last preview and stays stopped if disabled',
    () async {
      final sb = await newSandbox();
      addTearDown(() => sb.dir.delete(recursive: true));
      final service = MetadataUpdateService.instance;
      addTearDown(service.stop);
      final timers = <Timer>[];
      await runZoned(
        () async {
          await service.start();
          expect(
            timers.where((t) => t.isActive),
            hasLength(AppFlavor.isFull ? 1 : 0),
          );
          final first = await service.pauseForPreview();
          final second = await service.pauseForPreview();
          expect(timers.where((t) => t.isActive), isEmpty);
          first();
          first();
          expect(timers.where((t) => t.isActive), isEmpty);
          second();
          expect(
            timers.where((t) => t.isActive),
            hasLength(AppFlavor.isFull ? 1 : 0),
          );
          final last = await service.pauseForPreview();
          await service.stop();
          last();
          expect(timers.where((t) => t.isActive), isEmpty);
        },
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            // Keep scheduled network work inert even on a slow test host.
            if (duration.inSeconds != 3 && duration.inSeconds != 5) {
              return parent.createTimer(zone, duration, callback);
            }
            final timer = parent.createTimer(
              zone,
              const Duration(hours: 1),
              callback,
            );
            timers.add(timer);
            return timer;
          },
        ),
      );
    },
  );

  // Keep the application's singleton write queue on one test clock across locales.
  testWidgets('open v2 wizard and activate an isolated library for each locale', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      final labels = await AppLocalizations.delegate.load(locale);
      final sb = (await tester.runAsync(newSandbox))!;
      addTearDown(() => sb.dir.delete(recursive: true));
      try {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 780);
        addTearDown(tester.view.reset);
        await tester.runAsync(() => WebDAVService.saveConfig(_config()));
        await zone(sb, () async {
          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!,
              ),
              home: const WebDAVConfigPage(),
            ),
          );
          Future<void> waitFor(Finder finder) async {
            for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 10)),
              );
              await tester.pump(const Duration(milliseconds: 40));
            }
            expect(
              finder,
              findsWidgets,
              reason: tester
                  .widgetList<Text>(find.byType(Text))
                  .map((t) => t.data)
                  .join(' '),
            );
            await tester.pump(const Duration(milliseconds: 450));
          }

          Future<void> press(String key) async {
            final button = find.byKey(ValueKey(key));
            await waitFor(button);
            await tester.ensureVisible(button);
            await tester.pump();
            await tester.tap(button);
            await tester.pump();
          }

          await waitFor(find.byKey(const ValueKey('replica-open')));
          expect(find.byType(MyAppsWebDavSyncActions), findsNothing);
          expect(find.byType(shared.MyAppsWebDavAutoSync), findsNothing);
          expect(
            labels.replicaTitle,
            isNot(matches(RegExp(r'v[12]|新版|旧版|舊版', caseSensitive: false))),
          );
          await press('replica-open');
          expect(find.textContaining('/v2/'), findsNothing);
          expect(sb.recorder.exchanges, isEmpty);
          sb.server.injectFault(
            (method, path) => method == 'PUT' && path.contains('/v2/probe-'),
            () => StreamedResponse(
              Stream.value(utf8.encode('private response body')),
              423,
            ),
          );
          await press('replica-next');
          await waitFor(
            find.text(
              '${labels.replicaCheck} · PUT · HTTP 423\n${labels.replicaLocked}',
            ),
          );
          expect(find.textContaining('private response body'), findsNothing);
          expect(sb.server.files, isEmpty);
          expect(animeWorkspace.state.value, isNull);
          sb.server.clearFaults();
          await press('replica-next');
          await press('replica-legacy');
          await waitFor(find.textContaining(labels.replicaLegacyEmpty));
          expect(find.byKey(const ValueKey('replica-local')), findsOneWidget);
          final probeCount = sb.recorder.exchanges
              .where((e) => e.path.contains('/probe-'))
              .length;
          await press('replica-local');
          await waitFor(find.text(labels.replicaInitialize));
          await tester.runAsync(
            () => sb.writeLocalData(
              _animeData([_anime('edited', 'Updated', '2026-01-01T00:00:00Z')]),
            ),
          );
          await press('replica-next');
          await waitFor(find.textContaining(labels.replicaLocalChanged));
          expect(find.text(labels.replicaRefresh), findsOneWidget);
          expect(find.text('3 / 3'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('replica-change-source')),
            findsOneWidget,
          );
          expect(find.byKey(const ValueKey('replica-local')), findsNothing);
          expect(animeWorkspace.state.value, isNull);
          expect(sb.server.files, isEmpty);
          await press('replica-next');
          expect(find.text('3 / 3'), findsOneWidget);
          await waitFor(find.text(labels.replicaInitialize));
          expect(
            sb.server.files.containsKey(sb.remote('v2/ROOT.json')),
            isFalse,
          );
          await press('replica-next');
          await waitFor(find.text(labels.replicaReady));
          expect(
            sb.recorder.exchanges
                .where((e) => e.path.contains('/probe-'))
                .length,
            probeCount,
          );
          expect(animeWorkspace.state.value?.dataset, isNotNull);
          final actions = find.byType(MyAppsWebDavSyncActions);
          await tester.scrollUntilVisible(
            actions,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          expect(
            tester.widget<MyAppsWebDavSyncActions>(actions).syncLabel,
            labels.settingsWebDAVSyncNow,
          );
          expect(find.byIcon(Icons.upload), findsNothing);
          expect(find.byIcon(Icons.download), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        });
      } finally {
        var closed = false;
        final closing = animeWorkspace.close().whenComplete(
          () => closed = true,
        );
        for (var turn = 0; turn < 150 && !closed; turn++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(closed, isTrue);
        await closing;
      }
    }
  });

  test(
    'v2 candidate preserves all five modules and rejects SMB secrets',
    () async {
      final dir = await Directory.systemTemp.createTemp('anime-replica-');
      addTearDown(() => dir.delete(recursive: true));
      final db = await Replica.open(
        Directory(p.join(dir.path, 'live')),
        appId: 'myanime',
      );
      addTearDown(db.close);
      final data = {
        animeDataFileName: _animeData([
          _anime('a1', 'Example', '2026-01-01T00:00:00Z'),
        ]),
        playbackProgressFileName: '{"entries":{},"version":1}',
        recommendationsFileName: '{"hidden":[],"related":{}}',
        profileFileName: '{"displayName":"Example"}',
        mediaSourcesFileName: '{"sources":{}}',
      };
      expect(
        () => animeReplicaMigration.split(
          mediaSourcesModuleId,
          '{"sources":{"s":{"smb":{"password":"fixture"}}}}',
        ),
        throwsFormatException,
      );
      await animeReplicaMigration.importInto(
        db,
        readModule: (name) async => data[name],
        readImage: (_) async => throw StateError('Unexpected image'),
      );
      final timeline = ReplicaTimeline(
        db,
        Directory(p.join(dir.path, 'archive')),
      );
      final point = (await timeline.archive())!;
      final snapshot = await timeline.preview(point.id);
      final previous = BackupService.appDirProvider;
      addTearDown(() {
        BackupService.appDirProvider = previous;
      });
      BackupService.appDirProvider = () async => dir;
      for (final entry in data.entries) {
        await File(p.join(dir.path, entry.key)).writeAsString(entry.value);
      }
      final item = (await BackupService.createBackup())!;
      expect(await BackupService.getBackupModules(item), hasLength(5));
      expect(
        (await BackupService.listBackups()).single.changedRecords,
        isNotNull,
      );
      expect((await BackupService.restoreBackup(item)).ok, isTrue);
      for (final module in animeModuleRegistry.modules) {
        expect(
          jsonDecode(
            animeReplicaMigration.document(module.moduleId, snapshot.rows)!,
          ),
          jsonDecode(data[module.fileName]!),
          reason: module.moduleId,
        );
      }
    },
  );

  test(
    'a saved connection cannot start file sync or overwrite either side',
    () async {
      final sb = await newSandbox();
      addTearDown(() => sb.dir.delete(recursive: true));
      final config = _config().copyWith(autoSync: true);
      await WebDAVService.saveConfig(config);
      await zone(sb, () async {
        expect((await WebDAVService.sync(config)).success, isFalse);
        expect((await WebDAVService.forceUpload(config)).success, isFalse);
        expect((await WebDAVService.forceDownload(config)).success, isFalse);
      });
      expect(sb.recorder.exchanges, isEmpty);
      expect(sb.server.files, isEmpty);
    },
  );

  // Retain the file-engine transcripts independently of the application entry point.
  final fileEngine = shared.WebDavSyncEngine(
    storage: const AnimeStorageAdapter(),
    modules: animeModuleRegistry,
    defaultRemotePath: animeDefaultRemotePath,
  );

  group('webdav sync request-sequence goldens', () {
    test('first sync (local data, empty remote)', () async {
      final sb = await newSandbox();
      await sb.writeLocalData(
        _animeData([_anime('a1', 'Frieren', '2026-07-01T00:00:00.000Z')]),
      );
      final result = await zone(sb, () => fileEngine.sync(_config()));
      expect(result.success, isTrue, reason: result.error);
      await expectGolden(sb, 'sync_first');
      // Remote now holds the uploaded data + base snapshot written.
      expect(
        sb.server.readText(sb.remote('anime_data.json')),
        contains('Frieren'),
      );
      await sb.dir.delete(recursive: true);
    });

    test('true conflict then finalize', () async {
      final sb = await newSandbox();
      final base = _animeData([
        _anime('a1', 'Frieren', '2026-07-01T00:00:00.000Z'),
      ]);
      final local = _animeData([
        _anime('a1', 'Frieren Local', '2026-07-05T00:00:00.000Z'),
      ]);
      final remote = _animeData([
        _anime('a1', 'Frieren Remote', '2026-07-06T00:00:00.000Z'),
      ]);
      await sb.writeLocalData(local);
      sb.server.seed(sb.remote('anime_data.json'), remote);
      final baseDir = Directory(p.join(sb.appDir, '.sync_base'));
      await baseDir.create(recursive: true);
      await File(p.join(baseDir.path, 'anime_data.json')).writeAsString(base);

      // Recovery is offered only for an unresolved operation on this endpoint.
      final module = animeModuleRegistry.modules.first;
      await const shared.SyncJournalStore().writePendingConflicts(
        Directory(sb.appDir),
        [
          shared.PersistedPendingConflict(
            moduleId: module.moduleId,
            fileName: module.fileName,
            conflictIds: const ['pending'],
            localHash: 'local',
            remoteHash: 'remote',
            detectedAt: DateTime.utc(2026),
          ),
        ],
      );
      expect(await animeWorkspace.needsRecovery(), isTrue);
      final syncResult = await zone(sb, () => WebDAVService.sync(_config()));
      expect(
        syncResult.pending,
        isNotNull,
        reason: 'both-changed-different must conflict',
      );

      // Resolve: choose the remote record for the conflicted id.
      final conflict = syncResult.pending!.allConflicts.single;
      final resolutions = {conflict.id: conflict.remoteRecord};
      final fin = await zone(
        sb,
        () => WebDAVService.finalizePendingSync(
          _config(),
          syncResult.pending!,
          resolutions,
        ),
      );
      expect(fin, isTrue);
      expect(await animeWorkspace.needsRecovery(), isFalse);
      await expectGolden(sb, 'sync_conflict_finalize');
      expect(
        sb.server.readText(sb.remote('anime_data.json')),
        contains('Frieren Remote'),
      );
      await sb.dir.delete(recursive: true);
    });

    test('force upload', () async {
      final sb = await newSandbox();
      final local = _animeData([
        _anime('a1', 'Frieren', '2026-07-01T00:00:00.000Z'),
      ]);
      await sb.writeLocalData(local);
      // Remote has different (older) content that force upload must overwrite.
      sb.server.seed(
        sb.remote('anime_data.json'),
        _animeData([_anime('a9', 'Stale', '2020-01-01T00:00:00.000Z')]),
      );
      final result = await zone(sb, () => fileEngine.forceUpload(_config()));
      expect(result.success, isTrue, reason: result.error);
      await expectGolden(sb, 'force_upload');
      expect(
        sb.server.readText(sb.remote('anime_data.json')),
        contains('Frieren'),
      );
      await sb.dir.delete(recursive: true);
    });
  });

  group('backup goldens (on-disk format)', () {
    test('recover an existing bundle with a deduplicated cover', () async {
      final sb = await newSandbox();
      BackupService.appDirProvider = () async => Directory(sb.appDir);
      BackupService.autoBackupEnabled = false;
      await sb.writeLocalData(
        _animeData([_anime('a1', 'Frieren', '2026-07-01T00:00:00.000Z')]),
      );
      final imgDir = Directory(p.join(sb.appDir, 'images'));
      await imgDir.create(recursive: true);
      await File(p.join(imgDir.path, 'cover1.jpg')).writeAsBytes([1, 2, 3]);

      final blobDir = Directory(p.join(sb.appDir, 'backups', 'blobs'));
      await blobDir.create(recursive: true);
      final blob = '${shared.sha256BytesHex([1, 2, 3])}.jpg';
      await File(p.join(blobDir.path, blob)).writeAsBytes([1, 2, 3]);
      final bundle = {
        '_backupFormat': 2,
        'anime_data.json': await (await sb.dataFile()).readAsString(),
        '_imageRefs': {'images/cover1.jpg': blob},
      };
      final backup = File(
        p.join(blobDir.parent.path, 'backup_20240101_120000.json'),
      );
      await backup.writeAsString(jsonEncode(bundle));
      await imgDir.delete(recursive: true);
      expect((await BackupService.restoreBackup(backup)).ok, isTrue);
      expect(await File(p.join(imgDir.path, 'cover1.jpg')).readAsBytes(), [
        1,
        2,
        3,
      ]);
      final blobs = await blobDir
          .list()
          .where((e) => e is File)
          .map((e) => p.basename(e.path))
          .toList();
      blobs.sort();
      final golden = StringBuffer()
        ..writeln('backupFormat: ${bundle['_backupFormat']}')
        ..writeln('topLevelKeys: ${(bundle.keys.toList()..sort()).join(',')}')
        ..writeln('hasImageRefs: ${bundle.containsKey('_imageRefs')}')
        ..writeln(
          'imageRefKeys: '
          '${((bundle['_imageRefs'] as Map?)?.keys.toList() ?? [])}',
        )
        ..writeln('dataIsString: ${bundle['anime_data.json'] is String}')
        ..writeln(
          'blobs: ${blobs.map((b) => b.replaceAll(RegExp('[0-9a-f]{64}'), '<sha256>')).join(',')}',
        );
      final file = File(p.join(goldensDir.path, 'backup_v2_create.txt'));
      final mismatch = await GoldenMatcher(
        file,
        record: _record,
      ).check(golden.toString());
      expect(mismatch, isNull, reason: mismatch);
      BackupService.appDirProvider = null;
      await sb.dir.delete(recursive: true);
    });
  });

  group('zip goldens', () {
    test('export entry list', () async {
      final sb = await newSandbox();
      await sb.writeLocalData(
        _animeData([_anime('a1', 'Frieren', '2026-07-01T00:00:00.000Z')]),
      );
      final imgDir = Directory(p.join(sb.appDir, 'images'));
      await imgDir.create(recursive: true);
      await File(p.join(imgDir.path, 'cover1.jpg')).writeAsBytes([1, 2, 3]);
      final outDir = await Directory.systemTemp.createTemp('myanime_zip_');
      final zipPath = await ImportExportService.exportZIP(outDir.path);
      expect(zipPath, isNotNull);
      final entries = _zipEntries(File(zipPath!));
      final file = File(p.join(goldensDir.path, 'zip_export_entries.txt'));
      final mismatch = await GoldenMatcher(file, record: _record).check(
        '${entries.join('\n')}\narchiveName: ${p.basename(zipPath).replaceAll(RegExp(r'\d{8}_\d{6}'), '<stamp>')}\n',
      );
      expect(mismatch, isNull, reason: mismatch);
      await sb.dir.delete(recursive: true);
      await outDir.delete(recursive: true);
    });
  });
}

/// Read entry names from a ZIP file.
List<String> _zipEntries(File zipFile) {
  final bytes = zipFile.readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final names = archive.map((f) => f.name).toList()..sort();
  return names;
}
