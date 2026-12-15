# ResourcePicker

full 版统一观看页。首页与详情页通过根路由的 `openAnimeWatch` 打开它，确保折叠屏展开时获得完整窗口宽度。

| 声明 | 输入与返回值 | 行为 |
|---|---|---|
| `ResourcePicker` | 番剧、可选集数与注册表 → 组件 | 默认使用 `resourceSources`。 |
| `createState` | → `_PickerState` | 每个页面分配独立会话。 |
| `storageKey` | 当前来源键 → 扩展名 | 按 `resource:<key>` 隔离不同来源。 |
| `openSource` | 注册键 → void | 恢复多选绑定与完整分页未过期缓存（最多 1,000 条），过期时在已缓存旧页之上自动刷新合并。 |
| `openConfigure` | 可选步骤 → future | 打开 `AnimeMatchPage`（页签 2）进行匹配、多选与集数对齐，返回后重载。 |
| `load` | 可选快速绑定或分页 → future | 通过 `ResourceRefresh.fetchMerged` 拉取并去重，首页刷新与已有缓存去重合并，并通过 `_saveCache` 同时持久化首页与「加载更多」的分页结果。 |
| `correct` | 资源键 → future | 保存或重置单条资源的手动指定集数。 |
| `openPage` | 已校验 URI → future | 外部打开公开网页链接。 |
| `_selectEpisode` / `_pruneFiltersForEpisode` | 分组、集数 → void | 切换集数时保留已选来源筛选（字幕组/语言/画质/编码），仅当新集数无匹配时按优先级移除对应无匹配项；离开页面或切换来源时重置。 |
| `_buildEpisodeSelector` | 主题、分组、集数、localEpisodes → 组件 | 采用全宽等宽列集数网格并为有本地副本的集数显示离线圆点；超过 24 集自动折叠并提供展开/收起按钮。 |
| `_buildLocalReadyCards` | 主题、本集本地条目、全部本地条目 → 组件列表 | 展示离线/SMB 播放卡片，采用第几季第几集主标题配小字原始文件名，含外挂字幕数、续播进度、复制到其他媒体库、定位/分享与取消关联/删除操作。 |
| `_buildReleaseCard` | 主题、资源、键、偏好 → 组件 | 全宽标题、仅显示有效标签（支持 ASCII 及 `【...】`/`［...］` 等中文括号字幕组识别）、第二阶段内联下载/进度/播放按钮（`_buildReleaseDownloadButton`，清除已完成下载列表后仍按媒体库 `releaseKey` 保持播放入口）、复制磁力链接（`api.downloadTarget`）、偏好星标与指定剧集。 |
| `build` | 上下文 → 组件 | 紧凑顶栏展示来源标签与有效的自定义 HTTP(S) 链接标签（屏蔽旧 `anime1.me`），在 `DownloadCapability.isSupported` 时于顶栏展示下载角标并支持无在线绑定时直接离线选集播放；满足 `useDetailTwoPane` 时采用较窄左栏（30%，限宽 `220..280`）。store 版返回 `SizedBox.shrink()`。 |

番剧匹配、多选绑定、自定义观看链接编辑及 `Get / Real` 对齐滑块统一收拢在 [`AnimeMatchPage`](anime_match_page.md) 中，从顶栏 `⚙` 一键进入，让观看页本身保持极简纯粹。
