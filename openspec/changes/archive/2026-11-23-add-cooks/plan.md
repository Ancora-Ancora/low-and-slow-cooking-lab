# add-cooks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A signed-in user keeps their cooks (create, read, edit, delete, cooked again, favorite, custom order, search), sees them on the home and on a cut's page, picks a cut for a new cook from the butcher chart, chooses metric or US display units, and keeps the screen awake on a cook's page.

**Architecture:** be gets a `cooks` feature package (`router` → `service` → `repository`/`models`) under `protected_router`, one migration (`cooks` table, `users.units`), `units` on `/api/me`, and an in-use check in the catalog deletes. fe gets a `cooks` feature that owns `/` and the cook pages, a `shared/units/` module, a units selector in the account menu, butcher chart miniatures and pick mode in the catalog, and a slot on the cut page filled by the cooks feature.

**Tech Stack:** be: Python 3.13, FastAPI, SQLAlchemy 2, Alembic, PostgreSQL, pytest, ruff, uv. fe: React 19, Vite, TypeScript 6, TanStack Query, React Router (data mode), openapi-fetch, Vitest + Testing Library, `@dnd-kit/core` + `@dnd-kit/sortable` (new), pnpm 10.

**Spec:** `openspec/changes/add-cooks/proposal.md`, `openspec/changes/add-cooks/specs/` (cooks, display-units, app-shell, meat-catalog, custom-cuts, user-accounts) and `openspec/changes/add-cooks/design.md` (its `## Contract: fe -> be` first). The OpenSpec change is the binding authority; this plan only fixes names and tests. Glossary: `GLOSSARY.md` § Cooking. ADRs: 0004, 0005, 0006, 0008.

## Global Constraints

- Code only in `.worktrees/add-cooks/be` and `.worktrees/add-cooks/fe`, branch `change/add-cooks`. One commit per task, message exactly as the task states, ending with the attribution lines `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01S688JZdkjMR1be1LrjV9fj`.
- Everything written to the repos is in English.
- Follow each repo's `CLAUDE.md` (layout, dependency rules, patterns). be: new routers under `protected_router`; services raise domain errors, never `HTTPException`; DB endpoints are plain `def` with `SessionDep`; never return 502/503/504. fe: a feature imports only from `shared/`; only `features/<x>/api.ts` calls the HTTP client; no literal JSX text (all strings in `src/locales/{en,it}.json`, same keys); never edit `schema.d.ts` by hand.
- After any be API change: `uv run python -m low_and_slow_be.export_openapi` and commit `openapi.json`. In fe tasks consuming it: `API_SCHEMA=../be/openapi.json pnpm gen:api`, commit `schema.d.ts`.
- Field ranges (spec "Cook text values have valid lengths", "Cook numbers and days have valid ranges"): name ≤ 60, method 1–40, notes ≤ 10000 (all trimmed; blank name or notes → `null`; control characters refused in name and method); `cooking_temperature_c` 0–500; `core_temperature_c` 0–150; `cooking_time_min` 1–20160 (int); `weight_kg` 0.01–200; `rating` int 1–5; `last_cooked` ≤ server UTC date + 1 day.
- Stored precision: temperatures `numeric(5,2)`, weight `numeric(6,3)`. Display: °F whole, °C one decimal, lb two decimals, kg three, trailing zeros dropped; time `12 h 30 min`.
- Methods are the same when `name_key` (`catalog/keys.py`) is equal; search uses `search_key`.
- Gates before every commit: be `uv run pytest`, `uv run ruff check`, `uv run ruff format --check`; fe `pnpm test`, `pnpm lint`, `pnpm format:check`, `npx tsc -b`.

## Review Focus

1. **Edit and save unchanged must not drift values.** Opening the edit form of a cook stored at 107.22 °C and saving without touching it keeps 107.22 (metric users) and still shows 225 °F (US users). The form prefills inputs at storage precision, not display precision. Test in Task 11.
2. **Empty optional number fields send `null`, never `0` or `NaN`.** Test in Task 11.
3. **A user east of UTC just after midnight can log "today".** `last_cooked` = server UTC date + 1 is accepted, + 2 refused. Test in Task 3.
4. **`%` or `_` in the search text matches literally**, not everything. Test in Task 6.
5. **`PATCH /api/cooks/{id}` with `cut_id: null` or `method: null` answers `422`, not 500.** Test in Task 3.

---

## be tasks (worktree `.worktrees/add-cooks/be`)

### Task 1: [low-and-slow-cooking-lab-xs1.1] Cooks ORM model and migration: cooks table, users.units

**Commit:** `low-and-slow-cooking-lab-xs1.1 add-cooks: cooks table and users.units`

**Files:**
- Create: `src/low_and_slow_be/cooks/__init__.py`, `src/low_and_slow_be/cooks/models.py`, `migrations/versions/<rev>_add_cooks_and_user_units.py`, `tests/test_cooks_models.py`
- Modify: `src/low_and_slow_be/models.py` (import `cooks.models`), `src/low_and_slow_be/accounts/models.py` (`units`), `CLAUDE.md` § Layout (the `cooks/` package; extend it in later tasks)

**Interfaces:**
- Produces: `class Cook(Base)`, `__tablename__ = "cooks"`, columns `id: uuid.UUID` (pk, default `uuid4`), `owner_id` (FK `users.id` `ondelete="CASCADE"`, index), `cut_id: str` (FK `cuts.id`, **no `ondelete`** = `NO ACTION`, index), `name: str | None`, `method: str`, `method_key: str`, `name_search: str`, `method_search: str`, `notes_search: str` (the three `*_search` columns are `''` when the source is null), `cooking_temperature_c: Decimal | None` `Numeric(5,2)`, `cooking_time_min: int | None`, `core_temperature_c: Decimal | None` `Numeric(5,2)`, `weight_kg: Decimal | None` `Numeric(6,3)`, `notes: str | None`, `rating: int | None` `SmallInteger`, `favorite: bool`, `position: int`, `last_cooked: date`, `created_at`, `updated_at` (`DateTime(timezone=True)`). Check constraints named `rating_range`, `cooking_temperature_range`, `core_temperature_range`, `cooking_time_range`, `weight_range` with the Global Constraints ranges. `User.units: Mapped[str]`, `server_default="metric"`, check `units IN ('metric','us')` named `units`.

- [ ] **Step 1: Write failing DB tests** in `tests/test_cooks_models.py`:
  - `test_rating_check_refuses_six`: insert a `Cook` with `rating=6` → `sqlalchemy.exc.IntegrityError` on flush.
  - `test_user_units_default_metric`: a new user row reads `units == "metric"`.
  - `test_deleting_user_with_cook_of_custom_cut`: user with a custom animal, custom cut (via `tests/catalog_factory.py`) and a `Cook` of that cut; `db.delete(user)`; flush succeeds; neither the cook nor the cut exists.
  - `test_cut_in_use_cannot_be_deleted_directly`: deleting the `Cut` row of a cook raises `IntegrityError`.
- [ ] **Step 2: Run** `uv run pytest tests/test_cooks_models.py -v` → FAIL (no module).
- [ ] **Step 3: Implement** the model, `User.units`, and the Alembic revision (autogenerate, then review: `cooks` with its constraints and indexes, `users.units` with server default and check; downgrade drops both).
- [ ] **Step 4: Run** `uv run pytest` → all pass, including the migration drift and reversibility tests.
- [ ] **Step 5: Commit.**

### Task 2: [low-and-slow-cooking-lab-xs1.2] Units on GET/PATCH /api/me, optional language and units

**Commit:** `low-and-slow-cooking-lab-xs1.2 add-cooks: display units on /api/me`

**Files:** Modify `src/low_and_slow_be/accounts/{schemas,service,router}.py`, `tests/test_me.py`, `openapi.json`.

**Interfaces:**
- Produces: `Units = Literal["metric", "us"]`; `Me(display_name, language: Language | None, units: Units)`; `MeUpdate(language: Language | None = None, units: Units | None = None)` with a `model_validator(mode="after")` raising `ValueError("give language or units")` when both are `None`; `service.update_me(db, user, language: Language | None, units: Units | None) -> User` (replaces `set_language`; changes only non-`None` values).

- [ ] **Step 1: Failing tests** in `tests/test_me.py`: update the two existing exact-body asserts to include `"units": "metric"`; add `test_units_of_new_user_metric`, `test_patch_units_keeps_language` (language `it`, PATCH `{"units": "us"}` → 200, `units == "us"`, `language == "it"`, later GET agrees), `test_patch_unsupported_units` (`imperial` → 422, `errors` has a `loc` ending in `units`), `test_patch_empty_body_422`.
- [ ] **Step 2: Run** `uv run pytest tests/test_me.py -v` → FAIL.
- [ ] **Step 3: Implement**; re-export `openapi.json`.
- [ ] **Step 4: Run** `uv run pytest` → PASS (OpenAPI snapshot updated with the export).
- [ ] **Step 5: Commit.**

### Task 3: [low-and-slow-cooking-lab-xs1.3] Cook CRUD endpoints: POST, GET, PATCH, DELETE /api/cooks

**Commit:** `low-and-slow-cooking-lab-xs1.3 add-cooks: cook create, read, edit and delete`

**Files:**
- Create: `src/low_and_slow_be/cooks/{schemas,repository,service,router}.py`, `tests/cooks_factory.py`, `tests/test_cooks_crud.py`
- Modify: `src/low_and_slow_be/api.py` (include `cooks_router` in `protected_router`), `src/low_and_slow_be/core/errors.py`, `src/low_and_slow_be/catalog/service.py` (batch `cut_details`), `openapi.json`, `CLAUDE.md` § Layout

**Interfaces:**
- Consumes: `Cook` model (Task 1); `catalog.keys.name_key`, `search_key`; `catalog.repository.cut(db, user_id, cut_id)`; `core.clock.get_clock`.
- Produces:
  - `core/errors.py`: `class Unprocessable(DomainError)`, `status_code = 422`, `__init__(self, detail: str, field: str)`; its handler answers Problem Details with `errors=[ValidationErrorItem(loc=["body", field], msg=detail, type="value_error")]`.
  - `catalog/service.py`: `cut_details(db, user, cut_ids: list[str]) -> dict[str, schemas.CutDetail]` (batched: one query per kind, not per cut); `get_cut` may use it.
  - `cooks/schemas.py`: `Cook`, `CookCreate`, `CookUpdate` (`model_config = ConfigDict(extra="forbid")`), exactly the contract shapes. Field validators apply trimming, blank→`None`, lengths and control characters (`catalog.schemas.has_control_char`); `Field(ge=..., le=...)` for the ranges. `CookUpdate` refuses explicit `null` for `cut_id` and `method`.
  - `cooks/repository.py`: `visible_cook(db, user_id, cook_id: str) -> Cook | None` (`None` for a non-UUID string, no query), `next_position(db, user_id) -> int` (`max + 1`, 1 for none), `lock_user(db, user_id) -> None` (`SELECT ... FOR UPDATE` on `users`), `method_spelling(db, user_id, method_key, exclude_id: uuid.UUID | None) -> str | None`.
  - `cooks/service.py`: `create_cook(db, user, body: CookCreate, today: date) -> schemas.Cook`, `get_cook(db, user, cook_id) -> schemas.Cook`, `update_cook(db, user, cook_id, body: CookUpdate) -> schemas.Cook` (applies only `body.model_fields_set`), `delete_cook(db, user, cook_id) -> None`. `today` = `clock().date()` in UTC; `last_cooked > today + 1 day` → `Unprocessable(..., "last_cooked")`; invisible cut → `Unprocessable(..., "cut_id")`; other user's or unknown cook → `NotFound`. Every save recomputes `method_key`, `method` (D2 spelling) and the three `*_search` columns. Create calls `lock_user` then `next_position`.
  - `cooks/router.py`: `cooks_router = APIRouter(prefix="/cooks", tags=["cooks"])`; `POST ""` 201, `GET/PATCH/DELETE "/{cook_id}"` (DELETE 204).
  - `tests/cooks_factory.py`: `make_cook(db, user, cut_id: str = "beef-italian-12", **values) -> Cook` (look up the actual catalog id of "Punta di petto" in the migrations and use it).

- [ ] **Step 1: Failing tests** in `tests/test_cooks_crud.py`, one per spec scenario named in the beads issue's acceptance, plus:
  - `test_last_cooked_tomorrow_utc_accepted` / `test_last_cooked_two_days_ahead_refused` (Review Focus 3, clock overridden via `get_clock`);
  - `test_patch_null_cut_or_method_422` (Review Focus 5);
  - `test_patch_last_cooked_422` (extra field);
  - `test_method_spelling_excludes_self`: editing the only "Smoker" cook to "smoker" stores "smoker".
  Key asserts: create → 201, `favorite is False`, `rating is None`, `cut.chart.animal.id == "beef"`, `cut.chart.style.id == "italian"`; another user → 404 on GET, PATCH and DELETE.
- [ ] **Step 2: Run** `uv run pytest tests/test_cooks_crud.py -v` → FAIL.
- [ ] **Step 3: Implement**; re-export `openapi.json`.
- [ ] **Step 4: Run** `uv run pytest` → PASS, `test_protected_routes.py` included.
- [ ] **Step 5: Commit.**

### Task 4: [low-and-slow-cooking-lab-xs1.4] POST /api/cooks/{id}/cooked-again

**Commit:** `low-and-slow-cooking-lab-xs1.4 add-cooks: cooked again`

**Files:** Modify `cooks/{schemas,service,router}.py`, `openapi.json`; Create `tests/test_cooks_cooked_again.py`.

**Interfaces:**
- Produces: `CookedAgain(day: date, rating: int | None (1..5), notes: str | None)`; `service.cooked_again(db, user, cook_id, body: CookedAgain, today: date) -> schemas.Cook`. `last_cooked = max(last_cooked, day)`. Rating and notes change only if in `model_fields_set`; notes are trimmed, blank → `None`. The `day` range is the same as `last_cooked`.

- [ ] **Step 1: Failing tests:** `test_cooked_again_moves_forward_and_sets_rating`, `test_earlier_day_keeps_last_cooked`, `test_without_notes_keeps_notes`, `test_cooked_again_future_day_422`, `test_cooked_again_other_user_404`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**, re-export. **Step 4: Run** `uv run pytest` → PASS. **Step 5: Commit.**

### Task 5: [low-and-slow-cooking-lab-xs1.5] GET /api/cooks orders, favorite positions, PUT /api/cooks/order

**Commit:** `low-and-slow-cooking-lab-xs1.5 add-cooks: cook list orders and custom order`

**Files:** Modify `cooks/{schemas,repository,service,router}.py`, `core/errors.py` (if needed), `openapi.json`; Create `tests/test_cooks_order.py`.

**Interfaces:**
- Produces: `CookListOrder = Literal["custom", "last_cooked", "rating"]`; `CookOrder(ids: list[str])`; `service.list_cooks(db, user, order: CookListOrder, q: str | None = None, animal: str | None = None, method: str | None = None, cut: str | None = None) -> list[schemas.Cook]` (Task 6 fills the filters; here only `order`); `service.set_order(db, user, ids: list[str]) -> None`. Order clauses: custom `favorite DESC, position, created_at`; last cooked `last_cooked DESC` + custom; rating `rating DESC NULLS LAST` + custom. A `favorite` change in `update_cook` calls `lock_user` and takes `next_position`. `set_order`: `lock_user`; the id set ≠ the user's cook ids (as strings), or duplicates → `Conflict`; a non-favorite before a favorite → `Unprocessable(..., "ids")`; else positions `1..n`.
- Router: `GET ""` with `order: CookListOrder = "custom"`; `PUT "/order"` 204, declared **before** `/{cook_id}`.

- [ ] **Step 1: Failing tests:** one per scenario (favorites first; rating with unrated last; last cooked); `test_new_cook_last_among_others`; `test_mark_favorite_goes_last_among_favorites`; `test_set_order` (204, new order read back); `test_set_order_stale_409`; `test_set_order_favorite_after_other_422`; `test_list_without_session_401`; `test_concurrent_set_order` (two threads, two DB sessions on the test engine, each `PUT` a different permutation; afterwards positions are exactly `1..n`; follow the existing concurrency test of `next_cut_number` in `tests/test_catalog_add.py`).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**, re-export. **Step 4: Run** `uv run pytest` → PASS. **Step 5: Commit.**

### Task 6: [low-and-slow-cooking-lab-xs1.6] Cook search and filters, GET /api/cooks/facets

**Commit:** `low-and-slow-cooking-lab-xs1.6 add-cooks: cook search, filters and facets`

**Files:** Modify `cooks/{schemas,repository,service,router}.py`, `openapi.json`; Create `tests/test_cooks_search.py`.

**Interfaces:**
- Consumes: `catalog.repository.like_pattern(text)` (escapes `%`/`_`); `catalog.models.NameKey`, `Cut`, `ButcherChart`.
- Produces: `GET ""` gains `q` (validated like the catalog's `_trimmed_query`: trimmed, 1..60, no control characters → 422 naming `q`), `animal`, `method`, `cut` query params. Repository `search_filter(skey)`: a disjunction of `name_search`/`method_search`/`notes_search LIKE`, or `EXISTS` on `name_keys` with `cut_id = cooks.cut_id` or `animal_id` = the chart's animal (design D3). An empty `search_key(q)` → `[]`. `method` filters by `method_key == name_key(method)`; `animal` by the chart's `animal_id`; `cut` by `cut_id`. `CookFacets(animals: list[AnimalRef], methods: list[str])`; `service.facets(db, user) -> CookFacets`: animals in catalog order then custom by `created_at`; methods grouped by `method_key`, most used first, then alphabetical by key. `GET "/facets"` declared before `/{cook_id}`.

- [ ] **Step 1: Failing tests:** one per scenario (synonym "brisket" finds a "Punta di petto" cook; notes "un'ora di riposo, così è più tenero" found by "PIU TENERO"; animal beef + method "smoker" filter; 61-char `q` → 422; facets beef and pork with "Smoker" once), plus `test_search_percent_is_literal` (Review Focus 4: `q="%"` finds only a cook whose notes contain `%`), `test_search_finds_renamed_custom_cut` (rename via `PATCH /api/catalog/cuts/{id}`, then search by the new name), `test_unknown_filter_ids_empty`, `test_filter_by_cut`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**, re-export. **Step 4: Run** `uv run pytest` → PASS. **Step 5: Commit.**

### Task 7: [low-and-slow-cooking-lab-xs1.7] Refuse deleting additions used by cooks (409 cooks_in_use)

**Commit:** `low-and-slow-cooking-lab-xs1.7 add-cooks: refuse deleting additions used by cooks`

**Files:** Modify `core/errors.py`, `catalog/service.py`, `cooks/repository.py`, `openapi.json`; Create `tests/test_catalog_in_use.py`.

**Interfaces:**
- Produces: `ProblemDetails.cooks_in_use: int | None = None`; `Conflict(detail, existing=None, cooks_in_use: int | None = None)`; `problem_response(..., cooks_in_use=None)` emits it only on 409; `cooks.repository.count_for_cuts(db, user_id, cut_ids: list[str]) -> int`. `delete_cut` counts `[cut_id]`; `delete_animal` counts every cut of the animal's charts; a count > 0 raises `Conflict("Used by cooks", cooks_in_use=n)` before any delete.

- [ ] **Step 1: Failing tests:** cut used by two cooks → 409, body `cooks_in_use == 2`, cut still readable; animal whose cut one cook uses → 409 `cooks_in_use == 1`, animal and cut still readable; a 409 duplicate still has no `cooks_in_use`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**, re-export. **Step 4: Run** `uv run pytest` → PASS, existing `tests/test_catalog_edit.py` included. **Step 5: Commit.**

---

## fe tasks (worktree `.worktrees/add-cooks/fe`)

Component tests stub `fetch` and render with `renderWithProviders` + `createMemoryRouter`; pages under `RequireUser` get `Me` through the outlet context. A test helper `src/test/me.ts` `meFixture(overrides?: Partial<Me>): Me` (created in Task 9) returns `{ display_name: "Matteo", language: "it", units: "metric" }`.

### Task 8: [low-and-slow-cooking-lab-xs1.8] Move AnimalSprite, localName, useDebounced to shared; add dnd-kit

**Commit:** `low-and-slow-cooking-lab-xs1.8 add-cooks: shared catalog helpers and pick links`

**Files:**
- Move: `features/catalog/localName.ts(+test)` → `shared/catalog/localName.ts`; `features/catalog/components/AnimalSprite.tsx(+css)` and `features/catalog/drawings/sprites/` → `shared/catalog/AnimalSprite.tsx` and `shared/catalog/sprites/`; `features/catalog/hooks/useDebounced.ts(+test)` → `shared/hooks/useDebounced.ts`.
- Create: `src/shared/catalog/pick.ts(+test)`
- Modify: every importer; `package.json`/`pnpm-lock.yaml` (`pnpm add @dnd-kit/core @dnd-kit/sortable @dnd-kit/utilities`); `CLAUDE.md` § Layout.

**Interfaces:**
- Produces: `shared/catalog/localName.ts` `localName(names: { it: string; en: string }, language: string): string`; `shared/catalog/AnimalSprite.tsx` `AnimalSprite({ animal }: { animal: { id: string; custom: boolean } })`; `shared/hooks/useDebounced.ts` `useDebounced<T>(value: T, ms: number): T`. Types come from `shared/api/schema`, not from `features/catalog/api`.
  - `shared/catalog/pick.ts`: `PICK_PARAM = "pick"`, `type Pick = { cook?: string }`; `pickCutHref(cookId?: string): string` → `"/animals?pick=cook"` or `"/animals?pick=cook&cook=<id>"`; `readPick(params: URLSearchParams): Pick | null`; `pickedCutHref(cutId: string, pick: Pick): string` → `/cooks/new?cut=<id>` or `/cooks/<cook>/edit?cut=<id>`; `withPick(path: string, pick: Pick | null): string` (keeps the query on catalog links).

- [ ] **Step 1: Move and update imports** (`git mv` to keep history); fix any test that globbed the sprite path. Write `pick.test.ts` (each helper, both `Pick` shapes) and `pick.ts`.
- [ ] **Step 2: Run** `pnpm test`, `pnpm lint`, `npx tsc -b` → PASS, `claude-md.test.ts` included.
- [ ] **Step 3: Commit.**

### Task 9: [low-and-slow-cooking-lab-xs1.9] shared/units module and units selector in the account menu

**Commit:** `low-and-slow-cooking-lab-xs1.9 add-cooks: display units and their selector`

**Files:**
- Create: `src/shared/units/units.ts`, `src/shared/units/units.test.ts`, `src/features/account/hooks/useUnits.ts`, `src/test/me.ts`
- Modify: `src/shared/api/schema.d.ts` (gen), `src/features/account/api.ts`, `src/features/account/components/AccountMenu.tsx(+test)`, locales, `CLAUDE.md` § Layout

**Interfaces:**
- Produces, `shared/units/units.ts`:
  - `type Units = "metric" | "us"`; `type MeasureField = "cooking_temperature_c" | "core_temperature_c" | "weight_kg"`.
  - `toShown(field, stored: number, units): number`: °F 0 decimals, °C 1, lb 2, kg 3.
  - `toInput(field, stored: number, units): number`: °F 0, °C 2, lb 2, kg 3. The form prefills with this (Review Focus 1).
  - `toStored(field, input: number, units): number`: to °C rounded to 2 decimals, to kg rounded to 3.
  - `formatMeasure(field, stored, units, locale: string): string`: e.g. `"225 °F"`, `"107,2 °C"` in `it`; trailing zeros dropped (`Intl.NumberFormat` with `maximumFractionDigits`).
  - `formatDuration(min: number): string`: `"12 h 30 min"`, `"45 min"`, `"2 h"`.
  - `rangeIn(field, units): [number, number]`: the metric ranges of Global Constraints converted (°F rounded to whole, lb to 2 decimals).
- `features/account/api.ts`: `setUnits(units: Units): Promise<Me>`. `hooks/useUnits.ts`: `useSetUnits()` mutation writing its result to `ME_QUERY_KEY`.
- AccountMenu: a radio group labelled by `account.units.label` with `account.units.metric` = "Metric (°C, kg)" / "US (°F, lb)" (`it`: "Metrico (°C, kg)" / "USA (°F, lb)").

- [ ] **Step 1: Failing tests:** `units.test.ts`: `toShown("cooking_temperature_c", 107.22, "us") === 225`; `formatMeasure("weight_kg", 2.5, "metric", "en") === "2.5 kg"`; `formatDuration(750) === "12 h 30 min"`; `toStored("cooking_temperature_c", 225, "us") === 107.22`; `toShown("cooking_temperature_c", toStored("cooking_temperature_c", 225, "us"), "us") === 225`; `toInput("cooking_temperature_c", 107.22, "metric") === 107.22`; `rangeIn("core_temperature_c", "us")` is `[32, 302]`. `AccountMenu.test.tsx`: the selector shows the current choice; choosing US sends `PATCH /api/me` `{"units":"us"}` and the radio follows the answer; the existing sign-out and no-menu tests still pass.
- [ ] **Step 2: Run** `pnpm test src/shared/units src/features/account` → FAIL.
- [ ] **Step 3: Implement** (regenerate `schema.d.ts` first).
- [ ] **Step 4: Run** the gates → PASS.
- [ ] **Step 5: Commit.**

### Task 10: [low-and-slow-cooking-lab-xs1.10] features/cooks: api, hooks and CookPage

**Commit:** `low-and-slow-cooking-lab-xs1.10 add-cooks: cook page`

**Files:**
- Create: `src/features/cooks/api.ts(+test)`, `src/features/cooks/hooks/useCooks.ts`, `src/features/cooks/components/CookPage.tsx(+css, +test)`, `src/features/cooks/components/Flames.tsx` (read-only rating), `src/features/cooks/routes.tsx`
- Modify: `src/app/router.tsx`, `schema.d.ts` (gen), locales, `CLAUDE.md` § Layout

**Interfaces:**
- Produces:
  - `api.ts`: types `Cook`, `CookCreate`, `CookUpdate`, `CookedAgain`, `CookFacets`, `CookListOrder`; `type CookListParams = { order?: CookListOrder; q?: string; animal?: string; method?: string; cut?: string }`; `listCooks(params)`, `getCook(id)`, `createCook(body)`, `updateCook(id, body)`, `cookedAgain(id, body)`, `deleteCook(id)`, `setCookOrder(ids: string[])`, `getCookFacets()`.
  - `hooks/useCooks.ts`: `COOKS_QUERY_KEY = ["cooks"] as const`; `useCooks(params)` key `[...COOKS_QUERY_KEY, "list", params]`, `placeholderData: keepPreviousData`; `useCook(id)` key `[..., "cook", id]`, `throwOnError` except 401 (as `useCut`); `useCookFacets()` key `[..., "facets"]`; `useUpdateCook(id)`, `useDeleteCook(id, leave: () => void)` (same pattern as the catalog's `useDelete`: `leave()` only after success, queries dropped on unmount). Every mutation invalidates `COOKS_QUERY_KEY`.
  - `cookName(cook: Cook, language: string): string` in `features/cooks/cookName.ts`: `cook.name ?? localName(cook.cut.names, language)`.
  - `routes.tsx`: `cooksRoutes: RouteObject[]` with `{ path: "cooks/:cookId", element: <CookPage /> }` (Tasks 11 and 14 add more).
  - `CookPage`: reads `Me` with `useOutletContext<Me>()`; shows name, cut + animal (link `/cuts/<id>`), method, the measures it has via `formatMeasure`, the time via `formatDuration`, notes, `Flames`, last cooked (`Intl.DateTimeFormat(language, { dateStyle: "long" })` on the ISO day parsed as a local date), a favorite toggle button (`aria-pressed`) calling `updateCook(id, { favorite })`, "Edit" link to `/cooks/<id>/edit`, "Delete" (`window.confirm(t("cooks.page.confirmDelete"))`, then `navigate("/")`).

- [ ] **Step 1: Failing tests** `CookPage.test.tsx`: delete confirmed → `DELETE /api/cooks/<id>` sent and `/` shown; delete cancelled → no DELETE; unknown id (404) → the error page shows `404`; `units: "metric"` with English interface → "°C" and "kg" shown; `units: "us"` cook at 107.22 → "225 °F"; favorite toggle sends `PATCH` `{"favorite":true}`. `api.test.ts`: `listCooks({ order: "rating", q: "x" })` builds `/api/cooks?order=rating&q=x`.
- [ ] **Step 2: Run** `pnpm test src/features/cooks` → FAIL.
- [ ] **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 11: [low-and-slow-cooking-lab-xs1.11] CookFormPage: new and edit, method suggestions, units entry

**Commit:** `low-and-slow-cooking-lab-xs1.11 add-cooks: cook form`

**Files:**
- Create: `src/features/cooks/components/CookFormPage.tsx(+css, +test)`, `src/features/cooks/components/RatingInput.tsx`, `src/features/cooks/methods.ts(+test)`
- Modify: `routes.tsx` (`cooks/new`, `cooks/:cookId/edit`), `hooks/useCooks.ts` (`useCreateCook`), locales

**Interfaces:**
- Produces:
  - Consumes: `pickCutHref` (`shared/catalog/pick.ts`, Task 8).
  - `methods.ts`: `methodKey(text: string): string` (`normalize("NFKC")`, `toLocaleLowerCase("und")`, all whitespace removed); `methodSuggestions(userMethods: string[], starter: string[]): string[]` (user methods first, then starter entries whose key is not taken).
  - Starter list locale keys `cooks.methods.starter.{sousVide,smoker,oven,barbecue,kamado,slowCooker}`: en `sous-vide, smoker, oven, barbecue, kamado, slow cooker`; it `sous-vide, affumicatore, forno, barbecue, kamado, slow cooker`.
  - `CookFormPage`: new mode reads `?cut=` (no cut → link to `pickCutHref()`), fetches the cut with `GET /api/catalog/cuts/{id}` through a cooks `api.ts` function `getCutForCook(id)` (a feature must not import the catalog's api); edit mode loads the cook, and `?cut=` overrides its cut. "Change cut" → `pickCutHref(cookId)`. Fields: name, method (`<input list>` + `<datalist>` from `useCookFacets().methods` and the starter list), the three measures in the user's units (inputs `type="number"`, `step` from the precision, prefilled with `toInput`, checked against `rangeIn` with a message showing the range and unit), cooking time as hours + minutes, notes, `RatingInput` (5 radio flames + "No rating"), last cooked (`type="date"`, `max` local today, default local today) **only when new**. Submit: empty number fields → `null` (Review Focus 2); measures through `toStored`; a create sends no absent optional field; navigate to `/cooks/<id>`. A `422` shows the field message under its field.

- [ ] **Step 1: Failing tests:** save a new cook with method "Smoker" → `POST /api/cooks` body has `method`, `last_cooked` = today, `cut_id`; then the cook page is shown; empty method → message, no request; edit form has no date field; starter list with no cooks (en) = the six entries; facets `["Smoker"]` → "Smoker" once; US user enters 225 °F → body `cooking_temperature_c: 107.22`; US user enters 400 °F core → range message with "°F", no request; `test_edit_unchanged_keeps_values` (Review Focus 1: metric cook 107.22 saved unchanged → PATCH sends 107.22; US user → still 107.22); `test_empty_numbers_send_null` (Review Focus 2: clearing weight on edit sends `weight_kg: null`). `methods.test.ts`: `methodKey("Slow  Cooker") === methodKey("slowcooker")`, `methodKey("sous-vide") !== methodKey("sous vide")`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 12: [low-and-slow-cooking-lab-xs1.12] CookedAgainDialog on CookPage

**Commit:** `low-and-slow-cooking-lab-xs1.12 add-cooks: cooked again dialog`

**Files:** Create `src/features/cooks/components/CookedAgainDialog.tsx(+test)`; modify `CookPage.tsx`, `hooks/useCooks.ts` (`useCookedAgain(id)`), locales.

**Interfaces:**
- Produces: `CookedAgainDialog({ cook, open, onClose }: { cook: Cook; open: boolean; onClose: () => void })`, a native `<dialog>` (`showModal()` in an effect; jsdom lacks it, so the test stubs `HTMLDialogElement.prototype.showModal/close`); fields: day (local today, editable), `RatingInput`, notes prefilled; "Confirm" sends `cookedAgain(id, { day, rating, notes })`, then closes; "Cancel" sends nothing.

- [ ] **Step 1: Failing tests:** confirm with today and four flames → `POST .../cooked-again` body `{ day: <today>, rating: 4, notes: <current> }` and the page shows four flames and today; cancel → no request.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 13: [low-and-slow-cooking-lab-xs1.13] useWakeLock state machine and toggle on CookPage

**Commit:** `low-and-slow-cooking-lab-xs1.13 add-cooks: keep the screen awake on a cook page`

**Files:** Create `src/features/cooks/hooks/useWakeLock.ts(+test)`, `src/features/cooks/components/WakeLockToggle.tsx`; modify `CookPage.tsx`, locales.

**Interfaces:**
- Produces: `type WakeLockState = "unsupported" | "requesting" | "active" | "waiting-for-tap" | "unavailable" | "off"`; `useWakeLock(): { state: WakeLockState; setOn: (on: boolean) => void }`, exactly the transitions of design D10. `WakeLockToggle` renders nothing for `unsupported`; a switch (`role="switch"`, `aria-checked`) labelled `cooks.wakeLock.label` ("Keep the screen on"); for `unavailable` the text `cooks.wakeLock.unavailable` = "Not available on this device" (`it`: "Non disponibile su questo dispositivo").

- [ ] **Step 1: Failing tests** with a fake `navigator.wakeLock` (`vi.stubGlobal` or `Object.defineProperty`; a sentinel with `release()`, `released` and `addEventListener("release")`): mount → `request("screen")` called, state `active`; `release` event while visible → requested again; `visibilitychange` to `visible` after a release → requested again; first request rejects `NotAllowedError` → `waiting-for-tap`, a `pointerdown` on `document` requests again → `active`; the retry also rejects → `unavailable`; `setOn(false)` → `sentinel.release()` called, `off`; no `wakeLock` in navigator → `unsupported` and the toggle is absent; unmount → sentinel released and listeners removed (a later `visibilitychange` makes no request).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 14: [low-and-slow-cooking-lab-xs1.14] CooksHomePage replaces features/home: cards, order, new cook

**Commit:** `low-and-slow-cooking-lab-xs1.14 add-cooks: home lists the cooks`

**Files:**
- Create: `src/features/cooks/components/CooksHomePage.tsx(+css, +test)`, `src/features/cooks/components/CookCard.tsx(+css)`, `src/features/cooks/orderChoice.ts(+test)`
- Delete: `src/features/home/`
- Modify: `routes.tsx` (`{ index: true, element: <CooksHomePage /> }`), `src/app/router.tsx` (drop `homeRoutes`), `app/router.test.tsx` if it asserted the greeting, locales (drop unused `home.*` keys), `CLAUDE.md` § Layout (remove `features/home/`)

**Interfaces:**
- Produces: `orderChoice.ts` `readOrder(): CookListOrder` (`localStorage` `lsl.cooks.order`, inside `try`, fallback `"custom"`), `saveOrder(order): void`. `CookCard({ cook, language, actions? }: { cook: Cook; language: string; actions?: ReactNode })`: a link to `/cooks/<id>` with `AnimalSprite`, `cookName`, the cut's local name + the animal's local name, the method, `Flames`, last cooked (`dateStyle: "medium"`). `CooksHomePage`: order selector (three radios), the list `useCooks({ order })`, the empty state (`cooks.home.empty` + "New cook" link), "Browse cuts" → `/animals`, a floating "New cook" link → `pickCutHref()` with `aria-label`. Task 15 adds search and chips; Task 16 adds reordering through `actions`.

- [ ] **Step 1: Failing tests:** unnamed cook of "Punta di petto" (it) → card shows "Punta di petto", "Manzo", "Smoker", 4 flames, the date, `[data-sprite="beef"]`; card click → cook page; no cooks → empty text and "New cook"; choosing rating then re-rendering a fresh router → the request has `order=rating`; "Browse cuts" → `/animals`; root `/` for a signed-in user shows the cooks.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 15: [low-and-slow-cooking-lab-xs1.15] Home search field and animal/method chips

**Commit:** `low-and-slow-cooking-lab-xs1.15 add-cooks: home search and filters`

**Files:** Modify `CooksHomePage.tsx(+test)`; create `src/features/cooks/components/CookFilters.tsx`; locales.

**Interfaces:**
- Produces: `CookFilters({ facets, animal, method, onChange })`: toggle chips (`aria-pressed`), one animal and one method at a time, chosen again to clear. The search field is debounced with `useDebounced(q, 300)`; the list params become `{ order, q?: trimmed or omitted, animal?, method? }`; `hasFilter = Boolean(q || animal || method)` is exported to the home's reorder logic.

- [ ] **Step 1: Failing tests** (fake timers per fe `CLAUDE.md`): facets with beef and pork → exactly two animal chips; typing "brisket" and advancing 300 ms → request with `q=brisket`, the list shows only what the stub returns; choosing the "Smoker" chip → `method=Smoker`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 16: [low-and-slow-cooking-lab-xs1.16] Home reordering: dnd-kit and move up/down

**Commit:** `low-and-slow-cooking-lab-xs1.16 add-cooks: reorder cooks on the home`

**Files:** Create `src/features/cooks/components/SortableCookList.tsx(+test)`, `src/features/cooks/reorder.ts(+test)`; modify `CooksHomePage.tsx`, `hooks/useCooks.ts` (`useSetCookOrder`), locales.

**Interfaces:**
- Produces: `reorder.ts` `moveWithinGroup(cooks: Cook[], id: string, to: number): Cook[]` (index inside the cook's own group; the other group is untouched) and `orderIds(cooks: Cook[]): string[]` (favorites first). `SortableCookList({ cooks, onReorder })`: two `SortableContext`s (favorites, others) with `verticalListSortingStrategy`; `TouchSensor` `{ delay: 250, tolerance: 5 }`, `PointerSensor`, `KeyboardSensor` with `sortableKeyboardCoordinates`; each card gets a drag handle plus "Move up"/"Move down" buttons (disabled at a group's ends). `useSetCookOrder(params)`: optimistic `setQueryData` on the list key, `PUT /api/cooks/order`, on `409` invalidate `COOKS_QUERY_KEY`. The home renders `SortableCookList` only when `order === "custom" && !hasFilter`, a plain list otherwise.

- [ ] **Step 1: Failing tests:** "Move up" on the second non-favorite → `PUT /api/cooks/order` with the swapped ids and the card first among the others; a later render from the refetched list keeps it; method chip active → no handle, no "Move up"/"Move down"; order `rating` → none either; a `409` answer → the list is refetched. `reorder.test.ts`: `moveWithinGroup` never crosses groups.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 17: [low-and-slow-cooking-lab-xs1.17] Animals page shows butcher chart miniatures

**Commit:** `low-and-slow-cooking-lab-xs1.17 add-cooks: butcher chart miniatures on the animals page`

**Files:** Modify `src/features/catalog/components/AnimalsPage.tsx(+css, +test)`.

**Interfaces:**
- Consumes: `ButcherChart` (`cuts={[]}` → no links), `readStyle()`, the animal's `charts`.
- Produces: a catalog tile shows `ButcherChart` for the chart whose `style.id` is `readStyle()`, or the interface language's style (`italian` for `it*`, `american` otherwise; reuse the existing choice logic of `AnimalPage`), falling back to the animal's first chart; the miniature is `aria-hidden`; custom animals keep `AnimalSprite`.

- [ ] **Step 1: Failing tests:** session style `american` → the beef tile contains the `beef-american` drawing (a `[data-cut]` element inside the tile, no `role="link"`); the "Manzo" tile opens the beef page; "Cinghiale" has `[data-sprite="custom"]` after the catalog tiles; signed out → welcome page (existing test).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 18: [low-and-slow-cooking-lab-xs1.18] Catalog pick mode for choosing a cook's cut

**Commit:** `low-and-slow-cooking-lab-xs1.18 add-cooks: pick a cut for a cook`

**Files:** Create `src/features/catalog/components/PickBanner.tsx`; modify `AnimalsPage.tsx`, `AnimalPage.tsx`, `CutList.tsx`, `CatalogSearch.tsx` and their tests, locales.

**Interfaces:**
- Consumes: `readPick`, `withPick`, `pickedCutHref` (`shared/catalog/pick.ts`, Task 8).
- Produces: with `readPick(searchParams)` non-null, tiles and links keep the query (`withPick`), the style switch keeps it, choosing a cut (area `onSelect`, a `CutList` row, a search result) navigates to `pickedCutHref(cutId, pick)`; `PickBanner` says `catalog.pick.banner` ("Pick a cut for your cook") with "Cancel" (back to `/` for a new cook, `/cooks/<id>/edit` otherwise). After "Add cut" in pick mode the new cut is in the list and pickable.

- [ ] **Step 1: Failing tests:** `/animals?pick=cook` → "Manzo" → area of "Punta di petto" → location `/cooks/new?cut=<id>`; list row of the whole chicken → `/cooks/new?cut=<id>`; on the beef page switching to American keeps `pick=cook`; add "Spider steak" and choose it → `/cooks/new?cut=<new id>`; `?pick=cook&cook=c1` → `/cooks/c1/edit?cut=<id>`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

### Task 19: [low-and-slow-cooking-lab-xs1.19] Cut page "Your cooks" slot and delete-in-use message

**Commit:** `low-and-slow-cooking-lab-xs1.19 add-cooks: cooks on the cut page`

**Files:** Create `src/features/cooks/components/CutCooks.tsx(+test)`; modify `src/features/catalog/routes.tsx`, `CutPage.tsx(+test)`, `AnimalPage.tsx` (delete of a custom animal), `src/shared/api/errors.ts` (`cooksInUse`), `src/app/router.tsx`, `routes.tsx` of cooks (export `CutCooks` through a non-component module if react-refresh complains), locales, `CLAUDE.md` § Layout.

**Interfaces:**
- Produces: `catalogRoutes(options?: { cutPageExtra?: ComponentType<{ cutId: string }> }): RouteObject[]` (now a function; update `app/router.tsx` and tests); `CutPage` renders `<Extra cutId={cut.id} />` under the facts; `CutCooks({ cutId })`: heading `cooks.cutCooks.title` ("Your cooks"), `useCooks({ cut: cutId, order: "last_cooked" })` as `CookCard`s, the empty text `cooks.cutCooks.empty`, and a link "New cook with this cut" → `/cooks/new?cut=<cutId>`. `ApiError.cooksInUse?: number` read from the problem body. A delete refused with `409` keeps the page and shows `catalog.edit.inUse` with `{{count}}` (plural forms in both locales).

- [ ] **Step 1: Failing tests:** two cooks of "Punta di petto" → listed, most recent first (request has `cut=<id>&order=last_cooked`); none → empty text; "New cook with this cut" → `/cooks/new?cut=<id>`; delete of "Spider steak" answered `409` `cooks_in_use: 2` → still on the cut page with "2 cooks"; the existing `CatalogEditing.test.tsx` scenarios (add cut, duplicate link, delete, no rename on catalog cut) pass.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** the gates → PASS. **Step 5: Commit.**

---

## Integration

### Task 20: [low-and-slow-cooking-lab-xs1.20] End-to-end check against a running be

**Worktree:** `.worktrees/add-cooks/fe` (with the be of `.worktrees/add-cooks/be`). **Commit:** none unless a defect is fixed; a defect becomes a beads bug (`/mra-build` step 9) with its own commit `<bug-id> add-cooks: <summary>`.

- [ ] **Step 1:** In the be worktree: `uv run alembic upgrade head` (dev DB), `uv run oidc-provider-mock --port 9400`, `uv run uvicorn low_and_slow_be.main:app --port 8000`; in the fe worktree `pnpm dev`.
- [ ] **Step 2:** A Playwright script in the session scratchpad (per `bd recall playwright-wsl`: `chromium.launch({ executablePath: '/ms-playwright/chromium_headless_shell-1254/chrome-headless-shell-linux64/chrome-headless-shell' })`) signs in through the mock and checks, in order: "New cook" → "Manzo" → an area → form → save → cook page; "Cooked again" with four flames; favorite on, then reorder on the home with "Move down"/"Move up"; home search by "brisket" finds it; account menu → US → the cook page shows °F; a custom cut with a cook → "Delete" → the in-use message.
- [ ] **Step 3:** Record the result (pass, or the bug ids) in the issue's close reason.

### Task 21: [low-and-slow-cooking-lab-xs1.21] Manual wake lock check on Chrome Android, installed app

**Human task, run by the controller with the user, not dispatched to a subagent.** **Commit:** none.

- [ ] **Step 1:** Ask the user to install the app on Chrome Android (HTTPS tunnel to the dev server, be `CLAUDE.md` § Sign-in for local development), open a cook page, wait past the device's sleep timeout, switch apps and come back, and wait again.
- [ ] **Step 2:** Record the device, Android and Chrome versions and the result with `bd update low-and-slow-cooking-lab-xs1 --append-notes "..."`; a failure becomes a beads bug.
