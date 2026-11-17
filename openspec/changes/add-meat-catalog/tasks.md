# Tasks

The cut lists come from `docs/research/2026-11-17-meat-cuts-italian-american.md` (design D6), whose unsourced rows the user reviews before `/mra-track`. Tasks 1.2 and 1.3 transcribe its `#` numbering.

## 1. be: catalog tables, content and API

- [ ] 1.1 [be] Add the `catalog` package: ORM models for `butchery_styles`, `animals`, `butcher_charts`, `cuts`, `cut_synonyms`, `cut_parts`, `name_keys` and `custom_cut_counters` (design D2), registered in `models.py`; the schema migration enabling `pg_trgm`; `catalog/keys.py` with `name_key` and `search_key` (D3). Verify: the migration drift and reversibility tests pass, and unit tests cover `name_key` (case, inner and outer spacing) and `search_key` (accents). Document the package in be `CLAUDE.md` § Layout.
- [ ] 1.2 [be] Add the data migrations for the four beef and pork butcher charts, with the two butchery styles and the two animals, transcribing the research note (D5, D6), each holding its data as literals and its own copy of the key functions. Verify: a test lists the charts' cuts with numbers from 1 without gaps, in the order areas, offal, whole animal, with no area after the first group, an Italian and an English name for every animal, style and cut; the downgrade removes exactly those rows.
  Depends on: 1.1
  Covers: Catalog names exist in every interface language / Names of a catalog cut
- [ ] 1.3 [be] Add the data migrations for the four lamb and chicken butcher charts, the same way, including the chicken composite cuts and their `cut_parts`; add a test that every catalog `name_keys` row equals what `catalog/keys.py` computes, and one that every composite has at least two parts, each in its own chart and with an area. Verify: those tests and the 1.2 tests pass over all eight charts, composites placed between areas and offal.
  Depends on: 1.2
  Covers: Catalog holds eight butcher charts / Cut numbers have no gaps; Catalog changes only with a release / Catalog after migrating an empty database
- [ ] 1.4 [be] Add the read endpoints `GET /api/catalog/animals`, `GET /api/catalog/charts/{id}` and `GET /api/catalog/cuts/{id}` under `protected_router`, with the repository's visibility helper (D2) and the contract's shapes, `parts` included; re-export `openapi.json`. Verify: endpoint tests for each scenario, the protected-routes test and the OpenAPI snapshot pass.
  Depends on: 1.1
  Covers: Backend lists the animals / Animals without a session; Backend serves a butcher chart with its cuts / Chart with composite cuts, offal and the whole animal; Composite cuts show their parts / Parts of a composite cut; Backend serves a butcher chart with its cuts / Unknown chart; Backend serves one cut / Read a catalog cut; Backend serves one cut / Unknown cut; Catalog holds eight butcher charts / Charts of an animal
- [ ] 1.5 [be] Add `POST /api/catalog/animals` and `POST /api/catalog/charts/{id}/cuts`: name trimming and length, the duplicate rule over `name_keys` (D3), the counter upsert (D4), and the `existing` member on `409` Problem Details (`ProblemDetails` and `Conflict` in `core/errors.py`); re-export `openapi.json`. Verify: endpoint tests for each scenario, including two concurrent adds to one chart getting different numbers.
  Depends on: 1.3, 1.4
  Covers: User adds a custom animal / Add an animal; User adds a custom cut / Add a cut to a catalog chart; User adds a custom cut / First cut of a custom animal; User adds a custom cut / Chart of another user; Names are checked for duplicates / Cut with the English name of a catalog cut; Names are checked for duplicates / Animal with the English name of a catalog animal; Names are checked for duplicates / Same name in another chart; Names have a valid length / Blank name; Names have a valid length / Name kept as written; Backend lists the animals / List the animals with a custom animal; Additions are visible only to their user / Another user reads a custom cut; Additions are visible only to their user / Another user lists the animals
- [ ] 1.6 [be] Add `PATCH` and `DELETE` on `/api/catalog/animals/{id}` and `/api/catalog/cuts/{id}`: `403` for catalog rows, `404` for other users' rows, the duplicate rule on rename excluding the entity itself, `name_keys` replaced on rename; re-export `openapi.json`. Verify: endpoint tests for each scenario, and a DB test that deleting a user removes their additions.
  Depends on: 1.5
  Covers: User renames an addition / Fix a typo; User deletes an addition / Delete a custom animal; User deletes an addition / Delete a catalog cut; Cut numbers are never reused / Add after a delete; Catalog changes only with a release / Rename a catalog cut; Additions go with their user / User deleted
- [ ] 1.7 [be] Add `GET /api/catalog/search?q=` (D3): trimmed text of 1 to 60 characters, substring match on `search_key` over visible rows, animals first, at most 20 of each kind, `exact` flag; re-export `openapi.json`. Verify: endpoint tests for each scenario.
  Depends on: 1.5
  Covers: Backend searches animals and cuts / Search by a synonym in the other language; Backend searches animals and cuts / Search by part of a name, ignoring accents; Backend searches animals and cuts / Animals first; Backend searches animals and cuts / Custom cuts are found only by their user; Search reports an exact match / No exact match; Search text has a valid length / Empty search
- [ ] 1.8 [be] Add `python -m low_and_slow_be.catalog.export` writing `catalog.json` from a migrated database, commit its output, and a snapshot test that fails when it differs from the migrated test database (D5). Verify: the test passes, and fails after editing one cut name in the file. Document the command in be `CLAUDE.md` § Commands and § Rules.
  Depends on: 1.3

## 2. fe: catalog pages and drawings

- [ ] 2.1 [fe] Regenerate the API types (`API_SCHEMA=../be/openapi.json pnpm gen:api`); add `pnpm gen:catalog` and `pnpm gen:catalog:check` producing `src/features/catalog/drawings/catalog-areas.json` from the be `catalog.json` (D5); add the `--chart-*` tokens to `theme.css` for light and dark; keep `existing` on `ApiError` for `409`. Verify: `pnpm gen:api:check` and `pnpm gen:catalog:check` pass, a unit test covers `ApiError.existing`. Document the scripts and the `catalog` feature in fe `CLAUDE.md`.
  Depends on: 1.6, 1.7, 1.8
- [ ] 2.2 [fe] Draw the four beef and pork butcher chart SVGs and the beef and pork sprites (D7), and add `drawings.test.ts` comparing every chart's `data-cut` areas with `catalog-areas.json`. Verify: the test passes for the four charts and fails on a copy with an unknown area number and on one with a missing area.
  Depends on: 2.1
  Covers: Butcher chart drawings match the catalog / Drawing with an unknown number; Butcher chart drawings match the catalog / Cut without its area
- [ ] 2.3 [fe] Draw the four lamb and chicken butcher chart SVGs, the lamb and chicken sprites and the generic custom sprite. Verify: `drawings.test.ts` passes over all eight charts.
  Depends on: 2.2
- [ ] 2.4 [fe] Add the `catalog` feature (`api.ts`, hooks with the D8 query keys, `routes.tsx`), the `ButcherChart` component (inline `?raw` SVG, tap and keyboard on areas, `highlight`), the `/animals` page with its tiles and the home's "Browse cuts" link. Verify: component and route tests for each scenario.
  Depends on: 2.2
  Covers: Animals page shows every animal / Open an animal; Animals page shows every animal / Custom animal tile; Animals page shows every animal / Animals page signed out; Root address shows the home to a signed-in user / Signed-in user opens the root address; Root address shows the home to a signed-in user / Browse cuts from the home; Drawings follow the theme / Chart in dark mode
- [ ] 2.5 [fe] Add the animal page `/animals/:animalId`: style selector kept in `sessionStorage` with the interface-language default, the chart, the ordered cut list, and the list-only page of a custom animal. Verify: route tests for each scenario.
  Depends on: 2.4
  Covers: Animal page shows a butcher chart and its cuts / Tap an area of the chart; Animal page shows a butcher chart and its cuts / Cuts with no area are in the list; Butchery style choice lasts for the session / Style kept across animals; Butchery style choice lasts for the session / First style follows the interface language; Custom animal page shows only the list / Open a custom animal
- [ ] 2.6 [fe] Add the cut page `/cuts/:cutId`: name, number, animal, style, synonyms, and the chart with the cut's area highlighted, or the areas of its parts for a composite cut; a `404` reaches `RouteError`. Verify: route tests for each scenario.
  Depends on: 2.4
  Covers: Cut page describes the cut / Cut with an area; Cut page describes the cut / Cut page of an unknown cut; Composite cuts show their parts / Composite cut page
- [ ] 2.7 [fe] Add "Add animal", "Add cut", "Rename" and "Delete": the one-field name form, the `409` message with a link to `existing`, the delete confirmation, and query invalidation. Verify: component tests for each scenario.
  Depends on: 2.5, 2.6
  Covers: Pages offer adding, renaming and deleting / Add a cut from the chart page; Pages offer adding, renaming and deleting / Duplicate offered as a link; Pages offer adding, renaming and deleting / Delete from the cut page; Pages offer adding, renaming and deleting / No rename on a catalog cut
- [ ] 2.8 [fe] Add the search field on `/animals` (300 ms debounce, results in the interface language, "animal · style" labels) and the "add as animal" / "add as cut" offers with the chart picker. Verify: component tests under fake timers for each scenario.
  Depends on: 2.7
  Covers: Animals page searches while typing / Results while typing; Animals page searches while typing / Open a result; Search offers to add what it does not find / Add a searched animal; Search offers to add what it does not find / Add a searched cut; Search offers to add what it does not find / Exact match offers no adding

## 3. Integration

- [ ] 3.1 [fe] Run the fe against a running be with migrated data and the mock provider: sign in, browse cuts from the home, open beef in both styles, tap an area, search "brisket", add the custom animal "Cinghiale" with the cut "Coscia", add "Spider steak" to American beef, rename and delete it, open the Italian chicken "Coscia" with both parts highlighted, and check light and dark themes. Verify: each step behaves as the specs say; screenshots of the eight charts in both themes go to the user for approval.
  Depends on: 1.6, 1.7, 2.3, 2.8

## Workflow follow-up

- Before `/mra-track`: compile the cut lists with `/mra-research` (design D6) and have the user review them.
- In `/mra-verify`: the user approves the drawings by eye.
- Archive the change with `/mra-archive add-meat-catalog`, then start `add-cooks`, which adds the cook's foreign key to `cuts` and the rule that an addition used by a cook cannot be deleted.
