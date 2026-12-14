# ResourceRefresh

按来源隔离的资源绑定、多选联合拉取、InfoHash 去重、限量缓存快照、并发编辑防护与后台自动刷新调度层。

## 声明

| 声明 | 用途 |
|---|---|
| `ResourceBinding` | 单个已选绑定（条目 ID 或关键词）的 `(id, label, offset)` 结构，支持独立集数偏移。 |
| `bindings` | 读取多选 `bindings` 及其独立偏移，自动兼容 v2.0.0 单条 `binding` + `offset`。 |
| `teamOffsets` | 从 `data['teamOffsets']` 读取用户显式设置的字幕组级偏移覆盖。 |
| `resolveOffset` | 按优先级解析单条资源的生效偏移：显式字幕组覆盖 > 首播后自动推断 1:1 字幕组 > 绑定项独立偏移 > 来源默认偏移。 |
| `cacheKey` | 生成确定性缓存键（单绑定沿用原始 ID 兼容 v2.0.0，多绑定使用 `multi:[...]`）。 |
| `bindingFields` | 写入多选 `bindings` 并同步首项到 `binding` / `bindingLabel`，保持旧版同步兼容。 |
| `fetchMerged` | 并行拉取单条或多条绑定，按规范化 InfoHash 去重并按发布时间倒序合并。 |
| `identity` | 自动匹配输入字段的稳定指纹。 |
| `query` | 在不联网的前提下解析单条绑定或 URL 识别出的 ID。 |
| `candidates` | 按多语言别名向适配器查询候选（仅 full 版）。 |
| `confident` | 仅接受唯一的 100 分自动匹配结果。 |
| `snapshot` | 构建受限于 256 KiB 以内的首页同步缓存快照。 |
| `patch` | 安全合并资源变更：用户修改推进 `modifiedAt`，仅写缓存时保持时间戳不变。 |
| `ended` | 结合资料库完结日期/状态与排期估算番剧是否已完结。 |
| `job` | 根据已播集数与已覆盖资源计算后台 `FetchJob` 优先级。 |
| `run` | 为当前全部激活绑定执行一次后台刷新，且不覆盖并发用户编辑。 |
