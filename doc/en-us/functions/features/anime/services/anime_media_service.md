# lib/features/anime/services/anime_media_service.dart

Session-only native media carrier and resolver seam. The Anime1.me (`v.anime1.me`) media API
resolver was removed in 1.9.9 after the site shut down; `AnimeMediaSource` and
`AnimeMediaService.resolve` (returning `null` for WebView fallback when no provider is configured)
remain so `AnimePlayerPage` and `AnimeNativePlayer` stay usable for future sources.

## Declarations

| Declaration | Tier | Purpose |
|---|---|---|
| `AnimeMediaSource` | B | Carry a temporary playable URL and request credentials in memory only. |
| `resolve` | B | Return `null` while no built-in media provider is configured, letting the player fall back to WebView. |

## Contract

See [episode playback and mapping](../../../../features/watch-url-lookup.md) and the structured
source comments for inputs, results and side effects. Player objects and temporary credentials are
never serialized.
