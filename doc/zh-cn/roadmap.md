# MyAnime v2 路线图

基线为 `1.9.10+96`（`aab867d`）。两个共享包（`packages/myapps_resources` 与 `packages/myapps_downloads`）均以独立纯 Dart 库起步，目前已随 `v2.1.5` 交付（`MyApps-Resources v1.1.1`、`MyApps-Downloads v1.2.1`）。实机与多设备联调检查项持续记录如下。

## 第一阶段 · MyApps-Resources · v2.0.0

- [x] P1.1 — 使用 Dart HTTP 接入[官方 API](https://animes.garden/openapi.json)。处理分页、超时、无效数据与有限次数的 429 退避。
- [x] P1.2 — 优先采用已确认绑定，随后按 Bangumi ID、多语言别名和季度日期匹配。歧义结果由用户确认。测试跨季同名番剧。
- [x] P1.3 — 在 MyApps-Resources 中映射资源，保留剧集 ID。测试 `[03v2]`、`S02E03`、已确认偏移、合集、缺集、小数集和特别篇。排除 PV/NCOP/NCED。仅按可靠且已规范化的 InfoHash 去重。
- [x] P1.4 — full 版使用 ResourcePicker，支持来源选择、字幕组/语言/画质筛选、按大小排序和打开资源页。偏好只影响排序。本阶段不依赖串流或下载功能。
- [ ] P1.5 — 完成 Windows、macOS、Android 与 iOS 的最终跨平台实机验证（单元/组件测试已覆盖旧数据、双设备绑定冲突、缓存容量限制与过期刷新、备份恢复及 store 隔离；真实多设备 WebDAV 同步与 Apple 硬件运行仍待验证）。

2026-12-13 实测样本 — `GET https://api.animes.garden/resources?page=1&pageSize=2` 返回 `status`、`resources`、`pagination` 和 `filter`。首条记录有 `subjectId`，缺少 `metadata`。使用 `subject=630160&page=2&pageSize=2` 返回两条 ID 匹配的记录，`pagination.complete=false`。实测末页返回 `complete=true`，服务端限流规则仍可能变化。

Android 16（Pixel 9a 模拟器）已验证自动查询、手动绑定、分集来源数量、字幕组筛选、偏好保存、集数修正和缓存写入。Windows 主机测试覆盖适配器切换、离线过期、同步冲突、备份恢复和 store 隔离。Apple 原生构建及真实多设备 WebDAV 仍待实机验证。

## 2.0.1–2.0.2 · 统一检索、匹配、观看与更新审阅

首页和详情页通过根路由共用 `openAnimeWatch`。full 版提供极简观看页（紧凑来源与有效 HTTP(S) 自定义链接标签、全宽等宽列集数网格并在超过 24 集时支持折叠/展开、折叠屏较窄左栏，以及通过 `ResourceAdapter.downloadTarget` 复制规范化磁力链接），并将番剧绑定、同源多选、自定义 `watchUrl` 清空（`AnimeEpisodeService.editWatchPage`）与交互式 `Get / Real` 集数对齐滑块（`EpisodeOffsetAligner`，支持根据上一季完结集数自动推算偏移）收拢至全屏统一的 `AnimeMatchPage`。`AnimeMatchPage` 通过 `MetadataClient.mergeResults` 将高置信度跨源同番合并为单条候选，并将逐项一致/差异挑选、封面画廊与自定义手填和多资源源绑定融合在同一双页签（折叠屏双栏）工作流中。在 `2.0.2` 中，`MetadataUpdateService` 与 `MetadataUpdatesPage` 直接接入了 `AnimeMatchPage` 第 2 步及后台 `externalMeta.relations` 补齐。连续编号与显式带季号（`SxxExx`）混合资源可同时准确归集。store 版屏蔽全部在线搜索与资源适配器，仅打开有效的自定义链接并跳过已停服的 `anime1.me` 及其子域名。

## 第二阶段 · MyApps-Downloads · v2.1.0–v2.1.3

- [x] 第二阶段前置磁力接口：`Release.magnetUri` 与 `ResourceAdapter.downloadTarget` 暴露规范化无私有 tracker 的 BEP-9 磁力链接（及未来 HTTP 媒体直链），不把敏感参数写入同步缓存。
- [x] 第二阶段前置播放器字幕接口：`AnimeMediaSource.externalSubtitles`、`AnimeSubtitleTrack`、`MediaKitAnimePlayer`、`AnimePlayerControls` 与 `AnimePlayerPage` 已就绪内嵌 MKV/MP4 字幕轨切换与 `.ass`/`.ssa`/`.srt`/`.vtt` 外挂字幕加载。
- [x] 核心 `MyApps-Downloads` 包（`packages/myapps_downloads`）：支持磁力 `followedBy` GID 追踪与重启恢复的 aria2 JSON-RPC 2.0 客户端、纯 Dart HTTP(S) 断点续传下载器、可配置 `年份/季度/番剧/集数` 目录整理模板（`QuarterFormat` × `EpisodeLayout`）、自动外挂字幕发现、手动复制文件自动配对整理（`matchLocalMediaFiles`）、含续播元数据的随库便携 SQLite 增量索引 DB（`.myanime_index.db`，自动迁移旧版 `.myanime_index.json`）、多媒体库中枢（`MediaLibraryHub`）、256 KB 流式进度回调、导出、一键 `clearCompletedTasks()` 与受管副本清理。
- [x] 平台集成与 `aria2c` 分发（`v2.1.0`–`v2.1.1`，Windows、macOS、Android `full` 构建；iOS 暂不支持，`store` 排除）：多媒体库支持（主本地目录 + 额外本地目录 + 多个 SMB/NAS 共享，非敏感配置经 `media_sources.json` 同步、密码仅存本机）、内置 16 KB 页对齐 Android `libaria2c.so`（`tool/build_android_aria2.sh`、`tool/check_full_has_aria2.sh`、`tool/check_store_no_aria2.sh`）并自动导出系统 CA 证书包、桌面 SHA-256 校验的应用私有 `DesktopAria2Installer` 及 `winget`/`brew` 指引、macOS 安全作用域书签与 NetFS SMB 挂载、Windows UNC SMB 与 ARM64 本地视频系统播放器回退、Android SAF（`ACTION_OPEN_DOCUMENT_TREE`，默认提示 `Movies/`）、Android `smbj` SMB2/SMB3 与回环 HTTP Range 流（`SafStreamServer` / `SmbStreamServer`）及 `DownloadForegroundService`，以及不含路径的 `local://` 同步进度键。
- [x] 可靠性与体验打磨（`v2.1.2`–`v2.1.3`）：由 `MediaLibraryHub` 单一接管媒体库索引以消除下载到 SMB 后产生幽灵「本地」条目、下载完成后向 SMB/媒体库传输时的实时字节/速率进度、不阻塞 UI 的后台跨库复制/移动及 `MediaLibraryPage` 折叠进度托盘、SMB/SAF 分享导出时的实时可取消缓存对话框、随库便携与云端同步合并的续播进度条及首帧 seek 校验、醒目季集主标题加小字原始文件名排版（`media_display_label.dart`）、中文/全角括号字幕组识别（`extractFansubTeam`，`MyApps-Resources v1.1.1`）、下载任务一键清除已完成（仅清列表不删文件）以及 `ResourcePicker` 切集智能保留来源筛选。

详见 [`features/downloads.md`](features/downloads.md)。真机验证项（Android 实机 SMB 上传/复制/分享/续播与界面排版微调、macOS 沙盒 `aria2c` 与安全作用域书签、Windows ARM64 实机播放及真实多设备 WebDAV 同步）在本 Windows 环境下仍待验证。
