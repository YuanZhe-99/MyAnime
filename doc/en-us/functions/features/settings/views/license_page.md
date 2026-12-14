# lib/features/settings/views/license_page.dart

The MyApps-AI notice includes myapps_ai_ui.

The notice includes MyApps-UI, all three consumed packages, source and GPL v3 URLs.

`LicensePage` is a tiny, fully static settings sub-page reached from Settings -> About -> License
(see `functions/features/settings/views/settings_page.md`). It has no state and no service
dependencies: the entire page is a `StatelessWidget` that renders a single hard-coded
`SelectableText` block holding the project's GPLv3 license notice (stored as the private
`_licenseText` static const `String` field). Since 1.5.7 that text ends with a "Third-party
components" section attributing the OpenCC character dictionaries behind
[`../../../shared/utils/chinese_convert_data.md`](../../../shared/utils/chinese_convert_data.md)
(Apache License 2.0). There is no Tier A logic in this file — it exists
purely to display static text, distinct from the generated third-party license page reachable via
`showLicensePage` elsewhere in `settings_page.dart`.

## Declarations

| Declaration | Kind | Tier | Purpose |
|---|---|---|---|
| `LicensePage({super.key})` | constructor (`LicensePage`) | B | Create a license page instance. |
| `build` | method (widget build) | B | Render the static GPLv3 license text in a scrollable, selectable view. |

## Documentation

No Tier A declarations in this file — both members are Tier B (a trivial constructor and a
`build` method that only lays out a `Scaffold`/`SelectableText` around the static
`_licenseText` field). See the Declarations table above for the full member list.

Includes llama.cpp MIT attribution, Apache-2.0 model provenance for explicitly downloaded Qwen3.5/Gemma 4 artifacts, full-Android bundled aria2 (GPLv2+ with OpenSSL exception) + OpenSSL/zlib attribution, and Android `smbj` (Apache-2.0) attribution.
