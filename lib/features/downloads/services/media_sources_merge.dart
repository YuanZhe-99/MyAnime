/// Conflict-free three-way merge for synced SMB library definitions (`media_sources.json`).
library;

import 'dart:convert';

import '../../recommendations/services/recommendation_merge.dart'
    show mergeKeyedSet;
import '../models/synced_media_sources.dart';

const _prettyJson = JsonEncoder.withIndent('  ');

/// Purpose: Encode `SyncedMediaSourcesData` with the exact pretty-printing used on disk.
/// Inputs: `data`.
/// Returns: Pretty-printed JSON string.
/// Side effects: None.
/// Notes: Matches `MediaSourcesStore` output so unchanged files hit the sync raw-equality fast path.
String encodeMediaSources(SyncedMediaSourcesData data) =>
    _prettyJson.convert(data.toJson());

/// Purpose: Merge local, remote, and base SMB source profiles without conflicts.
/// Inputs: `local`, `remote`, optional `base`.
/// Returns: Merged `SyncedMediaSourcesData`.
/// Side effects: None.
/// Notes: Per-id newer `updatedAt` wins; a source removed against `base` stays removed; unknown keys survive.
SyncedMediaSourcesData mergeMediaSources(
  SyncedMediaSourcesData local,
  SyncedMediaSourcesData remote,
  SyncedMediaSourcesData? base,
) => SyncedMediaSourcesData(
  version: local.version > remote.version ? local.version : remote.version,
  sources: mergeKeyedSet(
    local.sources,
    remote.sources,
    base?.sources,
    (l, r) => l.newerOf(r),
  ),
  extraJson: {...remote.extraJson, ...local.extraJson},
);

/// Purpose: Merge raw JSON strings of `media_sources.json` for `myapps_data`.
/// Inputs: `localJson`, `remoteJson`, optional `baseJson`.
/// Returns: Pretty-printed merged JSON string.
/// Side effects: None.
/// Notes: Unreadable `baseJson` is treated as absent.
String mergeMediaSourcesJson(
  String localJson,
  String remoteJson,
  String? baseJson,
) {
  SyncedMediaSourcesData? base;
  if (baseJson != null) {
    try {
      base = SyncedMediaSourcesData.fromJson(jsonDecode(baseJson));
    } catch (_) {
      base = null;
    }
  }
  return encodeMediaSources(
    mergeMediaSources(
      SyncedMediaSourcesData.fromJson(jsonDecode(localJson)),
      SyncedMediaSourcesData.fromJson(jsonDecode(remoteJson)),
      base,
    ),
  );
}
