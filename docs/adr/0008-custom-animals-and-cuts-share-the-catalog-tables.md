---
status: accepted
---

# Custom animals and cuts share the catalog tables, owned by one user

Binds: `be`, `fe`. Amends ADR-0007. Superseded in part by ADR-0010 (a custom cut gets an area, drawn by the system where the user points).

The catalog stays closed and changes only with a release, but a user can add what it lacks: a custom animal, or a custom cut of an animal. Only that user sees an addition. A custom cut joins one butcher chart (the one it was added from) with the next cut number after those already there and no area on the picture; a custom animal has a single butcher chart with no butchery style and no picture. Cut numbers are never reused, also after a custom cut is deleted, so ADR-0007's contract (butcher chart key plus cut number) holds. Only catalog cut numbers are fixed: when a release adds catalog cuts to a butcher chart, its migration moves that chart's custom cuts past the new catalog numbers, keeping their order (a custom cut has no area, so its number only orders the list), and a custom cut whose name the duplicate rule matches to a new catalog cut is replaced by it, its cooks moving to the catalog cut.

Additions live in the same `animals`, `butcher_charts` and `cuts` tables as the catalog, told apart by a nullable owner: `NULL` rows are the catalog and only Alembic migrations write them; owned rows are written through the `/api`. A cook keeps a single foreign key to `cuts`, and the backend rejects with a 422 Problem Details (ADR-0005) a cook on a cut that is neither in the catalog nor owned by the cook's user. ADR-0007's frontend check on chart SVGs covers catalog butcher charts only.

## Considered Options

- Separate `custom_*` tables: catalog rows never mix with user rows, but a cook needs two alternative foreign keys, and browsing, search and the duplicate check each run over two sets.
- Additions shared with every user: one numbering for all, but duplicates across users, names in one language only, and someone to moderate them, with no shared area in the app yet.
- A free-text cut on the cook instead of an addition: nothing to manage, but cooks of the same cut cannot be grouped or found again.
