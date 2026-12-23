# 分享与文件导入

`lib/shared/services/share_service.dart` 与 `file_open_service.dart` 负责向外分享导出（PNG 分享图片卡、`.myanimeitem` 数据文件与 TXT 标题清单）以及向内打开导入 `.myanimeitem` 文件。JSON 数据结构见 [`../data-formats.md`](../data-formats.md)，导入重复冲突处理见 [`duplicate-detection.md`](duplicate-detection.md)。

## 向外分享与导出（`share_service.dart`）

- **单部番剧图片卡**：使用由品牌种子色生成的固定浅色配色绘制封面、多语言标题、季标签／类型／放送时间、播出进度、备注、可选 `infoUrl` / `watchUrl` 二维码、应用徽标与水印，确保跨设备视觉一致；`localArchive` 与 `seriesLink` 绝不绘制。
- **排行榜与统计总览 PNG 长图导出**：
  - *排行长图*：绘制当前筛选条件、排序规则、封面缩略图与评分（仅限图片导出；超过 50 行时提示耗时并允许截取前 N 名）。
  - *统计总览长图*：顶部绘制已追／已完成／已弃番水平条形图，下方列出所选观看状态的番剧行（生成前可勾选要包含的状态，支持超过 50 行时按首播日期最新／最早限制行数，并展示封面加载进度框）。
  - *超大长图自动分页*：当单张像素高度将超过平台 GPU 纹理上限（`_maxImageDimension = 16000`）时，自动拆分为多张 PNG 页面，每页重复表头并在末页落水印（Android 调用 `ACTION_SEND_MULTIPLE`，iOS 调用 `Share.shareXFiles`，桌面端弹出带**全部保存**的可滚动多页预览框）。
- **统计 `.myanimeitem` v2 与 TXT 导出**：可将统计页当前可见列表导出为剥离个人观看数据的 `.myanimeitem` v2 多番合集，或按字典序每行一个主显示名的纯文本 TXT 名单。
- **各平台分发通道**：Android 通过 `com.yuanzhe.my_anime/share` 配合 `FLAG_ACTIVITY_NEW_TASK` 在独立任务栈拉起目标应用；iOS 调用系统分享面板；桌面端展示内置预览框供复制或保存文件。

## `.myanimeitem` 导出与安全导入（`file_open_service.dart`）

- **导出剥离个人数据（`stripPersonalData`）**：自动剥离 `episodeStatuses`、`episodeWeekOffsets`、`localArchive`（个人存储路径）与 `seriesLink`（仅在原片库有意义的分组 UUID），保留 `externalMeta`、用户 `categories`（含 `[]`）及公开分集对应配置（绝不含会话 Cookie 或媒体令牌）。辅助同步文件（`recommendations.json`、`playback_progress.json`、`profile.json`、`media_sources.json`；见 [`categories-and-recommendations.md`](categories-and-recommendations.md#垃圾箱)）绝不进入 `.myanimeitem` 文件。
- **安全导入（`importedCopy`）**：
  - 始终为导入条目生成全新 UUID 与时间戳，绝不原地覆盖已有记录；即使手动构造的文件携带 `seriesLink` 也会在导入时强制丢弃，使其自然融入本机自动系列归组。
  - 严格校验 `coverImageExt`（`\.[A-Za-z0-9]{1,5}`，不合法回退为 `.jpg`）与 `images/<纯文件名>` 相对路径，杜绝越界读写，并自动清理用户跳过条目的临时封面。
  - 导入 v2 多番合集（`showImportBundleFlow`）时复用 [`duplicate-detection.md`](duplicate-detection.md) 的传递性重复检测，逐项提供**保留本地**、**使用导入**或**合并**选项。
- **系统文件关联**：已在 Windows（`installer.iss`）、macOS／iOS（UTI `com.yuanzhe.my-anime.myanimeitem`）与 Android（`AndroidManifest.xml` Intent Filter；见 [`../platform-notes.md`](../platform-notes.md)）完成 `.myanimeitem` 双击／打开方式注册。
