/// Purpose: Single source of truth describing MyAnime's syncable data files to
/// the shared `myapps_data` engines.
/// Inputs: `AnimeStorage` for storage paths/settings, `mergeAnimeData` for the
/// app's record merge, and the `AnimeData`/`Anime` models for parsing.
/// Returns: A `StorageAdapter` implementation and the app's `ModuleRegistry`.
/// Side effects: None at import time; callbacks perform parsing and storage I/O.
/// Notes: Every hardcoded `anime_data.json` list in the shared services is
/// replaced by this registry. File names and module IDs are
/// persisted compatibility contracts (I1/I2) and must never change. Since
/// 1.7.0 the registry holds four modules: `anime_data.json`, then
/// `recommendations.json` (1.6.2), then `playback_progress.json` (1.6.5),
/// then `profile.json` (1.7.0).
library;

import 'dart:convert';
import 'dart:io';

import 'package:myapps_data/myapps_data.dart';
import 'package:path/path.dart' as p;

import '../features/anime/models/anime.dart';
import '../features/anime/models/playback_progress.dart';
import '../features/anime/services/anime_storage.dart';
import '../features/anime/services/playback_progress_merge.dart';
import '../features/downloads/models/synced_media_sources.dart';
import '../features/downloads/services/media_sources_merge.dart';
import '../features/profile/models/profile_data.dart';
import '../features/profile/services/profile_merge.dart';
import '../features/recommendations/models/recommendation_data.dart';
import '../features/recommendations/services/recommendation_merge.dart';
import '../shared/services/sync_merge.dart';

/// Pretty-printer matching `AnimeStorage`'s local save format.
///
/// Sync writes must use the same indentation the storage hub uses, otherwise an
/// otherwise-unchanged file misses the raw-equality fast path on the next sync
/// and re-uploads forever (I6).
const _prettyJson = JsonEncoder.withIndent('  ');

/// Purpose: Bridge the shared engines to MyAnime's storage hub.
/// Inputs: Optional [appDir] resolver overriding the hub lookup.
/// Returns: Storage root and `storage_config.json` access.
/// Side effects: Delegates to `AnimeStorage`, which performs file I/O.
/// Notes: [appDir] exists so `BackupService` can keep honoring its
/// `@visibleForTesting appDirProvider` seam (I7); it is read on every call, so
/// tests that swap the provider between cases still work.
class AnimeStorageAdapter implements StorageAdapter {
  /// Purpose: Create an adapter over `AnimeStorage`.
  /// Inputs: Optional [appDir] resolver.
  /// Returns: A new adapter.
  /// Side effects: None.
  /// Notes: Pass [appDir] only to preserve an existing test seam.
  const AnimeStorageAdapter({Future<Directory> Function()? appDir})
    : _appDir = appDir;

  final Future<Directory> Function()? _appDir;

  /// Purpose: Resolve the active app data directory.
  /// Inputs: None.
  /// Returns: The custom storage path when configured, else the platform dir.
  /// Side effects: May create the directory via the hub.
  /// Notes: Honors the injected resolver first so `appDirProvider` still wins.
  @override
  Future<Directory> getAppDir() => (_appDir ?? AnimeStorage.getAppDir)();

  /// Purpose: Read `storage_config.json`.
  /// Inputs: None.
  /// Returns: The parsed settings map.
  /// Side effects: Reads local storage.
  /// Notes: Delegates so app-owned keys stay owned by the hub.
  @override
  Future<Map<String, dynamic>> readConfig() => AnimeStorage.readConfig();

  /// Purpose: Persist `storage_config.json`.
  /// Inputs: [config] complete settings map.
  /// Returns: A future completing after the write.
  /// Side effects: Writes local storage.
  /// Notes: The engines read-modify-write, so unknown keys survive.
  @override
  Future<void> writeConfig(Map<String, dynamic> config) =>
      AnimeStorage.writeConfig(config);
}

/// Local and remote name of MyAnime's anime data file (I1/I2).
const animeDataFileName = 'anime_data.json';

/// Backup bundle module key for that file (I2).
const animeModuleId = 'anime';

/// Local and remote name of the recommendations file (1.6.2; I1/I2).
const recommendationsFileName = 'recommendations.json';

/// Backup bundle module key for that file (1.6.2; I2).
const recommendationsModuleId = 'recommendations';

/// Local and remote name of the playback progress file (1.6.5; I1/I2).
const playbackProgressFileName = 'playback_progress.json';

/// Backup bundle module key for that file (1.6.5; I2).
const playbackModuleId = 'playback';

/// Local and remote name of the profile file (1.7.0; I1/I2).
const profileFileName = 'profile.json';

/// Backup bundle module key for that file (1.7.0; I2).
const profileModuleId = 'profile';

/// Local and remote name of synced non-secret SMB media source definitions (Phase 2).
const mediaSourcesFileName = 'media_sources.json';

/// Backup bundle module key for synced SMB media source definitions.
const mediaSourcesModuleId = 'mediaSources';

/// Default remote WebDAV directory for MyAnime.
const animeDefaultRemotePath = '/MyAnime';

/// Stable list keys and keyed maps for converting the registered documents.
/// The media source adapter must keep credentials out of the input document.
const animeReplicaLayout = <String, Map<String, List<String>>>{
  animeModuleId: {
    'animes': ['id'],
  },
  recommendationsModuleId: {
    'hidden': ['id'],
    'hiddenSequels': ['key'],
    'pinned': ['id'],
    'pinnedSequels': ['key'],
    'related': [],
    'sequelInfo': [],
  },
  playbackModuleId: {'entries': []},
  profileModuleId: {},
  mediaSourcesModuleId: {'sources': []},
};

/// Archive name prefix for ZIP exports.
const animeArchiveNamePrefix = 'myanime_export_';

/// Purpose: Validate an `anime_data.json` payload before it is written.
/// Inputs: [json] raw module content.
/// Returns: None; throws when the payload is not parseable anime data.
/// Side effects: None.
/// Notes: Deliberately the same bare `AnimeData.fromJson(jsonDecode(...))` call
/// the backup and import paths used before extraction, so the exception types
/// and messages callers already surface are unchanged (I8).
void validateAnimeJson(String json) {
  AnimeData.fromJson(jsonDecode(json) as Map<String, dynamic>);
}

/// Purpose: Encode a merged anime dataset the way the storage hub writes it.
/// Inputs: [data] merged dataset.
/// Returns: Pretty-printed JSON.
/// Side effects: None.
/// Notes: Shared by the merge and conflict-resolution paths.
String encodeAnimeData(AnimeData data) => _prettyJson.convert(data.toJson());

/// Purpose: Extract cover-image basenames referenced by anime records.
/// Inputs: [json] raw or merged module JSON.
/// Returns: Referenced image basenames; empty for malformed input.
/// Side effects: None.
/// Notes: The engine unions local and remote results, reproducing the previous
/// "sync referenced images from both sides, never orphans" rule.
Set<String> animeReferencedImages(String json) {
  try {
    final data = AnimeData.fromJson(jsonDecode(json) as Map<String, dynamic>);
    return data.animes
        .map((a) => a.coverImage)
        .whereType<String>()
        .map(p.basename)
        .toSet();
  } catch (_) {
    return {};
  }
}

/// Purpose: Merge local/remote/base anime JSON for the shared sync engine.
/// Inputs: [localJson], [remoteJson], optional [baseJson], [autoResolve].
/// Returns: A complete outcome, or a pending one carrying the conflicts.
/// Side effects: None.
/// Notes: Wraps the unchanged `mergeAnimeData`. The typed `AnimeMergeResult` is
/// carried through as opaque `state` so `WebDAVService` can still hand a real
/// `PendingSync` to the conflict dialog (I7).
ModuleMergeOutcome mergeAnimeModule({
  required String localJson,
  required String remoteJson,
  required String? baseJson,
  required bool autoResolve,
}) {
  final result = mergeAnimeData(
    localJson,
    remoteJson,
    baseJson,
    autoResolve: autoResolve,
  );
  if (!result.hasConflicts) {
    return ModuleMergeOutcome(
      mergedJson: encodeAnimeData(
        AnimeData(animes: result.merged, extraJson: result.extraJson),
      ),
      state: result,
    );
  }
  return ModuleMergeOutcome(
    state: result,
    conflicts: [
      for (final conflict in result.conflicts)
        ModuleConflict(
          id: conflict.id,
          localRecord: conflict.localRecord,
          remoteRecord: conflict.remoteRecord,
          displayName: conflict.displayName,
        ),
    ],
    buildResolvedJson: (resolutions) => encodeAnimeData(
      result.buildResolved({
        for (final entry in resolutions.entries)
          if (entry.value is Anime) entry.key: entry.value as Anime,
      }),
    ),
  );
}

/// Purpose: Describe `anime_data.json` to the shared engines.
/// Inputs: None.
/// Returns: The app's single [DataModule].
/// Side effects: None.
/// Notes: No `postMergeTransform` (MyAnime has no migration) and no
/// `preUploadTransform` — unknown-field preservation is baked into the models
/// via `withPreservedUnknownJson`, so merge output is already self-preserving.
DataModule buildAnimeModule() => DataModule(
  fileName: animeDataFileName,
  moduleId: animeModuleId,
  validate: validateAnimeJson,
  merge:
      ({
        required String localJson,
        required String remoteJson,
        required String? baseJson,
        required bool autoResolve,
      }) => mergeAnimeModule(
        localJson: localJson,
        remoteJson: remoteJson,
        baseJson: baseJson,
        autoResolve: autoResolve,
      ),
  referencedImages: animeReferencedImages,
);

/// Purpose: Validate a `recommendations.json` payload before it is written.
/// Inputs: [json] raw module content.
/// Returns: None; throws when the payload is not a JSON object.
/// Side effects: None.
/// Notes: Inside the object the model is tolerant, so only a file that is
/// not ours at all is rejected.
void validateRecommendationsJson(String json) {
  RecommendationData.fromJson(jsonDecode(json));
}

/// Purpose: Merge local/remote/base recommendations JSON for the engine.
/// Inputs: [localJson], [remoteJson], optional [baseJson].
/// Returns: Always a complete outcome.
/// Side effects: None.
/// Notes: The merge is conflict-free by design (sets merged against the
/// base; the newer snapshot wins), so this module never reaches the conflict
/// dialog and `WebDAVService` keeps reading conflicts from the anime module
/// only.
ModuleMergeOutcome mergeRecommendationsModule({
  required String localJson,
  required String remoteJson,
  required String? baseJson,
}) => ModuleMergeOutcome(
  mergedJson: mergeRecommendationJson(localJson, remoteJson, baseJson),
);

/// Purpose: Describe `recommendations.json` to the shared engines.
/// Inputs: None.
/// Returns: The recommendations [DataModule].
/// Side effects: None.
/// Notes: No images and no transforms. `autoResolve` is irrelevant: the
/// merge has nothing to resolve.
DataModule buildRecommendationsModule() => DataModule(
  fileName: recommendationsFileName,
  moduleId: recommendationsModuleId,
  validate: validateRecommendationsJson,
  merge:
      ({
        required String localJson,
        required String remoteJson,
        required String? baseJson,
        required bool autoResolve,
      }) => mergeRecommendationsModule(
        localJson: localJson,
        remoteJson: remoteJson,
        baseJson: baseJson,
      ),
);

/// Purpose: Validate a `playback_progress.json` payload before it is written.
/// Inputs: [json] raw module content.
/// Returns: None; throws when the payload is not a JSON object.
/// Side effects: None.
/// Notes: Inside the object the model is tolerant, so only a file that is
/// not ours at all is rejected.
void validatePlaybackProgressJson(String json) {
  PlaybackProgressData.fromJson(jsonDecode(json));
}

/// Purpose: Merge local/remote/base playback progress JSON for the engine.
/// Inputs: [localJson], [remoteJson], optional [baseJson].
/// Returns: Always a complete outcome.
/// Side effects: None.
/// Notes: Conflict-free by design (per key, the newer position wins and a
/// deletion against the base stays deleted), so this module never reaches
/// the conflict dialog.
ModuleMergeOutcome mergePlaybackProgressModule({
  required String localJson,
  required String remoteJson,
  required String? baseJson,
}) => ModuleMergeOutcome(
  mergedJson: mergePlaybackProgressJson(localJson, remoteJson, baseJson),
);

/// Purpose: Describe `playback_progress.json` to the shared engines.
/// Inputs: None.
/// Returns: The playback progress [DataModule].
/// Side effects: None.
/// Notes: No images and no transforms. `autoResolve` is irrelevant: the
/// merge has nothing to resolve.
DataModule buildPlaybackProgressModule() => DataModule(
  fileName: playbackProgressFileName,
  moduleId: playbackModuleId,
  validate: validatePlaybackProgressJson,
  merge:
      ({
        required String localJson,
        required String remoteJson,
        required String? baseJson,
        required bool autoResolve,
      }) => mergePlaybackProgressModule(
        localJson: localJson,
        remoteJson: remoteJson,
        baseJson: baseJson,
      ),
);

/// Purpose: Validate a `profile.json` payload before it is written.
/// Inputs: [json] raw module content.
/// Returns: None; throws when the payload is not a JSON object.
/// Side effects: None.
/// Notes: The model is tolerant inside the object.
void validateProfileJson(String json) {
  ProfileData.fromJson(jsonDecode(json));
}

/// Purpose: Extract the avatar image basename referenced by the profile.
/// Inputs: [json] raw or merged module JSON.
/// Returns: A set holding the avatar's basename, or empty.
/// Side effects: None.
/// Notes: This is what makes the avatar file travel through the engine's
/// image phase alongside the covers. Malformed input yields an empty set.
Set<String> profileReferencedImages(String json) {
  try {
    final avatar = ProfileData.fromJson(jsonDecode(json)).avatar;
    return avatar == null ? {} : {p.basename(avatar)};
  } catch (_) {
    return {};
  }
}

/// Purpose: Describe `profile.json` to the shared engines (1.7.0).
/// Inputs: None.
/// Returns: The profile [DataModule].
/// Side effects: None.
/// Notes: Conflict-free (each field is last-writer-wins by its own
/// timestamp), so `baseJson` and `autoResolve` are unused. Builds older than
/// 1.7.0 never request this file, so adding it leaves them unaffected.
DataModule buildProfileModule() => DataModule(
  fileName: profileFileName,
  moduleId: profileModuleId,
  validate: validateProfileJson,
  referencedImages: profileReferencedImages,
  merge:
      ({
        required String localJson,
        required String remoteJson,
        required String? baseJson,
        required bool autoResolve,
      }) => ModuleMergeOutcome(
        mergedJson: mergeProfileJson(localJson, remoteJson),
      ),
);

/// Purpose: Validate a `media_sources.json` payload before it is written.
/// Inputs: [json] raw module content.
/// Returns: None; throws when the payload is not a JSON object.
/// Side effects: None.
/// Notes: Carries only password-free SMB server profiles; local paths and media indexes never enter this module.
void validateMediaSourcesJson(String json) {
  SyncedMediaSourcesData.fromJson(jsonDecode(json));
}

/// Purpose: Describe `media_sources.json` to the shared sync/backup/ZIP engines.
/// Inputs: None.
/// Returns: The media-sources [DataModule].
/// Side effects: None.
/// Notes: Conflict-free LWW per SMB source id; created only when the user configures an SMB share.
DataModule buildMediaSourcesModule() => DataModule(
  fileName: mediaSourcesFileName,
  moduleId: mediaSourcesModuleId,
  validate: validateMediaSourcesJson,
  merge:
      ({
        required String localJson,
        required String remoteJson,
        required String? baseJson,
        required bool autoResolve,
      }) => ModuleMergeOutcome(
        mergedJson: mergeMediaSourcesJson(localJson, remoteJson, baseJson),
      ),
);

/// Purpose: Provide MyAnime's ordered module registry.
/// Inputs: None.
/// Returns: A registry holding the anime module, then the recommendations
/// module, then the playback progress module (1.6.5), then the profile
/// module (1.7.0), then synced non-secret SMB media sources.
/// Side effects: None.
/// Notes: Built once; the shared engines treat registry order as significant
/// (request order, progress indices), so existing modules keep their exact order.
final ModuleRegistry animeModuleRegistry = ModuleRegistry([
  buildAnimeModule(),
  buildRecommendationsModule(),
  buildPlaybackProgressModule(),
  buildProfileModule(),
  buildMediaSourcesModule(),
]);

/// Purpose: Reject any password field in a candidate media-source document.
/// Inputs: Complete legacy JSON before splitting or after reconstruction.
/// Returns: None.
/// Side effects: Throws on embedded credentials without exposing their value.
/// Notes: The normal model parser silently strips these fields on re-encoding.
void _checkImportedSources(String source) {
  jsonDecode(
    source,
    reviver: (key, value) {
      if (key is String && key.toLowerCase() == 'password') {
        throw const FormatException('Media source contains a password field');
      }
      return value;
    },
  );
}

/// Explicit converter for an isolated, user-reviewed migration candidate.
final animeReplicaMigration = ReplicaMigration(
  animeModuleRegistry,
  animeReplicaLayout,
  validateImport: {mediaSourcesModuleId: _checkImportedSources},
  concurrentMerges: const {
    recommendationsModuleId,
    playbackModuleId,
    profileModuleId,
    mediaSourcesModuleId,
  },
);

/// The app's single local authority for v2 activation, module writes and sync.
final animeWorkspace = ReplicaWorkspace(
  'myanime',
  animeReplicaMigration,
  const AnimeStorageAdapter(),
);
