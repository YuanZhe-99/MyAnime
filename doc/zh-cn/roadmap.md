# MyAnime v2.0.0 路线图

基线为 `1.9.10+96`（`aab867d`）。两个共享包分别初始化为独立的 Dart 库。跨平台发布验证仍待完成。

## 第一阶段 · MyApps-Resources · v2.0.0

- [x] P1.1 — 使用 Dart HTTP 接入[官方 API](https://animes.garden/openapi.json)。处理分页、超时、无效数据与有限次数的 429 退避。
- [x] P1.2 — 优先采用已确认绑定，随后按 Bangumi ID、多语言别名和季度日期匹配。歧义结果由用户确认。测试跨季同名番剧。
- [x] P1.3 — 在 MyApps-Resources 中映射资源，保留剧集 ID。测试 `[03v2]`、`S02E03`、已确认偏移、合集、缺集、小数集和特别篇。排除 PV/NCOP/NCED。仅按可靠且已规范化的 InfoHash 去重。
- [x] P1.4 — full 版使用 ResourcePicker，支持来源选择、字幕组/语言/画质筛选、按大小排序和打开资源页。偏好只影响排序。本阶段不依赖串流或下载功能。
- [ ] P1.5 — 测试旧数据、双设备绑定冲突、缓存容量限制与过期刷新、备份和恢复。先评审数据格式，再在 `lib/app/data_modules.dart` 注册同步变更。验证 Windows、macOS、Android、iOS 的 store 版路由、深层链接和后台任务均无法查询资源。

2026-12-13 实测样本 — `GET https://api.animes.garden/resources?page=1&pageSize=2` 返回 `status`、`resources`、`pagination` 和 `filter`。首条记录有 `subjectId`，缺少 `metadata`。使用 `subject=630160&page=2&pageSize=2` 返回两条 ID 匹配的记录，`pagination.complete=false`。实测末页返回 `complete=true`，服务端限流规则仍可能变化。

Android 16（Pixel 9a 模拟器）已验证自动查询、手动绑定、分集来源数量、字幕组筛选、偏好保存、集数修正和缓存写入。Windows 主机测试覆盖适配器切换、离线过期、同步冲突、备份恢复和 store 隔离。Apple 原生构建及真实多设备 WebDAV 仍待验证。

## 2.0.1 · 统一检索、匹配、观看与第二阶段接口准备

首页和详情页通过根路由共用 `openAnimeWatch`。full 版提供极简观看页（紧凑来源与有效 HTTP(S) 自定义链接标签、全宽等宽列集数网格并在超过 24 集时支持折叠/展开、折叠屏较窄左栏，以及通过 `ResourceAdapter.downloadTarget` 复制规范化磁力链接），并将番剧绑定、同源多选、自定义 `watchUrl` 清空（`AnimeEpisodeService.editWatchPage`）与交互式 `Get / Real` 集数对齐滑块（`EpisodeOffsetAligner`，支持根据上一季完结集数自动推算偏移）收拢至全屏统一的 `AnimeMatchPage`。`AnimeMatchPage` 通过 `MetadataClient.mergeResults` 将高置信度跨源同番合并为单条候选，并将逐项一致/差异挑选、封面画廊与自定义手填和多资源源绑定融合在同一双页签（折叠屏双栏）工作流中。连续编号与显式带季号（`SxxExx`）混合资源可同时准确归集。store 版屏蔽全部在线搜索与资源适配器，仅打开有效的自定义链接并跳过已停服的 `anime1.me` 及其子域名。

## 第二阶段 · MyApps-Downloads · 后续版本

- [x] 第二阶段前置磁力接口：`Release.magnetUri` 与 `ResourceAdapter.downloadTarget` 暴露规范化无私有 tracker 的 BEP-9 磁力链接（及未来 HTTP 媒体直链），不把敏感参数写入同步缓存。
- [x] 第二阶段前置播放器字幕接口：`AnimeMediaSource.externalSubtitles`、`AnimeSubtitleTrack`、`MediaKitAnimePlayer`、`AnimePlayerControls` 与 `AnimePlayerPage` 已就绪内嵌 MKV/MP4 字幕轨切换与 `.ass`/`.ssa`/`.srt`/`.vtt` 外挂字幕加载。

测试 aria2 任务恢复、下载完成后的播放与自动发现外挂字幕、导出和受管副本清理。同步、备份和 ZIP 导出均排除任务、路径、会话和媒体。分别验证移动端生命周期与 Windows ARM64 播放。store 构建排除原生下载二进制文件。
