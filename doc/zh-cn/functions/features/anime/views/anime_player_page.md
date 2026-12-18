# lib/features/anime/views/anime_player_page.dart

优先原生播放，以代次标识隔离异步结果，限定解析和启动时间，立即释放解码器，并单向回退网页。清理错误不会阻断回退。依赖注入支持确定性生命周期测试。网页失败时提供浏览器入口，不循环重试。

自 1.6.5 起，原生播放在视频之上绘制 [`anime_player_controls.dart`](anime_player_controls.md)，并通过 `PlaybackProgressService` 记录同步的续播位置：媒体每前进五秒、暂停时，以及在 `_release` 中释放解码器之前——这涵盖了离开、切换分集和回退到网页。超过 95% 时删除该条目，带编号的集会被标记为已看，每次会话一次。在 `open()` 完成且得知时长后，将 `PlaybackProgressService` 与可选 `resolveInitialResume`（便携 `.myanime_index.db` 媒体库进度）按最新 `updatedAt` 合并后应用一次：支持 `supportsNativeStart` 的解码器直接在 `open(..., start: ...)` 中传入续播偏移（避免在慢速/SMB 流上打断进行中的 `on_load` 定位）；若仍回到开头或早期 `seek()` 被丢弃，则执行非重叠、带冷却的有界重试（最多 5 次 / 12 秒），并在未落位前禁止用 `0:00`–`0:05` 覆盖已保存进度。用户手动拖动（`onUserSeek`）或点击提示条「从头播放」会立即取消待定重试。可选 `onProgressChanged` 同时在暂停、完成、切集与退出时通知调用方更新随库进度。从菜单选择的速度沿用到本次会话的下一集。网页播放器不记录任何内容，没有 `animeId` 时不写入 `playback_progress.json`。

## 声明

| 声明 | 层级 | 用途 |
|---|---|---|
| `AnimePlaylistEntry` | B | 把分集页面与其本地集数配对（1.6.5） |
| `AnimePlayerPage` | B | 创建原生优先播放页，支持注入可测试的平台依赖 |
| `createState` | B | 创建播放生命周期状态 |
| `initState` | B | 仅在完整版开始播放用户请求的分集 |
| `_trackKey` | B | 当前解码器所播放分集的进度键（1.6.5） |
| `_flush` | B | 记录所跟踪分集最后已知的位置（1.6.5） |
| `_release` | B | 先保存进度，再立即停止解码器并取消监听器与计时器 |
| `_start` | B | 尝试有界原生播放，忽略旧代次异步结果 |
| `_applyResume` | B | 在 `open()` 完成且得知时长后应用续播点（复用原生 `start` 或启动有界 `seek()` 重试），并展示「从头播放」提示条 |
| `_handleResumePosition` | B | 在续播未落位前抑制进度写回，若播放位置仍停留在开头附近则安排带冷却的重试跳转 |
| `_fallback` | B | 释放原生播放器后单向回退到同一集网页；对于 `local://` 本地离线媒体跳过 WebView 并提供 `onOpenExternal` 外部播放器入口。 |
| `dispose` | B | 路由退出时取消旧代次并释放资源 |
| `build` | B | 显示原生或网页播放器，以及选集和外部打开入口 |

## 契约

输入、结果及副作用参见[观看链接行为](../../../../features/watch-url-lookup.md)与源码结构化注释。网络解析支持注入客户端，映射为确定性计算。播放器对象和临时凭据不会被序列化。
