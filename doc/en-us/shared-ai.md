# Shared AI Foundations (`MyApps-AI`)

Multi-source AI execution, native OS generative AI channels, local `llama.cpp` GGUF model management, online provider templates, and unified AI settings views live in the `MyApps-AI` Git submodule (`packages/myapps_ai`, relative URL `../MyApps-AI.git`, pinned at `v0.6.5`). For platform-specific Android AICore and Apple Foundation Models rules, see [`on-device-ai.md`](on-device-ai.md).

## Ownership and package split

MyAnime!!!!! consumes the modular packages under `packages/myapps_ai/packages/`:

- **`myapps_ai` & `myapps_ai_platform`**: Core request queue, status/failure contracts, output cleaning (`stripThinking`), and the native Flutter plugin registering `com.yuanzhe.myapps_ai/genai` across Android AICore and iOS/macOS Foundation Models.
- **`myapps_ai_models`, `myapps_ai_llm`, `myapps_ai_llm_llama` & `myapps_ai_local_ui`**: Pinned GGUF model catalog (Qwen3.5 0.8B/2B `Q4_K_M`, Gemma 4 E2B `Q4_0`), custom Hugging Face GGUF repository browser, SHA-256 download verification, model reference leases, and native `llama.cpp` inference.
- **`myapps_ai_sources`, `myapps_ai_online` & `myapps_ai_online_ui`**: Global source router, `OnlineSourceManager` with 31+ searchable provider templates and icons, model catalog fetching, and device-local API key storage via `SecretStore` (`anime_ai_secrets.json`).
- **`myapps_ai_ui`**: Shared settings entry (`MyAppsAiSettingsEntry`), second-level `MyAppsAiSettingsPage` (measuring its own `LayoutBuilder` width so it nests cleanly inside two-pane Settings), `MyAppsAiSourcePicker`, and `MyAppsAiInsightCard`.

MyAnime!!!!! retains domain feature gates (`autoCategoriesEnabled`, `recommendationsEnabled`, `onDeviceAiEnabled`), anime category taxonomy and prompts, recommendation ranking and pitch prompts, Statistics fact builders, and the device-local caches (`ai_insights.json`, `ai_insight_cards.json`). `LicensePage` credits `MyApps-AI`, `llama.cpp` (MIT), and optional catalog model licenses.

## Source selection, local models, and privacy boundaries

- **Device-local source routing**: `aiSourceSelection` in `storage_config.json` defaults to System AI and never falls back to an online provider automatically. Switching sources cancels in-flight work and releases active model resources.
- **Local GGUF models**: Downloaded from Hugging Face only on explicit user tap into `ai_models/` (excluded from `data_modules.dart`, WebDAV sync, backups, and ZIP exports). Catalog downloads enforce pinned SHA-256 checksums; custom Hugging Face GGUF files require acknowledging an unverified-model warning. Inference runs on CPU by default and uses GPU acceleration only when explicitly enabled on supported hardware (recording device-local `aiGpuFailures`). `aiComputePreference`, `aiGpuFailures`, `aiCustomModels`, and `aiModelAliases` stay strictly device-local.
- **Online AI providers**: Configured providers (`aiOnlineProviders`), per-host privacy acknowledgements (`aiOnlineAcknowledgements`), and plaintext API keys (`anime_ai_secrets.json`) stay strictly on the current device and never enter sync, backups, or ZIP exports. Selections use `online:model:<source>:<model>` (preserving backward compatibility with legacy `provider:<id>` values). Prompts are transmitted only while an online model is explicitly selected and its host notice has been accepted on that device.
- **WebDAV privacy gate**: Shared `myapps_data` / `WebDavPrivacy` requires per-device acknowledgement of WebDAV notice version 1 in `storage_config.json` before any connection test, manual/force transfer, or background auto-sync executes (see [`sync.md`](sync.md)).

## Runtime behavior and verification

- Turning off **Use AI features** prevents all status probes and inference calls; changing the active switch or model preference invalidates late replies from earlier requests.
- Active requests enforce a **45-second timeout**, issuing native cancellation before advancing the queue, and active model leases block deletion while inference is running.
- After modifying AI adapters or upgrading `packages/myapps_ai`, run `flutter analyze` and `flutter test` (especially `test/on_device_ai_test.dart`, `test/ai_settings_tiles_ui_test.dart`, `test/ai_source_backend_test.dart`, `test/ai_origin_test.dart`, `test/online_sources_test.dart`, `test/categories_test.dart`, `test/recommendations_test.dart`, and `test/statistics_insight_facts_test.dart`).
