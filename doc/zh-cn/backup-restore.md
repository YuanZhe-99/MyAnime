# 备份、恢复、导出与导入

本地备份、ZIP 归档与 Markdown 导出由 `lib/shared/services/backup_service.dart` 与 `import_export_service.dart`（`myapps_data` 之上的门面）提供，恢复流程与 WebDAV 自动同步的安全联动由 `lib/features/settings/views/backup_page.dart` 编排。持久化文件范围见 [`data-formats.md`](data-formats.md)，完整场景推演见 [`examples/backup-restore-walkthrough.md`](examples/backup-restore-walkthrough.md)。

## 增量恢复点

增量备份失败时，可临时关闭「增量备份」并点「创建备份」，先保存一份全量备份。核对数据及引用图片后可重新开启增量备份。

启用 [WebDAV v2](sync.md) 后，全量备份和 ZIP 读取 SQLite 一致快照，增量备份直接读取修订历史。恢复前先保存保护点，所选记录和图片一起提交。恢复后先检查数据，再到 WebDAV 设置中批准发布，自动同步仍需单独开启。以下文件扫描与强制上传步骤仅适用于旧版同步。

页面顶部显示最近一次可用备份。时间线按本机日期分组。两种格式共存时可按全量或增量筛选。使用条目右侧的菜单恢复或删除备份。恢复确认显示所选时间并提醒自动同步会暂停。新建的恢复前保护点带有盾牌标记。

在备份页面开启**增量备份**后，新的手动和每日备份使用格式 3。首次保存注册模块和引用的图片，之后复用已有图片并记录变化。数据未变时复用最新恢复点。历史列表显示本次数据段与清单的大小。请完整保留 `backups/timeline-v3/` 文件夹。恢复点仅保存在本机，不进入 WebDAV 或 ZIP。

切换开关后仍可选择两种格式。打开恢复点时校验依赖，覆盖现有模块前先保护当前状态，替换后保持自动同步关闭。目前使用文件存储，创建恢复点时仍需读取每个模块。旧版应用只能恢复旧备份包。

## 备份格式 v2

每个 `backups/backup_*.json` 备份包保存当前存在的各注册数据模块 JSON 字符串，以及指向 `backups/blobs/<sha256><ext>` 内容寻址存储的 `_imageRefs` 映射表：

- **内容寻址去重**：内容相同的封面与头像按 SHA-256 哈希在磁盘上只存一份 blob，供所有引用它的备份包共享。
- **引用计数垃圾回收（GC）**：在创建备份、删除备份及执行过期清理后运行。仅当没有任何剩余备份包引用某 blob 时才将其物理删除；**一旦发现磁盘上存在任何无法解析的损坏备份包，GC 立即整体中止**（防止将损坏包误判为无引用而误删 blob）；同时跳过创建时间不足 **10 分钟宽限期**（`Duration(minutes: 10)`）的新 blob 以保护并发写入。
- **保留策略**：按天数配置（`[0, 3, 7, 14, 30, 60, 90]`，`0` 表示永久保留）。
- **兼容旧版 v1 备份包**：内联 base64 `_images` 的早期 v1 备份包仍可直接恢复（优先读取 `_imageRefs`，缺省时回退读取 `_images`）。
- **纳入备份的内容**：备份时刻存在的所有已注册数据模块——`anime_data.json`（含 `categories`、`externalMeta`、`localArchive`、`seriesLink`、`episodeMapping` 及 `resource:<key>` 扩展）、`recommendations.json`、`playback_progress.json`、`profile.json` 与 `media_sources.json`（不含密码的 SMB 配置）——以及 `images/`（封面与 `images/avatar_<uuid>.jpg`）。分模块恢复对话框仅列出该备份包内实际包含的模块，未勾选或旧备份包中不存在的模块保持本地现状不变。
- **排除在外的设备本地状态**：`storage_config.json`、`webdav_config.json`、`.sync_base/`、`metadata_updates.json`、`metadata_covers/`、`ai_insights.json`、`ai_insight_cards.json`、`anime_ai_secrets.json`、`ai_models/` 以及全部下载与媒体库状态（含 SMB 密码的 `downloads_config.json`、`downloads_state.json`、`library_transfers.json`、`aria2.session`、`index_cache/`、暂存目录、视频文件与 `<LibraryRoot>/.myanime_index.db`）均不进入备份，恢复备份也不会覆盖或清空它们。

## 原子写入与损坏备份包处理

- **原子写入**：备份包与恢复出的文件一律先写入带唯一文件名的临时文件再原子重命名（`tmp`-then-rename），杜绝中途崩溃或并发保存留下半截文件。
- **损坏备份包处理**：JSON 无法解析的备份包在历史列表中标记为 `corrupt` 并禁用**恢复**按钮。`runAutoBackupIfNeeded()` 带有重入保护，且在判断「今日自动备份是否已完成」时显式排除 `corrupt` 条目，确保下次触发（启动、回到前台或 15 分钟自动同步定时器）时自动补做当天备份。

## 恢复校验与安全机制

- **写前完整校验**：`restoreBackup()` 在改写磁盘上任何文件之前先完整校验所有勾选模块的 JSON 结构，并将图片相对路径严格净化为扁平的 `images/<文件名>`（拒绝 `../` 路径穿越与绝对路径）。

### 核心安全契约：恢复前后对 WebDAV 自动同步的处理

当 WebDAV 自动同步处于开启状态时，**恢复备份必须在写入第一个文件之前先在 `webdav_config.json` 中关闭 `autoSync`**（且不依赖页面 `mounted` 状态门控）。若保留自动同步直接写入较旧的备份快照，下一次后台同步会把备份之后新增的记录误判为「本地最新删除」，进而将删除传播到远端与其他设备。

`BackupService.restoreBackup()` 返回：

```dart
class RestoreResult {
  final bool ok;
  final bool wroteAnything;
  final int missingImages;
}
```

- **失败回退规则**：**仅当** `!result.ok && !result.wroteAnything`（证明本地数据分毫未动）时，调用方才自动重新开启 `autoSync`；一旦已有任何文件写入，即使中途报错也保持自动同步关闭，等待用户手动核实。
- **恢复成功后的联动流程（`backup_page.dart`）**：
  1. 通知所有已打开页面重载（`AutoSyncService.notifyLocalDataChangedNow()`）并重排提醒（`ReminderService.notifyDataChanged()`）。
  2. 若 `missingImages > 0`（例如只复制了备份 JSON 而未携带 `backups/blobs/`），向用户提示缺失图片数量。
  3. 若已配置 WebDAV，弹窗询问是否立即在 `.lock` 与唤醒锁保护下**强制上传**刚恢复的数据使其成为全端新基线；选择跳过则保持自动同步关闭，直至用户手动重新启用或强制上传。

## ZIP 导出／导入与 Markdown 导出

- **基于允许列表的 ZIP 导出／导入（`import_export_service.dart`）**：导出当前存在的全部注册模块 JSON 与 `images/`。导入执行严格的路径穿越防护：凡包含 `../` 或解析路径越出 `AnimeStorage.getAppDir()` 的 ZIP 归档一律整体拒绝，且仅提取允许列表内的注册模块文件名与扁平 `images/<文件名>`（防止恶意归档覆盖 `webdav_config.json` 或 `storage_config.json`）。归档中不含有的模块不会触动本地同名文件。
- **Markdown 导出**：按 `firstAirDate` 升序（无首播日期排在末尾）输出面向大语言模型（LLM）阅读的结构化追番清单，包含标题、类型、放送排期、集数范围、派生观看状态、已看／总集数、参考链接与个人备注。
