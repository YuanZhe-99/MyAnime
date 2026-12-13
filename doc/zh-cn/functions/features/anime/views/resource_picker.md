# ResourcePicker

| 声明 | 输入与返回值 | 行为 |
|---|---|---|
| `ResourcePicker` | 番剧与可选注册表 → 组件 | 默认使用共享包注册表。 |
| `createState` | → `_PickerState` | 每个页面分配独立会话。 |
| `storageKey` | 当前来源键 → 扩展名 | 不同来源的条目 ID 即使相同也相互隔离。 |
| `identity` | 番剧元数据 → 查询标识 | 标题改变后自动匹配缓存失效。 |
| `tr` | 中英文标签 → 本地化文本 | 使用当前语言。 |
| `initState` | → void | 仅在 full 版启动首个来源。 |
| `openSource` | 注册键 → void | 恢复第一页并刷新过期结果。 |
| `dispose` | → void | 释放网络连接和文本控制器。 |
| `save` | 变更字段 → future | 拒绝覆盖并发修改的用户选择。 |
| `load` | 可选绑定或分页标志 → future | 刷新失败时保留原有缓存供查看。 |
| `correct` | 资源键 → future | 保存或重置指定集数。 |
| `build` | 上下文 → 组件 | 按哈希去重，映射后筛选。 |

full 版从番剧详情打开 Anime Garden，按 Bangumi ID、别名及季度查找。多来源选择页独立于原单链接播放器。确认绑定、编号偏移、来源偏好及限量缓存存入每条番剧可选的 `resource:animeGarden` 扩展字段，沿用番剧记录级冲突提示、WebDAV、备份与 ZIP。缓存仅保留第一页的资源元数据，一小时后标记过期并按需刷新。store 版保留数据，禁用入口与请求。

每个来源实现 `ResourceAdapter` 并在 `resourceSources` 注册工厂。来源自行负责传输、认证、候选匹配、分页和链接校验。绑定与缓存按 `resource:<来源键>` 分开保存。

`openSource` 为每个来源创建独立会话并恢复缓存。`load` 处理匹配、手动确认、分页与过期刷新。`correct` 将不明确的发布条目映射到指定集数，支持恢复自动判断。`save` 在写入队列中重新读取番剧，检测绑定、集数和偏好是否被其他操作修改。`build` 根据来源注册表生成切换菜单，按集筛选资源。`dispose` 关闭适配器。
