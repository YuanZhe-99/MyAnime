# ResourceRefresh

Shared orchestration for provider-specific resource bindings, multi-binding fetching, InfoHash deduplication, bounded cache snapshots, concurrent-edit protection and background refresh scheduling.

## Declarations

| Declaration | Purpose |
|---|---|
| `ResourceBinding` | Typed `(id, label, offset)` triple for one selected subject ID or keyword binding with an independent offset. |
| `bindings` | Read multi-select `bindings` and per-binding offsets with automatic fallback to v2.0.0 single `binding` + `offset`. |
| `teamOffsets` | Read explicit per-team offset overrides from `data['teamOffsets']`. |
| `resolveOffset` | Resolve effective release offset in priority order: explicit team override > inferred post-premiere 1:1 team > per-binding offset > provider fallback. |
| `cacheKey` | Build a deterministic cache key (single ID for v2.0.0 compatibility, `multi:[...]` for multi-select). |
| `bindingFields` | Encode multi-select `bindings` while mirroring the first entry into `binding` / `bindingLabel` for backward compatibility. |
| `fetchMerged` | Fetch one or multiple bindings in parallel, deduplicating releases by normalized InfoHash and sorting newest-first. |
| `identity` | Stable fingerprint of automatic matching inputs. |
| `query` | Resolve legacy single binding or URL-identified ID without network access. |
| `candidates` | Query adapter candidates from multilingual titles (full builds only). |
| `confident` | Accept only unique score-100 automatic matches. |
| `releaseKey` / `mergeReleases` / `mergeWithExistingCache` / `cachedReleases` | Deduplicate releases, merge page-1 refreshes on top of previously paginated cache rows without dropping older episodes, and decode up to `maxCachedItems` (1,000) cached entries. |
| `snapshot` | Build a bounded (`<= 512 KiB`, `<= 1,000` items) synchronized cache snapshot covering one or multiple loaded pages, trimming only oldest tail rows if oversized. |
| `patch` | Merge resource edits safely; user changes advance `modifiedAt` while cache-only writes preserve it and allow newer timestamps to supersede older caches when bindings match. |
| `ended` | Estimate broadcast completion from provider dates/status or episode schedule. |
| `job` | Compute background `FetchJob` priority from aired episodes and mapped coverage. |
| `run` | Execute one background refresh across all active bindings without overwriting concurrent edits. |
