# 分类与推荐

MyAnime!!!!! 支持将片库记录归入 23 个固定**分类**（**设置 › 分类与推荐 › 自动分类**），并从你自己的待看片库中挑选**推荐**（**设置 › 分类与推荐 › 推荐**）。两项开关**默认均关闭**，核心逻辑由纯 Dart 确定性算法在全平台运行；仅当同时开启**使用 AI 功能**时，才会调用选定模型执行分类补全与简短推荐语生成（见 [`../on-device-ai.md`](../on-device-ai.md)、[`../shared-ai.md`](../shared-ai.md) 与 [`../functions/INDEX.md`](../functions/INDEX.md)）。

## 分类

### 分类表

`animeCategories`（`lib/features/anime/models/anime_category.dart`，`categoryTaxonomyVersion = 1`）定义稳定的分类 ID，界面显示四语言 ARB 本地化名称：

| Id | 提示词英文描述（仅用于模型输入） |
|---|---|
| `action` | fights, battles and physical conflict |
| `adventure` | journeys, quests and exploration |
| `comedy` | played mainly for laughs |
| `drama` | serious, emotional character stories |
| `romance` | love stories and relationships |
| `slice_of_life` | everyday life with little overarching plot |
| `fantasy` | magic, mythical creatures, invented worlds |
| `isekai` | a character transported or reborn into another world |
| `sci_fi` | science fiction: technology, space, the future |
| `mecha` | giant robots or piloted machines |
| `mystery` | solving crimes, puzzles or secrets |
| `suspense` | thrillers built on tension |
| `horror` | meant to frighten |
| `psychological` | the inner workings of the mind |
| `supernatural` | ghosts, spirits, youkai or special powers |
| `sports` | athletes, teams and competition |
| `music` | musicians, bands and idols |
| `school` | set mainly at a school |
| `historical` | set in a real historical period |
| `military` | armies, soldiers and war |
| `gourmet` | cooking and food |
| `healing` | iyashikei: calm, soothing and gentle |
| `magical_girl` | girls who transform to fight with magic |

为符合端侧模型安全护栏与可接受使用规范，分类表刻意不设成人或擦边分类。

### 三级解析、编辑与筛选

`resolveCategories` 按固定优先级返回有效分类及来源（`CategoryOrigin`）：

1. **用户指定（`Anime.categories`）**：只要字段存在即最高优先——包括显式空列表 `[]`（表示用户指定「无分类」，作为空值省略规则的唯一例外原样写入并同步；见 [`../data-formats.md`](../data-formats.md)）。在详情页点击*编辑分类*打开 `FilterChip` 面板（分栏窗口为居中对话框），保存时写入用户分类并更新 UTC `modifiedAt`；*恢复自动分类*移除该键。
2. **类型标签映射（`externalMeta.genres`）**：将 AniList、MyAnimeList 与 `bangumi.tv` 的类型标签经小写、去标点与转简体归一化后查表映射。
3. **AI 补全（`ai_insights.json`）**：仅当前两步均为空时读取本机缓存中 `status == ok` 的分类结果；AI 分类标签带有星标图标与生成来源提示（`在本设备上生成——可能有误` 或 `由在线来源 <服务商> 生成——可能有误`）。

开启自动分类后，管理页的**视图与筛选**面板会提供仅限当次会话的分类筛选器，对季度页、系列视图、其他页与搜索结果统一生效。

### AI 分类与 `ai_insights.json`

针对既无用户分类又无映射类型标签的记录（需自动分类与 AI 同时开启）：
- **输入与提示词**：仅发送作品自身的最多 5 个标题、作品形式、年份、`AnimeType`、总集数、制作公司与原始类型标签（`classificationPromptVersion = 1`，最多选 3 个分类 ID 或回答 `NONE`；绝不发送备注、个人评分或观看进度）。
- **调度与指纹**：每次前台会话最多涓流处理 **20 条**，也可在设置中点击**立即分类**批量跑完待分类条目；按输入内容、分类表版本、提示词版本与模型标识的 SHA-256 指纹去重（`ok`、`none` 与护栏拒绝 `skipped` 在指纹未变前不重复请求）。
- **设备本地缓存（`ai_insights.json`）**：存于 `AnimeStorage.getAppDir()` 下，原子写入并按键排序格式化，加载时自动清理已删番剧 ID，且不注册进 `data_modules.dart`（绝不同步或备份）。

## 推荐

### 范围与确定性排序

推荐候选严格限定在**用户自己的片库内**（未开始观看，或正在观看且有已播出未看剧集，排除已在垃圾箱中的条目，且同一系列仅取最早一部未看完的作品），外加外部资料库关联关系明确指出的缺失续作；绝不让语言模型凭空编造作品名。

- **口味画像与制作公司偏好**：单作偏好值在已评分时为 `(effectiveOverall - 6) / 4`（夹紧至 `-1…1`），未评分时完结记 `+0.5`、弃番记 `-0.7`、其余记 `0`，据此汇总归一化分类向量与制作公司偏好。
- **候选打分权重（`RecommendationWeights`）**：

| 加分项 | 权重 |
|---|---|
| 同系列前作已看完 | `3.0`（前作评分 >= 8 时额外 `+1.0`） |
| 口味画像与候选分类的余弦相似度 | `× 2.0` |
| 最高制作公司偏好（`-1…1`） | `× 0.5` |
| 外部资料库均分减 7（夹紧至 `±2`） | `× 0.3` |
| 正在追番且有已播出未看集 | `0.8` |
| 当前正在放送中 | `0.4` |

贡献最高的前三项立即渲染为推荐理由标签（如「《…》的下一部」「与你给高分的作品相似：…」「与《…》同一制作公司」、最高单源评分、「有新集数待补」）。

### AI 推荐理由（可选）

开启 AI 后，确定性卡片与推荐理由标签先行即时渲染，同时发起高优先级交互请求：从前 8 个编号候选中挑选至多 3 部，结合篇幅、外部均分、类型标签（`reasonTraitFacts`）、用户前三分类／制作公司及最近看完的至多 3 部已评作品（绝不含备注或单集观看历史），以当前界面语言撰写 `<= 140` 字的 `<编号>: <推荐语>`。解析器自动剥离推理块、在文字系统检查中忽略引号内专有名词并经 `chinese_convert.dart` 自动转换繁简变体；推荐页上的 AI 推荐语仅保留在当次访问内存中。

### 推荐页面与交互

由首页顶栏**接下来看什么**按钮打开（`/recommendations`，沿用首页列数偏好 `homeListColumns`，单批最多展示 **10 张**片库推荐卡及后续缺失续作卡）。

### 钉选

「接下来看什么」页面上的每张卡片以及详情页**相关推荐**卡片中的每一行均提供钉选开关（`push_pin`）：
- **换一批时保留**：点击**换一批**仅将屏幕上未钉选的卡片移入垃圾箱（底部提示条提供**撤销**），已钉选卡片保留在列表最前。
- **与垃圾箱互斥**：钉选垃圾箱条目会将其恢复；对已钉选条目点击**不感兴趣**（或 `✕`）会取消钉选并移入垃圾箱。多设备同步时若一端钉选而另一端换一批移入垃圾箱，**钉选始终获胜**。

### 缺失续作卡片

当某系列最后一部已看完作品的 `externalMeta.relations` 列出了尚未加入片库的 `sequel`（按规范键 `anilist:<id>`、`mal:<id>`、`bgm:<id>` 去重）时，推荐页末尾与该作品详情页系列卡上方会展示标有**「尚未加入你的片库」**的缺失续作卡片：
- `full` 构建按 ID 单次拉取该续作公开页面，将清洗后的简介（`<= 600` 字）与 112 px 宽 base64 JPEG 封面缩略图（`<= 24 KB`）写入 `recommendations.json`（`sequelInfo`）；`store` 构建直接展示同步过来的缩略图与简介而不联网。
- 点击卡片直接打开预填好标题、递增季标签与待写入系列关联的新增／匹配页；将该卡片移入垃圾箱或正式加入片库后，自动删除对应的 `sequelInfo` 缩略图数据。

## 垃圾箱

`recommendations.json` 维护两套彼此独立的同步推荐垃圾箱：

| 垃圾箱 | 收纳内容 | 隐藏范围 | 查看路由 |
|---|---|---|---|
| **全局垃圾箱** | 在「接下来看什么」中点击不感兴趣或换一批略过的片库卡与缺失续作卡 | 仅限「接下来看什么」页面 | `/recommendations/trash` |
| **单番垃圾箱** | 在某部番剧详情页「相关推荐」中移除或换一批略过的条目 | 仅限**该部番剧**的相关推荐卡片 | `/recommendations/trash?anime=<id>` |

点击**恢复**（或**全部恢复**）会将条目移出垃圾箱使其重新参与推荐。已删除番剧留下的旧 UUID 记录在 JSON 中静默保留且不显示，避免同步引擎把本地清理误判为用户恢复操作。

### 文件：`recommendations.json`

在 `lib/app/data_modules.dart` 中注册为第二个同步与备份模块（不包含在 `.myanimeitem` 分享文件中，首次需要时才创建，保留未知 `extraJson` 键，且三方合并永不产生冲突；见 [`../sync.md`](../sync.md#推荐文件)）：

```json
{
  "version": 1,
  "hidden": [{ "id": "<animeId>", "hiddenAt": "2026-09-24T03:00:00.000Z" }],
  "hiddenSequels": [
    {
      "key": "anilist:182255",
      "sourceId": "<animeId>",
      "title": "葬送のフリーレン 第2期",
      "source": "AniList",
      "hiddenAt": "2026-09-24T03:00:00.000Z"
    }
  ],
  "related": {
    "<animeId>": {
      "generatedAt": "2026-09-24T03:00:00.000Z",
      "items": [
        {
          "id": "<animeId>",
          "reasons": ["categories:romance,school", "studio:Madhouse"],
          "aiReason": "Both follow a slow-burn school romance.",
          "aiReasonModel": "local:qwen3.5-0.8b · local:qwen3.5-0.8b"
        }
      ],
      "hidden": [{ "id": "<animeId>", "hiddenAt": "2026-09-24T03:00:00.000Z" }],
      "pinned": [{ "id": "<animeId>", "pinnedAt": "2026-09-25T03:00:00.000Z" }]
    }
  },
  "pinned": [{ "id": "<animeId>", "pinnedAt": "2026-09-25T03:00:00.000Z" }],
  "pinnedSequels": [{ "key": "anilist:182255", "pinnedAt": "2026-09-25T03:00:00.000Z" }],
  "sequelInfo": {
    "anilist:182255": {
      "synopsis": "Following the First-Class Mage Exam, the trio…",
      "coverUrl": "https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/…",
      "coverThumb": "<base64 JPEG, 112 px wide>",
      "fetchedAt": "2026-09-25T03:00:00.000Z"
    }
  }
}
```

## 详情页的相关推荐

开启推荐后，每部番剧详情页在备注下方展示**相关推荐**卡片（`RelatedRecommendationsCard`），从本地片库中挑出至多 **5 部**相似作品（排除同系列成员与该番自身的垃圾箱，且其他每个系列至多入选得分最高的一部）：

| 加分项 | 权重 |
|---|---|
| 外部资料库任一方向列为关联作品（`spinOff`、`alternative` 等） | `3.0` |
| 有效分类集合的余弦相似度 | `× 2.0` |
| 共享同一制作公司 | `0.5` |
| 共享归一化基础标题键 | `1.0` |

首次打开时生成并持久化至 `recommendations.json`（含可选的 `aiReason` 与 `aiReasonModel`），此后在所有同步设备上保持固定列表，直到用户点击**换一批**（将未钉选条目移入该番垃圾箱并补齐剩余槽位）。两台设备并发生成时取较新的 `generatedAt`，并合并各自的垃圾箱与钉选集合。
