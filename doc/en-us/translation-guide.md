# English → Simplified Chinese Translation Guide

This guide governs how `doc/zh-cn/` is produced and kept in sync with `doc/en-us/` across
MyAnime, MyDay, MyDevice, and MyApps-DATA. Sections 1-4 and 6 are copied byte-identically into
every repo's `doc/en-us/translation-guide.md`; Section 5's glossary is split into a shared core
that is identical everywhere plus a per-repo section for terms only that repo uses (and, once the
Chinese tree exists, `doc/zh-cn/translation-guide.md` holds the Chinese rendering of this same
guide). Read this before writing or updating any Chinese documentation page.

## 1. Scope and workflow

- `doc/en-us/` is authoritative. `doc/zh-cn/` is a translation of it, never an independent source.
- English content is authored first, directly from the actual source code and `AGENTS.md`.
  Chinese content is then produced from the finished English page using this guide and the
  glossary in Section 5.
- Any future change to a function, data format, sync rule, or feature must update the English
  page and the Chinese page in the same commit. Do not let the two trees drift.
- New terminology encountered while translating goes into Section 5. Put it in **Section 5.1** and
  copy it to all four repos only if the term is genuinely cross-cutting (sync, backup, storage,
  documentation, Flutter and Dart vocabulary). If it names something only one app has, put it in
  that repo's **Section 5.2** and leave the other repos alone — a term nobody in MyDevice can
  encounter does not belong in MyDevice's glossary.

## 2. Structural parity rules

`doc/zh-cn/<path>` must mirror `doc/en-us/<path>` exactly:

- The same set of files exists in both trees — no file present in one language and missing in
  the other.
- The same heading hierarchy and count (`#`, `##`, `###`, ...).
- The same number of tables and table rows, in the same order.
- The same number of fenced code blocks, with **identical code inside** (code is data, not prose).
- The same internal links and anchors, pointing at the translated equivalents.

A verification pass compares heading counts, table-row counts, and code-fence counts between the
two trees file-by-file; both must match exactly.

## 3. What is never translated

- Identifiers: class/function/variable/field names, file paths, directory names.
- CLI commands and their flags/output.
- Configuration keys (e.g. `storage_config.json` keys, `webdav_config.json` keys).
- URLs and the masked placeholder `<local_gitea_address>`.
- Product, framework, and protocol names: WebDAV, Riverpod, go_router, Flutter, Dart, Gitea,
  GitHub, MSIX, Inno Setup, AGP, Gradle, Jikan, AniList.
- The `Tier A` / `Tier B` labels (where used in sibling repositories) and primary declaration names in `functions/INDEX.md`.
- Anything inside a fenced code block, including comments written as part of example code,
  unless the comment is prose explaining the example outside the executable line — in which case
  translate the explanatory comment text but never the code tokens themselves.

## 4. Style rules

- Use a neutral, declarative technical tone. Do not use the formal pronoun 您; use 你 only if a
  second-person address is unavoidable, otherwise prefer impersonal phrasing.
- Use full-width Chinese punctuation in prose (，。：；「」) but keep all Markdown syntax
  characters (`#`, `` ` ``, `|`, `-`, `*`, `[]()`) in their normal ASCII form so Markdown still
  parses.
- Insert a single space between CJK characters and adjacent Latin letters or digits
  (e.g. "支持 WebDAV 同步", "保留 60 秒").
- Keep sentences short; prefer splitting a long English sentence into two Chinese sentences over
  producing one dense run-on sentence.
- Numbers, version numbers, file names, and code identifiers stay exactly as written in English.

## 5. Terminology glossary

Section 5.1 is the shared core and must stay identical in all four repos. Section 5.2 lists terms
specific to this repo's own domain and deliberately differs per repo. Before adding a term, decide
which one it belongs in — see the rule in Section 1.

### 5.1 Shared core (identical in all four repos)

| English | 中文 | Notes |
|---|---|---|
| sync / synchronization | 同步 | |
| three-way merge | 三方合并 | base/local/remote 三方 |
| base snapshot | 基线快照 | the `.sync_base` copy used for merge comparison |
| conflict / conflict resolution | 冲突 / 冲突解决 | |
| auto-resolve | 自动解决 | |
| backup / restore | 备份 / 恢复 | |
| replica | 副本 | |
| incremental backup | 增量备份 | |
| recovery point | 恢复点 | |
| checkpoint | 检查点 | |
| snapshot | 快照 | |
| blob | blob | 不译；指内容寻址的二进制附件对象 |
| retention (policy) | 保留策略 | |
| WebDAV | WebDAV | 不译 |
| lock / lock file | 锁 / 锁文件 | |
| heartbeat | 心跳 | periodic lock-refresh signal |
| stale lock | 过期锁 | |
| interrupted upload | 中断的上传 | |
| provider | provider | Riverpod 术语，不译 |
| route / router | 路由 / 路由器 | |
| deep link | 深层链接 | |
| flavor (build flavor) | 构建风味 | Flutter build flavor 概念，不译作"口味"以外的怪异译法时保留英文首次标注 |
| barrel file | 桶文件（barrel file） | 首次出现附英文原词 |
| unknown-key preservation | 未知键保留 | 向前兼容的数据保留机制 |
| duplicate detection | 重复检测 | |
| declaration | 声明 | function/method/constructor/getter/setter 统称 |
| getter / setter | getter / setter | 不译 |
| widget | 组件（widget） | 首次出现附英文原词 |
| side effects | 副作用 | |
| remote (git) | 远程仓库 | |
| submodule | 子模块 | git submodule |
| facade | 门面（facade） | 设计模式术语，首次出现附英文原词 |
| atomic write | 原子写入 | tmp-then-rename pattern |
| storage hub | 存储中枢 | per-app central storage class |
| function index | 函数索引 | |
| algorithm documentation | 算法文档 | |
| usage / example documentation | 用法 / 示例文档 | |
| Tier A / Tier B | Tier A / Tier B | 文档覆盖分级标签，不译 |
| build method | build 方法 | Flutter widget 的 build() |
| l10n / localization | 本地化（l10n） | |
| ARB file | ARB 文件 | Application Resource Bundle |
| ZIP export / import | ZIP 导出 / 导入 | |
| path traversal | 路径穿越 | 安全术语，指目录遍历攻击 |
| allowlist | 允许列表 | |
| garbage collection (GC) | 垃圾回收（GC） | 指备份 blob 的引用计数回收 |
| debounce | 防抖 | |
| wake lock | 唤醒锁 | screen wake lock, `wakelock_plus` |
| adaptive layout | 自适应布局 | |
| window size class | 窗口尺寸类别 | Material 的 compact/medium/expanded 分级 |
| breakpoint | 断点 | 布局阈值 |
| viewport | 视口 | |
| logical pixel (dp) | 逻辑像素（dp） | 与密度无关的布局单位 |
| aspect ratio | 宽高比 | width / height |
| foldable | 折叠屏设备 | |
| cover screen | 外屏 | 折叠状态下的外部屏幕 |
| split layout | 分栏布局 | |
| pane | 窗格（pane） | 首次出现附英文原词 |
| two-pane | 双栏 | 左右两个窗格的布局 |
| navigation rail | 导航栏（NavigationRail） | Material 侧边导航；不译作「轨道」 |
| bottom navigation bar | 底部导航栏 | |
| content width | 内容宽度 | 扣除导航栏后页面内容实际获得的宽度 |
| column capacity | 列容量 | 给定最小列宽时一行能容纳的列数 |
| interface style | 界面风格 | 设置 › 通用里的选项，取值 Material 3 与 Expressive（默认）；Expressive 含悬浮导航栏。zh-TW 用「介面風格」，ja 用「インターフェーススタイル」 |
| Expressive | Expressive | 界面风格之一（默认）：在主题层面近似 Material 3 Expressive（更圆的形状、更粗的标题、悬浮导航栏）；所有语言都不翻译，与「Material 3」并列 |
| floating navigation bar | 悬浮导航栏 | 窄窗口底栏的悬浮样式：紧凑的胶囊、宽度随内容，选中项显示图标和文字、其余项只显示图标，页面内容可显示在其后方；属于 Expressive 界面风格，Material 3 使用经典通栏。zh-TW 用「懸浮導覽列」，ja 用「フローティングナビゲーションバー」 |
| profile | 个人资料 | 名称加头像，保存在 `profile.json` 并同步；设置页顶部条目与编辑对话框都叫「个人资料」。zh-TW 用「個人資料」，ja 用「プロフィール」 |
| avatar | 头像 | 个人资料里的图片，裁剪为 512 px 的正方形 JPEG，显示在圆形内。zh-TW 用「頭像」，ja 用「アバター」 |
| display name | 名称 | 个人资料里的名字，界面标签写作「名称」，勿写成「昵称」或「用户名」。zh-TW 用「名稱」，ja 用「名前」 |
| dynamic color | 动态取色 | 仅 Android 12 及以上：界面颜色取自壁纸（Material You）；其他平台使用种子色 |
| seed color | 种子色 | `AppTheme.seedColor`，生成整套 Material 3 配色的品牌色；每个 App 各不相同 |

| privacy notice | 隐私提醒 | Notice before enabling data transfer / 启用数据传输前的提醒 |
| acknowledgement | 确认记录 | Device-local consent / 设备本地确认 |
| secure endpoint | 安全端点 | HTTPS or permitted private destination / HTTPS 或允许的私有目标 |
| trusted host | 受信任主机 | Explicit user override / 用户明确放行 |
| sync paused | 同步已暂停 | Waiting for acknowledgement / 等待确认 |
| tombstone | 墓碑 | Explicit deletion record / 明确删除记录 |
| secret namespace | 密钥命名空间 | Owned id prefix / 所属 ID 前缀 |

### 5.2 MyAnime-specific terms

Not copied to the other repos — no other app has these.

| English | 中文 | Notes |
|---|---|---|
| tray (system tray) | 系统托盘 | |
| local API server | 本地 API 服务器 | |
| trend chart | 趋势图 | |
| metric | 指标 | a selectable series on a trend chart |
| quarter / cour | 季度 / 一季（cour） | 动画播出档期语境下保留英文 cour |
| episode | 集 | |
| episode mapping | 集数对应 | 外部剧集页面或发布资源与本地各集的对应关系 |
| episode directory | 分集目录 | 从外部合集解析的分集页面列表 |
| season scope | 本季范围 | 已确认属于当前季的标题分组及编号范围 |
| website player | 网页播放器 | 应用内嵌 WebView 网页回退播放器 |
| native playback | 原生播放 | 使用应用内 `media_kit` 播放器直接播放视频与字幕 |
| episode resource | 剧集资源 | `MyApps-Resources` 资源适配器（如 Anime Garden）检索到的分集发布元数据 |
| resource binding | 资源绑定 | 番剧与资源提供方条目确认关联的绑定标识与集数偏移（`resource:<key>`） |
| unified matching (`AnimeMatchPage`) | 统一匹配 | 全屏跨源候选合并、差异字段点选、封面画廊与资源绑定一体化流程 |
| private staging | 私有暂存区 | 下载完成校验与目录整理前隔离存放半成品的本机目录 |
| media library | 媒体库 | 挂载至 `MediaLibraryHub` 的本地目录、Android SAF 目录树或 SMB/NAS 共享 |
| portable library index (`.myanime_index.db`) | 随库索引数据库 | 存放在媒体库根目录的单文件 SQLite 数据库，供跨设备免扫描识别与便携续播 |
| sidecar subtitle | 外挂字幕 | 与视频同目录配对的 `.ass` / `.ssa` / `.srt` / `.vtt` 字幕文件 |
| library transfer | 库间传输 | 在已挂载媒体库之间（如本机与 SMB 之间）串行执行的后台复制或校验后移动任务 |
| app-private `aria2c` | 应用私有 `aria2c` | 桌面端经 SHA-256 校验安装至应用支持目录内、不改动系统环境的独立 `aria2c` 可执行文件 |
| air date / air time | 播出日期 / 播出时间 | |
| JST (Japan Standard Time) | 日本标准时间（JST） | 番组播出时间基准时区 |
| local archive | 本地存档 | 是否下载并保管了本地资源的记录；zh-TW 用「本機存檔」，ja 用「ローカル保存」 |
| archive source | 片源 | BD/DVD/WEB/TV 等来源介质；BD、DVD、WEB、TV 本身不翻译 |
| resolution | 分辨率 | zh-TW 用「解析度」；2160p/1080p/720p/480p 本身不翻译 |
| archive copies | 存档份数 | 保存了几份拷贝 |
| repository / location | 资料仓库代码或位置 | 存放本地资源的仓库代码或物理位置，自由文本 |
| external metadata / database info | 外部元数据 / 资料库信息 | 从外部番剧资料库拉取的公开信息；zh-TW 用「資料庫資訊」，ja 用「データベース情報」 |
| external rating | 外部评分 | 外部资料库的评分，与用户自己的「评分」严格区分，绝不混写 |
| alternate title / synonym | 别名 | 各语言的其他标题；zh-TW 用「別名」，ja 用「別名」 |
| romaji title | 罗马音标题 | `titleRomaji`；罗马音本身不翻译 |
| studio | 制作公司 | zh-TW 用「製作公司」，ja 用「制作会社」 |
| genre | 类型标签 | 作品的题材标签，不要译成「流派」 |
| broadcast schedule | 放送排期 | 来自数据源的实际放送时段表 |
| two-round / cross-language search | 两阶段跨语言检索 | 先按源定向、再用命中标题补搜零结果来源 |
| backfill | 补搜 | 第二轮针对零结果来源的补充查询 |
| relevance | 相关度 | 结果与查询的模糊匹配得分，用作默认排序 |
| refresh (metadata) | 刷新（资料库信息） | 按已保存的来源 URL 回源重新抓取；zh-TW 用「重新整理」 |
| background update | 后台更新 | 应用打开时自动进行的资料刷新与探索；zh-TW 用「背景更新」，ja 用「バックグラウンド更新」 |
| split (layout) | 分栏 | 布局拆成左右两栏或多列；不要译成「分割」 |
| column count | 列数 | 列表的多列列数；zh-TW 用「欄數」 |
| navigation rail | 侧边导航栏 | 宽屏下取代底部导航栏的竖向导航；zh-TW 用「側邊導覽列」 |
| navigation bar | 底部导航栏 | 窄屏下的横向导航；与侧边导航栏成对出现，勿混用 |
| list-detail | 列表-详情 | 左边一级列表、右边二级页面的布局；勿译成「主从」 |
| detail pane | 详情栏 | 列表-详情布局的右栏；「栏」用于左右分栏，「列」用于多列列表 |
| window size class | 窗口尺寸等级 | Material 的 compact/medium/expanded 断点分级 |
| foldable | 折叠屏 | zh-TW 用「摺疊螢幕」，ja 用「折りたたみ」 |
| aspect ratio | 宽高比 | 拆分判据中的宽除以高 |
| series | 系列 | 一部作品的各季、剧场版与 OVA 组成的有序分组 |
| curated series | 手动关联的系列 | 用户操作创建、共享同一 `seriesId` 的系列；成员完全按用户所设 |
| derived series | 自动归入的系列 | 应用根据标题或关联关系算出的系列，不写入任何数据；界面文案为「自动归入」 |
| series grouping (`SeriesIndex`) | 系列分组 | 在内存中计算全部系列的结构；勿译成「系列索引」 |
| standalone | 独立（不归入系列） | 用户把记录移出所有系列（`standalone: true`）；它不加入任何系列，也不吸引其他记录 |
| next season | 下一季 | 「添加下一季」操作，预填标题与递增后的季标签 |
| materialise (a series) | 固化（系列） | 首次手动整理时给自动归入的系列的每个成员写入同一 `seriesId` |
| relation (database) / related work | 关联关系 / 关联作品 | `externalMeta.relations`：资料库列出的前作、续作等；与用户的「手动关联」（series link）不同，勿混写 |
| spin-off | 衍生作品 | `spinOff`；共享世界观但不同系列，只作建议 |
| alternative version | 不同版本 | `alternative`；只作建议 |
| missing sequel | 缺失续作 | 资料库列出、但片库中没有的续作；界面文案为「下一部：<标题>（<来源>）」 |
| canonical (database) key | 规范键 | `anilist:<id>` / `mal:<id>` / `bgm:<id>`，用于把关联目标与记录的页面匹配 |
| on-device AI | 端侧 AI | 在本设备上运行的模型；与 MyNihongo 一致。勿译成「本地 AI」或「设备端 AI」 |
| Apple Intelligence / AICore / Foundation Models | Apple Intelligence / AICore / Foundation Models | 平台与框架名，不翻译 |
| category | 分类 | 本应用自己的分类表（`animeCategories`）中的一项；与资料库的「类型标签」（genre）不同，勿混用 |
| automatic categories | 自动分类 | 由类型标签映射、必要时由端侧 AI 补全得出的分类；用户自己选的分类始终优先 |
| recommendation | 推荐 | 从用户自己的片库中挑出接下来看什么；界面标题为「接下来看什么」。模型只按编号挑选，从不自己说出作品名 |
| reason chip | 推荐理由标签 | 推荐卡片上说明理由的小标签，如「《…》的下一部」 |
| watch URL | 观看链接 | zh-TW 用「觀看連結」，ja 用「視聴URL」 |
| folded form / fold | 归一化形式 / 归一化 | 只用于匹配、不用于显示的标题形式：半角、小写、去标点、转简体 |
| update proposal | 更新建议 | 已下载但等待用户确认的核心字段改动，绝不自动应用 |
| discovery | 探索 | 为资料不全的记录发起的全源搜索，区别于「刷新」 |
| confidence threshold | 置信度阈值 | 决定一条搜索结果是否值得提议的相关度下限 |
| needs manual selection | 需要手动选择 | 匹配不够可靠、被排除在批量更新之外的条目 |
| backoff | 退避 | 连续失败后逐级拉长的重试间隔 |
| cover prefetch | 封面预下载 | 提前下载候选封面到本地缓存，默认关闭 |
| Not interested | 不感兴趣 | 把一条推荐移入垃圾箱，可同步并可恢复 |
| recommendation trash | 推荐垃圾箱 | 放「不感兴趣」和刷新时略过的推荐，可同步、可恢复；分全局垃圾箱与每部作品自己的垃圾箱。zh-TW 用「垃圾桶」，ja 用「ゴミ箱」 |
| restore (from the trash) | 恢复 | 从垃圾箱中移出，使其可以再次被推荐；zh-TW 用「還原」，ja 用「戻す」 |
| refresh (recommendations) | 换一批 | 把当前显示的一批移入垃圾箱，再显示下一批；与资料库信息的「刷新」不同，勿混用 |
| related recommendations | 相关推荐 | 详情页上与该作品相似的片库内作品，持久保存直到刷新；ja 用「関連作品」 |
| pin (a recommendation) | 钉选 | 让一张推荐卡片在「换一批」时保留并排在最前；取消为「取消钉选」。zh-TW 用「釘選」，ja 用「ピン留め」。勿译成「置顶」或「收藏」 |
| sequel info | 续作资料 | 缺失续作卡片上从资料库取得的简介与封面缩略图，同步保存，移入垃圾箱时删除 |
| thumbnail | 缩略图 | 缩小后的封面，内嵌在 `recommendations.json` 中；zh-TW 用「縮圖」，ja 用「サムネイル」 |
| info line / Watch row (detail page) | 信息行 / 观看行 | 详情页标题下方纯文字的季标签·长度·星期·时间行，以及下方的观看按钮行 |
| series view (Manage) | 按系列查看 | 管理页的另一种布局：每个系列一行、可展开成员；与「按季度查看」相对 |
| season label | 季标签 | `Anime.season` 的自由文本，如 `Season 2`、`第二季`；勿写成「季度标签」，「季度」专指播出档期（quarter） |
| default season label | 默认季标签 | `Season 1` 或空；仅默认季标签会按标题中的显式季数自动改写为 `Season N` |
| split-cour marker | 分割放送标记 | 标题中的 `Part 2`、`Cour 2`、`第2クール`；表示同一季的后半部分，不是新的一季 |
| partial results | 部分结果 | 检索仍在进行时已经到达并即时显示的结果 |
| playback progress | 播放进度 | 应用内播放器记住的每集停止位置，保存在 `playback_progress.json` 并同步；勿与观看集数混用。zh-TW 用「播放進度」，ja 用「再生位置」 |
| resume (playback) | 续播 | 从上次停止的位置继续播放；界面写作「续播 12:34」。zh-TW 用「續播」，ja 用「〜から再開」 |
| playback speed | 播放速度 | 倍速菜单的标题；数值写作 `1.5x`，不翻译 |
| full screen | 全屏 | zh-TW 用「全螢幕」，ja 用「全画面」 |
| seek bar | 进度条 | 播放器底部可拖动的时间条；zh-TW 用「進度列」，ja 用「シークバー」 |
| navigation position | 导航栏位置 | 设置 › 通用里的选项（`navPlacement`）：全部底部（默认）、宽屏侧边、全部侧边；两种界面风格通用。zh-TW 用「導覽列位置」，ja 用「ナビゲーションの位置」 |
| compact floating bar | 紧凑悬浮栏 | Expressive 风格的底栏：宽度随项目自适应、悬浮在页面之上的胶囊，选中项显示图标与标签。zh-TW 用「精簡懸浮列」，ja 用「コンパクトなフローティングバー」 |
| avatar editor | 头像编辑器 | 选择头像后打开的全屏取景界面：拖动、缩放、旋转，圆形遮罩内的内容即最终头像。zh-TW 用「頭像編輯器」，ja 用「アバターエディター」 |
| home-screen widget | 桌面小组件 | Android/iOS 主屏上的「待看」小组件；与 Flutter 的 widget（组件）区分。zh-TW 用「桌面小工具」，ja 用「ホーム画面ウィジェット」 |
| to watch (widget count) | 待看 | 小组件里已播出但未看的集数 |
| widget text size | 小组件字号 | 设置里调整桌面小组件文字大小的滑块；zh-TW 用「小工具字級」 |
| envelope (widget) | 外层封装 | MyApps-Widget 存储的小组件数据外壳；其中的 `payload` 不译 |

## 6. Review checklist (run before committing a Chinese page)

- [ ] `dart run tool/check_docs.dart` passes (verifying file parity, heading hierarchy, table row counts, byte-identical fenced code blocks, remote-host masking, and all relative Markdown links and heading anchors).
- [ ] Every glossary term used matches Section 5 exactly; any new cross-cutting term was added to
      Section 5.1 in all four repos, and any app-specific term was added only to this repo's
      Section 5.2.
- [ ] No real Gitea host appears; `<local_gitea_address>` is used wherever the host would be.
- [ ] Internal links resolve to the Chinese-tree equivalents, not back to `doc/en-us/`.
