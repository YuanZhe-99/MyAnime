# lib/features/anime/services/anime_episode_service.dart

Pure season resolution over cached episode directories and user-owned corrections. The Anime1.me
directory crawler was removed in 1.9.9 after the site shut down; `isPageUrl` currently returns
`false` and `ensure` performs no network requests, while `resolve` and `catalogFor` remain intact
for future episode-directory sources.

## Declarations

| Declaration | Tier | Purpose |
|---|---|---|
| `AnimeEpisodeResolution` | B | Return one season's mapping together with its uncertainty. |
| `ensure` | B | Report whether a complete cached directory is already available (no network requests). |
| `isPageUrl` | B | Report whether a URL belongs to a supported episode-directory site (currently `false`). |
| `catalogFor` | B | Read a cached directory only for the current viewing source. |
| `_rangeFirst` | B | Read a positive starting episode number from a range string such as `13-24`. |
| `_sameTitle` | B | Compare season-bearing titles across script and punctuation variations. |
| `resolve` | B | Select the current season and map its real numbers without closing gaps. |

## Contract

See [episode playback and mapping](../../../../features/watch-url-lookup.md) and the structured
source comments for inputs, results and side effects. Mappings are deterministic, missing episodes
never shift later links, and player objects or temporary credentials are never serialized.

`resolve` also matches groups against the cached collection's own site names (`catalog.indexTitle`,
`catalog.title`) besides the local aliases; the season-number, unmarked-sequel and
exactly-one-candidate guards apply, and a different-season record on the same URL shares those
names so it keeps an unmarked group ambiguous. See
[watch-url-lookup.md](../../../../features/watch-url-lookup.md#season-aware-episode-playback-164)
and `test/anime_episode_test.dart`.

## 2.0.1 · Watch

Home and details share `openAnimeWatch`. Full builds show saved HTTP(S) pages and episode releases together, preserving the requested episode. Store builds only open valid custom links. Retired `anime1.me` hosts and subdomains are ignored. Clearing or replacing the URL invalidates its mapping while retaining independent bindings. Future playback and downloads extend the same entry point.
