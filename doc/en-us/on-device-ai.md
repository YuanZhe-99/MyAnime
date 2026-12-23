# On-device AI

MyAnime!!!!! can use on-device language models — **Gemini Nano** through Android AICore or **Apple Intelligence** through the Foundation Models framework — alongside optional local `llama.cpp` GGUF models and user-configured online endpoints (documented in [`shared-ai.md`](shared-ai.md)) to fill gaps in automatic categories, write short pitches for recommendations, and summarize Statistics trends.

## Policy

1. **Off by default**: `onDeviceAiEnabled` is absent from `storage_config.json` until the user explicitly turns on **Use AI features** (enabled only while **Automatic categories** or **Recommendations** is active).
2. **Strict switch gate**: While disabled, no platform channel, local model runtime, or network endpoint is probed or invoked.
3. **Pre-request availability check**: Model readiness is re-verified before every request because the OS or user may unload a model at any time.
4. **Source attribution on every output**: Generated category tooltips, recommendation reasons, and Statistics cards state explicitly where they were produced (`Generated on this device — may be wrong`, or `Generated online by <provider> — may be wrong` when an online source is selected).
5. **Deterministic-first fallback**: Category mapping, library recommendation ranking, and Statistics calculations run deterministically in Dart first; AI only fills unmapped gaps or adds optional commentary, and failures leave core UI intact.
6. **Device-local caches**: Generated category caches (`ai_insights.json`) and Statistics insight caches (`ai_insight_cards.json`) are excluded from `lib/app/data_modules.dart` and never synced or backed up; Recommendations-page reasons live in memory only.
7. **User-initiated downloads only**: Android AICore downloads run only when the user taps **Download** in Settings; Apple manages system models at the OS level; local GGUF weights download only on explicit user action.
8. **No silent cloud fallback**: System AI runs strictly on-device (Apple Private Cloud Compute is never used), and online providers are never used as a fallback.

Both `full` and `store` build flavors ship System AI and local GGUF support.

## Layout

| Path | Role |
|---|---|
| `lib/features/ai/services/genai_backend.dart` | Dart interface and channel types (`GenAiStatus`, `GenAiFailure`, `GenAiStatusReport`, `MethodChannelGenAiBackend`) |
| `lib/features/ai/services/on_device_ai_service.dart` | `OnDeviceAiService`: master switch gate, single-flight priority queue, 45 s cancellation timeout, lifecycle gate, backoff, and daily quota stop |
| `lib/features/ai/services/ai_source_backend.dart`, `ai_origin.dart` | Multi-source router across System AI, local `llama.cpp`, and online sources, plus source attribution labels |
| `lib/features/ai/services/output_validation.dart` | Choice parsing, reasoning-block stripping (`stripThinking`), Markdown removal, and target-script checks |
| `lib/features/ai/services/prompt_templates.dart`, `ai_insights_cache.dart` | Versioned classification prompt and device-local `ai_insights.json` cache |
| `lib/features/categories/services/category_service.dart` | `CategoryClassifier`: foreground session trickle (up to 20 records) and *Categorize now* batch runner |
| `lib/features/recommendations/services/reason_prompt.dart`, `ai_reason_service.dart` | Recommendation pitch prompts (`reasonTraitFacts`) and locale-aware reply validation/conversion |
| `lib/features/ai/services/insight_prompts.dart`, `insight_language.dart`, `insight_service.dart`, `ai_insight_cards_cache.dart` | Statistics insight prompts, coordinator store, and `ai_insight_cards.json` cache |
| `lib/features/anime/services/statistics_insight_facts.dart`, `lib/features/ai/widgets/ai_insight_card.dart` | Summary and Ranking fact builders and compact `AiInsightCard` widget |
| `lib/features/ai/widgets/ai_settings_tiles.dart`, `ai_source_controls.dart`, `online_sources_page.dart` | Body of `MyAppsAiSettingsPage` (opened from `MyAppsAiSettingsEntry` under *Categories & recommendations*) |
| `packages/myapps_ai/packages/myapps_ai_platform/` | Shared Flutter plugin bridging Android ML Kit GenAI (`GenAiChannel.kt`) and iOS/macOS Foundation Models (`sharedDarwinSource: true`) |

### Method channel, statuses, and queue

`com.yuanzhe.myapps_ai/genai` exposes `status` (`force`, `preferFast`), `info` (`locale`), `download` (Android), `generate`, `choose` (Apple guided generation; Android runs `generate` + Dart line parsing), `prewarm`, and `cancel`.

| Status | Meaning |
|---|---|
| `unsupported` | Platform lacks System AI (Windows, Linux, or iOS/macOS prior to 26) |
| `unavailable` | Device or region is ineligible |
| `unreachable` | Channel or system service could not be queried (`MissingPluginException` maps here so registration bugs are visible) |
| `notEnabled` | Apple Intelligence is disabled in system Settings |
| `downloadable` | Android AICore can download the model on user request |
| `downloading` | Model is downloading or preparing (includes Apple `modelNotReady`) |
| `available` | Ready for inference |
| `unknown` | Unrecognized status code |

Failure codes: `unavailable`, `busy`, `failed`, `cancelled`, `tooLong`, `timeout`, `background`, `quota`, `guardrail`, and `unsupportedLanguage`.

**Single-flight priority queue**: One request executes at a time while `AppLifecycleState.resumed` holds. Interactive requests (recommendation reasons and Statistics cards) preempt background category trickle jobs. On `busy`, background jobs back off exponentially (`5 s` doubling up to `5 min`); on `quota`, background classification pauses for the remainder of the day; on `background`, execution waits for the next foreground resume.

## Android: ML Kit GenAI over AICore

- Uses `com.google.mlkit:genai-prompt:1.0.0-beta4` (`minSdk 26`; requires locked bootloader; ~4,000-token input cap; foreground-only execution where background calls return `BACKGROUND_USE_BLOCKED` → `background` and battery limits return `PER_APP_BATTERY_USE_QUOTA_EXCEEDED` → `quota`).
- `GenAiChannel.probePrompt` probes `(STABLE, PREVIEW) × (FULL, FAST)` and exposes **Prefer the faster model** (`onDeviceAiPreferFast`) when both sizes are available.
- Uses `SystemInstruction` when `isSystemPromptAvailable` is true, prepending instructions otherwise.
- `android/app/proguard-rules.pro` keeps ML Kit and coroutines classes under R8, `AndroidManifest.xml` declares `<package android:name="com.google.android.aicore"/>` in `<queries>`, and `MyAnimeGenAi` logs exceptions without ever logging prompts.

## Apple: the Foundation Models framework

- Requires **iOS / iPadOS / macOS 26.0+** with Apple Intelligence enabled (~4,096-token context window). Creates a fresh `LanguageModelSession(instructions:)` per call so turns never leak state, using `DynamicGenerationSchema` guided generation for `choose`.
- Supported system locales include `en-US`, `ja-JP`, and `zh-CN`; when `supportsLocale` rejects Traditional Chinese (`zh_TW`), prompts request Simplified Chinese and convert via `chinese_convert.dart`.
- Maps `LanguageModelSession.GenerationError` (`rateLimited` → `quota`, `concurrentRequests` → `busy`, `guardrailViolation`/`refusal` → `guardrail`, `unsupportedLanguageOrLocale` → `unsupportedLanguage`, `exceededContextWindowSize` → `tooLong`, `assetsUnavailable` → `unavailable`). No Private Cloud Compute entitlement is declared.

### Weak linking

Deployment targets remain **iOS 13.0** and **macOS 13.0**. Every `FoundationModels` symbol sits behind `#if canImport(FoundationModels)` and `@available(iOS 26.0, macOS 26.0, *)` with `s.weak_frameworks = 'FoundationModels'`. In CI, `tool/check_weak_link.sh` inspects Mach-O load commands via `otool -l` and fails the build if `FoundationModels` is strong-linked (`LC_LOAD_DYLIB`) or missing completely (see [`ci-cd.md`](ci-cd.md)).

## Store policy

All generated outputs carry clear attribution and can be hidden or disabled, and the category taxonomy omits adult categories to comply with Apple Foundation Models acceptable-use guardrails and Google Play AI-content guidelines.

## Statistics insight cards <a id="statistics-insight-cards"></a>

When AI is enabled, the Statistics tab renders a compact expandable `AiInsightCard` (built on `AiInsightCoordinator` and `MyAppsAiInsightCard`) using whichever AI source is active (System AI, local GGUF model, or online source):

| View | Placement | Slots |
|---|---|---|
| Summary (`statsSummary`) | Below the trend chart, above status lists | `pace`, `taste`, `backlogAdvice` |
| Ranking (`statsRanking`) | Below the ranking filter panel | `ratingProfile`, `divergence` |

- **Fact computation (`statistics_insight_facts.dart`)**: Computes all metrics deterministically in Dart — viewing-status counts, completion/drop-rate deltas vs. the prior period, top categories and studios, highest-drop category (minimum 3 tracked titles), up to two backlog suggestions, and (for Ranking) rated count, mean/median, sub-score averages, and titles diverging by `>= 1.5` points from external database averages. Personal notes and episode watch timestamps are never sent, and a title-free `fallbackFacts` retry handles guardrail refusals.
- **Parsing & caching**: `stripThinking` removes model reasoning blocks before parsing `<number>: <sentence>` lines (ignoring quoted titles, studios, and categories in script validation). Results cache per view in device-local `ai_insight_cards.json`, regenerating only when the `(view, promptVersion, language, date, model, facts)` fingerprint changes.

## Device checklist

Execute this checklist when verifying changes on physical AICore or Apple Intelligence hardware:

1. With **Use AI features** off, confirm zero model activity (`MyAnimeGenAi` logcat tag remains silent).
2. Enable the switch and inspect status, copyable technical details, and (on Android) AICore version and served model variants.
3. On Android with a downloadable model, tap **Download**, verify MB progress, and confirm transition to `available`.
4. Classify a genre-free anime and verify the sparkle icon and attribution tooltip on category chips.
5. Open Recommendations and Statistics across all four UI languages (`en`, `zh`, `zh_TW`, `ja`), confirming target-script output and Simplified → Traditional conversion where applicable.
6. Background the app mid-inference and confirm clean queue recovery on resume.
7. Repeat steps 2–5 on an R8-shrunk **release** build.
8. On Apple hardware, disable Apple Intelligence in system Settings and confirm `notEnabled` guidance.
9. Launch the release binary on iOS 18 or macOS 15 (device or simulator) to confirm weak-link startup compatibility.

## How to refresh this page

1. Check `com.google.mlkit:genai-prompt` on Google Maven (`https://dl.google.com/android/maven2/com/google/mlkit/group-index.xml`) and review ML Kit GenAI release notes.
2. Verify `GenAiException$ErrorCode` constants via `javap -public -constants` when bumping `genai-prompt`.
3. Review Apple `FoundationModels` SDK documentation for the active CI Xcode release.
4. Update both `doc/en-us/on-device-ai.md` and `doc/zh-cn/on-device-ai.md` in the same commit.
