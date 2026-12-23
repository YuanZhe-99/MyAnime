# Duplicate Detection and Merge

`lib/shared/services/duplicate_service.dart` implements transitive duplicate detection and record merging, shared by **Settings › Data › Check Duplicates** (`DuplicateCheckPage`) and inbound `.myanimeitem` v2 bundle conflict resolution ([`share-and-import.md`](share-and-import.md)).

## Grouping algorithm

Two anime records match as duplicates when they share any of:

- Identical `id`.
- Identical non-empty `infoUrl` or `watchUrl`.
- Identical normalized title + `season` label + `firstAirDate`.

Including `season` in the title match ensures multi-season entries (`Season 1`, `Season 2`) are never flagged as duplicates; grouping distinct seasons of a work belongs to [`series-linking.md`](series-linking.md).

Matches form equivalence classes **transitively** via union-find: if A matches B and B matches C, all three appear in one `DuplicateGroup`.

## Merge precedence rules

When merging a duplicate group into a chosen **primary** record:

- **Identity & scalar fields**: The primary record's `id` and non-empty fields win; missing fields fall back to secondary records in order.
- **Episode progress**: Merged per episode with precedence **`watched` > `skippedThisWeek` > `unwatched`**.
- **Personal ratings**: Missing `AnimeRating` sub-scores on the primary fill from secondary records (see [`../data-formats.md`](../data-formats.md)).
- **Whole-subrecord fields (`localArchive`, `seriesLink`, `categories`)**: Taken whole from the primary when present (including `categories: []`), else from the first secondary record that defines them — never mixed field-by-field across physical archive copies or series memberships.
- **Notes & `extraJson`**: Notes concatenate across records, and unknown JSON fields survive via `withPreservedUnknownJson`.

## Distinction from WebDAV sync merge

Duplicate merging is a **local, user-triggered operation** collapsing two *different* record UUIDs into one, whereas WebDAV sync's three-way merge ([`../algorithms/three-way-merge.md`](../algorithms/three-way-merge.md)) reconciles edits to the *same* record UUID across devices.
