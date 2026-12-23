# Kana Quick Reference

`lib/features/kana/views/kana_page.dart` is an optional, purely client-side Japanese syllabary reference tab with zero network activity and no anime data persistence.

## Visibility and routing

The Kana tab is **hidden by default** so primary navigation stays focused on anime tracking. Users can enable **Settings › General › Kana quick reference** (`kanaTabEnabled` in device-local `storage_config.json`; see [`../data-formats.md`](../data-formats.md)).

- When enabled, **Kana** appears as the fourth navigation destination between **Stats** and **Settings**.
- When disabled, `ShellScaffold` shows four destinations and `kanaRouteRedirect` (`lib/app/router.dart`, indexed in [`../functions/INDEX.md`](../functions/INDEX.md)) redirects `/kana` to `/home`.

## Contents and adaptive layout

- **Script & search**: Segmented **Hiragana / Katakana** switcher and live kana/romaji search filter.
- **Reference tables & pronunciation cards**: Basic *gojuon* table, *dakuten* / *handakuten* voiced table, *yoon* contracted combinations, and concise pronunciation rule cards (mora rhythm, vowel stability, *sokuon*, long vowels, and syllabic nasal *n*).
- **Responsive columns**: Controlled by the shared `canSplitLayout` and `columnCapacity` rules ([`../adaptive-layout.md`](../adaptive-layout.md)). When the viewport can split and fits two `330 dp` table columns, *gojuon* + *yoon* sit on the left beside *dakuten* + pronunciation rule cards on the right (with the script toggle inline next to search); narrower or portrait screens render a single stacked column.
