# 假名速查

`lib/features/kana/views/kana_page.dart` 是可选的纯前端日语假名参考模块，不发起任何网络请求，也不读写任何番剧数据。

## 默认隐藏与路由重定向

为保持主导航聚焦追番功能，假名标签页**默认隐藏**。用户可在**设置 › 通用 › 假名速查**中将其开启（保存在设备本地 `storage_config.json` 的 `kanaTabEnabled` 键；见 [`../data-formats.md`](../data-formats.md)）。

- 开启后，**假名**作为第四个导航目的地出现在**统计**与**设置**之间。
- 关闭时，`ShellScaffold` 仅展示四个目的地，`lib/app/router.dart` 中的 `kanaRouteRedirect`（模块索引见 [`../functions/INDEX.md`](../functions/INDEX.md)）会将 `/kana` 自动重定向至 `/home`。

## 页面内容与自适应布局

- **字体系切换与检索**：平假名／片假名分段切换器，以及支持假名与罗马音双向过滤的实时搜索框。
- **音图与发音规则卡片**：清音五十音表、浊音与半浊音表、拗音组合表，以及音拍节奏、元音稳定性、促音、长音与拨音五张发音规则卡片。
- **响应式双列排布**：统一遵循 `canSplitLayout` 与 `columnCapacity` 规则（[`../adaptive-layout.md`](../adaptive-layout.md)）。当视口允许分栏且足以并排放下两张 `330 dp` 音图时，自动排为左右两列（左列：五十音＋拗音；右列：浊音＋发音规则卡片，同时将平／片假名切换器移至搜索框右侧）；窄屏或竖持窗口保持单列上下堆叠。
