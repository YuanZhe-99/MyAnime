# lib/features/anime/services/anime_episode_service.dart

基于缓存分集目录与用户校正的纯分季解析逻辑。1.9.9 移除 Anime1.me 停服后的目录抓取代码；`isPageUrl`
目前返回 `false`，`ensure` 不再发起网络请求，而 `resolve` 与 `catalogFor` 保持原样供后续分集目录来源复用。

## 声明

| 声明 | 层级 | 用途 |
|---|---|---|
| `AnimeEpisodeResolution` | B | 返回某一季的映射结果及其待确认状态。 |
| `ensure` | B | 报告是否已有完整的缓存目录（不发起网络请求）。 |
| `isPageUrl` | B | 判断链接是否属于受支持的分集目录站点（当前为 `false`）。 |
| `catalogFor` | B | 仅在来源匹配当前观看链接时读取缓存目录。 |
| `_rangeFirst` | B | 从 `13-24` 等范围文本中读取正整数起始集数。 |
| `_sameTitle` | B | 跨繁简与标点差异比较含季标识的标题。 |
| `resolve` | B | 识别当前季并映射真实集号，同时保留缺集缺口。 |

## 契约

输入、返回值与副作用见[分集播放与映射](../../../../features/watch-url-lookup.md)及源码结构化注释。
映射为确定性纯计算，缺集绝不导致后续链接移位，播放器对象与临时凭据绝不序列化。

`resolve` 除本地别名外还会匹配缓存合集自身的站点名称（`catalog.indexTitle`、`catalog.title`）；
季号一致、未标季不匹配续作、唯一候选等防护全部生效，且同一链接上的不同季记录共享这些名称，
从而让未标季分组保持待确认。见
[watch-url-lookup.md](../../../../features/watch-url-lookup.md#按季识别的分集播放164)
与 `test/anime_episode_test.dart`。

## 2.0.1 · Watch

首页和详情页共用 `openAnimeWatch`。full 版在同一页面选择已保存的 HTTP(S) 链接或分集资源，保留传入的集数。store 版只打开有效的自定义网页。跳过已停服的 `anime1.me` 及其子域名。清空或更换链接会清除旧的集数映射，保留独立的资源绑定。后续播放和下载通过同一入口扩展。
