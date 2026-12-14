# lib/features/anime/views/episode_offset_aligner.dart

Visual dual-row (`Get` / `Real`) episode alignment ruler with discrete slider, ±1 fine-tune steppers, direct horizontal drag, exact-start entry, live matched-release count, previous-season auto-offset chips and mixed season-relative (`SxxExx`) notice.

Moving the slider or dragging the ruler right increases the starting source episode (negative offset), shifting the `Real` row right relative to `Get`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `EpisodeOffsetAligner` | widget | A | Interactive dual-row `Get` / `Real` episode alignment control. |
| `createState` | method | B | Allocate drag-tracking state. |
| `build` | method | A | Render the responsive `Get`/`Real` ruler, slider, steppers and quick-offset chips. |
| `_realCell` | method | B | Render one `Real` cell as `-`, anchor highlight or matched release pill. |
