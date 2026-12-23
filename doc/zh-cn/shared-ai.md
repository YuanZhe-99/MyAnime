# 共享 AI 基础（`MyApps-AI`）

多来源 AI 推理调度、原生系统生成式 AI 通道、本地 `llama.cpp` GGUF 模型管理、在线服务商模板库以及统一 AI 设置页面均维护在 `MyApps-AI` Git 子模块中（`packages/myapps_ai`，相对路径 `../MyApps-AI.git`，当前固定于 `v0.6.5`）。Android AICore 与 Apple Foundation Models 的平台细则见 [`on-device-ai.md`](on-device-ai.md)。

## 职责边界与子包划分

MyAnime!!!!! 通过路径依赖接入 `packages/myapps_ai/packages/` 下的模块化子包：

- **`myapps_ai` 与 `myapps_ai_platform`**：统一请求队列、状态与失败枚举、输出清洗工具（如剥离推理块的 `stripThinking`），以及在 Android AICore 与 iOS/macOS Foundation Models 上注册 `com.yuanzhe.myapps_ai/genai` 的原生 Flutter 插件。
- **`myapps_ai_models`、`myapps_ai_llm`、`myapps_ai_llm_llama` 与 `myapps_ai_local_ui`**：内置量化 GGUF 模型目录（Qwen3.5 0.8B/2B `Q4_K_M`、Gemma 4 E2B `Q4_0`）、自定义 Hugging Face GGUF 仓库浏览器、SHA-256 下载校验、模型使用租约（防止推理中途误删模型）与 `llama.cpp` 本地推理后端。
- **`myapps_ai_sources`、`myapps_ai_online` 与 `myapps_ai_online_ui`**：全局来源路由器、内置 31+ 可搜索服务商模板与图标的 `OnlineSourceManager`、按需模型列表拉取，以及基于设备本地 `SecretStore`（`anime_ai_secrets.json`）的 API 密钥存储。
- **`myapps_ai_ui`**：统一设置入口行（`MyAppsAiSettingsEntry`）、二级设置页 `MyAppsAiSettingsPage`（使用 `LayoutBuilder` 测量自身容器宽度以适配设置页双栏右窗格）、`MyAppsAiSourcePicker` 与 `MyAppsAiInsightCard`。

MyAnime!!!!! 自身保留业务功能开关门控（`autoCategoriesEnabled`、`recommendationsEnabled`、`onDeviceAiEnabled`）、番剧 23 类分类表与分类提示词、推荐确定性排序与推荐语提示词、统计页事实提取器，以及设备本地缓存（`ai_insights.json`、`ai_insight_cards.json`）。`LicensePage` 明确列出 `MyApps-AI`、`llama.cpp`（MIT）及按需下载的模型权重许可信息。

## 来源选择、本地模型与隐私边界

- **仅限本机的来源选择**：`storage_config.json` 中的 `aiSourceSelection` 默认指向系统 AI，且绝不自动回退到任何在线来源。切换来源会立即取消排队或进行中的旧请求并释放模型资源。
- **本地 GGUF 模型**：仅在用户主动点击下载时从 Hugging Face 拉取至 `ai_models/`（位于 `data_modules.dart` 之外，绝不进入 WebDAV 同步、本地备份或 ZIP 导出）。内置目录模型强制校验 SHA-256；添加自定义 Hugging Face GGUF 仓库须先确认未验证模型风险提示。默认使用 CPU 推理，仅在经验证支持的设备上由用户显式开启时才启用 GPU（自动记录本机 `aiGpuFailures`）。`aiComputePreference`、`aiGpuFailures`、`aiCustomModels` 与 `aiModelAliases` 均严格留在本机。
- **在线 AI 来源**：服务商配置（`aiOnlineProviders`）、逐主机隐私提醒确认记录（`aiOnlineAcknowledgements`）与明文 API 密钥（`anime_ai_secrets.json`）严格保存在当前设备，绝不参与同步、备份或 ZIP 导出。当前选择格式为 `online:model:<来源>:<模型>`（向前兼容旧版 `provider:<id>`）。仅当用户显式选中某在线模型且已在本机确认对应主机的隐私提醒时，提示词才会发往该服务商。
- **WebDAV 隐私门控**：共享包 `myapps_data` / `WebDavPrivacy` 同样要求每台设备先在 `storage_config.json` 中确认第 1 版 WebDAV 隐私提醒，方可测试连接或执行手动／自动同步（见 [`sync.md`](sync.md)）。

## 运行时行为与验证

- 关闭**使用 AI 功能**会阻断一切状态探测与生成调用；修改开关或模型偏好会自动使先前在途请求的迟到响应失效。
- 单次推理设有 **45 秒超时**，超时后先通知原生后端取消任务再推进队列；活跃的模型引用租约可阻止运行期间删除模型文件。
- 修改 AI 适配层或升级 `packages/myapps_ai` 后，运行 `flutter analyze` 与 `flutter test`（重点覆盖 `test/on_device_ai_test.dart`、`test/ai_settings_tiles_ui_test.dart`、`test/ai_source_backend_test.dart`、`test/ai_origin_test.dart`、`test/online_sources_test.dart`、`test/categories_test.dart`、`test/recommendations_test.dart` 与 `test/statistics_insight_facts_test.dart`）。
