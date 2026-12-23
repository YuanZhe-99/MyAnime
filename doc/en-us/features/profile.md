# Profile (Display Name and Avatar)

MyAnime!!!!! supports an optional user profile — a **display name** (up to 40 characters) and a **circular avatar** — synced across devices via WebDAV and included in local backups and ZIP exports. Shared model, merge, repository, and cropper components come from `myapps_profile` (`packages/myapps_ui`; see [`../shared-ui.md`](../shared-ui.md)), wired through app adapters under `lib/features/profile/` (indexed in [`../functions/INDEX.md`](../functions/INDEX.md)). For on-disk JSON and sync semantics, see [`../data-formats.md`](../data-formats.md#profilejson) and [`../sync.md`](../sync.md#the-profile-file).

## Where it appears and how to edit

- **Home app bar**: Renders a compact circular avatar at the leading edge of the **MyAnime!!!!!** title (person icon when unset; initial letter when only a display name is set). Tapping opens **Settings**.
- **Settings header**: Appears as the top row of **Settings** in both single-column and two-pane layouts. Tapping opens the **Profile** edit dialog containing the avatar preview, **Choose avatar**, **Adjust avatar** and **Remove** (when an avatar is set), and the **Name** text field:
  - **Avatar actions save immediately**: Choosing an image opens the platform file picker followed by the [avatar editor](#avatar-editor); **Adjust avatar** re-frames the current stored avatar; **Remove** writes explicit `null` with a fresh UTC timestamp and deletes the local avatar file. Invalid image files display a snackbar warning without altering existing state.
  - **Display name saves on Save**: Trims whitespace (an empty string clears the name to `null` with a fresh timestamp; unchanged names perform no disk write).

## Avatar editor

Picked images open in the full-screen interactive `AvatarEditorPage` rather than being auto-cropped:

- **Background isolate preparation**: Decodes the source image, applies EXIF orientation rotation, and downscales the longer edge to at most `2048 px` in a background isolate so UI frames never stutter.
- **Interactive framing**: Displays a square viewport with a circular mask and ring. Users drag to pan, pinch or scroll to zoom (`1×`–`8×`, clamped so the circle stays covered), **Rotate** in `90°` clockwise steps, or **Reset**.
- **Output**: Tapping **Save** crops the framed square in a background isolate to a **512 × 512 JPEG** (quality 88) under a fresh `images/avatar_<uuid>.jpg` filename.

## Sync, backups, and privacy

- **Conflict-free sync (`profile.json`)**: Fourth registered `DataModule`. `displayName` and `avatar` carry independent UTC timestamps and merge per field by last-writer-wins, while avatar files sync additively through `images/` (unique UUID filenames avoid overwriting remote files; replaced avatars are deleted locally on the editing device only). `ProfileNotifier` reloads automatically whenever WebDAV sync or backup restore updates local data.
- **Backups & sharing**: Included in v2 backups (module label *Profile*) and ZIP exports, and **excluded** from `.myanimeitem` share files.
