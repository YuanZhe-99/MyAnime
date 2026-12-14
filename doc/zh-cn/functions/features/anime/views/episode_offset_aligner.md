# lib/features/anime/views/episode_offset_aligner.dart

可视化双行（`Get` / `Real`）集数对齐控件，集成步进滑块、±1 微调按钮、标尺直接横向拖动、精确首集输入、实时匹配计数、上一季自动续接偏移芯片及混合带季号资源（`SxxExx`）提示。

滑块或标尺向右拖动时，`Real` 行相对 `Get` 行同步右移（对应负偏移），实时预览每集映射结果。

## 声明

| 声明 | 种类 | Tier | 用途 |
|---|---|---|---|
| `EpisodeOffsetAligner` | 组件 | A | 交互式双行 `Get` / `Real` 集数对齐控件。 |
| `createState` | 方法 | B | 创建拖动状态对象。 |
| `build` | 方法 | A | 绘制自适应 `Get`/`Real` 标尺、滑块、微调按钮与快捷偏移芯片。 |
| `_realCell` | 方法 | B | 渲染单个 `Real` 格（超范围 `-`、锚点高亮或命中着色）。 |
