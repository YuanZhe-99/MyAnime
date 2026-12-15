# lib/features/settings/views/settings_page.dart

Appearance rows use MyAppsSettingsSegmentRow with shared geometry and spacing.
DATA renders common data action tiles. Application state, callbacks and routes remain here.

P5 body delegates designed partitioning to MyAppsPaneBody; actual split mode
updates the routing cache. Width policy remains app-owned.

Settings group rendering and single-choice segments delegate to myapps_ui.
The app retains labels, state callbacks, routes and storage. Common ARB values
are validated by shared_l10n_test; see [../../../../shared-ui.md](../../../../shared-ui.md).

`SettingsPage` is the app's main Settings screen: the profile header (display name and avatar, 1.7.0), theme/interface-style/locale/calendar preferences (backed by
`shared/providers/app_settings.dart`), the reminder toggle, the Kana-tab switch, the *Categories & recommendations* section (automatic
categories, recommendations and on-device AI), data actions (WebDAV sync entry point,
backup entry point, ZIP/Markdown export/import, duplicate check, storage location), desktop-only
tray/auto-start/local-API-server controls, and the About section (version, privacy policy,
licenses). It is a `ConsumerStatefulWidget` (Riverpod) that also listens to
`AutoSyncService.addOnStatusChanged` so the WebDAV row's error/conflict subtitle stays live without
navigating away. Unlike `license_page.dart`/`privacy_policy_page.dart`, most of its non-`build`
methods are real action handlers — reading/writing `AnimeStorage`'s JSON config, calling
`ImportExportService`, `LocalApiServer`, `ReminderService`, `TrayService`, and `launch_at_startup`
— so this page has a large Tier A surface despite being a "view" file.

Since 1.5.4 it is also a list-detail layout. On a window the app-wide split rule allows, the
first-level list stays on the left and the second-level page it leads to fills the right, the way
a system settings app behaves; on a narrower one every row pushes full-screen exactly as before.
The private `_SettingsDetail` enum names the seven rows that participate — home-screen widgets and
AI (both since 1.9.7), WebDAV sync, backup, duplicate check, privacy policy and license — and `_open` is the single place that decides which
of the two things a tap does. Everything else on the page is an inline control or a dialog, and
neither is a page. See [`../../../../adaptive-layout.md`](../../../../adaptive-layout.md). See
[`../../../platform-notes.md`](../../../../platform-notes.md) for the desktop-only API server/tray
behavior these handlers configure, and
[`../../../sync.md`](../../../../sync.md) /
[`../../../backup-restore.md`](../../../../backup-restore.md) for what the WebDAV/backup entry points
lead to (`../../../shared/views/webdav_config_page.md`, `backup_page.md` in this same directory).

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `SettingsPage({super.key})` | constructor (`SettingsPage`) | B | Create a settings page instance. |
| `createState` | method (widget lifecycle) | B | Create the mutable state object for this widget. |
| `initState` | method (widget lifecycle) | B | Kick off version/storage-path/reminder loads and register the sync-status listener. |
| `dispose` | method (widget lifecycle) | B | Remove the sync-status listener. |
| `_refreshSyncStatus` | method (widget helper) | B | Rebuild the page when background sync status changes. |
| [`_loadVersion`](#loadversion) | method (`_SettingsPageState`) | A | Load and store the app's version/build-number string. |
| [`_detailPage`](#detailpage) | method (widget helper) | A | Build the second-level page a settings row leads to. |
| `_aiSettingsBody` | method (widget helper) | B | Build the body of the AI settings page (1.9.7): a `Consumer` returning `AiSettingsTiles` with `featuresOn` from the two feature switches. |
| [`_open`](#open) | method (`_SettingsPageState`) | A | Open a second-level page the way the current layout calls for. |
| [`_buildDetailPane`](#builddetailpane) | method (widget helper) | A | Build the right-hand pane of the two-pane settings layout. |
| [`_buildSettingsList`](#buildsettingslist) | method (widget helper) | A | Build the first-level settings list. |
| `_buildSection` | method (widget helper) | B | Render a titled settings section. |
| [`_calendarLayoutLabel`](#calendarlayoutlabel) | method (`_SettingsPageState`) | A | Map a `HomeCalendarLayout` value to its localized label. |
| [`_homeCalendarTimeBasisLabel`](#homecalendartimebasislabel) | method (`_SettingsPageState`) | A | Map a `HomeCalendarTimeBasis` value to its localized label. |
| [`_loadMetadataSettings`](#loadmetadatasettings) | method (`_SettingsPageState`) | A | Load the background metadata-update preferences. |
| [`_setMetadataPolicy`](#setmetadatapolicy) | method (`_SettingsPageState`) | A | Persist a new policy and start or stop the service. |
| [`_metadataPolicyLabel`](#metadatapolicylabel) | method (`_SettingsPageState`) | A | Localize a background-update policy option. |
| [`_buildMetaPolicyDropdown`](#buildmetapolicydropdown) | method (`_SettingsPageState`) | A | Build the background-update policy picker. |
| [`_weekdayLabel`](#weekdaylabel) | method (`_SettingsPageState`) | A | Map a weekday number to its localized short label. |
| `_isDesktop` | getter (`_SettingsPageState`) | B | Report whether the app is running on a desktop platform. |
| [`_exportData`](#exportdata) | method (`_SettingsPageState`) | A | Export anime data as a ZIP or Markdown file to a user-chosen folder. |
| [`_importData`](#importdata) | method (`_SettingsPageState`) | A | Confirm and import a previously exported ZIP bundle. |
| [`_openDataFolder`](#opendatafolder) | method (`_SettingsPageState`) | A | Open the app's data folder in the OS file explorer. |
| [`_loadStoragePath`](#loadstoragepath) | method (`_SettingsPageState`) | A | Load and store the current data storage path. |
| [`_loadReminder`](#loadreminder) | method (`_SettingsPageState`) | A | Load and parse the persisted reminder enabled flag and time. |
| [`_loadTraySettings`](#loadtraysettings) | method (`_SettingsPageState`) | A | Load and store the persisted minimize/close-to-tray flags. |
| [`_loadAutoStartStatus`](#loadautostartstatus) | method (`_SettingsPageState`) | A | Query and store whether launch-at-startup is enabled. |
| [`_loadApiSettings`](#loadapisettings) | method (`_SettingsPageState`) | A | Load and store the persisted local API server settings. |
| [`_showApiSettingsDialog`](#showapisettingsdialog) | method (`_SettingsPageState`) | A | Edit, persist, and apply the local API server's address/port/credentials. |
| [`_setReminderEnabled`](#setreminderenabled) | method (`_SettingsPageState`) | A | Persist the reminder on/off flag and restart the periodic check. |
| [`_pickReminderTime`](#pickremindertime) | method (`_SettingsPageState`) | A | Let the user pick a new daily reminder time and persist it. |
| [`_showStoragePathDialog`](#showstoragepathdialog) | method (`_SettingsPageState`) | A | Edit and apply a custom (or reset-to-default) data storage path. |
| `build` | method (widget build) | B | Render the full settings list for the current state/platform. |

## Documentation

### `Widget _detailPage(_SettingsDetail detail)` <a id="detailpage"></a>
- **Kind:** method of `_SettingsPageState` (widget helper)
- **Source:** `lib/features/settings/views/settings_page.dart` (approx. line 140)
- **Purpose:** Build the second-level page a settings row leads to.
- **Inputs:** `detail` — which of the seven.
- **Returns:** `Widget` — the page, itself a `Scaffold` with its own app bar.
- **Side effects:** None beyond building widgets.
- **Algorithm:** A `switch` from the enum to `HomeWidgetSettingsPage` (1.9.7; see
  [`home_widget_settings_page.md`](home_widget_settings_page.md)), `MyAppsAiSettingsPage` (1.9.7,
  MyApps-AI v0.6.3; titled `aiUseOnDevice`, hosting `_aiSettingsBody()`), `WebDAVConfigPage`,
  `BackupPage`, `DuplicateCheckPage`, `PrivacyPolicyPage` or `app_license.LicensePage`.
- **Usage:**
  ```dart
  Navigator.of(context, rootNavigator: true)
      .push(MaterialPageRoute(builder: (_) => _detailPage(detail)));
  ```
  (from `_open`, same file)
- **Notes:** The same widget serves both modes — pushed full-screen on a narrow window, hosted in
  the detail pane on a wide one. **None of the pages needed a change to become embeddable**,
  because the pane wraps them in a nested `Navigator` holding a single route, which reports
  `canPop == false`, so their app bars grow no back arrow.

  Not on this list, deliberately: the open-source licenses row, which calls Flutter's own
  `showLicensePage`. That page already contains its own master-detail, and nesting it would put
  three panes on screen.

### `void _open(_SettingsDetail detail)` <a id="open"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (approx. line 157)
- **Purpose:** Open a second-level page the way the current layout calls for.
- **Inputs:** `detail`.
- **Returns:** None.
- **Side effects:** Either selects the detail pane's page (`setState`) or pushes a route on the
  root navigator.
- **Algorithm:** When `_twoPane`, `setState(() => _detail = detail)`; otherwise push
  `_detailPage(detail)` on the root navigator, exactly as every one of these rows did before 1.5.4.
- **Usage:**
  ```dart
  onTap: () => _open(_SettingsDetail.webdav),
  ```
  (from `_buildSettingsList`, same file)
- **Notes:** All seven rows go through here, so the two modes cannot drift apart. `_twoPane` is
  cached during `build` rather than recomputed here, so what a tap does always matches what was on
  screen when it happened.

### `Widget _buildDetailPane(AppLocalizations l10n)` <a id="builddetailpane"></a>
- **Kind:** method of `_SettingsPageState` (widget helper)
- **Source:** `lib/features/settings/views/settings_page.dart` (approx. line 177)
- **Purpose:** Build the right-hand pane of the two-pane settings layout.
- **Inputs:** `l10n` — for the placeholder's label.
- **Returns:** `Widget`.
- **Side effects:** None beyond building widgets.
- **Algorithm:** With nothing selected, a centred `Icons.tune_outlined` above
  `l10n.settingsSelectItem`. Otherwise a `Navigator` keyed on the selection whose `onGenerateRoute`
  returns `_detailPage(_detail!)`.
- **Usage:**
  ```dart
  Expanded(child: _buildDetailPane(l10n)),
  ```
  (from `_SettingsPageState.build`, same file)
- **Notes:** The nested `Navigator` is what gives the hosted page a real route, which keeps
  `Navigator.pop` inside it meaningful and its app bar leading-free. Keying it on the selection
  disposes and rebuilds on every change, which is correct for the three pages that load
  asynchronously when they mount.

  Shrinking below the gate — folding a device shut — leaves `_detail` set but unused, so the list
  returns and unfolding restores the selection. That mirrors how the list column preference is
  clamped rather than rewritten.

### `Widget _buildSettingsList(AppLocalizations l10n, AppSettings settings, AppSettingsNotifier notifier, bool usesJapaneseCalendar)` <a id="buildsettingslist"></a>
- **Kind:** method of `_SettingsPageState` (widget helper)
- **Source:** `lib/features/settings/views/settings_page.dart` (approx. line 806)
- **Purpose:** Build the first-level settings list.
- **Inputs:** `l10n`; `settings` and `notifier` for the Riverpod-backed controls;
  `usesJapaneseCalendar`, which disables the week-start row.
- **Returns:** `Widget` — the scrolling `ListView` of sections.
- **Side effects:** None beyond building widgets; the rows' own callbacks have their own.
- **Algorithm:** Unchanged from what `build` used to return directly: a `ProfileHeader` (since 1.7.0, always the first child, so it shows in both the one-pane and the two-pane layout; see [`../../profile/views/profile_header.md`](../../profile/views/profile_header.md)) followed by the General, Data, Debug,
  Desktop and About sections. Since 1.7.1 General holds, right after the theme `SegmentedButton`, the *Interface style* picker that replaces 1.7.0's *Floating navigation bar* `SwitchListTile`: a `ListTile` (`auto_awesome_outlined` icon, title *Interface style*, subtitle describing the two styles) followed by a `SegmentedButton<AppUiStyle>` with the segments *Material 3* and *Expressive*, padded like the theme picker (`settings.uiStyle` / `notifier.setUiStyle`). Expressive (the default) also shows the compact floating bar; Material 3 uses the classic one. Since 1.7.2, right after it, a *Navigation position* `ListTile` (`view_sidebar_outlined`, `settingsNavPlacement` and its description) with a `SegmentedButton<NavPlacement>` of *Bottom* (the default), *Side on wide* and *Side* (`settings.navPlacement` / `notifier.setNavPlacement`; shown for both styles), and, only while the placement is not *Bottom*, a *Side navigation position* `ListTile` (`swap_horiz`) with a `SegmentedButton<bool>` of *Left* and *Right* (`settings.navRailOnRight` / `notifier.setNavRailOnRight`). Since 1.6.0 General ends with the *Kana quick reference*
  `SwitchListTile`, bound to `settings.kanaTabEnabled` and `notifier.setKanaTabEnabled`; its
  description names MyNihongo!!!!! without a store link.
  Since 1.9.4, on Android and iOS only (`HomeWidgetService.isSupported`), a *Home-screen widgets*
  section (`settingsWidgets`) sits between General and *Categories & recommendations*. Since 1.9.7 it
  holds one `ListTile` (`widgets_outlined`, title `settingsWidgetTextSize`, subtitle
  `settingsWidgetsDesc`, a chevron, `selected` while its page is in the detail pane) that calls
  `_open(_SettingsDetail.widgets)`; the sliders and previews moved to
  [`HomeWidgetSettingsPage`](home_widget_settings_page.md). From 1.9.4 to 1.9.6 the section held the
  shared `WidgetTextScaleControl` bound to `settings.widgetTextScale` and a `HomeWidgetPreview` of both
  widgets inline.
  Since 1.6.0 (M4) a *Categories & recommendations* section (`aiSectionTitle`) follows General: the
  *Automatic categories* `SwitchListTile` (`settings.autoCategoriesEnabled` /
  `notifier.setAutoCategoriesEnabled`), then — since 1.6.0 (M5) — the *Recommendations*
  `SwitchListTile` (`settings.recommendationsEnabled` / `notifier.setRecommendationsEnabled`), then
  — since 1.9.7 — a `MyAppsAiSettingsEntry` row (MyApps-AI v0.6.3; title `aiUseOnDevice`, subtitle
  `aiSettingsEntryDesc`, `builder` `_aiSettingsBody()`, `selected` while its page is in the detail
  pane, `onTap` `_open(_SettingsDetail.ai)`), then — only while automatic categories are on —
  [`CategorizeNowTile`](../../categories/widgets/categorize_now_tile.md). Until 1.9.6 the entry's
  place held [`AiSettingsTiles`](../../ai/widgets/ai_settings_tiles.md) inline; it is now the body of
  the AI settings page.
- **Usage:**
  ```dart
  final list = _buildSettingsList(l10n, settings, notifier, usesJapaneseCalendar);
  if (!_twoPane) return list;
  ```
  (from `_SettingsPageState.build`, same file)
- **Notes:** Extracted in 1.5.4 so one list can be the whole body on a narrow window and the left
  pane on a wide one, rather than being written twice. The seven `›` rows carry
  `selected: _twoPane && _detail == ...` so the current pane is highlighted, as a system settings
  app does.

  Its trailing `DropdownButton`s, and their items, set `alignment: AlignmentDirectional.centerEnd`.
  Both halves are needed: the menu overlays the button with the selected item on top of it, so
  aligning only the button would make the label jump sideways as the menu opens.

### `Future<void> _loadVersion()` <a id="loadversion"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 105)
- **Purpose:** Read the app's package version/build number and store it for display in the About
  section.
- **Inputs:** None.
- **Returns:** None (sets the `_version` field).
- **Side effects:** Calls `PackageInfo.fromPlatform()` (platform channel call).
- **Algorithm:** Await `PackageInfo.fromPlatform()`; if still `mounted`, `setState` the `_version`
  field to `'${info.version}+${info.buildNumber}'`.
- **Usage:**
  ```dart
  @override
  void initState() {
    super.initState();
    _loadVersion();
    ...
  }
  ```
- **Notes:** None.

### `String _calendarLayoutLabel(HomeCalendarLayout layout, AppLocalizations l10n)` <a id="calendarlayoutlabel"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 140)
- **Purpose:** Translate a `HomeCalendarLayout` enum value into its localized display label for the
  home-calendar-layout dropdown.
- **Inputs:** `layout` — `HomeCalendarLayout.local` or `.japanese`; `l10n` — the current
  `AppLocalizations`.
- **Returns:** The matching localized `String`.
- **Side effects:** None.
- **Algorithm:** `switch` expression: `local` -> `l10n.settingsHomeCalendarLayoutLocal`,
  `japanese` -> `l10n.settingsHomeCalendarLayoutJapanese`.
- **Usage:**
  ```dart
  for (final layout in HomeCalendarLayout.values)
    DropdownMenuItem(
      value: layout,
      child: Text(_calendarLayoutLabel(layout, l10n)),
    ),
  ```
- **Notes:** None.

### `String _homeCalendarTimeBasisLabel(HomeCalendarTimeBasis basis, AppLocalizations l10n)` <a id="homecalendartimebasislabel"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 155)
- **Purpose:** Translate a `HomeCalendarTimeBasis` enum value into its localized display label for
  the home-calendar-time-basis dropdown.
- **Inputs:** `basis` — `HomeCalendarTimeBasis.jst` or `.local`; `l10n` — the current
  `AppLocalizations`.
- **Returns:** The matching localized `String`.
- **Side effects:** None.
- **Algorithm:** `switch` expression: `jst` -> `l10n.settingsHomeCalendarTimeBasisJst`, `local` ->
  `l10n.settingsHomeCalendarTimeBasisLocal`.
- **Usage:**
  ```dart
  for (final basis in HomeCalendarTimeBasis.values)
    DropdownMenuItem(
      value: basis,
      child: Text(_homeCalendarTimeBasisLabel(basis, l10n)),
    ),
  ```
- **Notes:** None.

### `Future<void> _loadMetadataSettings()` <a id="loadmetadatasettings"></a>
- **Kind:** method of `_SettingsPageState`
- **Purpose:** Load the background metadata-update policy and cover-prefetch flag.
- **Side effects:** Reads `storage_config.json` and rebuilds.
- **Notes:** Goes through `MetadataUpdateService.effectivePolicy` rather than reading the raw string,
  so the control shows the behavior actually in force — the platform default when nothing is stored,
  not a fixed value. Only called under `AppFlavor.isFull`.

### `Future<void> _setMetadataPolicy(MetadataUpdatePolicy policy)` <a id="setmetadatapolicy"></a>
- **Kind:** method of `_SettingsPageState`
- **Side effects:** Writes `storage_config.json`, then starts or stops the background service.
- **Notes:** Starting/stopping here is what makes the change take effect immediately instead of at
  the next launch.

### `String _metadataPolicyLabel(MetadataUpdatePolicy policy, AppLocalizations l10n)` <a id="metadatapolicylabel"></a>
- **Kind:** method of `_SettingsPageState`
- **Notes:** `noCellular` is worded "don't use cellular data" rather than "Wi-Fi only", because the
  check also passes on a wired desktop connection — and because it detects the link type, not
  whether the link is metered. See
  [`../../../../platform-notes.md`](../../../../platform-notes.md).

### `Widget _buildMetaPolicyDropdown(AppLocalizations l10n)` <a id="buildmetapolicydropdown"></a>
- **Kind:** method of `_SettingsPageState`
- **Purpose:** Build the background-update policy picker.
- **Returns:** `Widget` — a `DropdownButton<MetadataUpdatePolicy>`.
- **Side effects:** Persists the choice through `_setMetadataPolicy`.
- **Notes:** Sits on its tile's **title row**, not in the tile's `trailing` slot. `trailing` shares
  its horizontal band with the title *and* the subtitle, which confined the row's description to a
  narrow ragged column beside the dropdown — six wrapped lines in the two-pane settings layout. On
  the title row it costs the title alone, and the description gets the full tile width, running
  under the dropdown. `Expanded` on the title text is what lets the title wrap rather than overflow
  when the pane is at its narrowest, and `style` is pinned to `bodyMedium` because `ListTile` styles
  its `title` slot larger than its `trailing` one. `test/settings_two_pane_ui_test.dart` pins the
  result by asserting the description's right edge runs past the dropdown's left edge.

### `String _weekdayLabel(int weekday, AppLocalizations l10n)` <a id="weekdaylabel"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 170)
- **Purpose:** Translate a Dart weekday number into its localized short label for the
  week-start-day dropdown.
- **Inputs:** `weekday` — Dart's `1` (Monday) through `7` (Sunday); `l10n` — the current
  `AppLocalizations`.
- **Returns:** The matching localized short weekday name, or `''` if `weekday` is out of range
  after clamping still lands on the unused index 0 slot.
- **Side effects:** None.
- **Algorithm:**
  1. Build a fixed 8-entry list `['', dayMon, dayTue, dayWed, dayThu, dayFri, daySat, daySun]`
     (index 0 is an unused placeholder so indices `1..7` line up with Dart's Monday=1..Sunday=7).
  2. Return `days[weekday.clamp(1, 7)]`.
- **Usage:**
  ```dart
  for (final weekday in weekdaySequence(defaultWeekStartDay))
    DropdownMenuItem(
      value: weekday,
      child: Text(_weekdayLabel(weekday, l10n)),
    ),
  ```
  (`weekdaySequence`/`defaultWeekStartDay` come from
  [`../../../shared/utils/calendar_preferences.md`](../../../shared/utils/calendar_preferences.md).)
- **Notes:** The doc comment on this method explicitly calls out the Monday=1..Sunday=7 numbering
  convention; `clamp(1, 7)` guards against an out-of-range input reaching the placeholder index 0.

### `Future<void> _exportData()` <a id="exportdata"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 197)
- **Purpose:** Let the user export their anime data as either a ZIP bundle or a Markdown summary
  to a folder they choose.
- **Inputs:** None (reads `context`).
- **Returns:** None.
- **Side effects:** Opens a format-choice dialog and a directory picker; writes a new file to disk
  via `ImportExportService`; shows a success snackbar.
- **Algorithm:**
  1. Show a `SimpleDialog` offering `'zip'` or `'markdown'`; if dismissed, stop.
  2. Prompt for a destination directory via `FilePicker.platform.getDirectoryPath()`; if
     cancelled, stop.
  3. If the choice was `'markdown'`, call `ImportExportService.exportMarkdown(dir)`
     ([`../../../shared/services/import_export_service.md#exportmarkdown`](../../../shared/services/import_export_service.md#exportmarkdown));
     otherwise call `ImportExportService.exportZIP(dir)`
     ([`#exportzip`](../../../shared/services/import_export_service.md#exportzip)).
  4. If a non-null path came back, show the `exportSuccess` snackbar.
- **Usage:**
  ```dart
  ListTile(
    leading: const Icon(Icons.file_upload_outlined),
    title: Text(l10n.exportData),
    onTap: _exportData,
  ),
  ```
- **Notes:** A `null` returned path (export failure) is silently not reported — no failure
  snackbar branch exists here, unlike `_importData`.

### `Future<void> _importData()` <a id="importdata"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 257)
- **Purpose:** Let the user pick a previously exported ZIP bundle, confirm, and import it.
- **Inputs:** None (reads `context`).
- **Returns:** None.
- **Side effects:** Opens a file picker and a confirmation dialog; may overwrite local
  `anime_data.json`/images via `ImportExportService.importZIP`; shows a success/failure snackbar.
- **Algorithm:**
  1. `FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'])`; if no file
     was picked, stop.
  2. Show an `AlertDialog` confirmation; if not confirmed, stop.
  3. Call `ImportExportService.importZIP(path)`
     ([`../../../shared/services/import_export_service.md#importzip`](../../../shared/services/import_export_service.md#importzip)).
  4. Show `importSuccess` or `importFailed` depending on the returned `bool`.
- **Usage:**
  ```dart
  ListTile(
    leading: const Icon(Icons.file_download_outlined),
    title: Text(l10n.importData),
    onTap: _importData,
  ),
  ```
- **Notes:** Import enforces its own path-traversal protections inside
  `ImportExportService.importZIP` (see
  [`../../../backup-restore.md`](../../../../backup-restore.md)); this method just drives the picker
  and confirmation UI.

### `Future<void> _openDataFolder()` <a id="opendatafolder"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 298)
- **Purpose:** Open the app's data directory in the host OS's file explorer (desktop only).
- **Inputs:** None.
- **Returns:** None.
- **Side effects:** Spawns a native OS process (`explorer`, `open`, or `xdg-open`).
- **Algorithm:**
  1. Get the app directory via `AnimeStorage.getAppDir()`
     ([`../../../features/anime/services/anime_storage.md#getappdir`](../../../features/anime/services/anime_storage.md#getappdir)).
  2. Branch on platform: Windows -> `Process.run('explorer', [appDir.path])`; macOS ->
     `Process.run('open', [appDir.path])`; Linux -> convert the path to a `file:` URI and
     `Process.run('xdg-open', [uri.toFilePath()])`.
- **Usage:**
  ```dart
  if (_isDesktop)
    ListTile(
      leading: const Icon(Icons.folder_open_outlined),
      title: Text(l10n.dataMigration),
      subtitle: Text(l10n.dataMigrationDesc),
      onTap: _openDataFolder,
    ),
  ```
- **Notes:** No explicit handling if the platform is none of Windows/macOS/Linux (e.g. mobile) —
  the `ListTile` that calls this is itself only shown `if (_isDesktop)`, so that case is filtered
  out at the call site rather than inside this method.

### `Future<void> _loadStoragePath()` <a id="loadstoragepath"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 315)
- **Purpose:** Load and display the current data storage path (desktop-configurable).
- **Inputs:** None.
- **Returns:** None (sets `_storagePath`).
- **Side effects:** Reads the storage-path config via `AnimeStorage.getStoragePath()`.
- **Algorithm:** Await `AnimeStorage.getStoragePath()`
  ([`../../../features/anime/services/anime_storage.md#getstoragepath`](../../../features/anime/services/anime_storage.md#getstoragepath));
  if `mounted`, `setState` the path.
- **Usage:** Called from `initState` and again after `_showStoragePathDialog` successfully applies
  a new path.
- **Notes:** None.

### `Future<void> _loadReminder()` <a id="loadreminder"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 325)
- **Purpose:** Load the persisted reminder enabled flag and time, parsing the stored `"HH:MM"`
  string into a `TimeOfDay`.
- **Inputs:** None.
- **Returns:** None (sets `_reminderEnabled`/`_reminderTime`).
- **Side effects:** Reads the app config via `AnimeStorage.readConfig()`.
- **Algorithm:**
  1. Await `AnimeStorage.readConfig()`
     ([`../../../features/anime/services/anime_storage.md#readconfig`](../../../features/anime/services/anime_storage.md#readconfig)).
  2. Read `config['reminderEnabled']` as `bool?`, defaulting to `false`.
  3. If `config['reminderTime']` is a non-null string, split it on `':'` and `int.tryParse` each
     half, defaulting to hour `18`/minute `0` on parse failure, and build a `TimeOfDay`.
- **Usage:** Called from `initState`.
- **Notes:** A malformed `reminderTime` string with fewer than two `:`-separated parts would throw
  a `RangeError` on `p[1]` — the code assumes the persisted format is always well-formed, since it
  is only ever written by [`_pickReminderTime`](#pickremindertime) in the same `"HH:MM"` shape.

### `Future<void> _loadTraySettings()` <a id="loadtraysettings"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 346)
- **Purpose:** Load the persisted minimize-to-tray and close-to-tray flags (desktop only).
- **Inputs:** None.
- **Returns:** None (sets `_minimizeToTray`/`_closeToTray`).
- **Side effects:** Reads the app config via `AnimeStorage.readConfig()`.
- **Algorithm:** Await `AnimeStorage.readConfig()`; read `minimizeToTray`/`closeToTray` as
  `bool?`, defaulting both to `false`.
- **Usage:** Called from `initState`, guarded by `if (_isDesktop)`.
- **Notes:** None.

### `Future<void> _loadAutoStartStatus()` <a id="loadautostartstatus"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 360)
- **Purpose:** Query the OS-level launch-at-startup registration state (desktop only).
- **Inputs:** None.
- **Returns:** None (sets `_autoStart`).
- **Side effects:** Calls `launchAtStartup.isEnabled()` (the `launch_at_startup` package).
- **Algorithm:** Await `launchAtStartup.isEnabled()`; if `mounted`, `setState` `_autoStart`.
- **Usage:** Called from `initState`, guarded by `if (_isDesktop)`.
- **Notes:** See [`../../../platform-notes.md`](../../../../platform-notes.md) for how
  `launch_at_startup` handles desktop auto-start.

### `Future<void> _loadApiSettings()` <a id="loadapisettings"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 371)
- **Purpose:** Load the persisted local API server settings (enabled flag, port, listen address,
  username, password) (desktop only).
- **Inputs:** None.
- **Returns:** None (sets `_apiEnabled`/`_apiPort`/`_apiListenAddress`/`_apiUsername`/
  `_apiPassword`).
- **Side effects:** Reads the app config via `AnimeStorage.readConfig()`.
- **Algorithm:** Await `AnimeStorage.readConfig()`; read each of the five `api*` keys with
  defaults (`apiEnabled: false`, `apiPort: 7788`, `apiListenAddress: 'localhost'`,
  `apiUsername`/`apiPassword: ''`).
- **Usage:** Called from `initState`, guarded by `if (_isDesktop)`.
- **Notes:** The `7788` default and `'localhost'` default match the documented defaults in
  [`../../../platform-notes.md`](../../../../platform-notes.md).

### `Future<void> _showApiSettingsDialog()` <a id="showapisettingsdialog"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 388)
- **Purpose:** Let the user edit the local API server's listen address, port, username, and
  password, persist the change, and restart the server so it takes effect.
- **Inputs:** None (reads current `_api*` fields to prefill the dialog's `TextEditingController`s).
- **Returns:** None.
- **Side effects:** Writes four config keys via `AnimeStorage.writeConfig`; restarts the local API
  server via `LocalApiServer.restart()`; shows a snackbar with the resulting port.
- **Algorithm:**
  1. Show an `AlertDialog` with four `TextField`s pre-filled from the current settings.
  2. If not saved (dialog dismissed) or unmounted afterward, stop.
  3. Parse the port with `int.tryParse(...) ?? 7788`; trim the address, defaulting to `'localhost'`
     if empty after trimming; trim username/password.
  4. Read the current config, overwrite `apiPort`/`apiListenAddress`/`apiUsername`/`apiPassword`
     (empty username/password are stored as `null`, not `''`), and
     `AnimeStorage.writeConfig(config)`
     ([`../../../features/anime/services/anime_storage.md#writeconfig`](../../../features/anime/services/anime_storage.md#writeconfig)).
  5. `setState` the four local fields to the new values.
  6. Await `LocalApiServer.restart()`
     ([`../../../shared/services/local_api_server.md#restart`](../../../shared/services/local_api_server.md#restart))
     so the running server (if any) picks up the new address/port/credentials.
  7. If `mounted`, show `settingsApiRestarted(LocalApiServer.port)`.
- **Usage:**
  ```dart
  ListTile(
    leading: const Icon(Icons.settings_outlined),
    title: Text(l10n.settingsApiServer),
    trailing: const Icon(Icons.chevron_right),
    enabled: _apiEnabled,
    onTap: _apiEnabled ? _showApiSettingsDialog : null,
  ),
  ```
- **Notes:** Only reachable while `_apiEnabled` is true (the `ListTile`'s `onTap` is `null`
  otherwise). Per [`../../../platform-notes.md`](../../../../platform-notes.md), a non-loopback
  listen address without credentials is refused at the server level, not validated here — this
  dialog will happily save an unsafe combination and let `LocalApiServer.restart()`/`start()`
  reject it.

### `Future<void> _setReminderEnabled(bool v)` <a id="setreminderenabled"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 472)
- **Purpose:** Turn the daily watch reminder on or off and persist the change.
- **Inputs:** `v` — the new switch state.
- **Returns:** None.
- **Side effects:** Writes `reminderEnabled` to the app config; restarts
  `ReminderService`'s periodic check.
- **Algorithm:**
  1. `setState` to update `_reminderEnabled` immediately.
  2. Read the config, set `config['reminderEnabled'] = v`, `AnimeStorage.writeConfig(config)`.
  3. Call `ReminderService.startPeriodicCheck()`
     ([`../../../shared/services/reminder_service.md`](../../../shared/services/reminder_service.md))
     unconditionally (even when turning reminders off).
- **Usage:**
  ```dart
  SwitchListTile(
    secondary: const Icon(Icons.notifications_outlined),
    title: Text(l10n.settingsReminder),
    value: _reminderEnabled,
    onChanged: _setReminderEnabled,
  ),
  ```
- **Notes:** `ReminderService.startPeriodicCheck()` is called regardless of the new value; the
  service itself is presumably responsible for no-op'ing when reminders are disabled.

### `Future<void> _pickReminderTime()` <a id="pickremindertime"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 485)
- **Purpose:** Let the user pick a new daily reminder time and persist it, resetting the
  "already reminded today" tracking so the new time takes effect immediately.
- **Inputs:** None (uses the current `_reminderTime` as the picker's initial value).
- **Returns:** None.
- **Side effects:** Writes `reminderTime` (and removes `lastReminderDate`) to the app config;
  conditionally restarts `ReminderService`'s periodic check.
- **Algorithm:**
  1. `showTimePicker` seeded with `_reminderTime`; if cancelled, stop.
  2. `setState` the new `_reminderTime`.
  3. Read the config, format the picked time as zero-padded `"HH:MM"`, store it as
     `config['reminderTime']`, and `config.remove('lastReminderDate')` so today isn't treated as
     already handled under the old time.
  4. `AnimeStorage.writeConfig(config)`.
  5. If `_reminderEnabled`, call `ReminderService.startPeriodicCheck()`.
- **Usage:**
  ```dart
  ListTile(
    leading: const SizedBox(width: 24),
    title: Text(l10n.settingsReminderTime),
    trailing: TextButton(
      onPressed: _pickReminderTime,
      child: Text(_reminderTime.format(context)),
    ),
  ),
  ```
- **Notes:** Removing `lastReminderDate` (rather than leaving it) is what makes a same-day time
  change take effect right away instead of waiting until tomorrow.

### `Future<void> _showStoragePathDialog()` <a id="showstoragepathdialog"></a>
- **Kind:** method of `_SettingsPageState`
- **Source:** `lib/features/settings/views/settings_page.dart` (line 506)
- **Purpose:** Let the user set a custom data storage path, or reset to the default location
  (desktop only).
- **Inputs:** None (prefills the dialog's text field with the current `_storagePath`).
- **Returns:** None.
- **Side effects:** May move the app's data directory via `AnimeStorage.setStoragePath`; shows a
  result snackbar.
- **Algorithm:**
  1. Show an `AlertDialog` with a text field (prefilled with `_storagePath`) and three actions:
     cancel (`null`), "reset default" (empty string `''`), confirm (the trimmed text field value).
  2. If the dialog returned `null` (cancelled), stop.
  3. Treat an empty resulting string as `null` (reset to default) when calling
     `AnimeStorage.setStoragePath(pathToSet)`
     ([`../../../features/anime/services/anime_storage.md#setstoragepath`](../../../features/anime/services/anime_storage.md#setstoragepath)).
  4. If it returned `true`, call [`_loadStoragePath`](#loadstoragepath) to refresh the displayed
     path and show `settingsResetDefaultLocation` or `settingsStoragePathUpdated` depending on
     whether the path was reset or set.
- **Usage:**
  ```dart
  if (_isDesktop)
    ListTile(
      leading: const Icon(Icons.folder_outlined),
      title: Text(l10n.settingsStorageLocation),
      subtitle: Text(_storagePath, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: _showStoragePathDialog,
    ),
  ```
- **Notes:** If `AnimeStorage.setStoragePath` returns `false` (e.g. the new path is invalid or the
  move failed), this method shows no failure feedback at all — the dialog simply closes with the
  displayed path unchanged.

## Changes in 1.6.7

The API dialog save, the reminder switch and time picker, and the API-enabled switch write through `AnimeStorage.updateConfig`, so several settings changed in quick succession all persist (each used to read the whole config, change a key and write it back). The API dialog save, the auto-start switch and the API-enabled switch check `mounted` after their awaited work before calling `setState`.


Current integration uses MyApps-AI v0.6.4, explicit platform injection, the shared source router (`createAiSourceRouter`) and the unified settings skeleton. WebDAV entry points require device-local notice acknowledgement before any network request; see [sync.md](../../../../sync.md).

## 2.0.1 · Auto Fetch

MyApps-Resources owns five metadata adapters, title matching and automatic task ranking. MyAnime owns connectivity, conversion, review and persistence. Foreground tasks prioritize missing fields and time waiting. Each anime has a 30-minute cooldown. Rolling limits are 12 tasks per 15 minutes and 48 per 24 hours. One task can contact multiple sources. Refresh, discovery and resource attempts have independent clocks. Force scan bypasses automatic budgets, freshness and backoff while preserving pacing and review. Resource updates are opt-in and inherit network policy. Cache-only writes preserve anime timestamps.
