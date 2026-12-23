# AGENTS.md

Operating guide for agents working on **MyAnime!!!!!**. This file holds **only** rules about how to
work in this repository. Everything describing what the product *is* or *does* belongs in
`doc/en-us/` — see [Where to read what](#where-to-read-what).

MyAnime!!!!! is a privacy-first cross-platform anime tracking, playback, and media-library app for
Windows, macOS, Android, and iOS, built with Flutter. Treat the user's message as the change
request: plan, implement, verify, report.

## Required workflow

1. **Treat the user's message as the modification request.**
2. **Before any edit, run both pre-flight checks — every time, not only for releases:**
   - `git fetch` every remote (`origin` and `github`) and check whether the local branch (`master`)
     is behind or diverged. Do not start until any divergence is understood and resolved.
   - Fetch and check the six shared `packages/myapps_*` submodules against their upstream tags per
     [Working with shared submodules](#working-with-shared-submodules).
   - Repeat both checks right before a release commit.
3. **Read in order** per [Reading order](#reading-order). Plan when the work is non-trivial; active
   multi-step plans go into `PLAN.md`.
4. **Keep changes scoped.** Do not revert or disturb unrelated work in the tree.
5. **Update documentation in the same change set** per
   [Documentation standards and maintenance](#documentation-standards-and-maintenance).
6. **Verify** per [Verification](#verification).
7. **Report briefly, in English and Chinese:** what changed, what was verified (with concrete
   evidence), the current/pre-change version, the configured remotes (masked per
   [Remotes, secrets, and licensing](#remotes-secrets-and-licensing)), and anything that could not
   be run locally.
8. **Ask before pushing.** For normal code changes, ask whether to push to all remotes; the user
   must confirm the release version before any version bump, tag, or release push.

## Reading order

When you need to understand code, read in this order and stop as soon as you have what you need:

1. **`doc/en-us/`** — start here, always: `architecture.md` for system shape and cross-cutting
   rules, `functions/INDEX.md` to locate the right module and primary entry declarations, and the
   concept/feature docs for behavior.
2. **Comments in the source** — the Function Explanation Layer `///` doc comment immediately above
   each declaration.
3. **The implementation** — only when the docs and comments are insufficient, or when you must
   confirm actual behavior before changing it.

Do not jump straight to reading source bodies. Where docs and code disagree on something you are
about to change, verify against the code, then fix the docs in the same commit.

## Where to read what

| Question | Read |
|---|---|
| Active multi-step implementation plan (only while a plan is open) | `PLAN.md` |
| Documentation map and tracked toolchain / submodule versions | `doc/en-us/README.md` |
| Installation, `full` vs. `store` flavors, everyday usage, Local HTTP API quick reference, troubleshooting | `doc/en-us/user-guide.md` |
| App shell, flavors, repository layout, shared submodules, core invariants | `doc/en-us/architecture.md` |
| Module-by-module directory of responsibilities and entry declarations | `doc/en-us/functions/INDEX.md` |
| When the UI splits into panes or columns; foldable & navigation rules | `doc/en-us/adaptive-layout.md` |
| `Anime` schema, `extraJson`, files on disk, what syncs, `storage_config.json` keys | `doc/en-us/data-formats.md` |
| WebDAV sync flow, `.lock` heartbeats, privacy notice, conflicts, 5 registered modules | `doc/en-us/sync.md` |
| Backup format v2, blob GC, restore auto-sync safety contract, ZIP & Markdown transfer | `doc/en-us/backup-restore.md` |
| Per-feature behavior (tracking, series, AI categories/recommendations, search, updates, Watch, downloads, profile, widgets, sharing, duplicates, reminders, kana) | `doc/en-us/features/*.md` |
| Generic `mergeRecords<T>` and `mergeAnimeData` three-way merge algorithm | `doc/en-us/algorithms/three-way-merge.md` |
| Worked end-to-end sync and backup/restore scenarios | `doc/en-us/examples/*.md` |
| Windows/macOS/iOS/Android mechanisms, pinned dependencies, Local HTTP API, tray, limitations | `doc/en-us/platform-notes.md` |
| On-device AI platform facts (AICore, Foundation Models, weak linking), insight cards, device checklist | `doc/en-us/on-device-ai.md` |
| Shared `MyApps-UI` theme, adaptive layout, navigation shell, and `myapps_profile` ownership | `doc/en-us/shared-ui.md` |
| Shared `MyApps-AI` runtime, local `llama.cpp` GGUF models, and online sources ownership | `doc/en-us/shared-ai.md` |
| Shared `MyApps-Widget` home-screen widget envelope transport and native ownership | `doc/en-us/shared-widget.md` |
| CI jobs, build & verification commands, `tool/` scripts, fresh-clone submodule setup | `doc/en-us/ci-cd.md` |
| Structural mirror rules and English→Simplified Chinese glossary | `doc/en-us/translation-guide.md` |
| Release changelog and historical context behind deliberate safety fixes | `doc/en-us/version-history.md` |
| Shared sync, backup, and ZIP engine internals | `packages/myapps_data/doc/en-us/` |

## Documentation standards and maintenance

**Docs are the primary artifact. Update them first, and never let them drift.** Put product and
architecture explanations in `doc/`, never in `AGENTS.md`. Only add to `AGENTS.md` when the rule
governs how an agent must behave.

### Audience, tone, and platform neutrality

- **Write for general users and external developers — never as progress reports to the maintainer.**
  Never write status-report banners, debug diaries, dated experiment logs, QA run transcripts, or
  phrases like `"verified on this test machine"` in `README.md`, `PRIVACY_POLICY.md`, or `doc/`.
- **Treat all supported platforms objectively.** Windows (x64 and ARM64), macOS, Android, and iOS
  are supported first-class targets. Never label one operating system as the "primary development
  platform" or dismiss others as "experimental backends". State each platform's concrete OS
  mechanisms (such as Windows ARM64 system-player media opening, macOS sandbox bookmarks, Android
  16 KB-aligned `libaria2c.so`, or iOS download exclusion) and real verification boundaries
  objectively in `platform-notes.md`.

### Document roles and hygiene

- **Root `README.md`**: Public landing page for users and contributors — clear product summary,
  supported platforms and build flavors tables, grouped capabilities, installation & quick start,
  concise Desktop Local HTTP API quick reference, source build & verification commands,
  network/privacy transparency, and links into `doc/`. Do not paste release notes, patch blurbs, or
  long single-feature tutorials into `README.md`.
- **`doc/*/user-guide.md`**: Task-oriented end-user documentation (installation, `full` vs. `store`
  builds, UI customization, adding/matching anime, JST schedules & reminders, Watch & playback,
  `aria2c` downloads & SMB/NAS libraries, statistics & optional AI, WebDAV sync & backups, desktop
  tray & Local HTTP API, troubleshooting). Update it whenever user-facing workflows or API endpoints
  change.
- **Concept, feature, architecture, and developer docs**: Authoritative, timeless specifications of
  **current** design and behavior.
  - **Integrate edits cleanly into their proper sections.** Never prepend or append raw commit
    summaries, patch changelogs, or follow-up notes to the top or bottom of a file.
  - **No inline changelog accumulation.** Do not narrate version history inside concept or feature
    docs (avoid `"In 1.6.0..."`, `"Since 1.9.5..."`, `"Through 1.5.6..."`); historical progression
    belongs solely in `version-history.md`.
  - **No `PLAN.md` internal IDs.** Active multi-step plans live **only** in `PLAN.md` — never in
    `doc/` or `README.md`, and `doc/` must never cite `PLAN.md` or internal milestone/phase codes
    (such as `M0`–`M5`, `P1.1`, `P2`, `P3`, `D1`). Move long-lived contracts into `doc/` as items
    finish, and delete `PLAN.md` when the plan is complete.
  - **`platform-notes.md`** summarizes per-platform architecture, automated/live verification
    scope, and current known limitations — never dated lab-notebook logs.
- **`doc/*/functions/INDEX.md`**: Strictly **one row per module or package** (`lib/main.dart`,
  `lib/app`, `lib/features/*`, `lib/shared/*`, `lib/l10n`, `packages/*`, `tool`), naming its
  responsibility and primary entry declarations (`Start with`). Never reintroduce per-file `.md`
  pages under `functions/`, multi-module rows, declaration recount diaries, or commit-scoped rows;
  merge new entry symbols into their owning module's row.
- **`PRIVACY_POLICY.md`**: Keep root `PRIVACY_POLICY.md` and in-app `privacy_policy_page.dart`
  aligned in the same commit whenever persisted data, third-party data sources, AI behavior, or
  network requests change.
- **`doc/*/version-history.md`**: Add an entry for each release. Documentation-only commits do not
  bump versions or create tags.

### Synchronization, anchors, and bilingual parity

- Any change that adds, removes, or changes the behavior or signature of a function, a data format,
  a sync rule, an API endpoint, or a feature must update every affected concept/feature doc,
  `user-guide.md` (if user-visible), and `functions/INDEX.md` in the **same commit**.
- Preserve existing section heading anchors (`#...`) referenced by source comments,
  `version-history.md`, or sibling docs (or update all incoming links in the same commit).
- Every language directory under `doc/` (currently `en-us` and `zh-cn`) mirrors the others
  file-for-file: identical file names, heading level hierarchy, table row counts, and
  byte-identical fenced code blocks. `doc/en-us/` is authoritative: translate updates into natural,
  idiomatic prose in every language directory in the same commit per
  `doc/en-us/translation-guide.md`. Adding a new language means creating a complete mirror of
  `doc/en-us/` in the same change.
- **Glossary discipline**: Put new cross-cutting terminology into Section 5.1 of
  `translation-guide.md` across **all four** sibling repos (`MyAnime`, `MyDay`, `MyDevice`,
  `MyApps-DATA`), and put MyAnime-specific terms into this repo's Section 5.2 only.
- `dart run tool/check_docs.dart` must pass.

## Code and UI authoring rules

**Function Explanation Layer.** Every function, method, significant callback helper, constructor,
getter, and setter carries a structured doc comment immediately above it (`///` in Dart, and
matching doc comments in Kotlin, Swift, and scripts):

- `Purpose: <one short sentence describing what the declaration is responsible for>`
- `Inputs: <important parameters only; omit obvious ones if trivial>`
- `Returns: <what the caller receives, or None>`
- `Side effects: <state changes, file/network/database/UI effects, logging, mutation, or None>`
- `Notes: <important assumptions, edge cases, invariants, or when the declaration should be used;
  prefer None when there is nothing special to add>`

Keep each explanation concise, add one when adding a declaration, and update it in the same change
when editing an existing one. These comments are the second layer of the
[Reading order](#reading-order), so stale comments cause wrong edits — still verify load-bearing
behavior in the implementation before relying on a comment alone.

**Core implementation conventions:**

- **UTC timestamps** (`DateTime.now().toUtc()`) for anything compared across devices (`modifiedAt`).
  Local-time timestamps break sync conflict detection. Background cache-only writes
  (`patchExternalMeta`, `patchSeasonLabels`, resource cache refreshes) must pass the existing
  `modifiedAt` explicitly (remembering that `Anime.copyWith` defaults omitted `modifiedAt` to now).
- **Pretty-printed JSON** via `JsonEncoder.withIndent('  ')` for every JSON file written to disk so
  unchanged merged files hit WebDAV sync's raw-equality fast path.
- **Preserve unknown JSON fields** via the `extraJson` pattern (`withPreservedUnknownJson`) so an
  older build never deletes a newer build's fields during saves, imports, or merges.
- **File I/O goes through `AnimeStorage.getAppDir()`** so custom desktop storage paths migrate and
  work consistently.
- **Adaptive layout goes through `lib/shared/utils/adaptive_layout.dart`** — never add inline width
  breakpoints, measure shell pages against `shellContentWidth` / shell constraints, and measure
  pages hosted inside the Settings detail pane with `LayoutBuilder` rather than
  `MediaQuery.sizeOf(context)`.
- **Localization**: Update all four ARB catalogs (`app_en.arb`, `app_zh.arb`, `app_zh_TW.arb`,
  `app_ja.arb`) and regenerate tracked `lib/l10n/` files (`flutter gen-l10n`) together whenever UI
  copy changes.

## Behavior contract

Do not change any of these invariants without the user explicitly deciding to:

- **WebDAV compatibility contract**: The WebDAV wire format, remote directory layout, and `.lock`
  semantics are a strict compatibility contract with builds already in the field.
- **Local data formats**: `webdav_config.json`, `storage_config.json`, `.sync_base/`, `backups/`
  v2 bundles and SHA-256 blobs, `.myanimeitem` v1/v2 share files, and `<LibraryRoot>/.myanime_index.db`
  schemas likewise preserve backward compatibility.
- **Never auto-resolve true conflicts**: Two-sided `Anime` record conflicts are never silently
  resolved with last-writer-wins; `autoResolve` stays `false` at every call site.
- **Restore auto-sync safety**: Restoring a backup disables WebDAV auto-sync in `webdav_config.json`
  **before** the first file is written and re-enables it automatically **only** if the restore
  failed without writing anything (`!ok && !wroteAnything`).
- **Store build isolation**: Online anime search, episode resource adapters, download/library UI,
  and native `libaria2c.so` binaries stay excluded from `store` builds (`--dart-define=FLAVOR=store`).
  Every new store-reachable caller must gate on `AppFlavor.isFull` (and
  `DownloadCapability.isSupported` for downloads); `AnimeSearchService` and `MetadataUpdateService`
  themselves do not enforce flavor gating.
- **Frozen shared-service facades**: `WebDAVService`, `BackupService`, `ImportExportService`,
  `AutoSyncService`, and `HomeWidgetService` are thin facades over `myapps_data` and
  `myapps_widget`. Keep their public APIs unchanged so call sites and tests keep working; shared
  engine behavior changes belong in the owning submodule.
- **Single data-module registry**: `lib/app/data_modules.dart` is the single source of truth for
  registered data-file names, backup module keys, and module order (`anime_data.json`,
  `recommendations.json`, `playback_progress.json`, `profile.json`, `media_sources.json`). Never
  hardcode them elsewhere, and never place SMB passwords, online AI keys, local GGUF models,
  download queues, local paths, or `.myanime_index.db` files into synced or backed-up modules.
- **Re-export shims and shared ownership**:
  - `sync_progress.dart`, `sync_wake_lock.dart`, and the generic half of `sync_merge.dart` are
    re-export shims over `myapps_data` — never reintroduce implementations in them.
  - Shared theme and adaptive-layout implementations belong to `MyApps-UI` (`doc/en-us/shared-ui.md`).
  - Profile model, merge, image processing, repository, and avatar rendering/editor belong to
    `myapps_profile` (`packages/myapps_ui`); preserve app facades, storage/image adapters, module
    order, and provider reload subscriptions without reintroducing shared logic in shims.
  - Home-screen widget envelope transport belongs to `MyApps-Widget` (`doc/en-us/shared-widget.md`);
    do not reintroduce an app-specific widget method channel or flat store.
- **Explicit privacy & AI gates**: AI features remain off by default, System AI and local GGUF
  models never silently fall back to online providers, and both WebDAV sync and online AI endpoints
  require explicit per-device/per-host user acknowledgement before any network request runs.

## Working with shared submodules

The six shared libraries under `packages/` (`myapps_data`, `myapps_ui`, `myapps_ai`,
`myapps_widget`, `myapps_resources`, `myapps_downloads`) are Git submodules configured in
`.gitmodules` with **relative** sibling URLs (`../MyApps-*.git`) so they resolve against whichever
remote a clone tracks. Never write a hostname into `.gitmodules`.

Read the relevant ownership doc (`doc/en-us/shared-ui.md`, `doc/en-us/shared-ai.md`,
`doc/en-us/shared-widget.md`, `packages/myapps_data/doc/en-us/`) before touching integration code.

To consume a newer published shared tag:

```bash
cd packages/<submodule_name>
git fetch origin --tags && git checkout vX.Y.Z
cd ../..
flutter pub get && flutter analyze && flutter test
```

To change shared code: submodules check out detached, so `git switch main` inside the submodule
first, implement and verify the change there, tag it, and **push the commit and tag to both
`origin` and `github` remotes before** committing the submodule pointer update in MyAnime. A
pointer referencing an unpushed submodule commit breaks every other clone and CI.

## Verification

```bash
dart run tool/check_docs.dart
flutter analyze
flutter test
```

- Use the narrowest meaningful checks while iterating, then run `dart run tool/check_docs.dart`,
  `flutter analyze`, and the relevant (or full) `flutter test` targets before completing a task.
  Always include `flutter test test/anime_json_test.dart` when touching models or sync logic.
- When touching Android flavor packaging or `aria2c` build scripts, verify both `full` APK
  (`tool/check_full_has_aria2.sh`) and `store` AAB (`tool/check_store_no_aria2.sh`); when touching
  Apple plugins on macOS, verify weak linking with `tool/check_weak_link.sh`.
- **Never claim "verified" without executing the check;** report clearly what ran, on which host
  platform/architecture, and what could not be verified locally.

## Release, versioning, and git policy

### Version bumps, milestones, and release sequence

- **MyApps milestone releases**: For each completed milestone, increment the application patch
  version by `0.0.1` (publishing any modified shared submodule dependency to both remotes first).
- **Documentation-only changes** do not bump versions or create tags.
- For ordinary feature/fix work, do not bump versions or create tags until the user confirms the
  release version and confirms pushing.

Once the user confirms a release version `X.Y.Z`:

1. Update every version location:
   - `pubspec.yaml`: `version: X.Y.Z+N` (`N` increments by 1 per release)
   - `pubspec.yaml`: `msix_config.msix_version: X.Y.Z.0` (if MSIX ever diverges from the other
     locations, realign at the next bump rather than making a version-only edit)
   - `installer.iss`: `AppVersion=X.Y.Z`, `VersionInfoVersion=X.Y.Z.0`,
     `VersionInfoProductVersion=X.Y.Z` (keep x64 and ARM64 installer output filenames derived from
     `{#SetupSetting("AppVersion")}`)
   - `lib/features/anime/services/anime_search_service.dart`: the `userAgent` literal
     `'MyAnime/X.Y.Z (anime tracker)'` sent on search requests
   - Never hand-edit the Settings version display; it reads `PackageInfo.fromPlatform()`
2. Re-check `git fetch` (`origin` and `github`) and submodule status, and re-run full
   [Verification](#verification).
3. Commit all intended changes, including the new `doc/en-us/version-history.md` entry and its
   `doc/zh-cn/version-history.md` mirror.
4. Create an annotated tag `vX.Y.Z`.
5. Push **the commit first**, then the tag, to both `origin` and `github`.

**Branch note:** This repository's branch is `master` (`MyDay` uses `main` — do not assume). Push
`HEAD` or check `git branch --show-current` first, and verify with `git ls-remote`. GitHub Actions
release builds (`.github/workflows/build.yml`) trigger on `v*` tag pushes to `github`; tags must be
pushed explicitly.

### Agent co-author attribution

An agent that made a real, material contribution to a commit may add its own accurate
`Co-authored-by:` trailer. Attribution is strictly per commit: do not add an agent merely because
it reviewed, observed, or continued another agent's work, and never copy a trailer automatically
from an earlier commit. When multiple agents materially contributed, include one accurate trailer
each. Use the agent's actual documented identity; never invent a provider, model, name, or email.
Approved examples are `Co-authored-by: Codex <noreply@openai.com>` and, for Claude Code,
`Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>` with the model name replaced by the
actual model that performed the work. For another agent, use its verified documented identity; if
none is verified, omit the AI trailer unless the repository owner approves one.

### Remotes, secrets, and licensing

- `origin` → `<local_gitea_address>` (private Gitea)
- `github` → `git@github.com:YuanZhe-99/MyAnime.git`

Determine the repository path dynamically from the runtime workspace; never hardcode a
machine-specific absolute path in committed files.

- **Masking rule:** Always write the `origin` URL literally as `<local_gitea_address>` in committed
  files and reports. Never write the underlying Tailscale hostname or port anywhere in the
  repository, including `.gitmodules`.
- **Never commit:** secrets, credentials, `webdav_config.json`, `anime_ai_secrets.json`, signing
  keys (`key.properties`, `.jks`), private personal anime data, generated app data,
  `android/app/src/full/jniLibs/` binaries, `build/`, or local-only machine addresses.
- **Licensing:** MyAnime!!!!! is licensed under **GPL-3.0** (`LICENSE`). Keep shared `MyApps-*` and
  third-party open-source attributions (`llama.cpp`, OpenCC, `aria2`, `smbj`) accurate on
  `lib/features/settings/views/license_page.dart`.
