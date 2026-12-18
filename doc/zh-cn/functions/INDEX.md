# MyAnime `lib/` 函数索引


WebDAVConfigPage.build 将通用设置控件委托给 myapps_data。声明数量不变，
应用操作回调留在此处。

设置显示委托公共界面组件，见 [shared-ui.md](../shared-ui.md)。

资料条目现在描述公共导出和应用适配，实现归属见 [shared-ui.md](../shared-ui.md)。

第三方平台修复（不计入 `lib/` 总数）：[macOS WebView](packages/flutter_inappwebview_macos.md)。

这是 MyAnime 仓库中 `lib/` 手写函数解释层文档的顶层索引。每行链接到 `doc/en-us/functions/` 下镜像 `lib/` 树的逐源文件页面（`.dart` 换成 `.md`）。

**历史提取总计：** 仓库的 `/// Purpose:` 注释数为 **1567**（按 `AGENTS.md` 中的函数解释层约定，排除生成的 `lib/l10n/` 代码——见 [l10n/INDEX.md](l10n/INDEX.md)）。下方各行合计 **1549** 个已记录声明。

| Tier | 计数 |
|---|---|
| Tier A（完整条目：Purpose/Inputs/Returns/Side effects/Algorithm/Usage/Notes） | 820 |
| Tier B（仅索引行） | 729 |
| **总计** | **1549** |

**已知缺口。** 这两个数字并不相等：有 18 个声明在源码中带 `/// Purpose:` 注释但此处没有对应行，因此本索引对 `lib/` 的覆盖少了这么多。1.5.7 重新测量时发现，1.5.6 记录的 864 本身已经过时——同一条命令在 1.5.6 的源码树上量到的是 901，因此这个缺口大部分是此前几个版本累积而未被发现的，而不是本次新增的。在 1.5.6 之前这个数是 10：当时发现 `adaptive_layout.dart` 那一行仍写着 `4 | 4`——那是它在 1.5.3 时的计数，彼时该模块还没有从详情页自己的辅助函数长成全应用的策略。它的页面自 1.5.5 起就记录了十二个声明，只有这一行没有跟上。该缺口分布不均，且尚未逐文件审计。另有一个文件方向相反，比其源码的 `Purpose:` 注释数多出一行——见下方 `features/` 小节的说明。

这些总计在 1.4.0 中已对照真实源码树重新计算，1.5.0 中再次重算（在四个新文件与五个改动文件中新增 93 个声明），1.5.1 中又一次重算（在五个改动文件中新增 24 个声明），1.5.2 中再次重算（在一个新文件与四个改动文件中新增 15 个声明），1.5.3 中再次重算（在三个新文件与六个改动文件中新增 22 个声明），1.5.4 中再次重算——本次在三个改动文件中新增 11 个声明，并把另外三行从 Tier B 提升到 Tier A，没有新增任何文件，1.5.5 中再次重算——本次在四个改动文件中新增 9 个声明，并把另外五行从 Tier B 提升到 Tier A，同样没有新增文件，1.5.6 中再次重算——本次在两个改动文件中新增 2 个声明，并把 `adaptive_layout.dart` 那一行长期陈旧的计数从 4 更正为 12，1.5.7 中再次重算——本次在两个新文件与八个改动文件中新增 18 个声明，并把总数从陈旧的 864 校正为实测的 919，1.6.0 中再次重算（M0，可选的假名标签）——本次在三个改动文件中新增 5 个声明，并发现 1.5.7 的源码树实测其实是 918，1.6.0 中再次重算（M1，系列关联）——本次在三个新文件与七个改动文件中新增 56 个声明（已扣除移入 `season_label.dart` 的两个 `Anime1Service` 辅助函数），并顺带为 `anime.dart` 的页面补上自 1.5.7 起缺失的 `_parseCalendarDate` 行，把 `anime_edit_page.dart` 陈旧的 Tier A 计数从 9 更正为其页面早已记录的 13；缺口仍为 18，1.6.0 中再次重算（M3，端侧 AI）——本次在四个新文件与两个改动文件（`app_settings.dart` 和 `anime_storage.dart`；`main.dart` 有改动但没有新增声明）中新增 67 个声明；缺口仍为 18，1.6.0 中再次重算（M2，关联元数据）——本次在四个改动文件（`anime.dart`、`anime_search_service.dart`、`series_service.dart` 和 `anime_detail_page.dart`；`anime_edit_page.dart` 与 `series_widgets.dart` 有改动但没有新增声明）中新增 15 个声明；缺口仍为 18，1.6.0 中再次重算（M4，自动分类）——本次在六个新文件与四个改动文件（`anime_storage.dart`、`app_settings.dart`、`anime_detail_page.dart` 和 `webdav_config_page.dart`；`anime.dart`、`management_page.dart`、`settings_page.dart`、`duplicate_service.dart`、`file_open_service.dart` 与 `main.dart` 有改动但没有新增声明）中新增 48 个声明；缺口仍为 18，1.6.0 中再次重算（M5，推荐）——本次在四个新文件与两个改动文件（`anime_storage.dart` 和 `app_settings.dart`；`router.dart`、`home_page.dart` 与 `settings_page.dart` 有改动但没有新增声明）中新增 37 个声明；缺口仍为 18，1.6.1 中再次重算——本次在六个改动文件（`anime_search_service.dart`——新增七个、移除 `_recentSeasons`——以及 `anime_storage.dart`、`series_service.dart`、`season_label.dart`、`anime_detail_page.dart` 和 `anime_edit_page.dart`；`router.dart`、`anime_search_dialog.dart`、`home_page.dart`、`management_page.dart` 与 `file_open_service.dart` 有改动但没有新增声明）中新增 14 个声明；缺口仍为 18，1.6.2 中再次重算——本次在七个新文件（`manage_grouping.dart`、`recommendation_data.dart`、`recommendation_merge.dart`、`recommendation_store.dart`、`reason_labels.dart`、`recommendation_trash_page.dart` 和 `related_card.dart`）与八个改动文件（`data_modules.dart`、`anime_storage.dart`、`management_page.dart`、`ai_reason_service.dart`、`reason_prompt.dart`、`recommendation_service.dart`、`recommendations_page.dart`——`_reasonLabel` 移到了 `reason_labels.dart`——以及 `app_settings.dart`；`router.dart`、`anime_detail_page.dart` 与 `backup_page.dart` 有改动但没有新增声明）中新增 105 个声明；缺口仍为 18，1.6.3 中再次重算——本次在一个新文件（`sequel_info_service.dart`）与六个改动文件（`anime_detail_page.dart`、`recommendation_data.dart`、`recommendation_store.dart`、`recommendation_merge.dart`、`recommendations_page.dart` 和 `related_card.dart`；`recommendation_service.dart`、`category_widgets.dart` 与 `privacy_policy_page.dart` 有改动但没有新增声明）中新增 36 个声明，并发现 `recommendation_store.dart` 与 `related_card.dart` 两行自 1.6.2 起各自比其页面所记录的多报了一个 Tier A 条目——这两个页面上新增的条目如今使旧数字成立；缺口仍为 18，1.6.5 中再次重算——本次在六个新文件（`playback_progress.dart`、`playback_progress_merge.dart`、`playback_progress_store.dart`、`playback_progress_service.dart`、`anime_player_controls.dart` 和 `playback_time.dart`）与四个改动文件（`data_modules.dart`、`anime_episode_page.dart`、`anime_player_page.dart` 和 `anime_native_player.dart`；`adaptive_layout.dart` 与 `backup_page.dart` 有改动但没有新增声明）中新增 101 个声明；缺口仍为 18；1.6.6 又重新计算，未新增声明：`anime_detail_page.dart` 以三个辅助函数替换了三个（`_hasHeaderActions`、`_buildHeaderActions` 与 `_watchProgressChipLabel` 变为 `_hasMetaActions`、`_buildWatchRow` 与 `_buildSiteProgress`），`anime_episode_service.dart`、`anime1_service.dart` 与 `metadata_update_service.dart` 有改动但没有新增声明；总计与 18 的缺口都不变。1.4.0 之前的数字（682 个 `Purpose:` 注释与 685 个已记录声明）与源码以及本文件自身的逐文件行都已严重偏离——当时逐文件行合计仅为 615。若要改动这些数字，请测量而不要手工调整：

```bash
find lib -name "*.dart" -not -path "lib/l10n/*" | xargs grep -h '/// Purpose:' | wc -l
```

**1.6.7 重新统计。** 实测的 `/// Purpose:` 数为 1477（此前 1460），各行合计 1459，缺口仍为 18。本次发布在九个改动文件中新增 17 个声明：`anime_storage.dart` +7（两个写入队列、`_writeData`、`_exclusiveData`、`updateRecord`、`updateLibrary`、`_writeConfig`、`updateConfig`；移除 `_atomicWrite`），`file_open_service.dart` +3（`safeCoverExt`、`isSafeCoverPath`、`discardUnusedCovers`），`local_api_server.dart` +2（`buildHandler`、`isAllowedOrigin`；`_corsMiddleware` 变为 `_originMiddleware`），`anime_detail_page.dart` +2（`dispose`、`_reloadRecord`），以及 `anime.dart`（`_plusDays`）、`home_page.dart`（`buildAiringIndex`；`_getEpisodeCalendarDate` 变为顶层的 `airingCalendarDate`）、`anime_edit_page.dart`（`resolveEndEpisode`）和 `playback_progress_service.dart`（`_tryStore`）各 +1，而 `metadata_cache.dart` 少了 `_atomicWrite`。新增声明中有十五个是 Tier B 行；Tier A 增加了 `_writeData`、`updateRecord`、`updateLibrary` 和 `updateConfig`，并少了两个 `_atomicWrite` 条目（`AnimeStorage`、`MetadataCache`），净增 2。

**1.7.0 重新统计。** 实测的 `/// Purpose:` 数为 1533（此前 1477），各行合计 1515，缺口仍为 18。本次发布新增 56 个声明：七个新文件（`status_colors.dart` +2，以及六个 `features/profile/` 文件 +44——`profile_data.dart` 8、`profile_merge.dart` 4、`profile_store.dart` 10、`profile_provider.dart` 7、`profile_avatar.dart` 5、`profile_header.dart` 10）和五个改动文件：`data_modules.dart` +3（`validateProfileJson`、`profileReferencedImages`、`buildProfileModule`），`theme.dart` +2（`scheme` 和 `build` 是新增的，`light` 和 `dark` 变成了方法，新增的 `seedColor` 常量在其页面中有文档，但没有 `Purpose:` 注释），`anime_storage.dart` +2（`getFloatingNavBar`、`setFloatingNavBar`），`shell_scaffold.dart` +2（私有的 `_FloatingNavBar` 构造函数和 `build`），`app_settings.dart` +1（`setFloatingNavBar`）。`app.dart`、`home_page.dart`、`statistics_page.dart`、`share_service.dart`、`settings_page.dart` 和 `backup_page.dart` 有改动但没有新增声明。新增行中二十八个是 Tier A，二十八个是 Tier B。

**1.7.1 重新统计。** 实测的 `/// Purpose:` 数为 1536（此前 1533），各行合计 1518，缺口仍为 18。本次发布新增 3 个声明，全部在 `theme.dart`（`_morphingButtonStyle`、`_emphasized` 和 `_expressive`，均为 Tier A；其行由 `5 | 4` 变为 `8 | 7`）。新增的 `AppUiStyle` 枚举和私有常量 `_morphDuration` 在其页面中有文档，但没有 `Purpose:` 注释（与 `seedColor` 相同），因此不计入。`anime_storage.dart` 把 `getFloatingNavBar`/`setFloatingNavBar` 换成了 `getUiStyle`/`setUiStyle`，`app_settings.dart` 把 `setFloatingNavBar` 换成了 `setUiStyle`，两者计数不变；`app.dart`、`shell_scaffold.dart` 和 `settings_page.dart` 有改动但没有新增声明。Tier A 由 798 增至 801；Tier B 仍为 717。

**1.7.2 重新统计。** 实测的 `/// Purpose:` 数为 1567（此前 1536），各行合计 1549，缺口仍为 18。本次发布新增 31 个声明：两个新文件，`avatar_image.dart`（7）与 `avatar_editor.dart`（13），以及六个改动文件：`anime_storage.dart` +4（`getNavPlacement`、`setNavPlacement`、`getNavRailRight`、`setNavRailRight`），`shell_scaffold.dart` +2（私有的 `_FloatingNavBar` 构造函数和 `build` 被 `_ExpressiveNavBar` 与 `_ExpressiveNavItem` 的构造函数和 `build` 方法取代；其行由 `5 | 1` 变为 `7 | 2`），`app_settings.dart` +2（`setNavPlacement`、`setNavRailOnRight`），`adaptive_layout.dart` +1（`navBarAwarePadding`；`13 | 13`），`profile_store.dart` +1（`pickAvatar` 与 `squareAvatarJpeg` 移出，`pickAvatarSource`、`readAvatarBytes` 与 `setAvatarJpeg` 加入；`squareAvatarJpeg` 现位于 `avatar_image.dart`）和 `profile_header.dart` +1（`_editAvatar`）。`profile_provider.dart` 把 `pickAvatar` 换成了 `setAvatarJpeg`，计数不变。`theme.dart` 中新增的 `NavPlacement` 枚举在其页面中有文档，但没有 `Purpose:` 注释（与 `AppUiStyle` 相同），因此不计入；`management_page.dart`、`statistics_page.dart`、`kana_page.dart` 和 `settings_page.dart` 有改动但没有新增声明。Tier A 由 801 增至 820，Tier B 由 717 增至 729（31 个中的 19 个与 12 个）。「区域总计」表也按各行重新计算：自 1.7.0 起它一直停留在 1515 / 798 / 717。

## 根（`lib/`）

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/ai/services/ai_origin.dart` | [features/ai/services/ai_origin.md](features/ai/services/ai_origin.md) | 2 | 0 |
| `lib/features/ai/services/ai_source_backend.dart` | [features/ai/services/ai_source_backend.md](features/ai/services/ai_source_backend.md) | 2 | 0 |
| `lib/features/ai/widgets/ai_source_controls.dart` | [features/ai/widgets/ai_source_controls.md](features/ai/widgets/ai_source_controls.md) | 8 | 0 |
| `lib/shared/services/webdav_privacy.dart` | [shared/services/webdav_privacy.md](shared/services/webdav_privacy.md) | 3 | 0 |
| `lib/features/ai/widgets/online_sources_page.dart` | [features/ai/widgets/online_sources_page.md](features/ai/widgets/online_sources_page.md) | 1 | 0 |
| `lib/main.dart` | [main.md](main.md) | 1 | 1 |

## app/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/app/app.dart` | [app/app.md](app/app.md) | 3 | 0 |
| `lib/app/flavor.dart` | [app/flavor.md](app/flavor.md) | 1 | 0 |
| `lib/app/router.dart` | [app/router.md](app/router.md) | 1 | 1 |
| `lib/app/data_modules.dart` | [app/data_modules.md](app/data_modules.md) | 22 | 19 |
| `lib/app/theme.dart` | [app/theme.md](app/theme.md) | 8 | 7 |

`app/router.dart` 有一行，即 `kanaRouteRedirect`（1.6.0）。它的另一个顶层声明（`appRouter`，一个 `GoRouter` 配置值）不带 `/// Purpose:` 注释，落在函数解释层约定（函数/方法/构造函数/getter/setter）之外；详见该页面。

## features/ai/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/ai/services/ai_insights_cache.dart` | [features/ai/services/ai_insights_cache.md](features/ai/services/ai_insights_cache.md) | 10 | 4 |
| `lib/features/ai/services/genai_backend.dart` | [features/ai/services/genai_backend.md](features/ai/services/genai_backend.md) | 3 | 0 |
| `lib/features/ai/services/on_device_ai_service.dart` | [features/ai/services/on_device_ai_service.md](features/ai/services/on_device_ai_service.md) | 4 | 0 |
| `lib/features/ai/services/output_validation.dart` | [features/ai/services/output_validation.md](features/ai/services/output_validation.md) | 0 | 0 |
| `lib/features/ai/services/prompt_templates.dart` | [features/ai/services/prompt_templates.md](features/ai/services/prompt_templates.md) | 4 | 3 |
| `lib/features/ai/services/ai_insight_cards_cache.dart` | [features/ai/services/ai_insight_cards_cache.md](features/ai/services/ai_insight_cards_cache.md) | 8 | 0 |
| `lib/features/ai/services/insight_language.dart` | [features/ai/services/insight_language.md](features/ai/services/insight_language.md) | 3 | 0 |
| `lib/features/ai/services/insight_prompts.dart` | [features/ai/services/insight_prompts.md](features/ai/services/insight_prompts.md) | 10 | 0 |
| `lib/features/ai/services/insight_service.dart` | [features/ai/services/insight_service.md](features/ai/services/insight_service.md) | 11 | 0 |
| `lib/features/ai/widgets/ai_settings_tiles.dart` | [features/ai/widgets/ai_settings_tiles.md](features/ai/widgets/ai_settings_tiles.md) | 6 | 0 |
| `lib/features/ai/widgets/ai_insight_card.dart` | [features/ai/widgets/ai_insight_card.md](features/ai/widgets/ai_insight_card.md) | 11 | 1 |

端侧 AI 层（1.6.0，M3）。`prompt_templates.dart` 和 `ai_insights_cache.dart` 随自动分类（M4）加入。各行包括带 `/// Purpose:` 注释的私有 `_AiJob` 辅助方法和状态类方法。见
[../on-device-ai.md](../on-device-ai.md)。

## features/anime/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/anime/models/anime.dart` | [features/anime/models/anime.md](features/anime/models/anime.md) | 79 | 64 |
| `lib/features/anime/models/anime_category.dart` | [features/anime/models/anime_category.md](features/anime/models/anime_category.md) | 2 | 1 |
| `lib/features/anime/models/metadata_update.dart` | [features/anime/models/metadata_update.md](features/anime/models/metadata_update.md) | 22 | 9 |
| `lib/features/anime/services/anime_storage.dart` | [features/anime/services/anime_storage.md](features/anime/services/anime_storage.md) | 74 | 58 |
| `lib/features/anime/services/manage_grouping.dart` | [features/anime/services/manage_grouping.md](features/anime/services/manage_grouping.md) | 5 | 1 |
| `lib/features/anime/services/anime_search_service.dart` | [features/anime/services/anime_search_service.md](features/anime/services/anime_search_service.md) | 69 | 46 |
| `lib/features/anime/services/metadata_cache.dart` | [features/anime/services/metadata_cache.md](features/anime/services/metadata_cache.md) | 9 | 6 |
| `lib/features/anime/services/metadata_update_service.dart` | [features/anime/services/metadata_update_service.md](features/anime/services/metadata_update_service.md) | 41 | 24 |
| `lib/features/anime/services/resource_refresh.dart` | [features/anime/services/resource_refresh.md](features/anime/services/resource_refresh.md) | 9 | 9 |
| `lib/features/anime/services/series_service.dart` | [features/anime/services/series_service.md](features/anime/services/series_service.md) | 32 | 20 |
| `lib/features/anime/services/statistics_insight_facts.dart` | [features/anime/services/statistics_insight_facts.md](features/anime/services/statistics_insight_facts.md) | 5 | 2 |
| `lib/features/anime/views/anime_detail_page.dart` | [features/anime/views/anime_detail_page.md](features/anime/views/anime_detail_page.md) | 37 | 15 |
| `lib/features/anime/views/anime_edit_page.dart` | [features/anime/views/anime_edit_page.md](features/anime/views/anime_edit_page.md) | 23 | 13 |
| `lib/features/anime/views/anime_match_page.dart` | [features/anime/views/anime_match_page.md](features/anime/views/anime_match_page.md) | 22 | 6 |
| `lib/features/anime/views/episode_offset_aligner.dart` | [features/anime/views/episode_offset_aligner.md](features/anime/views/episode_offset_aligner.md) | 4 | 2 |
| `lib/features/anime/views/anime_search_dialog.dart` | [features/anime/views/anime_search_dialog.md](features/anime/views/anime_search_dialog.md) | 34 | 17 |
| `lib/features/anime/views/archive_labels.dart` | [features/anime/views/archive_labels.md](features/anime/views/archive_labels.md) | 3 | 3 |
| `lib/features/anime/views/category_widgets.dart` | [features/anime/views/category_widgets.md](features/anime/views/category_widgets.md) | 9 | 4 |
| `lib/features/anime/views/home_page.dart` | [features/anime/views/home_page.md](features/anime/views/home_page.md) | 25 | 9 |
| `lib/features/anime/views/management_page.dart` | [features/anime/views/management_page.md](features/anime/views/management_page.md) | 31 | 15 |
| `lib/features/anime/views/resource_picker.dart` | [features/anime/views/resource_picker.md](features/anime/views/resource_picker.md) | 12 | 6 |
| `lib/features/anime/views/metadata_updates_page.dart` | [features/anime/views/metadata_updates_page.md](features/anime/views/metadata_updates_page.md) | 23 | 9 |
| `lib/features/anime/views/quarter_picker_dialog.dart` | [features/anime/views/quarter_picker_dialog.md](features/anime/views/quarter_picker_dialog.md) | 5 | 1 |
| `lib/features/anime/views/series_widgets.dart` | [features/anime/views/series_widgets.md](features/anime/views/series_widgets.md) | 13 | 5 |
| `lib/features/anime/views/statistics_page.dart` | [features/anime/views/statistics_page.md](features/anime/views/statistics_page.md) | 72 | 29 |

注意：`anime.dart` 比其源码的 `Purpose:` 注释数多一行——`AnimeData` 默认构造函数在源码中完全没有文档注释，但它是真实、已记录的声明（见该页面自己的说明）。`anime_search_service.dart` 过去也有这一性质，因为 `searchAnime1` 带的是普通（非 `Purpose:`）注释；该方法在 1.5.7 中带着完整注释块迁到了 `anime1_service.dart`，因此两者现在一致。`chinese_convert_data.dart` 是生成的数据，没有任何属于文档种类的声明，故其行为 `0 | 0`。

## features/categories/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/categories/services/category_service.dart` | [features/categories/services/category_service.md](features/categories/services/category_service.md) | 14 | 10 |
| `lib/features/categories/widgets/categorize_now_tile.dart` | [features/categories/widgets/categorize_now_tile.md](features/categories/widgets/categorize_now_tile.md) | 4 | 1 |

自动分类（1.6.0，M4）。见
[../features/categories-and-recommendations.md](../features/categories-and-recommendations.md)。

## features/downloads/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/downloads/models/library_transfer_task.dart` | [features/downloads/models/library_transfer_task.md](features/downloads/models/library_transfer_task.md) | 6 | 2 |
| `lib/features/downloads/models/synced_media_sources.dart` | [features/downloads/models/synced_media_sources.md](features/downloads/models/synced_media_sources.md) | 2 | 2 |
| `lib/features/downloads/services/android_saf_filesystem.dart` | [features/downloads/services/android_saf_filesystem.md](features/downloads/services/android_saf_filesystem.md) | 9 | 4 |
| `lib/features/downloads/services/android_smb_filesystem.dart` | [features/downloads/services/android_smb_filesystem.md](features/downloads/services/android_smb_filesystem.md) | 4 | 3 |
| `lib/features/downloads/services/aria2_process_manager.dart` | [features/downloads/services/aria2_process_manager.md](features/downloads/services/aria2_process_manager.md) | 6 | 4 |
| `lib/features/downloads/services/desktop_aria2_installer.dart` | [features/downloads/services/desktop_aria2_installer.md](features/downloads/services/desktop_aria2_installer.md) | 7 | 3 |
| `lib/features/downloads/services/desktop_smb_connector.dart` | [features/downloads/services/desktop_smb_connector.md](features/downloads/services/desktop_smb_connector.md) | 2 | 1 |
| `lib/features/downloads/services/download_capability.dart` | [features/downloads/services/download_capability.md](features/downloads/services/download_capability.md) | 4 | 1 |
| `lib/features/downloads/services/download_config.dart` | [features/downloads/services/download_config.md](features/downloads/services/download_config.md) | 5 | 1 |
| `lib/features/downloads/services/download_service.dart` | [features/downloads/services/download_service.md](features/downloads/services/download_service.md) | 18 | 15 |
| `lib/features/downloads/services/macos_downloads_bridge.dart` | [features/downloads/services/macos_downloads_bridge.md](features/downloads/services/macos_downloads_bridge.md) | 3 | 2 |
| `lib/features/downloads/services/media_sources_merge.dart` | [features/downloads/services/media_sources_merge.md](features/downloads/services/media_sources_merge.md) | 3 | 2 |
| `lib/features/downloads/services/media_sources_store.dart` | [features/downloads/services/media_sources_store.md](features/downloads/services/media_sources_store.md) | 3 | 1 |
| `lib/features/downloads/utils/media_display_label.dart` | [features/downloads/utils/media_display_label.md](features/downloads/utils/media_display_label.md) | 5 | 3 |
| `lib/features/downloads/views/download_settings_page.dart` | [features/downloads/views/download_settings_page.md](features/downloads/views/download_settings_page.md) | 4 | 1 |
| `lib/features/downloads/views/download_tasks_page.dart` | [features/downloads/views/download_tasks_page.md](features/downloads/views/download_tasks_page.md) | 3 | 1 |
| `lib/features/downloads/views/downloads_page.dart` | [features/downloads/views/downloads_page.md](features/downloads/views/downloads_page.md) | 1 | 0 |
| `lib/features/downloads/views/media_library_page.dart` | [features/downloads/views/media_library_page.md](features/downloads/views/media_library_page.md) | 6 | 3 |
| `lib/features/downloads/widgets/library_transfer_tray.dart` | [features/downloads/widgets/library_transfer_tray.md](features/downloads/widgets/library_transfer_tray.md) | 2 | 1 |

第二阶段本机下载、目录整理与手动复制自动配对（仅限 Windows/macOS/Android `full` 构建；iOS 与 `store` 排除）。见 [../features/downloads.md](../features/downloads.md)。

## features/kana/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/kana/views/kana_page.dart` | [features/kana/views/kana_page.md](features/kana/views/kana_page.md) | 19 | 3 |

## features/profile/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/profile/models/profile_data.dart` | [features/profile/models/profile_data.md](features/profile/models/profile_data.md) | 8 | 2 |
| `lib/features/profile/services/profile_merge.dart` | [features/profile/services/profile_merge.md](features/profile/services/profile_merge.md) | 4 | 2 |
| `lib/features/profile/services/avatar_image.dart` | [features/profile/services/avatar_image.md](features/profile/services/avatar_image.md) | 7 | 5 |
| `lib/features/profile/services/profile_store.dart` | [features/profile/services/profile_store.md](features/profile/services/profile_store.md) | 11 | 7 |
| `lib/features/profile/providers/profile_provider.dart` | [features/profile/providers/profile_provider.md](features/profile/providers/profile_provider.md) | 7 | 2 |
| `lib/features/profile/views/avatar_editor.dart` | [features/profile/views/avatar_editor.md](features/profile/views/avatar_editor.md) | 13 | 6 |
| `lib/features/profile/views/profile_avatar.dart` | [features/profile/views/profile_avatar.md](features/profile/views/profile_avatar.md) | 5 | 3 |
| `lib/features/profile/views/profile_header.dart` | [features/profile/views/profile_header.md](features/profile/views/profile_header.md) | 11 | 5 |

同步的个人资料（1.7.0）：名称和头像。见 [../features/profile.md](../features/profile.md)。

## features/recommendations/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/recommendations/models/recommendation_data.dart` | [features/recommendations/models/recommendation_data.md](features/recommendations/models/recommendation_data.md) | 33 | 6 |
| `lib/features/recommendations/services/ai_reason_service.dart` | [features/recommendations/services/ai_reason_service.md](features/recommendations/services/ai_reason_service.md) | 8 | 6 |
| `lib/features/recommendations/services/reason_prompt.dart` | [features/recommendations/services/reason_prompt.md](features/recommendations/services/reason_prompt.md) | 5 | 4 |
| `lib/features/recommendations/services/recommendation_merge.dart` | [features/recommendations/services/recommendation_merge.md](features/recommendations/services/recommendation_merge.md) | 6 | 6 |
| `lib/features/recommendations/services/recommendation_service.dart` | [features/recommendations/services/recommendation_service.md](features/recommendations/services/recommendation_service.md) | 22 | 10 |
| `lib/features/recommendations/services/recommendation_store.dart` | [features/recommendations/services/recommendation_store.md](features/recommendations/services/recommendation_store.md) | 22 | 8 |
| `lib/features/recommendations/services/sequel_info_service.dart` | [features/recommendations/services/sequel_info_service.md](features/recommendations/services/sequel_info_service.md) | 9 | 4 |
| `lib/features/recommendations/views/reason_labels.dart` | [features/recommendations/views/reason_labels.md](features/recommendations/views/reason_labels.md) | 1 | 1 |
| `lib/features/recommendations/views/recommendation_trash_page.dart` | [features/recommendations/views/recommendation_trash_page.md](features/recommendations/views/recommendation_trash_page.md) | 12 | 4 |
| `lib/features/recommendations/views/recommendations_page.dart` | [features/recommendations/views/recommendations_page.md](features/recommendations/views/recommendations_page.md) | 21 | 9 |
| `lib/features/recommendations/views/related_card.dart` | [features/recommendations/views/related_card.md](features/recommendations/views/related_card.md) | 16 | 7 |

推荐（1.6.0，M5）；可同步的垃圾箱、相关推荐列表和垃圾箱页面（1.6.2）。见
[../features/categories-and-recommendations.md](../features/categories-and-recommendations.md)。

## features/settings/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/features/settings/views/backup_page.dart` | [features/settings/views/backup_page.md](features/settings/views/backup_page.md) | 16 | 7 |
| `lib/features/settings/views/home_widget_settings_page.dart` | [features/settings/views/home_widget_settings_page.md](features/settings/views/home_widget_settings_page.md) | 3 | 1 |
| `lib/features/settings/views/license_page.dart` | [features/settings/views/license_page.md](features/settings/views/license_page.md) | 2 | 0 |
| `lib/features/settings/views/privacy_policy_page.dart` | [features/settings/views/privacy_policy_page.md](features/settings/views/privacy_policy_page.md) | 3 | 1 |
| `lib/features/settings/views/settings_page.dart` | [features/settings/views/settings_page.md](features/settings/views/settings_page.md) | 29 | 20 |
| `lib/features/settings/widgets/home_widget_preview.dart` | [features/settings/widgets/home_widget_preview.md](features/settings/widgets/home_widget_preview.md) | 11 | 7 |

## l10n/

`lib/l10n/` 已在 [l10n/INDEX.md](l10n/INDEX.md) 中记录（生成代码，不属于上面 771 个手写声明）。

## shared/

| 源文件 | 页面 | 声明数 | Tier A 计数 |
|---|---|---|---|
| `lib/shared/providers/app_settings.dart` | [shared/providers/app_settings.md](shared/providers/app_settings.md) | 31 | 20 |
| `lib/shared/utils/adaptive_layout.dart` | [shared/utils/adaptive_layout.md](shared/utils/adaptive_layout.md) | 13 | 13 |
| `lib/shared/utils/calendar_preferences.dart` | [shared/utils/calendar_preferences.md](shared/utils/calendar_preferences.md) | 4 | 4 |
| `lib/shared/utils/chinese_convert.dart` | [shared/utils/chinese_convert.md](shared/utils/chinese_convert.md) | 5 | 4 |
| `lib/shared/utils/chinese_convert_data.dart` | [shared/utils/chinese_convert_data.md](shared/utils/chinese_convert_data.md) | 0 | 0 |
| `lib/shared/utils/detail_layout.dart` | [shared/utils/detail_layout.md](shared/utils/detail_layout.md) | 3 | 3 |
| `lib/shared/utils/jst_time.dart` | [shared/utils/jst_time.md](shared/utils/jst_time.md) | 5 | 4 |
| `lib/shared/utils/season_label.dart` | [shared/utils/season_label.md](shared/utils/season_label.md) | 10 | 8 |
| `lib/shared/utils/status_colors.dart` | [shared/utils/status_colors.md](shared/utils/status_colors.md) | 2 | 2 |
| `lib/shared/widgets/adaptive_tile_grid.dart` | [shared/widgets/adaptive_tile_grid.md](shared/widgets/adaptive_tile_grid.md) | 3 | 3 |
| `lib/shared/widgets/anime_actions_sheet.dart` | [shared/widgets/anime_actions_sheet.md](shared/widgets/anime_actions_sheet.md) | 1 | 1 |
| `lib/shared/widgets/delete_confirm.dart` | [shared/widgets/delete_confirm.md](shared/widgets/delete_confirm.md) | 1 | 1 |
| `lib/shared/widgets/duplicate_check_page.dart` | [shared/widgets/duplicate_check_page.md](shared/widgets/duplicate_check_page.md) | 10 | 3 |
| `lib/shared/widgets/import_bundle_dialog.dart` | [shared/widgets/import_bundle_dialog.md](shared/widgets/import_bundle_dialog.md) | 6 | 2 |
| `lib/shared/widgets/shell_scaffold.dart` | [shared/widgets/shell_scaffold.md](shared/widgets/shell_scaffold.md) | 5 | 3 |
| `lib/shared/services/webdav_service.dart` | [shared/services/webdav_service.md](shared/services/webdav_service.md) | 12 | 12 |
| `lib/shared/services/sync_merge.dart` | [shared/services/sync_merge.md](shared/services/sync_merge.md) | 4 | 4 |
| `lib/shared/services/sync_progress.dart` | [shared/services/sync_progress.md](shared/services/sync_progress.md) | 0 | 0 |
| `lib/shared/services/sync_wake_lock.dart` | [shared/services/sync_wake_lock.md](shared/services/sync_wake_lock.md) | 0 | 0 |
| `lib/shared/services/auto_sync_service.dart` | [shared/services/auto_sync_service.md](shared/services/auto_sync_service.md) | 15 | 15 |
| `lib/shared/services/backup_service.dart` | [shared/services/backup_service.md](shared/services/backup_service.md) | 12 | 12 |
| `lib/shared/services/share_service.dart` | [shared/services/share_service.md](shared/services/share_service.md) | 33 | 25 |
| `lib/shared/services/duplicate_service.dart` | [shared/services/duplicate_service.md](shared/services/duplicate_service.md) | 17 | 12 |
| `lib/shared/services/file_open_service.dart` | [shared/services/file_open_service.md](shared/services/file_open_service.md) | 21 | 17 |
| `lib/shared/services/reminder_service.dart` | [shared/services/reminder_service.md](shared/services/reminder_service.md) | 9 | 8 |
| `lib/shared/services/home_widget_service.dart` | [shared/services/home_widget_service.md](shared/services/home_widget_service.md) | 12 | 9 |
| `lib/shared/services/import_export_service.dart` | [shared/services/import_export_service.md](shared/services/import_export_service.md) | 6 | 4 |
| `lib/shared/services/tray_service.dart` | [shared/services/tray_service.md](shared/services/tray_service.md) | 16 | 8 |
| `lib/shared/services/image_service.dart` | [shared/services/image_service.md](shared/services/image_service.md) | 6 | 6 |
| `lib/shared/services/local_api_server.dart` | [shared/services/local_api_server.md](shared/services/local_api_server.md) | 47 | 36 |
| `lib/shared/views/webdav_config_page.dart` | [shared/views/webdav_config_page.md](shared/views/webdav_config_page.md) | 24 | 14 |

## 区域总计

| 区域 | 文件 | 声明数 | Tier A | Tier B |
|---|---|---|---|---|
| 根（`lib/`） | 1 | 1 | 1 | 0 |
| `app/` | 5 | 33 | 25 | 8 |
| `features/ai/` | 14 | 81 | 8 | 73 |
| `features/anime/` | 32 | 763 | 360 | 403 |
| `features/categories/` | 2 | 18 | 11 | 7 |
| `features/kana/` | 1 | 19 | 3 | 16 |
| `features/profile/` | 8 | 66 | 32 | 34 |
| `features/recommendations/` | 11 | 155 | 65 | 90 |
| `features/settings/` | 6 | 64 | 36 | 28 |
| `shared/`（utils、widgets、providers、services、views） | 32 | 336 | 252 | 84 |
| **总计** | **113** | **1537** | **794** | **743** |

桌面小组件变更新增了一个文件 `home_widget_service.dart`（10 个声明，7 个 Tier A、
3 个 Tier B）；`anime_storage.dart`、`app_settings.dart`、`auto_sync_service.dart` 和 `main.dart`
有改动但没有新增声明。上面的历史提取总计未重新统计。

1.9.4 的小组件字号变更新增了一个文件 `home_widget_preview.dart`（13 个声明，6 个 Tier A、7 个 Tier B），
并在改动文件中新增四个声明，均为 Tier A：`anime_storage.dart` +2（`getWidgetTextScale`、`setWidgetTextScale`）、
`app_settings.dart` +1（`setWidgetTextScale`）和 `home_widget_service.dart` +1（`clampTextScale`）；
`settings_page.dart` 有改动但没有新增声明。

1.9.5 改用 MyApps-Widget 后，`home_widget_preview.dart` 移除了两个 Tier B 声明（`_WidgetSurface` 及其 `build`，
由共享的 `WidgetPreviewSurface` 取代）；`home_widget_service.dart`、`settings_page.dart` 以及 Android 和 iOS
小组件代码有改动，但没有新增 Dart 声明。

按放置尺寸预览的变更新增了一个 Tier A 声明：`home_widget_service.dart` +1
（`placedSizes`）；`home_widget_preview.dart` 有改动，但没有新增声明。

1.9.7 的逐个小组件字号变更新增了一个文件 `home_widget_settings_page.dart`（3 个声明，1 个 Tier A、2 个 Tier B），
并在改动文件中新增四个声明：`anime_storage.dart` +2（`getWidgetStripTextScale`、`setWidgetStripTextScale`，均为 Tier A）、
`app_settings.dart` +1（`setWidgetStripTextScale`，Tier A）和 `settings_page.dart` +1（`_aiSettingsBody`，Tier B）。
`home_widget_preview.dart` 仍为 11 行：它改为 `StatelessWidget`，因此去掉了 `createState`（Tier B），新增了静态的
`defaultSize`（Tier A），`_load` 则变为静态的 `load`。`home_widget_service.dart`、`ai_settings_tiles.dart` 以及 Android 和 iOS
小组件代码有改动，但没有新增 Dart 声明。


## 分集播放（1.6.4）

| Source file | Page | Declarations | Tier A count |
|---|---|---|---|
| `lib/features/anime/models/anime_episode.dart` | [features/anime/models/anime_episode.md](features/anime/models/anime_episode.md) | 12 | 0 |
| `lib/features/anime/services/anime_episode_service.dart` | [features/anime/services/anime_episode_service.md](features/anime/services/anime_episode_service.md) | 7 | 0 |
| `lib/features/anime/services/anime_media_service.dart` | [features/anime/services/anime_media_service.md](features/anime/services/anime_media_service.md) | 2 | 0 |
| `lib/features/anime/views/anime_episode_page.dart` | [features/anime/views/anime_episode_page.md](features/anime/views/anime_episode_page.md) | 19 | 0 |
| `lib/features/anime/views/anime_player_page.dart` | [features/anime/views/anime_player_page.md](features/anime/views/anime_player_page.md) | 13 | 0 |
| `lib/features/anime/views/anime_native_player.dart` | [features/anime/views/anime_native_player.md](features/anime/views/anime_native_player.md) | 44 | 0 |

## 播放进度与播放器控件（1.6.5）

| Source file | Page | Declarations | Tier A count |
|---|---|---|---|
| `lib/features/anime/models/playback_progress.dart` | [features/anime/models/playback_progress.md](features/anime/models/playback_progress.md) | 15 | 3 |
| `lib/features/anime/services/playback_progress_merge.dart` | [features/anime/services/playback_progress_merge.md](features/anime/services/playback_progress_merge.md) | 3 | 1 |
| `lib/features/anime/services/playback_progress_store.dart` | [features/anime/services/playback_progress_store.md](features/anime/services/playback_progress_store.md) | 7 | 1 |
| `lib/features/anime/services/playback_progress_service.dart` | [features/anime/services/playback_progress_service.md](features/anime/services/playback_progress_service.md) | 6 | 2 |
| `lib/features/anime/views/anime_player_controls.dart` | [features/anime/views/anime_player_controls.md](features/anime/views/anime_player_controls.md) | 25 | 2 |
| `lib/shared/utils/playback_time.dart` | [shared/utils/playback_time.md](shared/utils/playback_time.md) | 1 | 0 |

1.9.9 移除了 `anime1_service.dart`（-31）和 `anime1_labels.dart`（-5），以及 `anime.dart`（-5）、`anime_search_service.dart`（-2）、`metadata_update_service.dart`（-3）、`anime_detail_page.dart`（-3）、`anime_edit_page.dart`（-8）、`anime_episode_service.dart`（-3）与 `anime_media_service.dart`（-1）中的 25 个声明；`lib/`（不含 `lib/l10n/`）实测 `/// Purpose:` 注释数为 **1514**。
当前逐文件表合计：110 个文件、1504 个声明（Tier A 771，Tier B 733）。

## Anime Garden · 2.0.0

[AnimeDetailPage](features/anime/views/anime_detail_page.md) → [ResourcePicker](features/anime/views/resource_picker.md)

## 2.0.1 · Auto Fetch

MyApps-Resources 统一管理五个番剧资料适配器、标题匹配和自动任务排序。MyAnime 负责网络策略、数据转换、确认界面和写入。自动任务在前台按缺失字段和等待时间排序，单部番剧至少间隔 30 分钟，滚动 15 分钟最多 12 项、24 小时最多 48 项。次数按任务计算，每项可能访问多个来源。资料刷新、补缺搜索和资源查询分别计时。强制扫描绕过自动预算、时效和退避，保留请求间隔及用户确认。资源自动更新默认关闭，开启后沿用联网策略。只写缓存时保留番剧修改时间。

## 2.0.1 · Watch

首页和详情页共用 `openAnimeWatch`。full 版在同一页面选择已保存的 HTTP(S) 链接或分集资源，保留传入的集数。store 版只打开有效的自定义网页。跳过已停服的 `anime1.me` 及其子域名。清空或更换链接会清除旧的集数映射，保留独立的资源绑定。后续播放和下载通过同一入口扩展。
