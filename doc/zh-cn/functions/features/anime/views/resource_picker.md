# ResourcePicker

full 版统一观看页。首页与详情页通过根路由的 `openAnimeWatch` 打开它，确保折叠屏展开时获得完整窗口宽度。

| 声明 | 输入与返回值 | 行为 |
|---|---|---|
| `ResourcePicker` | 番剧、可选集数与注册表 → 组件 | 默认使用 `resourceSources`。 |
| `createState` | → `_PickerState` | 每个页面分配独立会话。 |
| `storageKey` | 当前来源键 → 扩展名 | 按 `resource:<key>` 隔离不同来源。 |
| `openSource` | 注册键 → void | 恢复多选绑定与未过期缓存，过期时自动刷新。 |
| `openConfigure` | 可选步骤 → future | 打开 `AnimeMatchPage`（页签 2）进行匹配、多选与集数对齐，返回后重载。 |
| `load` | 可选快速绑定或分页 → future | 通过 `ResourceRefresh.fetchMerged` 拉取并按 InfoHash 去重。 |
| `correct` | 资源键 → future | 保存或重置单条资源的手动指定集数。 |
| `openPage` | 已校验 URI → future | 外部打开公开网页链接。 |
| `_buildEpisodeSelector` | 主题、分组、集数 → 组件 | 采用全宽等宽列集数网格；超过 24 集自动折叠并提供展开/收起按钮。 |
| `_buildReleaseCard` | 主题、资源、键、偏好 → 组件 | 全宽标题、仅显示有效标签、复制磁力链接（`api.downloadTarget`）、偏好星标与指定剧集。 |
| `build` | 上下文 → 组件 | 紧凑顶栏展示来源标签与有效的自定义 HTTP(S) 链接标签（屏蔽旧 `anime1.me`）；满足 `useDetailTwoPane` 时采用较窄左栏（30%，限宽 `220..280`）。store 版返回 `SizedBox.shrink()`。 |

番剧匹配、多选绑定、自定义观看链接编辑及 `Get / Real` 对齐滑块统一收拢在 [`AnimeMatchPage`](anime_match_page.md) 中，从顶栏 `⚙` 一键进入，让观看页本身保持极简纯粹。
