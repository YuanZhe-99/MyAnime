# 实例推演：备份、损坏与恢复

本推演通过具体目录与流程展示 [`../backup-restore.md`](../backup-restore.md) 中的 v2 内容寻址图片去重、损坏备份包 GC 保护，以及恢复备份时与 WebDAV 自动同步的安全联动机制。

## 1. 创建去重备份

用户开启每日自动备份并将保留天数设为 7 天，一周后数据目录包含：

```text
backups/backup_2026-07-16.json
backups/backup_2026-07-17.json
backups/backup_2026-07-18.json
backups/backup_2026-07-19.json
backups/backup_2026-07-20.json
backups/backup_2026-07-21.json
backups/backup_2026-07-22.json
backups/blobs/
  3f2a9c...e1.jpg   <- referenced by every bundle using this cover
  7b8d10...c4.png
```

每个备份包保存各模块 JSON 字符串及 SHA-256 blob 引用：

```json
{
  "anime_data.json": "{\"animes\": [ ... ]}",
  "_imageRefs": {
    "images/cover_a1b2c3.jpg": "3f2a9c...e1.jpg"
  }
}
```

未发生变化的封面与头像在 `backups/blobs/` 中只存一份实体文件，由全部七份每日备份包共同引用。

## 2. 遇到损坏的备份包

假设 `backup_2026-07-21.json` 因存储介质故障或外部误改而损坏：

- **界面防护**：备份历史列表将 `backup_2026-07-21.json` 标记为 **`corrupt`** 并禁用其**恢复**按钮。
- **当日自动补备**：`runAutoBackupIfNeeded()` 在判断当天是否已完成备份时显式跳过 `corrupt` 条目（`if (b.corrupt) return false;`），因此下一次触发（启动、回到前台或 15 分钟定时器）会立即补做一份完好的当日备份。
- **中止 blob 垃圾回收**：只要磁盘上存在任何无法解析的备份包，引用计数 blob GC 即刻整体中止，绝不会因无法读取损坏包的 `_imageRefs` 而误删仍被其引用的图片 blob。

## 3. 在开启 WebDAV 自动同步的情况下恢复旧备份

假设用户开着 WebDAV 自动同步，决定从 `backup_2026-07-18.json` 恢复一周前误删的记录：

1. 用户选中 `backup_2026-07-18.json`，勾选要恢复的数据模块并确认弹窗。
2. **落盘前先关闭自动同步**：在改写任何数据文件之前，`backup_page.dart` 先向 `webdav_config.json` 写入 `config.copyWith(autoSync: false)`（且不设 `mounted` 门控，即便页面随即销毁也确保自动同步已关闭）。
3. **先校验后原子恢复**：`BackupService.restoreBackup()` 先完整解析并校验所有勾选模块的 JSON。校验通过后原子写回 `anime_data.json` 并从 `backups/blobs/` 还原 `images/`，返回 `RestoreResult(ok: true, wroteAnything: true, missingImages: 0)`。
4. **保持自动同步暂停**：由于 `wroteAnything` 为 `true`，自动同步保持**关闭**——防止后台同步拿刚恢复的一周前快照与 `.sync_base/` 对比，将最近一周的新记录误判为删除并扩散到其他设备。
5. **刷新本机状态**：通知打开的页面重载（`AutoSyncService.notifyLocalDataChangedNow()`）并刷新提醒调度（`ReminderService.notifyDataChanged()`）。
6. **可选强制上传**：由于已配置 WebDAV，应用弹窗询问是否立即将恢复后的数据**强制上传**：
   - 选择**强制上传**：获取 `SyncWakeLock`，在远程 `.lock` 保护下执行 `WebDAVService.forceUpload(config)`，使恢复后的快照成为服务器与全端的新权威基线，并在 `finally` 中释放唤醒锁。
   - 选择**跳过**：远端保持原样，本地自动同步继续保持关闭，直至用户后续手动重新开启同步或执行强制上传。

### 对比：尚未写入任何文件即校验失败

若第 3 步发现备份包内的模块 JSON 损坏，在写入任何字节之前即中止并返回 `RestoreResult(ok: false, wroteAnything: false, missingImages: 0)`。由于 `wroteAnything == false` 证明本地数据完好无损，`backup_page.dart` 会安全地将 `autoSync` 恢复为 `true`。
