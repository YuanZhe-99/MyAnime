/// Synced SMB media library profiles (`media_sources.json`).
///
/// Carries only non-secret SMB share definitions (host, port, share, subfolder,
/// username, domain, layout rules). Passwords, local folders, download tasks,
/// and per-library media indexes are strictly excluded.
library;

import 'package:myapps_downloads/myapps_downloads.dart';

/// One synced SMB share profile without any password or local path.
class SyncedSmbSource {
  final String id;
  final String name;
  final SmbSourceConfig smb;
  final LibraryLayoutConfig layout;
  final bool readOnly;
  final bool enabled;
  final DateTime updatedAt;
  final Map<String, dynamic> extraJson;

  /// Purpose: Represent one synced SMB media library configuration.
  /// Inputs: Stable `id`, `name`, password-free `smb`, `layout`, `readOnly`, `enabled`, UTC `updatedAt`, and preserved `extraJson`.
  /// Returns: Immutable `SyncedSmbSource`.
  /// Side effects: None.
  /// Notes: Never holds SMB passwords or device-local paths.
  const SyncedSmbSource({
    required this.id,
    required this.name,
    required this.smb,
    this.layout = const LibraryLayoutConfig(),
    this.readOnly = false,
    this.enabled = true,
    required this.updatedAt,
    this.extraJson = const {},
  });

  /// Purpose: Project this synced profile into a `MediaLibraryProfile` for mounting.
  /// Inputs: None.
  /// Returns: `MediaLibraryProfile` of kind `MediaLibraryKind.smb`.
  /// Side effects: None.
  /// Notes: None.
  MediaLibraryProfile toLibraryProfile() => MediaLibraryProfile(
    id: id,
    name: name,
    kind: MediaLibraryKind.smb,
    smb: smb,
    layout: layout,
    readOnly: readOnly,
    enabled: enabled,
    updatedAt: updatedAt,
  );

  /// Purpose: Create a synced SMB profile from a `MediaLibraryProfile`.
  /// Inputs: `profile` (must have `kind == MediaLibraryKind.smb` and non-null `smb`).
  /// Returns: `SyncedSmbSource`.
  /// Side effects: None.
  /// Notes: Strips any local-only fields.
  factory SyncedSmbSource.fromLibraryProfile(MediaLibraryProfile profile) {
    assert(profile.kind == MediaLibraryKind.smb && profile.smb != null);
    return SyncedSmbSource(
      id: profile.id,
      name: profile.name,
      smb: profile.smb!,
      layout: profile.layout,
      readOnly: profile.readOnly,
      enabled: profile.enabled,
      updatedAt: profile.updatedAt.toUtc(),
    );
  }

  /// Purpose: Pick the newer copy between `this` and `other` for conflict-free LWW merge.
  /// Inputs: Remote `other`.
  /// Returns: Newer `SyncedSmbSource` with unknown `extraJson` keys preserved from both sides.
  /// Side effects: None.
  /// Notes: Ties keep `this` (local).
  SyncedSmbSource newerOf(SyncedSmbSource other) {
    final winner = other.updatedAt.isAfter(updatedAt) ? other : this;
    final loser = identical(winner, this) ? other : this;
    return SyncedSmbSource(
      id: winner.id,
      name: winner.name,
      smb: winner.smb,
      layout: winner.layout,
      readOnly: winner.readOnly,
      enabled: winner.enabled,
      updatedAt: winner.updatedAt,
      extraJson: {...loser.extraJson, ...winner.extraJson},
    );
  }

  static const _knownKeys = {
    'id',
    'name',
    'smb',
    'layout',
    'readOnly',
    'enabled',
    'updatedAt',
  };

  /// Purpose: Serialize this SMB profile to pretty-printable JSON preserving unknown keys.
  /// Inputs: None.
  /// Returns: JSON map containing zero passwords.
  /// Side effects: None.
  /// Notes: Defensively strips any accidental `password` key from `extraJson`.
  Map<String, dynamic> toJson() {
    final out = <String, dynamic>{...extraJson}..remove('password');
    out['id'] = id;
    out['name'] = name;
    out['smb'] = smb.toJson();
    out['layout'] = layout.toJson();
    out['readOnly'] = readOnly;
    out['enabled'] = enabled;
    out['updatedAt'] = updatedAt.toUtc().toIso8601String();
    return out;
  }

  /// Purpose: Parse one synced SMB profile from JSON.
  /// Inputs: Raw JSON value.
  /// Returns: `SyncedSmbSource` or null if invalid.
  /// Side effects: None.
  /// Notes: Unknown keys survive via `extraJson`.
  static SyncedSmbSource? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id'] as String?)?.trim() ?? '';
    final name = (raw['name'] as String?)?.trim() ?? '';
    final smb = SmbSourceConfig.fromJson(raw['smb']);
    if (id.isEmpty || name.isEmpty || smb == null) return null;
    final extra = <String, dynamic>{};
    for (final e in raw.entries) {
      final k = '${e.key}';
      if (!_knownKeys.contains(k) && k != 'password') {
        extra[k] = e.value;
      }
    }
    return SyncedSmbSource(
      id: id,
      name: name,
      smb: smb,
      layout: LibraryLayoutConfig.fromJson(raw['layout']),
      readOnly: raw['readOnly'] == true,
      enabled: raw['enabled'] != false,
      updatedAt:
          DateTime.tryParse('${raw['updatedAt'] ?? ''}')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      extraJson: extra,
    );
  }
}

/// Top-level document stored in `media_sources.json`.
class SyncedMediaSourcesData {
  final int version;
  final Map<String, SyncedSmbSource> sources;
  final Map<String, dynamic> extraJson;

  /// Purpose: Hold the keyed map of synced SMB media library profiles.
  /// Inputs: Schema `version`, `sources` map keyed by id, and preserved `extraJson`.
  /// Returns: Immutable `SyncedMediaSourcesData`.
  /// Side effects: None.
  /// Notes: Created on disk only when the user configures an SMB library.
  const SyncedMediaSourcesData({
    this.version = 1,
    this.sources = const {},
    this.extraJson = const {},
  });

  static const _knownKeys = {'version', 'sources'};

  /// Purpose: Serialize to deterministic key-sorted JSON preserving unknown keys.
  /// Inputs: None.
  /// Returns: JSON map.
  /// Side effects: None.
  /// Notes: Sorted keys ensure byte-identical output for sync fast-path equality.
  Map<String, dynamic> toJson() {
    final sortedIds = sources.keys.toList()..sort();
    return {
      ...extraJson,
      'version': version,
      'sources': {for (final k in sortedIds) k: sources[k]!.toJson()},
    };
  }

  /// Purpose: Parse `media_sources.json` from a decoded JSON object.
  /// Inputs: Decoded JSON object (must be a `Map`).
  /// Returns: `SyncedMediaSourcesData`.
  /// Side effects: None.
  /// Notes: Throws `FormatException` when top-level payload is not a JSON object.
  factory SyncedMediaSourcesData.fromJson(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('media_sources.json must be a JSON object');
    }
    final version = (raw['version'] as num?)?.toInt() ?? 1;
    final parsedSources = <String, SyncedSmbSource>{};
    final rawSources = raw['sources'];
    if (rawSources is Map) {
      for (final entry in rawSources.entries) {
        final parsed = SyncedSmbSource.fromJson(entry.value);
        if (parsed != null) parsedSources['${entry.key}'] = parsed;
      }
    }
    final extra = <String, dynamic>{};
    for (final e in raw.entries) {
      final k = '${e.key}';
      if (!_knownKeys.contains(k)) extra[k] = e.value;
    }
    return SyncedMediaSourcesData(
      version: version,
      sources: parsedSources,
      extraJson: extra,
    );
  }
}
