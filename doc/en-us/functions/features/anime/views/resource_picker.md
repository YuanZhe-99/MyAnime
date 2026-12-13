# ResourcePicker

| Declaration | Input and result | Behavior |
|---|---|---|
| `ResourcePicker` | Anime and optional registry → widget | Defaults to the package registry. |
| `createState` | → `_PickerState` | Allocates one session per page. |
| `storageKey` | Selected key → extension name | Separates providers, even with overlapping subject IDs. |
| `identity` | Anime metadata → lookup fingerprint | Invalidates automatic cache matches after title edits. |
| `tr` | Chinese and English labels → localized text | Uses the active locale. |
| `initState` | → void | Starts the first source only in full builds. |
| `openSource` | Registry key → void | Restores the first page and refreshes stale results. |
| `dispose` | → void | Releases transport and text controllers. |
| `save` | Changed fields → future | Rejects concurrent edits to user choices. |
| `load` | Optional binding or pagination flag → future | A failed refresh leaves previously cached rows visible. |
| `correct` | Release key → future | Stores or resets the assigned episode. |
| `build` | Context → widget | Deduplicates by hash and filters after mapping. |

Full builds open Anime Garden from anime details and look up Bangumi IDs, aliases and seasons. The source picker is independent of the single-link player. Optional `resource:animeGarden` extensions on each anime carry confirmed bindings, numbering offsets, preferences and a bounded first page of metadata. They inherit record-level conflict prompts, WebDAV, backup and ZIP behavior. Cached results expire after one hour and refresh on demand. Store builds preserve data and disable access and requests.

Each source implements `ResourceAdapter` and registers a factory in `resourceSources`. Adapters own transport, authentication, matching, pagination and link validation. Bindings and caches are isolated by `resource:<source key>`.

`openSource` creates an isolated adapter session and restores cached results. `load` handles matching, confirmation, pagination and expiry. `correct` assigns an ambiguous release to an episode or resets it. `save` re-reads the record in the write queue and checks concurrent binding, episode and preference edits. `build` derives the source switcher from the registry and filters by episode. `dispose` closes the adapter.
