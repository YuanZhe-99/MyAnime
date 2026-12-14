import 'package:myapps_downloads/myapps_downloads.dart';

import '../../../shared/utils/season_label.dart';
import '../../anime/models/anime.dart';

final _partMarkerRe = RegExp(r'\bpart\s*\d+\b', caseSensitive: false);

/// Purpose: Format a concise localized season tag (e.g. `第1季` / `Season 1`) from a label or ordinal.
/// Inputs: Optional raw `seasonLabel`, optional numeric `seasonOrdinalHint`, and locale flag `zh`.
/// Returns: Localized season label or null when no season information is available.
/// Side effects: None.
/// Notes: Preserves custom non-numeric labels (such as `最终季` or `OVA`) and split-cour `Part N` tags verbatim.
String? formatSeasonTag({
  String? seasonLabel,
  int? seasonOrdinalHint,
  required bool zh,
}) {
  final raw = seasonLabel?.trim() ?? '';
  if (raw.isNotEmpty) {
    if (_partMarkerRe.hasMatch(raw)) return raw;
    final ordinal = seasonOrdinal(raw);
    if (ordinal != null && ordinal > 0) {
      return zh ? '第$ordinal季' : 'Season $ordinal';
    }
    return raw;
  }
  if (seasonOrdinalHint != null && seasonOrdinalHint > 0) {
    if (seasonOrdinalHint >= finalSeasonOrdinal) {
      return zh ? '最终季' : 'Final Season';
    }
    return zh ? '第$seasonOrdinalHint季' : 'Season $seasonOrdinalHint';
  }
  return null;
}

/// Purpose: Build a clear season + episode headline (e.g. `第1季 第2集` / `Season 1 · Ep 2`).
/// Inputs: Optional `episode`, `isExtra` flag, optional `seasonLabel`/`seasonOrdinalHint`, and locale flag `zh`.
/// Returns: Formatted headline, or null when neither episode nor extra is known.
/// Side effects: None.
/// Notes: Omits the season prefix cleanly when no season information exists.
String? formatEpisodeHeadline({
  int? episode,
  bool isExtra = false,
  String? seasonLabel,
  int? seasonOrdinalHint,
  required bool zh,
}) {
  final epPart = isExtra
      ? (zh ? '特别篇 / OVA' : 'Special / OVA')
      : (episode != null ? (zh ? '第$episode集' : 'Ep $episode') : null);
  if (epPart == null) return null;

  final season = formatSeasonTag(
    seasonLabel: seasonLabel,
    seasonOrdinalHint: seasonOrdinalHint,
    zh: zh,
  );
  if (season == null) {
    return isExtra ? epPart : (zh ? epPart : 'Episode $episode');
  }
  return zh ? '$season $epPart' : '$season · $epPart';
}

/// Purpose: Produce a scannable primary headline (`第X季 第Y集`) and secondary filename for a library entry.
/// Inputs: `entry`, optional linked `anime` record, and locale flag `zh`.
/// Returns: Record containing prominent `headline` and optional secondary `fileName`.
/// Side effects: None.
/// Notes: Falls back to filename/path/title season parsing when `anime` is unavailable, and falls back to `entry.media.fileName` as headline for unnumbered files.
({String headline, String? fileName}) formatLibraryEntryDisplay(
  LocalLibraryEntry entry, {
  Anime? anime,
  required bool zh,
}) {
  final animeSeason = anime?.season.trim();
  final parsedSeason =
      extractMediaSeason(entry.media.fileName) ??
      extractMediaSeason(entry.media.relativePath) ??
      titleSeasonOrdinal(entry.animeTitle);
  final headline = formatEpisodeHeadline(
    episode: entry.episode,
    isExtra: entry.isExtra,
    seasonLabel: (animeSeason != null && animeSeason.isNotEmpty)
        ? animeSeason
        : null,
    seasonOrdinalHint: parsedSeason,
    zh: zh,
  );
  if (headline != null) {
    return (headline: headline, fileName: entry.media.fileName);
  }
  return (headline: entry.media.fileName, fileName: null);
}

/// Purpose: Produce a clear anime + season/episode headline and optional secondary raw release title for a download task.
/// Inputs: `task` and locale flag `zh`.
/// Returns: Record containing prominent `headline` and optional secondary `fileName`.
/// Side effects: None.
/// Notes: Preserves `task.title` as the sole headline for manual downloads without anime metadata.
({String headline, String? fileName}) formatDownloadTaskDisplay(
  DownloadTask task, {
  required bool zh,
}) {
  final hint = task.anime;
  if (hint == null || hint.title.trim().isEmpty) {
    return (headline: task.title, fileName: null);
  }
  final singleOutput = task.outputs.length == 1 ? task.outputs.first : null;
  final episode = hint.episode ?? singleOutput?.episode;
  final isExtra = singleOutput?.isExtra ?? false;
  final detail =
      formatEpisodeHeadline(
        episode: episode,
        isExtra: isExtra,
        seasonLabel: hint.seasonLabel,
        seasonOrdinalHint: hint.seasonOrdinal,
        zh: zh,
      ) ??
      formatSeasonTag(
        seasonLabel: hint.seasonLabel,
        seasonOrdinalHint: hint.seasonOrdinal,
        zh: zh,
      );
  final headline = detail != null
      ? '${hint.title.trim()} · $detail'
      : hint.title.trim();
  final raw = task.title.trim();
  if (raw.isNotEmpty && raw != headline) {
    return (headline: headline, fileName: raw);
  }
  return (headline: headline, fileName: null);
}

/// Purpose: Format a Media Library anime group title, appending a non-default season tag when not already in the title.
/// Inputs: `animeTitle`, optional `anime`, and locale flag `zh`.
/// Returns: Clean group heading text.
/// Side effects: None.
/// Notes: Keeps Season 1 headings uncluttered while separating multi-season entries cleanly.
String formatLibraryGroupTitle({
  required String animeTitle,
  Anime? anime,
  required bool zh,
}) {
  final base = animeTitle.trim();
  if (anime == null || isDefaultSeasonLabel(anime.season)) return base;
  final tag = formatSeasonTag(seasonLabel: anime.season, zh: zh);
  if (tag == null || tag.isEmpty) return base;
  final titleOrd = titleSeasonOrdinal(base);
  final animeOrd = seasonOrdinal(anime.season);
  if (titleOrd != null && animeOrd != null && titleOrd == animeOrd) {
    return base;
  }
  if (base.toLowerCase().contains(tag.toLowerCase())) return base;
  return '$base · $tag';
}
