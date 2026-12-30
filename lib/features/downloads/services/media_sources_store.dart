import 'dart:convert';
import 'dart:io';

import 'package:myapps_data/myapps_data.dart' show atomicWriteString;
import 'package:path/path.dart' as p;

import '../../../app/data_modules.dart';
import '../../../shared/services/auto_sync_service.dart';
import '../../anime/services/anime_storage.dart';
import '../models/synced_media_sources.dart';
import 'media_sources_merge.dart';

/// Atomic storage for `media_sources.json` under `AnimeStorage.getAppDir()`.
class MediaSourcesStore {
  static Future<void> _tail = Future<void>.value();

  /// Purpose: Read synced SMB library profiles from `media_sources.json`.
  /// Inputs: None.
  /// Returns: `SyncedMediaSourcesData` (empty if file does not exist yet).
  /// Side effects: Reads local disk.
  /// Notes: Never creates `media_sources.json` on read.
  static Future<SyncedMediaSourcesData> load() async {
    try {
      final dir = await AnimeStorage.getAppDir();
      final file = File(p.join(dir.path, mediaSourcesFileName));
      final raw = await animeWorkspace.read(file);
      if (raw == null) return const SyncedMediaSourcesData();
      return SyncedMediaSourcesData.fromJson(jsonDecode(raw));
    } catch (_) {
      return const SyncedMediaSourcesData();
    }
  }

  /// Purpose: Atomically persist `media_sources.json` and trigger auto-sync.
  /// Inputs: `data`.
  /// Returns: Completion.
  /// Side effects: Writes pretty-printed JSON via `atomicWriteString` and calls `AutoSyncService.instance.notifySaved()`.
  /// Notes: Only writes non-secret SMB profiles (never passwords or media indexes).
  static Future<void> save(SyncedMediaSourcesData data) {
    final next = _tail.then((_) async {
      final dir = await AnimeStorage.getAppDir();
      final target = File(p.join(dir.path, mediaSourcesFileName));
      await target.parent.create(recursive: true);
      await animeWorkspace.write(
        target,
        encodeMediaSources(data),
        atomicWriteString,
      );
      AutoSyncService.instance.notifySaved();
    });
    _tail = next.catchError((Object _) {});
    return next;
  }

  /// Purpose: Insert or update one synced SMB profile and persist.
  /// Inputs: `source`.
  /// Returns: Updated `SyncedMediaSourcesData`.
  /// Side effects: Writes `media_sources.json` and notifies auto-sync.
  /// Notes: Preserves unknown keys on the document.
  static Future<SyncedMediaSourcesData> upsert(SyncedSmbSource source) async {
    final current = await load();
    final next = SyncedMediaSourcesData(
      version: current.version,
      sources: {...current.sources, source.id: source},
      extraJson: current.extraJson,
    );
    await save(next);
    return next;
  }

  /// Purpose: Remove one synced SMB profile by id and persist.
  /// Inputs: `sourceId`.
  /// Returns: Updated `SyncedMediaSourcesData`.
  /// Side effects: Writes `media_sources.json` and notifies auto-sync.
  /// Notes: Deletion syncs cleanly against `.sync_base/media_sources.json`.
  static Future<SyncedMediaSourcesData> remove(String sourceId) async {
    final current = await load();
    if (!current.sources.containsKey(sourceId)) return current;
    final nextSources = Map<String, SyncedSmbSource>.of(current.sources)
      ..remove(sourceId);
    final next = SyncedMediaSourcesData(
      version: current.version,
      sources: nextSources,
      extraJson: current.extraJson,
    );
    await save(next);
    return next;
  }
}
