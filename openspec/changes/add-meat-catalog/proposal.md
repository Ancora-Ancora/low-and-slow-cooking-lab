# Proposal

## Why

Every **cook** will be a way of cooking one **cut**, so the app needs its cuts before `add-cooks` can store anything. This change is the second of three (`add-user-accounts`, `add-meat-catalog`, `add-cooks`). It brings the **catalog**: animals, butchery styles, butcher charts and cuts, with their names and search synonyms in Italian and English. Per ADR-0007 the catalog data lives in the backend (tables filled by migrations, read-only `/api` endpoints) and the drawings live in the frontend (one sprite per animal, one SVG per butcher chart, each area tagged with its cut number). The catalog cannot hold every animal and every cut a user may cook, so per ADR-0008 a user can add a **custom animal** or a **custom cut** that only they see, kept in the same tables with the user as owner, so a cook will keep a single reference to a cut.

## What Changes

- **Catalog content.** Four animals with butcher charts (beef, pork, lamb, chicken), each in two butchery styles (Italian, American): eight butcher charts, with the cut lists of the research note `docs/research/2026-11-17-meat-cuts-italian-american.md`. Every cut has its cut number, an Italian and an English name and search synonyms. A part of the animal cooked as a piece is an area on the picture; organs and minor appendages are offal. A **composite cut** (only chicken: leg and half chicken in both styles, whole wing in the American one) is made of other cuts of its chart and shows their areas. Composite cuts come after the cuts with an area, then offal, then the whole animal, none of them with an area of its own. The content ships as migrations; nothing writes it at run time.
- **Catalog API.** Read-only, protected endpoints list the animals, a butcher chart with its cuts, and one cut. Every list merges the catalog with the signed-in user's own additions and marks which is which.
- **Custom animals and cuts.** A signed-in user can add a custom animal (it gets a single butcher chart with no butchery style and no picture) or a custom cut of any butcher chart they can see (it takes the next cut number of that chart and has no area on the picture). A name that matches an existing animal or cut of the same butcher chart, ignoring case and spacing and in any interface language, is refused, and the answer points at the existing one. Additions can be renamed under the same rule, keeping their cut number, and deleted; a cut number is never reused. Catalog rows cannot be renamed or deleted.
- **Search.** One protected endpoint finds animals and cuts, of the catalog and of the user, by any part of a name or synonym in any interface language, ignoring case, spacing and accents. Results show in the interface language, animals first.
- **Pages.**
  - The home gains a "Browse cuts" action.
  - `/animals` shows the animals (catalog first, then custom), the search field and "Add animal". When no result has exactly the searched name, the search offers to add it as an animal, or as a cut of an animal and butchery style picked from a list.
  - `/animals/<animal>` shows a butchery style selector, the tappable butcher chart and the list of all its cuts in cut-number order, with "Add cut". A custom animal shows only the list.
  - `/cuts/<cut>` shows the cut: name, number, animal, butchery style, its area highlighted on the chart and its synonyms. A custom cut also offers "Rename" and "Delete".
- **Drawings.** Four animal sprites, one generic sprite for custom animals, and eight stylised butcher chart SVGs that use new `--chart-*` theme tokens, so they follow the light and dark theme. A frontend check fails when a chart SVG area has a number that is not a cut of that chart in the catalog, or when a cut that should have an area has none.

## Capabilities

### New Capabilities

- `meat-catalog`: the catalog's animals, butchery styles, butcher charts and cuts, its read API, the browsing pages and the butcher chart drawings with their consistency check.
- `custom-cuts`: adding, renaming and deleting custom animals and custom cuts, their numbering, who sees them, and the duplicate-name rule.
- `catalog-search`: finding animals and cuts by name or synonym, and offering to add what the search does not find.

### Modified Capabilities

- `app-shell`: the home page gains the "Browse cuts" action that opens `/animals`.

## Impact

- **Repos:** `be` and `fe` (`fe` depends on `be`). The fe↔be contract gains the catalog, custom-cut and search endpoints, described in the committed OpenAPI document (ADR-0005), with `404`, `409` and `422` Problem Details.
- **be:** a new `catalog` feature package under `protected_router`; `animals`, `butchery_styles`, `butcher_charts` and `cuts` tables with their names and synonyms, each user-ownable row having a nullable owner with `ON DELETE CASCADE` to `users`; a schema migration and data migrations with the eight butcher charts.
- **fe:** a new `catalog` feature (pages, hooks, API module), the chart SVGs and sprites as bundled assets, `--chart-*` tokens in `theme.css`, new translation keys in `it.json` and `en.json`, and the chart/catalog consistency check, which reads the catalog content from a file the be exports.
- **Content review:** the cut lists of the eight butcher charts are compiled from public sources into a research note (`docs/research/`) and reviewed by the user in `design.md` before `/mra-track`.
- **Out of scope:**
  - cooks, and so the rule that an addition used by a cook cannot be deleted: it arrives with `add-cooks`;
  - promoting an addition into the catalog, and sharing additions between users;
  - more butchery styles or animals with butcher charts (each is a later release);
  - pictures for custom animals or areas for custom cuts;
  - translations of custom names: an addition has one name, as its user wrote it.
