/// Session-only external subtitle track (`.ass`, `.ssa`, `.srt`, `.vtt`) paired
/// with a playable media source in memory.
class AnimeExternalSubtitle {
  final String uri;
  final String? title;
  final String? language;

  /// Purpose: Describe an external subtitle file or URI for native playback.
  /// Inputs: Local path or URI, optional display title and ISO language tag.
  /// Returns: Session-only external subtitle descriptor.
  /// Side effects: None.
  /// Notes: Never persisted in synced or backed-up app data.
  const AnimeExternalSubtitle(this.uri, {this.title, this.language});
}

class AnimeMediaSource {
  final String url;
  final Map<String, String> headers;
  final List<AnimeExternalSubtitle> externalSubtitles;

  /// Purpose: Carry a temporary playable URL, request headers and optional sidecar subtitles in memory only.
  /// Inputs: Media URL/path, HTTP headers and optional external subtitle descriptors.
  /// Returns: Session-only source.
  /// Side effects: None.
  /// Notes: Deliberately has no serialization or diagnostic string method.
  const AnimeMediaSource(
    this.url,
    this.headers, {
    this.externalSubtitles = const [],
  });
}

class AnimeMediaService {
  /// Purpose: Resolve a short-lived native media source for an episode page URL.
  /// Inputs: An episode page URL.
  /// Returns: `null` while no built-in online media host is configured, so callers fall back to WebView.
  /// Side effects: None.
  /// Notes: The Anime1.me (`v.anime1.me`) resolver was removed in 1.9.9; callers may inject a custom `resolveMedia` callback for future sources or tests.
  static Future<AnimeMediaSource?> resolve(String pageUrl) =>
      Future.value(null);
}
