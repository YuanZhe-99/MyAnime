# Home-Screen Widgets

Two **"Up next"** home-screen widgets surface today's broadcast updates and your unwatched episode queue on **Android** and **iOS** without opening the app (desktop platforms have no widget surface). Envelope transport and preview primitives come from `packages/myapps_widget` (see [`../shared-widget.md`](../shared-widget.md)).

| Size | Android | iOS |
|---|---|---|
| **2×2 (Large)** | `UpNextWidgetProvider` (2 × 2 cells, resizable) | `systemSmall` home-screen widget (iOS 14+) |
| **2×1 (Strip)** | `UpNextStripWidgetProvider` (2 × 1 cells, resizable) | `accessoryRectangular` lock-screen / StandBy widget (iOS 16+) |

## What they show

Episode eligibility matches the Home tab ([`home-management-statistics.md`](home-management-statistics.md)): an episode is **to watch** when its status is `unwatched` and its JST air time (blank = `23:59` JST) has passed, while **"today"** follows the user's Home Calendar Time Basis (JST by default, or local device timezone).

- **2×2 widget**: App mark/title, a pill showing today's total airing count, a prominent **to-watch episode count** with series count, and up to two earliest unwatched queue rows (dropping to one row when vertical space is below `150 dp × scale` on Android or above `120%` text scale on iOS). Displays *All caught up* and the next upcoming broadcast when the queue is empty.
- **2×1 / lock-screen strip**: Tonal to-watch count badge (or check mark when zero) beside the top queued anime and today's update count (or next airing slot / *Nothing airs today*).
- Tapping either widget launches MyAnime!!!!!.

### Text size

**Settings › Home-screen widgets** (`HomeWidgetSettingsPage`, Android and iOS only) provides independent sliders scaling text from **90% to 150%** in 10% increments (default 100%) with live library-driven `HomeWidgetPreview` cards for both the **Large widget** (`widgetTextScale`) and **Strip widget** (`widgetStripTextScale`, defaulting to `widgetTextScale` until adjusted separately):

- On Android, `HomeWidgetPreview` queries the launcher's actual placed cell dimensions via `HomeWidgetService.placedSizes` (`AppWidgetManager` options) so line truncation and row count match placed widgets (falling back to 3×2 / 3×1 default cells at 75% display scale when unplaced or on iOS).

## Native design and data flow

- **Android**: RemoteViews XML layouts using Material You dynamic system colors (`values-v31` / `values-night-v31`) and `system_app_widget_background_radius` on Android 12+, falling back to `#673AB7` seed tones on Android 8–11.
- **iOS**: SwiftUI WidgetKit views with SF Symbols, soft brand gradient, `containerBackground` on iOS 17+, and `widgetAccentable` lock-screen tint support inside the `UpNextWidget` app extension (`group.com.yuanzhe.myAnime`).

Widgets never parse `anime_data.json` directly. Instead, `HomeWidgetService.notifyDataChanged()` debounces (2 seconds) after library writes, sync/restore reloads, foreground resumes, and locale/time-basis/text-scale changes, publishing a `myanime.upNext` envelope via `myapps_widget`:

```json
{
  "v": 1,
  "kind": "myanime.upNext",
  "pv": 1,
  "generatedAt": 1769605200000,
  "textScale": 1.0,
  "privacy": "normal",
  "refreshAt": [],
  "payload": {
    "timeZone": "Asia/Tokyo",
    "airedUnwatched": 2,
    "queueSize": 1,
    "episodes": [
      { "id": "…", "t": "Title", "e": 3, "at": 1768568400000, "w": false }
    ],
    "labels": {
      "appName": "MyAnime", "toWatch": "…", "today": "…", "caughtUp": "…",
      "noUpdates": "…", "next": "…", "episode": "EP {n}", "series": "{n} series"
    },
    "stripTextScale": 1.0
  }
}
```

### Staying accurate while the app is closed

`payload.episodes` includes active queue entries plus all scheduled broadcasts over the next **8 days** (up to 80 items) with UTC epoch timestamps (`at`) and watched/skipped flags (`w`), allowing native renderers to advance counts without waking Flutter:
- **Android** recounts on every launcher update (at least every 30 minutes via `updatePeriodMillis`).
- **iOS** schedules WidgetKit timeline entries at every air time over the next 24 hours plus midnight.

## Privacy

Widget snapshots are strictly device-local (never synced, backed up, or exported). Note that adding a widget makes queued anime titles visible on your home screen (or lock screen for the iOS rectangular widget) until removed.
