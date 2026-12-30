# 观看、剧集资源与播放器

MyAnime!!!!! 通过统一的 `openAnimeWatch` 入口整合剧集资源检索、本地／SMB 离线媒体播放、自定义 HTTP(S) 观看链接、原生 `media_kit` 播放控件、内嵌与外挂字幕切换，以及跨设备＋随库续播进度。在线资源适配器与下载功能**仅在 `full` 构建风味中启用**；`store` 构建直接通过外部浏览器打开有效的自定义 HTTP(S) 链接，并自动忽略已停服的 `anime1.me` 域名。

## 统一观看页（`ResourcePicker`）

从首页或番剧详情页点击**观看**即打开 `ResourcePicker`（在展开横持折叠屏、平板与桌面上按 `useDetailTwoPane` 自动拆为左右双栏；见 [`../adaptive-layout.md`](../adaptive-layout.md)）：

- **本地与 SMB 离线卡片**：在任意已启用的本地目录、Android SAF 或 SMB/NAS 媒体库中已入库的剧集，会在全宽等宽列集数网格（超过 24 集自动支持折叠展开）上显示徽标，并在顶部展示带本地化「第几季 第几集」醒目标题（`media_display_label.dart`）、原始文件名及续播进度条的**本地就绪 / SMB** 播放卡。
- **可插拔剧集资源检索（Anime Garden）**：
  - 通过 `MyApps-Resources` 调用 `api.animes.garden`，按已确认绑定、Bangumi ID、多语言别名与季度日期匹配，支持 `AnimeMatchPage` 中的交互式 `Get / Real` 集数偏移滑块（`EpisodeOffsetAligner`）以及连续集号与显式 `SxxExx` 混合解析，并自动排除 `PV`/`NCOP`/`NCED` 预告特典。
  - 同时识别半角 `[...]` 与中文／全角括号（`【...】`、`［...］`、`〖...〗`、`〔...〕`）字幕组名称；切换集数时自动保留当前 `字幕组` / `语言` / `清晰度` / `编码` 筛选项（仅自动剔除在新集数上零匹配的维度）；提供无私有 Tracker 的标准 BEP-9 磁力链接（`Release.magnetUri`）复制与一键入队下载；并将点击**加载更多**累积的多页列表（单番单来源最多 **1,000 条 / 512 KiB**）持久化至番剧缓存，在退出重进与首页刷新时无损合并保留。
- **通用分集目录对应（`AnimeEpisodeService`）**：完整保留面向公开分集目录的 `AnimeEpisodeCatalog` / `AnimeEpisodeMapping` 解析器与 `AnimeEpisodeLinksPage`（清空或替换 `watchUrl` 时自动清除旧目录映射，同时完整保留独立的 `resource:<key>` 资源绑定）。

## 自定义播放器控件与字幕

原生播放（`AnimePlayerPage`、`MediaKitAnimePlayer`、`AnimePlayerControls`）在各支持平台的 `media_kit` 视频画布之上绘制统一的应用自有控件（网页链接回退至内嵌 WebView 或外部浏览器；Windows ARM64 本地视频调用系统默认媒体播放器打开，见 [`../platform-notes.md`](../platform-notes.md)）：

| 输入操作 | 行为 |
|---|---|
| 单击 | 显示或隐藏控件（播放中 3 秒自动隐藏，暂停时常驻） |
| 双击 | 播放或暂停 |
| 水平滑动 | 实时预览跳转目标（`12:34 / 23:40 (+15s)`），松手执行单次跳转（滑过全宽至多 ±90 秒） |
| 长按不放 | 按住期间临时提速一档（`当前倍速 + 1.0x`，上限 `3.0x`），松手恢复原倍速 |
| `−5 秒` / `+5 秒` 与进度条 | 前后跳转 5 秒或拖动松手定位（获知媒体总时长后启用） |
| 播放速度菜单 | `0.25x`、`0.5x`、`1.0x`、`1.5x`、`2.0x`、`3.0x`（在当次会话切换剧集时保持不变） |
| 字幕菜单 | 切换 MKV/MP4 内嵌字幕轨，或自动加载同目录 `.ass` / `.ssa` / `.srt` / `.vtt` 外挂字幕 |
| 全屏与桌面快捷键 | 移动端沉浸横屏／桌面原生全屏；`Space` 播放暂停、`←` / `→` ±5 秒、`F` 全屏、`Esc` 退出全屏 |

单集播放结束后从不自动连播下一集。

## 播放进度

内置原生播放器将每集停止位置记入第三个同步与备份模块 `playback_progress.json`（见 [`../data-formats.md`](../data-formats.md) 与 [`../sync.md`](../sync.md#播放进度文件)），同时对本地／SMB 媒体库条目在 `<LibraryRoot>/.myanime_index.db` 中镜像写入随库续播元数据（[`downloads.md`](downloads.md)）：

- **低于 5%**：不写入且不覆盖既有续播点（在初始续播定位完成前自动屏蔽开头 `0:00`–`0:05` 的帧上报）。
- **5% 至 95% 之间**：播放期间约每 5 秒、暂停时及退出播放器时保存一次（本地／SMB 视频统一使用无路径 `local://` 逻辑键，绝不泄露本机目录路径、SAF URI 或流令牌）。
- 读取文件或切换目录前，`PlaybackProgressStore.flushPendingWrites()` 可等待已排队的续播进度写入完成。
- **超过 95%**：删除续播记录，并将带编号的正片剧集在 `anime_data.json` 中标为**已看**（写入新 UTC `modifiedAt`，同次会话仅触发一次）。
- **可靠续播定位**：向 `Media.start` 传入起始偏移，等待 `open()` 完成且获知总时长后执行带冷却保护的有界 `seek()` 校验重试（最多 5 次 / 12 秒；用户手动拖动进度条或点击**从头播放**时立即取消），并按最新 `updatedAt` 自动合并 `playback_progress.json` 与随库 `.myanime_index.db` 的续播进度。
