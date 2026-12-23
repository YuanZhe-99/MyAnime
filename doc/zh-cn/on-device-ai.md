# 端侧 AI

MyAnime!!!!! 支持调用设备自带的端侧语言模型——Android AICore 提供的 **Gemini Nano** 或 Apple Foundation Models 框架提供的 **Apple Intelligence**——并可结合本地 `llama.cpp` GGUF 模型与用户自配的在线 AI 端点（详见 [`shared-ai.md`](shared-ai.md)），为自动分类补全缺口、为片库推荐撰写简短推荐理由，以及在统计页生成趋势洞察卡片。

## 基本原则

1. **默认关闭**：在用户主动开启**使用 AI 功能**之前（仅当**自动分类**或**推荐**至少开启一项时才可打开），`storage_config.json` 中不存在 `onDeviceAiEnabled` 键。
2. **严格的开关门控**：开关关闭期间，绝不调用原生方法通道、本地推理运行时或在线端点，连状态探测也不执行。
3. **每次请求前复查状态**：系统可能随时卸载或禁用模型，因此每次调用前均重新检查可用性。
4. **所有生成内容明确标注来源**：AI 分类提示、推荐理由与统计洞察卡片均明确标出生成位置（`在本设备上生成——可能有误`，或选择在线来源时的 `由在线来源 <服务商> 生成——可能有误`）。
5. **确定性逻辑优先**：类型标签映射、片库推荐打分与统计指标全部由纯 Dart 先行算出并即时渲染；AI 仅用于补全空白或附加点评，失败时核心界面不受任何影响。
6. **缓存仅留本机**：生成的分类缓存（`ai_insights.json`）与统计页洞察缓存（`ai_insight_cards.json`）均不注册到 `lib/app/data_modules.dart` 中，绝不同步或备份；推荐页理由仅驻留内存。
7. **绝不替用户静默下载模型**：Android AICore 仅在用户点击设置中的**下载**按钮时由系统拉取模型；Apple 平台由操作系统自行管理模型；本地 GGUF 权重仅在用户显式点击下载时获取。
8. **禁止静默云端回退**：系统 AI 严格在本机运行（绝不使用 Apple Private Cloud Compute），在线 AI 来源也绝不作为自动回退选项。

`full` 与 `store` 两种构建风味均包含系统 AI 与本地 GGUF 模型能力。

## 代码结构

| 路径 | 职责 |
|---|---|
| `lib/features/ai/services/genai_backend.dart` | Dart 桥接契约与状态枚举（`GenAiStatus`、`GenAiFailure`、`GenAiStatusReport`、`MethodChannelGenAiBackend`） |
| `lib/features/ai/services/on_device_ai_service.dart` | `OnDeviceAiService`：总开关门控、单飞优先级队列、45 秒取消超时、前后台生命周期门控、忙碌退避与每日配额熔断 |
| `lib/features/ai/services/ai_source_backend.dart`、`ai_origin.dart` | 系统 AI、本地 `llama.cpp` 与在线来源的统一路由器及生成来源署名文案 |
| `lib/features/ai/services/output_validation.dart` | 选项解析、推理思考块剥离（`stripThinking`）、Markdown 清理与目标文字系统校验 |
| `lib/features/ai/services/prompt_templates.dart`、`ai_insights_cache.dart` | 带版本号的自动分类提示词与设备本地缓存 `ai_insights.json` |
| `lib/features/categories/services/category_service.dart` | `CategoryClassifier`：每次前台会话最多 20 条的涓流分类与设置页「立即分类」批量执行 |
| `lib/features/recommendations/services/reason_prompt.dart`、`ai_reason_service.dart` | 推荐理由提示词（`reasonTraitFacts`）与多语言脚本校验／繁简转换 |
| `lib/features/ai/services/insight_prompts.dart`、`insight_language.dart`、`insight_service.dart`、`ai_insight_cards_cache.dart` | 统计页洞察提示词、协调存储与 `ai_insight_cards.json` 缓存 |
| `lib/features/anime/services/statistics_insight_facts.dart`、`lib/features/ai/widgets/ai_insight_card.dart` | 统计总览与排行的事实提取器及紧凑可展开的 `AiInsightCard` 组件 |
| `lib/features/ai/widgets/ai_settings_tiles.dart`、`ai_source_controls.dart`、`online_sources_page.dart` | `MyAppsAiSettingsPage` 页面主体（由「分类与推荐」分区的 `MyAppsAiSettingsEntry` 打开） |
| `packages/myapps_ai/packages/myapps_ai_platform/` | 桥接 Android ML Kit GenAI（`GenAiChannel.kt`）与 iOS/macOS Foundation Models（`sharedDarwinSource: true`）的共享 Flutter 插件 |

### 方法通道、状态码与请求队列

原生通道 `com.yuanzhe.myapps_ai/genai` 提供 `status`（`force`、`preferFast`）、`info`（`locale`）、`download`（仅 Android）、`generate`、`choose`（Apple 结构化引导生成；Android 调用 `generate` 后在 Dart 侧按行解析）、`prewarm` 与 `cancel`。

| 状态 | 含义 |
|---|---|
| `unsupported` | 当前平台无系统端侧模型（Windows、Linux，或低于 26 的 iOS/macOS） |
| `unavailable` | 设备硬件或地区不受系统支持 |
| `unreachable` | 通道或系统服务无法访问（`MissingPluginException` 映射至此以便暴露插件未注册问题） |
| `notEnabled` | 系统设置中关闭了 Apple Intelligence |
| `downloadable` | Android AICore 可按用户请求下载模型 |
| `downloading` | 模型正在下载或准备中（含 Apple `modelNotReady`） |
| `available` | 就绪可用 |
| `unknown` | 当前版本未识别的状态码 |

失败类型包括：`unavailable`、`busy`、`failed`、`cancelled`、`tooLong`、`timeout`、`background`、`quota`、`guardrail` 与 `unsupportedLanguage`。

**单飞优先级队列**：同一时刻仅执行一个请求，且要求应用处于 `AppLifecycleState.resumed` 前台状态。交互请求（推荐理由、统计洞察卡片）优先于后台自动分类任务。遇到 `busy` 时后台任务按 `5 秒` 起指数退避（上限 `5 分钟`）；遇到 `quota` 时当日停止后台分类；遇到 `background` 时等待下次回到前台继续。

## Android：基于 AICore 的 ML Kit GenAI

- 使用 `com.google.mlkit:genai-prompt:1.0.0-beta4`（要求 `minSdk 26` 与未解锁 Bootloader；输入上限约 4,000 token；仅允许前台顶层应用调用，后台返回 `BACKGROUND_USE_BLOCKED` → `background`，电量配额耗尽返回 `PER_APP_BATTERY_USE_QUOTA_EXCEEDED` → `quota`）。
- `GenAiChannel.probePrompt` 依次探测 `(STABLE, PREVIEW) × (FULL, FAST)` 四种组合，当大小两种规格均可用时在设置中显示**优先使用更快的模型**（`onDeviceAiPreferFast`）。
- 模型支持 `isSystemPromptAvailable` 时通过 `SystemInstruction` 传递系统指令，否则拼接在提示词前部。
- `android/app/proguard-rules.pro` 保护 ML Kit 与协程类不被 R8 裁剪，`AndroidManifest.xml` 在 `<queries>` 中声明 `com.google.android.aicore`，日志标签 `MyAnimeGenAi` 仅记录异常类型而绝不记录提示词正文。

## Apple：Foundation Models 框架

- 需要开启了 Apple Intelligence 的 **iOS / iPadOS / macOS 26.0+**（上下文窗口约 4,096 token）。每次请求新建独立的 `LanguageModelSession(instructions:)` 防止跨轮次串扰，`choose` 使用 `DynamicGenerationSchema` 受控词表生成。
- 官方支持语言包含 `en-US`、`ja-JP` 与 `zh-CN`；当 `supportsLocale` 拒绝繁体中文（`zh_TW`）时，自动改用简体中文请求并通过 `chinese_convert.dart` 转换为繁体展示。
- 完整映射 `LanguageModelSession.GenerationError`（`rateLimited` → `quota`、`concurrentRequests` → `busy`、`guardrailViolation`/`refusal` → `guardrail`、`unsupportedLanguageOrLocale` → `unsupportedLanguage`、`exceededContextWindowSize` → `tooLong`、`assetsUnavailable` → `unavailable`），且绝不启用 Private Cloud Compute。

### 弱链接

应用最低部署目标保持 **iOS 13.0** 与 **macOS 13.0**。所有 `FoundationModels` 引用均受 `#if canImport(FoundationModels)` 与 `@available(iOS 26.0, macOS 26.0, *)` 保护，并在 podspec 中声明 `s.weak_frameworks = 'FoundationModels'`。CI 中由 `tool/check_weak_link.sh` 调用 `otool -l` 逐一检查 Mach-O 二进制，一旦发现强链接（`LC_LOAD_DYLIB`）或完全缺失链接即刻报错失败，确保应用在 iOS 18 与 macOS 15 及更早系统上正常启动（见 [`ci-cd.md`](ci-cd.md)）。

## 商店合规策略

所有生成结果均显式标注来源且可随时隐藏或关闭；分类表刻意不包含成人题材分类，同时满足 Apple Foundation Models 可接受使用规范与 Google Play AI 生成内容政策。

## 统计页洞察卡片 <a id="statistics-insight-cards"></a>

开启 AI 后，统计页会在总览与排行视图各展示一张紧凑可展开的 `AiInsightCard`（基于共享 `AiInsightCoordinator` 与 `MyAppsAiInsightCard`），自动复用当前选定的 AI 来源（系统 AI、本地 GGUF 模型或在线来源）：

| 视图 | 展示位置 | 洞察槽位 |
|---|---|---|
| 总览（`statsSummary`） | 趋势图下方、状态分组列表上方 | `pace`, `taste`, `backlogAdvice` |
| 排行（`statsRanking`） | 排行筛选栏下方 | `ratingProfile`, `divergence` |

- **纯 Dart 事实提取（`statistics_insight_facts.dart`）**：所有统计数字先在 Dart 侧精确算出——各观看状态计数、相对上一周期的完结率与弃番率变化、前三分类与制作公司、弃番率最高的分类（至少追踪 3 部）、至多两部待看积压建议，以及（排行视图）已评数量、均值／中位数、子评分均值和与外部均分差距 `>= 1.5` 分的作品。个人备注与单集观看时间绝不发送，遇到模型安全护栏拒绝时自动以不含标题的 `fallbackFacts` 重试一次。
- **解析与本机缓存**：`stripThinking` 先剔除模型的推理思考块，再解析 `<编号>: <单句>`（文字系统校验自动忽略引号内的标题、制作公司与分类名）。结果按视图缓存在本机 `ai_insight_cards.json` 中，仅当 `(view, promptVersion, language, date, model, facts)` 指纹变化时才重新生成。

## 设备检查清单 <a id="device-checklist"></a>

在支持 AICore 或 Apple Intelligence 的真机上验证改动时按以下步骤执行：

1. 关闭**使用 AI 功能**，确认没有任何模型调用（logcat `MyAnimeGenAi` 完全静默）。
2. 打开开关，核对状态行、可复制技术详情，以及 Android 上的 AICore 版本号与可用模型规格。
3. 在模型可下载的 Android 设备上点击**下载**，确认显示 MB 进度并在完成后变为可用状态。
4. 为一条无类型标签的番剧执行分类，确认分类标签显示星标图标与生成来源提示。
5. 在四种界面语言（`en`、`zh`、`zh_TW`、`ja`）下打开推荐页与统计页，确认输出文字系统正确且繁体中文已完成简繁转换。
6. 在推理进行中将应用切至后台再切回前台，确认队列平顺恢复。
7. 使用开启 R8 的 **release** 构建重复第 2–5 步。
8. 在 Apple 设备系统设置中关闭 Apple Intelligence，确认状态行正确提示未开启。
9. 将构建产物安装到 iOS 18 或 macOS 15 设备（或模拟器）上启动，确认弱链接向下兼容无崩溃。

## 如何更新本页平台信息

1. 对照 Google Maven 索引（`https://dl.google.com/android/maven2/com/google/mlkit/group-index.xml`）与 ML Kit GenAI 发行说明检查 `com.google.mlkit:genai-prompt` 最新版本。
2. 升级 `genai-prompt` 时使用 `javap -public -constants` 复核 `GenAiException$ErrorCode` 常量值。
3. 对照当前 CI Xcode 版本检查 Apple `FoundationModels` 文档。
4. 在同一提交中同步更新 `doc/en-us/on-device-ai.md` 与 `doc/zh-cn/on-device-ai.md`。
