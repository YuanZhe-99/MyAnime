# 首页、管理与统计

本文档说明 `ShellScaffold` 中的三个核心浏览标签页：**首页**、**管理**与**统计**。底层季度定位计算见 [`anime-tracking.md`](anime-tracking.md)，多列与分栏规则见 [`../adaptive-layout.md`](../adaptive-layout.md)。

## 首页（`home_page.dart`）

- **感知 JST 的放送日历**：支持整月、两周与单周三种视图（按设备保存在 `storage_config.json` 的 `homeCalendarFormat` 中），网格最大宽度限制为 `560 dp` 并居中，表头高度随系统字体缩放自适应，矮视口下自动收缩行高。
- `homeCalendarHeader` 使用 `material_ui` 主题，通过网格的分页控制器前后翻页，并按与滑动手势一致的顺序切换日历视图。
- **时间基准与表头样式**：剧集播出时刻一律按日本标准时间（JST）计算（未填 `airTime` 按 `23:59` JST 计），日历网格可在**日本时间（JST）**与**本地时间**间切换，表头可在应用语言星期名与日式 `日月火水木金土` 间切换（启用日式表头时每周起始日固定为周日）。
- **待看队列与快捷入口**：日历下方直接列出已播出未看剧集，支持一键切换观看状态与打开观看页（`openAnimeWatch`）；顶栏标题左侧展示同步的个人资料圆形头像（点击打开设置；见 [`profile.md`](profile.md)），开启推荐功能后顶栏还会展示**接下来看什么**入口（`/recommendations`；见 [`categories-and-recommendations.md`](categories-and-recommendations.md)）。

## 管理（`management_page.dart`）

- **季度浏览与全局搜索**：通过年份×季度网格选择器跳转任意季度（无 `firstAirDate` 的番剧归入**其他**分页），并提供带一键清除按钮（`Icons.close`）的全局搜索框。
- **精简顶栏操作**：顶栏仅保留页面级入口——**可用更新**（`Icons.cloud_sync_outlined`，`full` 构建）、**下载任务**（`Icons.download_outlined`，桌面与 Android `full` 构建）、**媒体库与整理**（`Icons.perm_media_outlined`，桌面与 Android `full` 构建）以及宽屏列数选择器。
- **自适应视图与筛选栏**：直接复用 `canSplitLayout` 规则而不新增断点：
  - *紧凑窗口*：搜索框旁显示单个柔和色调筛选按钮，点击通过根导航器弹出 `ModalBottomSheet`，集中收纳视图模式（按季度／按系列）、系列排序、本地存档筛选与（开启自动分类时的）分类筛选。
  - *分栏宽屏*：搜索框旁内联展示**按季度／按系列** `SegmentedButton` 与带文字的**筛选**按钮，点击打开居中 `Dialog`（上限 `560 dp`）。
  - 激活的筛选条件与系列排序在列表上方以可一键移除的标签展示，默认无筛选季度视图下不占用额外纵向高度。
- **按系列查看**：基于全片库计算的 `SeriesIndex`（[`series-linking.md`](series-linking.md)）将多部作品组成的系列整合为可展开的系列行（*N 部条目 · 已完成 M 部*），支持按**最新首播优先**（默认）、**按标题**或**最近修改**排序（`manageViewMode` 与 `manageSeriesSort` 仅保存在本机 `storage_config.json` 中；存档与分类筛选仅隐藏不匹配成员而不改变系列归属）。

## 统计（`statistics_page.dart`）

- **总览与趋势图**：支持**季度**、**年份**与**全部**三种统计范围，展示观看状态摘要卡片（`StatusColors` 随浅色／深色模式与动态取色协调派生）、全范围可滚动趋势图（全部范围下可选按季度或按年粒度）及按派生观看状态分组的可展开列表。在满足 `useStatsSideBySide` 的宽分栏窗口上，四张状态卡片排成垂直居中的 2 × 2 左栏并与右侧趋势图并排。
- **排行视图**：支持在全部时间、单季度／单年或自定义季度区间内按 `AnimeType` 过滤，并按以下两类分值升降序排列：
  - **个人评分**（`overall` 或五项 `AnimeRating` 子评分之一，未评分条目不计入）；
  - **外部资料库评分**（取所有已抓取来源的均分，或锁定单一来源如 `bangumi.tv`、AniList、MyAnimeList）。
  面板宽度达到 `572 dp` 与 `674 dp` 时自动将下拉框合排成紧凑横行（见 [`../adaptive-layout.md`](../adaptive-layout.md)）。
- **分享导出与可选 AI 洞察卡片**：支持导出多页 PNG 总览／排行长图、`.myanimeitem` v2 合集或字典序 TXT 标题清单（[`share-and-import.md`](share-and-import.md)）；开启 AI 后在趋势图与排行筛选栏下方各展示一张紧凑可展开的 `AiInsightCard`（[`../on-device-ai.md`](../on-device-ai.md#statistics-insight-cards)）。

## 多列列表与列表行操作

- **分标签页记住列数**：首页、管理与统计各自在本机 `storage_config.json` 中独立记住列数偏好（**自动**或固定 `1–4` 列），仅能容纳单列时自动隐藏列数按钮，并通过 `navBarAwarePadding` 为 Expressive 紧凑悬浮栏留出底部滚动空间。
- **手势与长按／右键菜单**：管理页在单列模式下支持右滑编辑、左滑删除（多列模式下自动关闭横滑以避免手势冲突）。在三个标签页任意条目上长按（桌面端右键点击）均会通过根导航器打开 `showAnimeActionsSheet`，完整展示所有可选中复制的标题，并提供**编辑**与**删除**（带 5 分钟内免重复确认保护）。
