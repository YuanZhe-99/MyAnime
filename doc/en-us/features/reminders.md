# Reminder Notifications

`lib/shared/services/reminder_service.dart` schedules daily local notifications summarizing today's airing and unwatched episodes, using native OS scheduling on mobile and an in-process timer on desktop. Preferences (`reminderEnabled`, `reminderHour`, `reminderMinute`, `lastReminderDate`) live in device-local `storage_config.json` (see [`../data-formats.md`](../data-formats.md)).

## Mobile (Android and iOS)

- **7-day content-aware rolling window**: Uses `flutter_local_notifications` (`zonedSchedule` with `AndroidScheduleMode.inexactAllowWhileIdle`, requiring no `SCHEDULE_EXACT_ALARM` permission) to schedule one-shot per-day notifications for the **next 7 days**.
- **Zero empty alerts**: Each day's notification body is precomputed from current library data; days with zero airing or unwatched episodes are skipped outright.
- **IANA timezone lookup**: Resolves the local timezone location from the OS IANA identifier via `flutter_timezone` (never `DateTime.now().timeZoneName`, whose short abbreviations like `JST` or `PST` cannot be resolved reliably by the `timezone` database).
- **Refresh triggers**: Rebuilds the 7-day schedule on app launch, foreground resume, reminder preference edits, and debounced library writes (`ReminderService.notifyDataChanged()`). Android registers `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` in `AndroidManifest.xml` to survive device reboots.

## Desktop (Windows and macOS)

- **In-process 60-second check**: Runs a lightweight 60-second periodic timer via `local_notifier` exclusively on desktop platforms (preventing duplicate notifications on mobile) while the app is open or minimized to the system tray.
- **Deduplication**: Fires when local wall-clock time reaches the configured reminder time and `lastReminderDate` in `storage_config.json` has not yet recorded today's date (and at least one airing or unwatched episode exists).

## Timezone semantics

Episode air dates and airing eligibility are always evaluated in **Japan Standard Time (JST)** ([`anime-tracking.md`](anime-tracking.md)), whereas the notification delivery clock compares against the device's **local system time**. Call `ReminderService.startPeriodicCheck()` whenever reminder settings change.
