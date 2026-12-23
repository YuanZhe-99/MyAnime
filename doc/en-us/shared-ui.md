# Shared UI Foundations (`MyApps-UI`)

Shared theme construction, adaptive layout primitives, navigation chrome, settings controls, and user-profile components live in the `MyApps-UI` Git submodule (`packages/myapps_ui`, relative URL `../MyApps-UI.git`, pinned at `v0.1.8`). Full package documentation lives under `packages/myapps_ui/doc/en-us/`.

## Ownership and package split

`packages/myapps_ui` provides three sibling Dart packages consumed as path dependencies in `pubspec.yaml`:

- **`myapps_ui`**: Material 3 and Expressive `ThemeData` builders, `MyAppsNavigationShell` (compact floating pill bar, classic full-width bottom bar, and left/right `NavigationRail` with a stable content slot preserving child widget state across resize and placement switches), `MyAppsPaneBody` two-pane settings layout, responsive horizontal/wrapped settings choice rows, and online API configuration primitives.
- **`myapps_adaptive`**: Pure-Dart window shape and feed packing math (`canSplitLayout`, `useNavigationRail`, `columnCapacity`, `listRowCount`, and shared breakpoint constants) with zero Flutter widget dependencies.
- **`myapps_profile`**: Shared profile data model (`ProfileData`), field-level last-writer-wins merge (`mergeProfileData`), EXIF-aware background-isolate image preparation and 512 × 512 JPEG cropping, `ProfileRepository`, `ProfileAvatar`, `ProfileHeader`, and the full-screen interactive `AvatarEditorPage`.

## Application facades and adapters

MyAnime!!!!! retains application-level facades, domain policy, and persistence adapters without duplicating shared widget implementations:

- **Theme (`lib/app/theme.dart` & `lib/app/app.dart`)**: Supplies the deep-purple brand seed (`0xFF673AB7`), preserves stored `AppUiStyle` / `NavPlacement` serialization keys, and restricts `DynamicColorBuilder` wallpaper schemes to Android 12+.
- **Adaptive layout (`lib/shared/utils/adaptive_layout.dart`)**: Re-exports shared thresholds from `myapps_adaptive` alongside MyAnime-specific item minimums (anime tiles, kana tables, ranking filter rows, episode grids, and Statistics side-by-side panes; see [`adaptive-layout.md`](adaptive-layout.md)).
- **Navigation & settings (`ShellScaffold`, `SettingsPage`)**: Owns `go_router` route mappings, optional Kana destination filtering, `AppSettingsNotifier` persistence, and common + app-specific ARB localization catalogs (verified against shared catalogs by `test/shared_l10n_test.dart`).
- **Profile (`lib/features/profile/` & `lib/app/data_modules.dart`)**: `ProfileStore` injects the active `AnimeStorage.getAppDir()` root, atomic file writer, `ImageService` file resolution/cleanup, and `AutoSyncService` notifications; `data_modules.dart` keeps `profile.json` in fourth module order; and `ProfileNotifier` subscribes to sync/restore reload events.
- **License attribution (`lib/features/settings/views/license_page.dart`)**: Explicitly credits `MyApps-UI` (`myapps_ui`, `myapps_adaptive`, `myapps_profile`), its repository URL, and GNU GPL v3.

## Updating the submodule

Never reintroduce shared theme, navigation, adaptive-rule, or profile implementations inside app shims. When changing `MyApps-UI`:

1. Switch to `main` inside `packages/myapps_ui`, implement and verify the library change (including `packages/myapps_ui/tool/check_docs.py`), and tag the release.
2. Push the library commit and tag to **both** `origin` and `github` before updating MyAnime!!!!!.
3. Check out the published tag in `packages/myapps_ui`, run `flutter analyze` and `flutter test` at the repository root, and commit the submodule pointer update.
