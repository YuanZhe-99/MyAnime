# Categories and Recommendations

MyAnime!!!!! can classify library records into a fixed 23-category taxonomy (**Settings › Categories & recommendations › Automatic categories**) and suggest what to watch next from your own backlog (**Settings › Categories & recommendations › Recommendations**). Both switches are **off by default** and run deterministically in pure Dart on all platforms; optional AI gap-filling and short recommendation pitches activate only when **Use AI features** is enabled (see [`../on-device-ai.md`](../on-device-ai.md), [`../shared-ai.md`](../shared-ai.md), and [`../functions/INDEX.md`](../functions/INDEX.md)).

## Categories

### The taxonomy

`animeCategories` (`lib/features/anime/models/anime_category.dart`, `categoryTaxonomyVersion = 1`) defines stable category IDs localized across all four UI languages:

| Id | Description (prompt only) |
|---|---|
| `action` | fights, battles and physical conflict |
| `adventure` | journeys, quests and exploration |
| `comedy` | played mainly for laughs |
| `drama` | serious, emotional character stories |
| `romance` | love stories and relationships |
| `slice_of_life` | everyday life with little overarching plot |
| `fantasy` | magic, mythical creatures, invented worlds |
| `isekai` | a character transported or reborn into another world |
| `sci_fi` | science fiction: technology, space, the future |
| `mecha` | giant robots or piloted machines |
| `mystery` | solving crimes, puzzles or secrets |
| `suspense` | thrillers built on tension |
| `horror` | meant to frighten |
| `psychological` | the inner workings of the mind |
| `supernatural` | ghosts, spirits, youkai or special powers |
| `sports` | athletes, teams and competition |
| `music` | musicians, bands and idols |
| `school` | set mainly at a school |
| `historical` | set in a real historical period |
| `military` | armies, soldiers and war |
| `gourmet` | cooking and food |
| `healing` | iyashikei: calm, soothing and gentle |
| `magical_girl` | girls who transform to fight with magic |

Adult and fan-service tags are intentionally excluded so every category can be evaluated safely under on-device model acceptable-use guardrails.

### Resolution, editing, and filtering

`resolveCategories` resolves each anime's effective categories in strict precedence (`CategoryOrigin`):

1. **User (`Anime.categories`)**: Whenever present — including an explicit empty list `[]` ("no categories", serialized and synced as the sole exception to omit-when-empty; see [`../data-formats.md`](../data-formats.md)). Edited via the detail page's *Edit categories* button (`FilterChip` sheet or split-window dialog, with *Reset to automatic* clearing the key and stamping UTC `modifiedAt`).
2. **Mapped (`externalMeta.genres`)**: Deterministic synonym table mapping AniList, MyAnimeList, and `bangumi.tv` tags after lowercase/punctuation/Simplified folding.
3. **AI (`ai_insights.json`)**: Cached classification (`status == ok`) used only when both User and Mapped yield nothing. AI chips display a sparkle icon and source attribution tooltip (`Generated on this device — may be wrong` or `Generated online by <provider> — may be wrong`).

While automatic categories are enabled, Management's **View & filters** panel exposes a session-only category filter matching effective categories across Quarter view, Series view, Other, and search results.

### AI classification and `ai_insights.json`

For uncategorized records lacking mapped genres while AI is active:
- **Inputs & prompt**: Up to five titles, format, year, `AnimeType`, episode count, studios, and raw genres (`classificationPromptVersion = 1`, selecting up to 3 taxonomy IDs or `NONE`; personal notes, ratings, and watch history are never sent).
- **Scheduling**: Trickle of up to **20 records per foreground session** plus manual **Categorize now** in Settings, keyed by a SHA-256 fingerprint of inputs, taxonomy/prompt versions, and model identity (`ok`, `none`, and guardrail `skipped` states are not retried until the fingerprint changes).
- **Device-local cache (`ai_insights.json`)**: Atomic, pretty-printed file under `AnimeStorage.getAppDir()`, pruned of deleted record IDs on load, and excluded from `data_modules.dart` (never synced or backed up).

## Recommendations

### Scope and deterministic ranking

Recommendations rank eligible records **already in the user's library** (not started, or watching with aired unwatched episodes, excluding trashed items and offering at most the earliest uncompleted member of each series) plus factual missing sequels from database relation metadata. Models are never asked to invent anime titles.

- **Taste & studio affinity**: Per-record preference is `(effectiveOverall - 6) / 4` clamped to `-1…1` when rated, else `+0.5` (completed), `-0.7` (dropped), or `0`. Category vectors and studio preferences accumulate from those weights.
- **Candidate score (`RecommendationWeights`)**:

| Contribution | Weight |
|---|---|
| Previous member of the series is completed | `3.0` (`+1.0` if rated >= 8) |
| Cosine similarity between taste profile and candidate categories | `× 2.0` |
| Best studio affinity (`-1…1`) | `× 0.5` |
| External database score average minus 7 (clamped to `±2`) | `× 0.3` |
| Watching with aired unwatched episodes | `0.8` |
| Currently airing | `0.4` |

Reason chips render immediately from the top three positive contributions (*Next after …*, *Like titles you rated highly: …*, *Same studio as …*, top database score, *New episodes to catch up on*).

### AI reasons (optional)

When AI is active, deterministic cards render immediately while an interactive request asks the selected model to pick up to three of the top 8 numbered candidates and write a concise `<number>: <reason>` pitch (`<= 140` characters) in the UI language using candidate length, external average, genres (`reasonTraitFacts`), top user categories/studios, and up to three recently completed rated titles (never personal notes or episode history). Reasoning blocks are stripped, target-script validation ignores quoted titles/studios/genres, Chinese script variants convert automatically via `chinese_convert.dart`, and Recommendations-page reasons remain in memory only.

### Page workflow, pinning, and missing sequels

Opened from the **What to watch next** button on the Home app bar (`/recommendations`, up to **10** ranked library cards followed by missing-sequel cards, laid out using `homeListColumns`).

### Pinning

Every card on **What to watch next** and every row in a detail page's **Related** card offers a pin toggle (`push_pin`):
- **Survives refresh**: **Refresh** moves only unpinned visible cards into the trash (with a snackbar **Undo**) while keeping pinned cards at the top.
- **Mutual exclusion with trash**: Pinning restores a trashed item; tapping **Not interested** (or `✕`) unpins and trashes it. Across devices, concurrent pin + refresh resolves in favor of **keeping the pin**.

### Missing-sequel cards

For each completed record at the end of its series whose `externalMeta.relations` lists a `sequel` absent from the library (deduplicated by canonical key `anilist:<id>`, `mal:<id>`, `bgm:<id>`), a **"Not in your library yet"** card appears on Recommendations and directly above the detail page's Series card:
- Full builds fetch the sequel's public page once by ID to store a cleaned synopsis (`<= 600` chars) and a 112 px base64 JPEG thumbnail (`<= 24 KB`) inside `recommendations.json` (`sequelInfo`); store builds render synced `sequelInfo` without making network calls.
- Tapping opens the create/match page prefilled with the sequel's title, incremented season label, and pending series link; trashing or adding the sequel deletes its cached `sequelInfo` entry so thumbnails never linger.

## The trash

Two independent synced trash bins live in `recommendations.json`:

| Bin | Contents | Scope | Route |
|---|---|---|---|
| **Global** | Library cards and missing sequels dismissed or refreshed on *What to watch next* | *What to watch next* only | `/recommendations/trash` |
| **Per record** | Items dismissed or refreshed on one anime's *Related* card | That anime's *Related* card only | `/recommendations/trash?anime=<id>` |

Restoring an entry (or **Restore all**) removes it from the trash so it becomes eligible again. Entries referencing deleted UUIDs remain inert in JSON so sync never mistakes local pruning for a user restore.

### The file: `recommendations.json`

Registered as the second synced and backed-up module in `lib/app/data_modules.dart` (excluded from `.myanimeitem` share files, created only when first needed, preserving unknown keys via `extraJson`, and merging without conflicts — see [`../sync.md`](../sync.md#the-recommendations-file)):

```json
{
  "version": 1,
  "hidden": [{ "id": "<animeId>", "hiddenAt": "2026-09-24T03:00:00.000Z" }],
  "hiddenSequels": [
    {
      "key": "anilist:182255",
      "sourceId": "<animeId>",
      "title": "葬送のフリーレン 第2期",
      "source": "AniList",
      "hiddenAt": "2026-09-24T03:00:00.000Z"
    }
  ],
  "related": {
    "<animeId>": {
      "generatedAt": "2026-09-24T03:00:00.000Z",
      "items": [
        {
          "id": "<animeId>",
          "reasons": ["categories:romance,school", "studio:Madhouse"],
          "aiReason": "Both follow a slow-burn school romance.",
          "aiReasonModel": "local:qwen3.5-0.8b · local:qwen3.5-0.8b"
        }
      ],
      "hidden": [{ "id": "<animeId>", "hiddenAt": "2026-09-24T03:00:00.000Z" }],
      "pinned": [{ "id": "<animeId>", "pinnedAt": "2026-09-25T03:00:00.000Z" }]
    }
  },
  "pinned": [{ "id": "<animeId>", "pinnedAt": "2026-09-25T03:00:00.000Z" }],
  "pinnedSequels": [{ "key": "anilist:182255", "pinnedAt": "2026-09-25T03:00:00.000Z" }],
  "sequelInfo": {
    "anilist:182255": {
      "synopsis": "Following the First-Class Mage Exam, the trio…",
      "coverUrl": "https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/…",
      "coverThumb": "<base64 JPEG, 112 px wide>",
      "fetchedAt": "2026-09-25T03:00:00.000Z"
    }
  }
}
```

## Related recommendations on the detail page

While recommendations are enabled, each anime detail page displays a **Related** card (`RelatedRecommendationsCard`) offering up to **5** similar titles from the library (excluding members of the anime's own series and that anime's per-record trash, offering at most the highest-scoring member of any other series):

| Contribution | Weight |
|---|---|
| Database relation in either direction (`spinOff`, `alternative`, etc.) | `3.0` |
| Cosine similarity of effective category sets | `× 2.0` |
| Shared animation studio | `0.5` |
| Shared normalized base title key | `1.0` |

Generated once on first visit and persisted in `recommendations.json` (including optional `aiReason` and `aiReasonModel`) until the user taps **Refresh** (which trashes unpinned rows into that record's trash and fills remaining slots). Across devices, concurrent generation picks the newer `generatedAt` while unioning per-record trash and pin sets.
