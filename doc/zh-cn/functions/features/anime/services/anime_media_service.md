# lib/features/anime/services/anime_media_service.dart

仅存于会话的原生媒体载体与解析接缝。1.9.9 移除 Anime1.me（`v.anime1.me`）媒体 API 解析逻辑；保留
`AnimeMediaSource` 与 `AnimeMediaService.resolve`（未配置在线来源时返回 `null`，供播放器回退到 WebView），
使 `AnimePlayerPage` 与 `AnimeNativePlayer` 可继续供后续来源使用。

## 声明

| 声明 | 层级 | 用途 |
|---|---|---|
| `AnimeMediaSource` | B | 仅在内存中保存临时可播放 URL 与请求凭据。 |
| `resolve` | B | 当前未配置内置媒体来源时返回 `null`，让播放器回退至 WebView。 |

## 契约

输入、返回值与副作用见[分集播放与映射](../../../../features/watch-url-lookup.md)及源码结构化注释。
播放器对象与临时凭据绝不序列化。
