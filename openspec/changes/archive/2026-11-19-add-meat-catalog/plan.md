# add-meat-catalog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The catalog of animals, butchery styles, eight butcher charts and their cuts (be data + API, fe pages + drawings), plus custom animals and cuts only their user sees, and search.

**Architecture:** be: a `catalog` feature package (models, keys, repository, service, router) under `protected_router`, catalog rows written only by Alembic data migrations, additions written by the API into the same tables with an owner (ADR-0007, ADR-0008). fe: a `catalog` feature (pages `/animals`, `/animals/:animalId`, `/cuts/:cutId`), inline SVG butcher charts themed with `--chart-*` tokens, checked against a copy of the be's exported `catalog.json`.

**Tech Stack:** be: Python 3.13, FastAPI, SQLAlchemy 2, Alembic, PostgreSQL 18 (`pg_trgm`), pytest, ruff, uv. fe: React 19, Vite, TypeScript, TanStack Query, React Router (data mode), openapi-fetch, i18next, Vitest + Testing Library, ESLint, pnpm 10.

**Spec:** `openspec/changes/add-meat-catalog/proposal.md`, `openspec/changes/add-meat-catalog/specs/` (meat-catalog, custom-cuts, catalog-search, app-shell), `openspec/changes/add-meat-catalog/design.md` (read `## Contract: fe -> be` first). Cut data: `docs/research/2026-11-17-meat-cuts-italian-american.md` (the `#` column is the app numbering). Domain terms: `GLOSSARY.md` § Meat catalog. Decisions: `docs/adr/0007-*`, `docs/adr/0008-*`.

## Global Constraints

- Worktrees: be tasks in `.worktrees/add-meat-catalog/be`, fe tasks in `.worktrees/add-meat-catalog/fe` (orchestrator-relative), branch `change/add-meat-catalog`. Never edit the main clones.
- Commit message: `<bd-id> add-meat-catalog: <summary>`, one commit per task, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- be conventions: be `CLAUDE.md` (router → service → models/repository; services raise `NotFound`/`Forbidden`/`Conflict`, never `HTTPException`; DB endpoints are plain `def` with `session: SessionDep`; every new router goes into `protected_router`; any API change re-exports `openapi.json` in the same commit; a new `models` module is imported in `low_and_slow_be/models.py`).
- fe conventions: fe `CLAUDE.md` (only `features/<x>/api.ts` calls the client; strings only in `src/locales/{it,en}.json`, same keys; no literal JSX text; components use semantic tokens only; `claude-md.test.ts` requires every new feature folder and `app/`/`shared/` module in § Layout; tests with `renderWithProviders` and `createMemoryRouter`; no `vi.unstubAllGlobals`).
- Ids: catalog animals `beef|pork|lamb|chicken`; styles `italian|american`; charts `<animal>-<style>`; catalog cuts `<chart>-<number>`; additions are UUID strings (design D1).
- Names of additions: trimmed, 1..60 characters, stored identical in `name_it` and `name_en`.
- Duplicate key `name_key`: NFKC, `casefold()`, all whitespace removed. Search key `search_key`: `name_key` then NFKD without combining marks (design D3).
- Search: `q` trimmed 1..60 chars, at most 20 animals and 20 cuts; fe debounce 300 ms.
- Error statuses: `403` only for catalog rows; `404` for missing or other users' rows; `409` with `existing: {kind, id}`; `422` for invalid names and `q`. The be never answers 502/503/504.
- Cut order in a chart: areas, composite cuts, offal, whole animal (research note `#`).
- Style default: `it` → `italian`, `en` → `american`; session choice in `sessionStorage` key `lsl.catalog.style`.

## Review Focus

1. A user's custom row leaking to another user through any read path (chart, cut, animals, search, duplicate check, `409.existing`) → must read as absent; tests in Tasks 5, 6, 7, 8 use two users.
2. Concurrent adds to one chart by one user → distinct numbers, never a 500; test in Task 6.
3. A custom name that differs from a catalog name only by accents ("Pétto di manzo" vs no accents) → allowed as a name (duplicates ignore case and spacing, not accents) but found by search; tests in Tasks 1 and 6.
4. Deleting a user with additions → rows and counters gone, no FK error; test in Task 7.
5. fe search input racing (typing faster than responses) → only the latest text's results show; test in Task 16.

---

### Task 1: [low-and-slow-cooking-lab-ei9.1] Catalog tables, migration and name keys (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.1 add-meat-catalog: add catalog tables and name keys`.

**Files:**
- Create: `src/low_and_slow_be/catalog/__init__.py`, `catalog/models.py`, `catalog/keys.py`, `migrations/versions/<rev>_add_catalog_tables.py`
- Modify: `src/low_and_slow_be/models.py` (import `catalog.models`), `CLAUDE.md` § Layout
- Test: `tests/test_catalog_keys.py`, `tests/test_catalog_models.py`

**Interfaces:**
- Produces: ORM classes `ButcheryStyle`, `Animal`, `ButcherChart`, `Cut`, `CutSynonym`, `CutPart`, `NameKey`, `CustomCutCounter` with the columns and constraints of design D2 (`owner_id: uuid | None` FK `users.id ON DELETE CASCADE`; `butcher_charts` unique `(animal_id, style_id)` and `cuts` unique `(chart_id, owner_id, number)` both `postgresql_nulls_not_distinct=True`; `name_keys` check exactly one of `animal_id`/`cut_id`, index on `name_key`, GIN `gin_trgm_ops` index on `search_key`). `keys.name_key(text: str) -> str`, `keys.search_key(text: str) -> str`.

- [ ] **Step 1: Write the failing key tests**

```python
def test_name_key_ignores_case_and_spacing():
    assert name_key("  Punta di  Petto ") == name_key("puntadipetto") == "puntadipetto"
def test_name_key_keeps_accents():
    assert name_key("Pétto") != name_key("petto")
def test_search_key_drops_accents():
    assert search_key("PÉTTO") == "petto"
```

- [ ] **Step 2: Run** `uv run pytest tests/test_catalog_keys.py -q` → FAIL (module missing).
- [ ] **Step 3: Implement `keys.py`, the models and the migration** (autogenerate, then add `op.execute("CREATE EXTENSION IF NOT EXISTS pg_trgm")` first in `upgrade`; `downgrade` drops the tables, not the extension). Register the models in `models.py`.
- [ ] **Step 4: Model test** in `tests/test_catalog_models.py`: inserting two catalog cuts with the same `(chart_id, number)` and `owner_id NULL` raises `IntegrityError`; deleting a `User` row deletes its owned `Animal`, `Cut` and `CustomCutCounter` rows.
- [ ] **Step 5: Run** `uv run pytest -q && uv run ruff check && uv run ruff format --check` → all pass, including `test_models_match_migrations` and the downgrade/upgrade cycle.
- [ ] **Step 6: Document** `catalog/` in be `CLAUDE.md` § Layout (tables, `keys.py`). **Commit.**

### Task 2: [low-and-slow-cooking-lab-ei9.2] Beef and pork data migrations (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.2 add-meat-catalog: add beef and pork butcher charts`.

**Files:**
- Create: `migrations/versions/<rev>_catalog_beef_italian.py`, `..._beef_american.py`, `..._pork_italian.py`, `..._pork_american.py`
- Test: `tests/test_catalog_content.py`

**Interfaces:**
- Consumes: Task 1 tables.
- Produces: catalog rows for `beef`, `pork`, `italian`, `american`, charts `beef-italian`, `beef-american`, `pork-italian`, `pork-american`; `tests/test_catalog_content.py` helpers `chart_cuts(db, chart_id) -> list[Cut]` reused by Task 3.

Each migration holds its data as Python literals transcribed from the research note's table for that chart: `#` → `number`, Italian name, English name, synonyms split by language (drop the text in parentheses such as "(unsourced)", "(Milano)"), `Area` yes → `has_area=True`. It inserts the animal and the styles with `ON CONFLICT DO NOTHING` (animal positions: beef 1, pork 2, lamb 3, chicken 4; styles: italian 1, american 2; names `Manzo/Beef`, `Maiale/Pork`, `Agnello/Lamb`, `Pollo/Chicken`, `Italiano/Italian`, `Americano/American`), then the chart, cuts, synonyms and one `name_keys` row per name and synonym, computed with a private copy of the two key functions. The downgrade deletes the chart (cascade) and the animal when no chart of it is left.

- [ ] **Step 1: Write the failing content tests**

```python
@pytest.mark.parametrize("chart_id", ["beef-italian", "beef-american", "pork-italian", "pork-american"])
def test_numbers_have_no_gaps_and_areas_come_first(db_session, chart_id):
    cuts = chart_cuts(db_session, chart_id)
    assert [c.number for c in cuts] == list(range(1, len(cuts) + 1))
    flags = [c.has_area for c in cuts]
    assert flags == sorted(flags, reverse=True)      # areas first, then no-area cuts
def test_every_name_in_both_languages(db_session): ...   # name_it and name_en non-empty for animals, styles, cuts
def test_punta_di_petto_has_brisket_as_english_synonym(db_session):
    # Italian beef #7 Punta di petto: EN synonyms include "brisket"
def test_counts(db_session):  # beef-american 31, beef-italian 29, pork-american 27, pork-italian 24
```

- [ ] **Step 2: Run** `uv run pytest tests/test_catalog_content.py -q` → FAIL.
- [ ] **Step 3: Write the four migrations.**
- [ ] **Step 4: Run** `uv run pytest -q` → PASS (drift and cycle tests included). **Commit.**

### Task 3: [low-and-slow-cooking-lab-ei9.3] Lamb and chicken data migrations, composites (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.3 add-meat-catalog: add lamb and chicken butcher charts`.

**Files:**
- Create: `migrations/versions/<rev>_catalog_lamb_italian.py`, `..._lamb_american.py`, `..._chicken_italian.py`, `..._chicken_american.py`
- Modify: `tests/test_catalog_content.py`

Same pattern as Task 2. The chicken migrations also insert `cut_parts` for the composite rows (`Area` = composite): Italian `#7 Coscia = #5 + #6`, `#8 Mezzo pollo = #1..#6`; American `#8 Leg quarter = #6 + #7`, `#9 Whole wing = #3 + #4`, `#10 Half chicken = #1..#7`. Composites have `has_area=False`.

- [ ] **Step 1: Extend the tests:** parametrize the gap test over all eight charts; counts lamb-american 17, lamb-italian 14, chicken-american 14, chicken-italian 13; `test_composites_have_area_parts_in_their_chart` (every `CutPart` has ≥2 parts per composite, each part in the same chart with `has_area=True`); `test_order_areas_composites_offal_whole` on both chicken charts; `test_name_keys_match_keys_module` (every catalog `NameKey` row equals `name_key`/`search_key` of its text); `test_catalog_after_migrating_empty_database` (downgrade base, upgrade head, eight charts present).
- [ ] **Step 2: Run** → FAIL. **Step 3: Write the migrations.** **Step 4: Run** `uv run pytest -q` → PASS. **Commit.**

### Task 4: [low-and-slow-cooking-lab-ei9.4] Read endpoints (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.4 add-meat-catalog: add catalog read endpoints`.

**Files:**
- Create: `catalog/schemas.py`, `catalog/repository.py`, `catalog/service.py`, `catalog/router.py`
- Modify: `api.py` (`protected_router.include_router(catalog_router)`), `openapi.json`, `CLAUDE.md` § Layout
- Test: `tests/test_catalog_read.py`, `tests/catalog_factory.py`

**Interfaces:**
- Produces: Pydantic `Names`, `Style`, `ChartRef`, `Animal`, `AnimalRef`, `Cut`, `CutDetail`, `Chart`, `NameIn` (fields exactly as the design contract; `NameIn.name` a `str` whose trimmed length is validated 1..60 by a `field_validator` returning the trimmed value). `repository.visible(model, user_id)` → SQLAlchemy condition `owner_id IS NULL OR owner_id = :user_id`. Service functions `list_animals(db, user) -> list[Animal]`, `get_chart(db, user, chart_id) -> Chart`, `get_cut(db, user, cut_id) -> CutDetail`, raising `NotFound`. Router `catalog_router = APIRouter(prefix="/catalog", tags=["catalog"])`. `tests/catalog_factory.py`: `signed_in(client, db, subject) -> User` (the `_sign_in` pattern of `tests/test_me.py`) and `add_custom_animal(db, user, name) -> Animal` (direct ORM insert, its chart with `style_id=None`).

- [ ] **Step 1: Failing tests** (one per scenario): animals order catalog by position then a custom animal with one chart whose `style` is `null`; `401` without session; `GET /api/catalog/charts/chicken-italian` cuts in number order with `has_area` only on the first group and `parts` of `chicken-italian-7` equal `["chicken-italian-5", "chicken-italian-6"]`; unknown chart `404`; `GET /api/catalog/cuts/beef-italian-7` names `beef`, `italian` and number 7; unknown cut `404`; each of the four animals has two charts with styles `italian` and `american`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4:** `uv run python -m low_and_slow_be.export_openapi`; `uv run pytest -q` (protected-routes and snapshot tests pass) → PASS. **Commit.**

### Task 5: [low-and-slow-cooking-lab-ei9.5] Add custom animals and cuts (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.5 add-meat-catalog: add custom animals and cuts`.

**Files:**
- Modify: `core/errors.py`, `catalog/service.py`, `catalog/router.py`, `catalog/repository.py`, `openapi.json`
- Test: `tests/test_catalog_add.py`, `tests/test_errors.py`

**Interfaces:**
- Consumes: Task 4 schemas, `visible`, factory.
- Produces: `ExistingRef(BaseModel)` `{kind: Literal["animal","cut"], id: str}`; `ProblemDetails.existing: ExistingRef | None = None`; `Conflict(detail, existing: ExistingRef | None = None)`, serialized only when set. Service `add_animal(db, user, name) -> Animal`, `add_cut(db, user, chart_id, name) -> CutDetail`; repository `find_duplicate_animal(db, user_id, key, exclude_id=None) -> str | None`, `find_duplicate_cut(db, user_id, chart_id, key, exclude_id=None) -> str | None`, `next_cut_number(db, chart_id, user_id) -> int` (the counter upsert of design D4, seeded with `max(number)` of the chart's catalog cuts, or 0).

- [ ] **Step 1: Failing tests:** add "Cinghiale" → `201`, custom, one chart `style: null`, no cuts; add "Spider steak" to `beef-american` → number 32, `has_area false`; then "Spider steak" on `beef-italian` → `201`; "picanha" on `beef-american` → `409` (catalog synonym of `beef-american-14`); first cut of a custom animal → 1; chart of another user → `404`; "brisket " on `beef-italian` → `409` with `existing == {"kind":"cut","id":"beef-italian-7"}`; animal "Beef" → `409` `existing.id == "beef"`; blank name → `422`; "  Cinghiale " stored as "Cinghiale" in `names.it` and `names.en`; list animals shows the user's "Cinghiale" last and another user's list does not; another user reading the custom cut → `404`; two threads adding to one chart for one user get different numbers (use two sessions on `db_engine`, committed, cleaned up after); `409` Problem Details without `existing` elsewhere keeps the old shape (`test_errors.py`).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (`POST /animals` 201, `POST /charts/{chart_id}/cuts` 201; insert `name_keys` rows for the new name in the same transaction). **Step 4:** export `openapi.json`, `uv run pytest -q` → PASS. **Commit.**

### Task 6: [low-and-slow-cooking-lab-ei9.6] Rename and delete additions (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.6 add-meat-catalog: rename and delete additions`.

**Files:** Modify `catalog/service.py`, `catalog/router.py`, `openapi.json`. Test: `tests/test_catalog_edit.py`.

**Interfaces:**
- Produces: `rename_animal(db, user, animal_id, name) -> Animal`, `rename_cut(db, user, cut_id, name) -> CutDetail`, `delete_animal(db, user, animal_id) -> None`, `delete_cut(db, user, cut_id) -> None`; routes `PATCH`/`DELETE /animals/{animal_id}` and `/cuts/{cut_id}` (`200` / `204`).

- [ ] **Step 1: Failing tests:** rename custom cut 32 "Spidr steak" → "Spider steak", `200`, still 32, `name_keys` replaced (search key of the old name gone); rename to its own name with different case → `200` (excludes itself); delete custom animal with a cut → `204`, both read `404`; delete catalog cut → `403`; rename catalog cut → `403`, name unchanged; another user's cut → `404`; delete cut 32 then add → 33; deleting the `User` row removes their animals, cuts and counters.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4:** export `openapi.json`, `uv run pytest -q` → PASS. **Commit.**

### Task 7: [low-and-slow-cooking-lab-ei9.7] Search endpoint (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.7 add-meat-catalog: add catalog search`.

**Files:** Modify `catalog/schemas.py` (`SearchResult {exact: bool, animals: list[AnimalRef], cuts: list[CutDetail]}`), `catalog/service.py` (`search(db, user, q) -> SearchResult`), `catalog/router.py` (`GET /search`, `q: Annotated[str, Query()]` validated trimmed 1..60 → `422`), `openapi.json`. Test: `tests/test_catalog_search.py`.

- [ ] **Step 1: Failing tests:** "brisket" includes `beef-italian-7`; "PÉTTO" includes `beef-italian-7`; "manzo" → `animals[0].id == "beef"`; another user's custom "Spider steak" not found; "cinghiale" with no such row → `exact is False`; "punta di petto" → `exact is True`; empty and 61-char `q` → `422`; results capped at 20 per kind; a custom animal "Pétto di manzo" (accented) is found by "petto".
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (distinct entities from matching `name_keys` rows; animals ordered by position then name; cuts by animal position, chart id, number). **Step 4:** export `openapi.json`, `uv run pytest -q` → PASS. **Commit.**

### Task 8: [low-and-slow-cooking-lab-ei9.8] catalog.json export (be)

Worktree `.worktrees/add-meat-catalog/be`. Commit: `low-and-slow-cooking-lab-ei9.8 add-meat-catalog: export catalog.json`.

**Files:** Create `catalog/export.py` (`render(db) -> str`, `main()` writing `<be root>/catalog.json` from `DATABASE_URL`), `catalog.json`. Modify `CLAUDE.md` § Commands and § Rules. Test: `tests/test_catalog_export.py`.

**Interfaces:**
- Produces: `catalog.json` = `{"charts": [{"id", "animal", "style", "cuts": [{"id", "number", "names": {"it","en"}, "synonyms": {"it": [], "en": []}, "has_area", "parts": []}]}]}`, charts sorted by id, `json.dumps(indent=2, sort_keys=True) + "\n"`, catalog rows only.

- [ ] **Step 1: Failing test** `test_catalog_json_matches_migrations`: `render(db_session)` equals the committed file, message "catalog.json is stale: run uv run python -m low_and_slow_be.catalog.export".
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**, run the command against a migrated dev database, commit the output. **Step 4:** `uv run pytest -q` → PASS; edit one name in `catalog.json` by hand → the test fails; revert. **Step 5:** add the command to § Commands and the rule "a catalog data migration re-exports `catalog.json` in the same commit" to § Rules. **Commit.**

### Task 9: [low-and-slow-cooking-lab-ei9.9] fe types, catalog copy, chart tokens, ApiError.existing (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.9 add-meat-catalog: generate catalog types and chart tokens`.

**Files:** Create `scripts/gen-catalog.mjs`, `src/features/catalog/drawings/catalog-areas.json`. Modify `package.json` (`gen:catalog`, `gen:catalog:check`), `src/shared/api/schema.d.ts` (generated), `src/shared/api/errors.ts`, `src/app/theme.css`, `CLAUDE.md` (§ Layout `features/catalog/`, § Commands). Test: `src/shared/api/errors.test.ts`.

**Interfaces:**
- Produces: `catalog-areas.json` = `{ "<chart-id>": [<numbers with has_area>] }` for the eight charts; `ApiError.existing?: { kind: "animal" | "cut"; id: string }` filled by `toApiError` from the body; tokens `--chart-area`, `--chart-area-alt`, `--chart-stroke`, `--chart-highlight`, `--chart-label` for light and dark, from the ember palette.

- [ ] **Step 1: Failing test:** `toApiError` on a `409` body with `existing` sets `error.existing`; without it `existing` is undefined.
- [ ] **Step 2:** `API_SCHEMA=../be/openapi.json pnpm gen:api`; write `gen-catalog.mjs` mirroring `gen-api.mjs` (`CATALOG_JSON`, default `../low-and-slow-cooking-lab-be/catalog.json`; `--check` exits 1 with `catalog-areas.json is stale: run pnpm gen:catalog`, 2 when unreadable); `CATALOG_JSON=../be/catalog.json pnpm gen:catalog`.
- [ ] **Step 3: Run** `pnpm test && pnpm lint && API_SCHEMA=../be/openapi.json pnpm gen:api:check && CATALOG_JSON=../be/catalog.json pnpm gen:catalog:check` → PASS. **Commit.**

### Task 10: [low-and-slow-cooking-lab-ei9.10] Beef and pork drawings and the drawings test (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.10 add-meat-catalog: draw beef and pork charts`.

**Files:** Create `src/features/catalog/drawings/{beef-italian,beef-american,pork-italian,pork-american}.svg`, `drawings/sprites/{beef,pork}.svg`, `src/features/catalog/drawings/drawings.test.ts`, `src/features/catalog/drawings/checkDrawing.ts`.

**Interfaces:**
- Produces: `checkDrawing(svg: string, areas: number[]) -> { unknown: number[]; duplicate: number[]; missing: number[] }`. SVG rules (design D7): `viewBox="0 0 400 240"`, head on the left, one `<path data-cut="N">` per cut with an area, an outline path, fills/strokes only `var(--chart-*)`, no `<text>`, no inline colours.

- [ ] **Step 1: Failing tests:** `checkDrawing` on a fixture string with an extra `data-cut="99"` reports `unknown: [99]`; on one without area 3 reports `missing: [3]`; for each existing chart file, `checkDrawing(readFileSync(...), areas[chartId])` has three empty lists; every chart in `catalog-areas.json` without a file is skipped only until Task 11 (`it.todo` for lamb and chicken).
- [ ] **Step 2: Draw** the four charts from the research note's location column, then the two sprites (simple silhouettes, `var(--chart-area)` fill).
- [ ] **Step 3: Run** `pnpm test src/features/catalog` → PASS. **Commit.**

### Task 11: [low-and-slow-cooking-lab-ei9.11] Lamb and chicken drawings, generic sprite (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.11 add-meat-catalog: draw lamb and chicken charts`.

**Files:** Create `drawings/{lamb-italian,lamb-american,chicken-italian,chicken-american}.svg`, `drawings/sprites/{lamb,chicken,custom}.svg`. Modify `drawings.test.ts` (replace the `it.todo`s, and assert every chart id in `catalog-areas.json` has a file).

- [ ] **Step 1:** turn the todos into tests → FAIL. **Step 2: Draw.** **Step 3:** `pnpm test src/features/catalog` → PASS. **Commit.**

### Task 12: [low-and-slow-cooking-lab-ei9.12] Catalog feature, ButcherChart, /animals, home link (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.12 add-meat-catalog: add animals page and butcher chart`.

**Files:** Create `features/catalog/api.ts`, `hooks/useCatalog.ts`, `components/ButcherChart.tsx` (+ `.module.css`), `components/AnimalsPage.tsx` (+ css), `components/AnimalSprite.tsx`, `routes.tsx`. Modify `app/router.tsx` (catalog routes under `RequireUser`), `features/home/components/HomePage.tsx`, `src/locales/{it,en}.json`, `CLAUDE.md`. Tests next to each.

**Interfaces:**
- Produces: `api.ts`: `listAnimals()`, `getChart(id)`, `getCut(id)`, `searchCatalog(q)`, `addAnimal(name)`, `addCut(chartId, name)`, `renameAnimal(id, name)`, `renameCut(id, name)`, `deleteAnimal(id)`, `deleteCut(id)`, types re-exported from `schema`. Hooks: `useAnimals()`, `useChart(id)`, `useCut(id)` with keys `["catalog","animals"]`, `["catalog","chart",id]`, `["catalog","cut",id]` (`throwOnError: true`), `CATALOG_QUERY_KEY = ["catalog"]`. `<ButcherChart chartId: string; cuts: Cut[]; highlight?: number[]; onSelect?: (cutId: string) => void />`. `localName(names: Names, language: string) -> string`. `catalogRoutes: RouteObject[]`.

- [ ] **Step 1: Failing tests:** `/animals` shows "Manzo" first and a custom "Cinghiale" last with the generic sprite (`stubFetch`); choosing "Manzo" navigates to `/animals/beef`; signed out → welcome (route test with `/api/me` 401); home shows "Sfoglia i tagli"/"Browse cuts" linking to `/animals` and still greets "Matteo"; `ButcherChart` with `highlight=[7]` sets the highlighted class on `[data-cut="7"]`, Enter on an area calls `onSelect("beef-italian-7")`, areas have `role="link"` and the cut name as `aria-label`; the chart's fills reference only `var(--chart-` (dark theme follows the tokens).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4:** `pnpm test && pnpm lint && pnpm build` → PASS. **Commit.**

### Task 13: [low-and-slow-cooking-lab-ei9.13] Animal page (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.13 add-meat-catalog: add animal page`.

**Files:** Create `components/AnimalPage.tsx` (+ css), `components/CutList.tsx`, `styleChoice.ts` (`readStyle(): string | null`, `saveStyle(style: string): void`, both in `try/catch`). Modify `routes.tsx`, locales. Tests next to each.

- [ ] **Step 1: Failing tests:** tapping area 7 on `/animals/beef` (Italian) opens `/cuts/beef-italian-7`; the list shows every cut of the chart including offal and the whole animal; picking "Americano" on beef then opening `/animals/pork` shows `pork-american`; English interface with no stored style opens `beef-american`; a custom animal page shows the list, no style selector and no chart; `sessionStorage` throwing still renders.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4:** `pnpm test && pnpm lint` → PASS. **Commit.**

### Task 14: [low-and-slow-cooking-lab-ei9.14] Cut page (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.14 add-meat-catalog: add cut page`.

**Files:** Create `components/CutPage.tsx` (+ css). Modify `routes.tsx`, locales. Test next to it.

- [ ] **Step 1: Failing tests:** `/cuts/beef-italian-7` shows name, number 7, "Manzo", "Italiano", synonyms, and the chart with `[data-cut="7"]` highlighted; `/cuts/chicken-italian-7` highlights `5` and `6`; a `404` cut shows the error page with `404`; a custom cut without area shows no chart.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (highlight = own number if `has_area`, else the numbers of `parts` looked up in the chart's cuts). **Step 4:** `pnpm test && pnpm lint` → PASS. **Commit.**

### Task 15: [low-and-slow-cooking-lab-ei9.15] Add, rename, delete (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.15 add-meat-catalog: add, rename and delete additions`.

**Files:** Create `components/NameForm.tsx` (+ css; props `{ label: string; initial?: string; onSubmit: (name: string) => Promise<unknown>; onDone: (result) => void }`, `maxLength=60`, shows the `409` message with a link built from `error.existing`: animal → `/animals/<id>`, cut → `/cuts/<id>`), `hooks/useCatalogMutations.ts` (each mutation invalidates `CATALOG_QUERY_KEY`). Modify `AnimalsPage`, `AnimalPage`, `CutPage`, locales. Tests next to each.

- [ ] **Step 1: Failing tests:** "Aggiungi taglio" on `/animals/beef` (American) with "Spider steak" → it appears last in the list; adding "Brisket" on Italian beef → message plus link to `/cuts/beef-italian-7`; "Elimina" on a custom cut with `confirm` stubbed `true` → navigates to its animal and the cut is gone; catalog cut page has neither "Rinomina" nor "Elimina".
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4:** `pnpm test && pnpm lint` → PASS. **Commit.**

### Task 16: [low-and-slow-cooking-lab-ei9.16] Search and add-from-search (fe)

Worktree `.worktrees/add-meat-catalog/fe`. Commit: `low-and-slow-cooking-lab-ei9.16 add-meat-catalog: add catalog search`.

**Files:** Create `components/CatalogSearch.tsx` (+ css), `components/ChartPicker.tsx`, `hooks/useDebounced.ts` (`useDebounced<T>(value: T, ms: number): T`). Modify `AnimalsPage`, locales. Tests next to each (fake timers, `act(() => vi.advanceTimersByTimeAsync(300))`).

- [ ] **Step 1: Failing tests:** typing "petto" shows "Punta di petto · Manzo · Italiano"; choosing a result opens its page; "cinghiale" with `exact:false` offers both adds, "add as animal" posts and navigates to the new animal; "spider steak" → "add as cut", pick "Manzo · Americano" → posts to `/api/catalog/charts/beef-american/cuts` and opens the cut; `exact:true` shows no add offers; a slow response for "pet" arriving after "petto"'s does not replace it.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (query key `["catalog","search",q]`, `placeholderData: keepPreviousData`, enabled only for trimmed 1..60). **Step 4:** `pnpm test && pnpm lint && pnpm build` → PASS. **Commit.**

### Task 17: [low-and-slow-cooking-lab-ei9.17] End-to-end check against a running be (fe)

Worktree `.worktrees/add-meat-catalog/fe` (no code unless a defect is found; defects become beads bugs). Commit: none, or `low-and-slow-cooking-lab-ei9.17 add-meat-catalog: <fix>` for a fix in scope.

- [ ] **Step 1:** start PostgreSQL, `uv run alembic upgrade head`, the mock provider and the be from `.worktrees/add-meat-catalog/be`, `pnpm dev` from the fe worktree.
- [ ] **Step 2:** with Playwright (Chromium in `/ms-playwright`), walk: sign in → "Browse cuts" → beef Italian and American → tap an area → search "brisket" → add "Cinghiale" and its cut "Coscia" → add "Spider steak" to American beef, rename, delete → open chicken Italian "Coscia" with both parts highlighted. Every step as the specs say.
- [ ] **Step 3:** screenshot the eight charts in light and dark (`colorScheme`) into the orchestrator scratchpad for the user's approval at verify. Report the paths.
