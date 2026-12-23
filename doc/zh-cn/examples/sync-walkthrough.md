# 实例推演：WebDAV 同步

本推演使用具体 JSON 逐步跟踪 [`../sync.md`](../sync.md) 的 10 步同步流程与 [`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md) 的 `mergeAnimeData()` 引擎。设 **设备 A**（手机）与 **设备 B**（桌面电脑）此前已完成过同步，共享同一份 `.sync_base/anime_data.json` 基线快照。

## 场景 1：单侧编辑 -> 自动合并

### 基线快照（双端一致）

```json
{
  "animes": [
    {
      "id": "a1b2c3",
      "title": "Sample Anime",
      "startEpisode": 1,
      "endEpisode": 12,
      "episodeStatuses": { "1": "watched", "2": "watched" },
      "modifiedAt": "2026-07-20T09:00:00.000Z"
    }
  ]
}
```

### 设备 A 将第 3 集标为已看

```json
{
  "id": "a1b2c3",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched" },
  "modifiedAt": "2026-07-22T03:15:00.000Z"
}
```

设备 B 未改动过 `a1b2c3`，其本地与远端副本仍与基线完全相同。

### 设备 A 执行同步

1. **获取 `.lock` 锁**：向 WebDAV 服务器写入设备 A 的 `clientId`、本次上传 `token`、UTC 时间戳与 60 秒 TTL。
2. **下载远端 `anime_data.json`**（HTTP 200，`modifiedAt` 仍为 `2026-07-20T09:00:00.000Z`）。
3. **加载本地 `anime_data.json` 与 `.sync_base/anime_data.json`**。
4. **逐记录比对变更**：对于 `a1b2c3`，`localChanged = true`（`2026-07-22` > `2026-07-20`），`remoteChanged = false`。
5. **单侧变更自动合并**：直接采用设备 A 的版本，根本不会进入双侧冲突分支（即便 `autoResolve: false` 也无需弹窗）。
6. **冲突检查**：无冲突。
7. **重读本地文件**：网络传输期间无新增本地写入。
8. **在有效 `.lock` 保护下上传合并后的完整 JSON**。
9. *（无冲突，跳过。）*
10. **更新本地 `.sync_base/anime_data.json`** 为 `modifiedAt = 2026-07-22T03:15:00.000Z`，随后释放 `.lock`。

当设备 B 下次同步时，将看到 `localChanged = false`、`remoteChanged = true`，从而自动采纳第 3 集已看状态。

## 场景 2：双端做了不同修改 -> 手动解决冲突

以场景 1 完成后双端同步对齐的 `2026-07-22T03:15:00.000Z` 为新共同基线：

### 设备 A 在离线状态下修改了标题

```json
{
  "id": "a1b2c3",
  "title": "Sample Anime: Cour 2",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched" },
  "modifiedAt": "2026-07-22T05:00:00.000Z"
}
```

### 设备 B 将第 4 集标为已看并率先完成同步

```json
{
  "id": "a1b2c3",
  "title": "Sample Anime",
  "episodeStatuses": { "1": "watched", "2": "watched", "3": "watched", "4": "watched" },
  "modifiedAt": "2026-07-22T05:30:00.000Z"
}
```

设备 B 相对旧远端属于单侧变更，顺利上传，WebDAV 服务器此时保存着设备 B 的 `05:30` 版本。

### 设备 A 随后执行同步

1. **获取 `.lock` 锁**。
2. **下载远端 `anime_data.json`**（拿到设备 B 的 `05:30` 版本）。
3. **加载本地（`05:00`）与基线（`03:15`）快照**。
4. **逐记录比对变更**：`localChanged` 与 `remoteChanged` 均为 `true`。
5. *（非单侧变更。）*
6. **判定冲突**：`serialize(local) != serialize(remote)` 且 `autoResolve` 为 `false`，生成一条携带设备 A `localRecord` 与设备 B `remoteRecord` 的 `RecordConflict<Anime>`。
7. **重读本地文件**：网络 I/O 期间无并发改动。
8. *（存在未决冲突，跳过自动上传。）*
9. **交由用户手动裁决**：`WebDAVConfigPage` 弹出冲突对比框（若由后台自动同步触发，则在设置页记录待解决冲突提示）。用户决定保留设备 A 修改后的标题（`"Sample Anime: Cour 2"`），同时采纳设备 B 的第 4 集已看进度；`buildResolved` 会自动通过 `withPreservedUnknownJson` 合并两侧的未知 `extraJson` 字段。（若用户直接关闭对话框，则不上传任何内容，冲突保持待处理。）
10. **重新加锁并提交**：`finalizePendingSync` 重新获取新的 `.lock`（防止用户在阅读弹窗期间最初的 60 秒锁已过期），上传完整的已解决 `anime_data.json`，更新 `.sync_base/anime_data.json` 并释放 `.lock`。设备 B 下次同步时即会将合并后的标题作为单侧远端更新无感采纳。
