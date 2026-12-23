# 重复检测与合并

`lib/shared/services/duplicate_service.dart` 提供传递性重复检测与多记录合并逻辑，同时服务于**设置 › 数据 › 重复检查**（`DuplicateCheckPage`）与 `.myanimeitem` v2 多番合集导入冲突处理（[`share-and-import.md`](share-and-import.md)）。

## 分组算法

满足以下任一条件的两条番剧记录会被判定为重复项：

- `id` 相同。
- 非空的 `infoUrl` 或 `watchUrl` 相同。
- 归一化标题 + `season` 季标签 + `firstAirDate` 首播日期三者同时相同。

由于标题规则纳入了 `season` 季标签，同一作品的不同季（如 `Season 1` 与 `Season 2`）绝不会被误判为重复项；跨季归组由 [`series-linking.md`](series-linking.md) 负责。

分组通过并查集（union-find）**传递性**闭包生成：若 A 匹配 B 且 B 匹配 C，即使 A 与 C 未直接命中同一条规则，三者也会归入同一个 `DuplicateGroup`。

## 合并优先级规则

将一组重复记录合并至选定的**主记录（primary）**时：

- **标识与标量字段**：保留主记录的 `id` 与所有非空字段；主记录为空的字段按顺序从备选记录补齐。
- **单集观看状态**：逐集按 **`watched` > `skippedThisWeek` > `unwatched`** 优先级合并。
- **个人评分**：主记录缺失的 `AnimeRating` 子评分从备选记录补齐（见 [`../data-formats.md`](../data-formats.md)）。
- **整块取用的子记录（`localArchive`、`seriesLink`、`categories`）**：主记录存在时（含显式空列表 `categories: []`）整块采用主记录，否则整块采用第一条含有该字段的备选记录——绝不跨不同物理存档拷贝或系列归属做字段拼凑。
- **备注与 `extraJson`**：备注按顺序拼接保留，未知 JSON 字段经 `withPreservedUnknownJson` 合并保留。

## 与 WebDAV 同步合并的区别

重复项合并是用户在本机触发、将**不同 UUID** 的多条重复记录坍缩为一条的单次操作；而 WebDAV 同步的三方合并（[`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md)）则是跨设备协调**同一个 UUID** 记录的并发修改。
