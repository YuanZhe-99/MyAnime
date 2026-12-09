class AnimeMediaSource {
  final String url;
  final Map<String, String> headers;

  /// Purpose: Carry a temporary playable URL and request credentials in memory only.
  /// Inputs: URL and HTTP headers.
  /// Returns: Session-only source.
  /// Side effects: None.
  /// Notes: Deliberately has no serialization or diagnostic string method.
  const AnimeMediaSource(this.url, this.headers);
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
