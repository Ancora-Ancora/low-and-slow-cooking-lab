# harden-cooks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the eleven `add-cooks` / `add-user-accounts` follow-ups: three API edges, one be module boundary, five fe flows.

**Architecture:** be changes stay in the Pydantic schemas, the cooks service and `core/`; fe changes stay inside `features/cooks`, `features/account`, `app/` and `shared/api`. The OpenAPI document is re-exported by the be tasks that change it and regenerated once in the fe (Task 5).

**Tech Stack:** be: Python, FastAPI, Pydantic v2, SQLAlchemy, pytest, ruff, uv. fe: React 19, React Router (data mode), TanStack Query, Vitest + Testing Library, pnpm 10; Playwright (`playwright-core`) for the committed e2e script.

**Spec:** `openspec/changes/harden-cooks/proposal.md`, `openspec/changes/harden-cooks/specs/` (cooks, user-accounts, app-shell, installable-app), `openspec/changes/harden-cooks/design.md` (decisions H1-H9 and `## Contract: fe -> be`). The OpenSpec change is the binding authority.

## Global Constraints

- Worktrees: be `.worktrees/harden-cooks/be`, fe `.worktrees/harden-cooks/fe`, branch `change/harden-cooks`. Never touch the main clones.
- Commit message: `<bd-id> harden-cooks: <summary>`, one commit per task, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Everything written to the repos is English.
- be: every API change re-exports `openapi.json` (`uv run python -m low_and_slow_be.export_openapi`) in the same commit; gates `uv run pytest`, `uv run ruff check`, `uv run ruff format --check`.
- fe: gates `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`; all UI text through `src/locales/{en,it}.json` (same keys); `claude-md.test.ts` requires every new module of `src/app/`, `src/shared/` and `src/features/cooks/` to be named in fe `CLAUDE.md` § Layout.
- Limits: `CookOrder.ids` at most **1000** items.
- Locale texts (design § UI): `offline.unreachable.title` = "Service unreachable" / "Servizio non raggiungibile"; `offline.unreachable.body` = "The server isn't answering right now. Try again in a moment." / "Il server non risponde in questo momento. Riprova tra poco."

## Review Focus

1. **React StrictMode double mount** (tests render in StrictMode): a draft read with "read and delete" on mount is gone by the second mount. The draft is therefore read without deleting it and dropped only on save, "New cook" and "Edit" (Task 6 pins it with a StrictMode render).
2. **Units switched between saving the draft and coming back:** the draft's inputs are in the old units. The draft stores its units and is ignored when they differ (Task 6 test).
3. **Malformed id in `PUT /api/cooks/order`** (`"not-a-uuid"`): must stay `409`, never a `500` from `uuid.UUID` (Task 2 test).
4. **Typing in the home search** must not push one history entry per key: back from the home after typing leaves the home in one step (Task 7 test with `replace`).
5. **Escape inside the language or units radio group** of the account menu still closes the menu and focuses its toggle (Task 9 test presses Escape with focus on a radio).

---

### Task 1: [low-and-slow-cooking-lab-efu.1] 1.1 Cooked again: null clears the rating

Worktree `.worktrees/harden-cooks/be`. Commit: `low-and-slow-cooking-lab-efu.1 harden-cooks: document that cooked again clears a null rating`.

**Files:**
- Modify: `src/low_and_slow_be/cooks/schemas.py` (`CookedAgain`, ~line 106)
- Modify: `openapi.json` (re-export)
- Test: `tests/test_cooks_cooked_again.py`

**Interfaces:** Produces the OpenAPI description of `CookedAgain.rating` / `notes` that Task 5 regenerates. No signature change.

- [ ] **Step 1: Write the tests** `test_cooked_again_with_null_rating_clears_it` (cook rated 4, POST `{"day": <today>, "rating": None}` → `200`, `body["rating"] is None`, a later GET also `None`) and `test_cooked_again_without_rating_keeps_it` (cook rated 4, POST `{"day": <today>}` → rating still `4`), with the file's existing fixtures.
- [ ] **Step 2: Run** `uv run pytest tests/test_cooks_cooked_again.py -v`. Expected: both PASS already (the behaviour exists, H1 only documents it). Record that in the report; they pin the behaviour.
- [ ] **Step 3: Document** on `CookedAgain`: docstring "Log another cooking day; `rating` and `notes` sent as null are cleared, absent ones are kept." and `Field(description=...)` on `rating` and `notes` saying the same, keeping their types (`Rating`, `Notes`).
- [ ] **Step 4: Re-export** `openapi.json`; run `uv run pytest` (full suite, snapshot included), `uv run ruff check`, `uv run ruff format --check`. Expected: all PASS.
- [ ] **Step 5: Commit** `schemas.py`, `openapi.json`, the test file.

### Task 2: [low-and-slow-cooking-lab-efu.2] 1.2 Order list: at most 1000 ids, compared as UUIDs

Worktree `.worktrees/harden-cooks/be`. Commit: `low-and-slow-cooking-lab-efu.2 harden-cooks: bound the order list and compare its ids as UUIDs`.

**Files:**
- Modify: `src/low_and_slow_be/cooks/schemas.py` (`CookOrder`), `src/low_and_slow_be/cooks/service.py` (`set_order`, line 149)
- Modify: `openapi.json`
- Test: `tests/test_cooks_order.py`

**Interfaces:** `CookOrder.ids: list[str] = Field(max_length=1000)`. `set_order(db, user, ids: list[str]) -> None` unchanged.

- [ ] **Step 1: Write the failing tests:**
  - `test_order_of_more_than_1000_ids_is_refused`: PUT with 1001 `str(uuid4())` → `422`, Problem Details whose `errors` names `ids`.
  - `test_order_with_upper_case_ids_is_accepted`: two non-favorite cooks, PUT their ids in reverse order with `.upper()` → `204`; GET `?order=custom` lists them in the new order.
  - `test_order_with_a_malformed_id_is_a_conflict`: the user's ids with one replaced by `"not-a-uuid"` → `409`.
- [ ] **Step 2: Run** `uv run pytest tests/test_cooks_order.py -v`. Expected: the 1001 and upper-case tests FAIL (`409` / `204` expected), the malformed one may already pass.
- [ ] **Step 3: Implement:** `max_length=1000` on `ids`. In `set_order`, before every comparison, canonicalise each id with `str(uuid.UUID(i))`; a `ValueError` raises the existing `Conflict("The list of cooks changed; reload it")`. Use the canonical list for the duplicate check, the favorites check and `set_positions`.
- [ ] **Step 4: Re-export** `openapi.json`; full suite, ruff check and format. Expected: PASS.
- [ ] **Step 5: Commit.**

### Task 3: [low-and-slow-cooking-lab-efu.3] 1.3 be module boundaries

Worktree `.worktrees/harden-cooks/be`. Commit: `low-and-slow-cooking-lab-efu.3 harden-cooks: move shared route pieces into core`. After Task 2.

**Files:**
- Create: `src/low_and_slow_be/core/params.py`
- Modify: `src/low_and_slow_be/core/errors.py` (line 162), `src/low_and_slow_be/catalog/router.py` (lines 10-40), `src/low_and_slow_be/cooks/router.py` (lines 5-25), `src/low_and_slow_be/api.py` (line 7, 36)
- Modify: `CLAUDE.md` § Layout (name `core/params.py`)
- Test: `tests/test_openapi_snapshot.py` (unchanged, must pass without re-export); new `tests/test_module_boundaries.py`

**Interfaces:**
- `core/params.py`: `SearchQuery = Annotated[str, Query(), AfterValidator(_trimmed_query)]` with `_trimmed_query` moved as is.
- `core/errors.py`: `PROBLEM_CONTENT` (renamed from `_PROBLEM_CONTENT`), `def problem_response(description: str) -> dict[str, Any]` returning `{"model": ProblemDetails, "description": description, "content": PROBLEM_CONTENT}`.

- [ ] **Step 1: Write the failing test** `test_no_feature_imports_another_features_router`: parse every `src/low_and_slow_be/<feature>/*.py` with `ast` and assert no `ImportFrom` of `low_and_slow_be.<other>.router` where `<other>` differs from `<feature>` (`api.py` and `main.py` excluded), and no import of a name starting with `_` from `low_and_slow_be.core`.
- [ ] **Step 2: Run** it. Expected: FAIL naming `cooks/router.py` (`SearchQuery`, `_PROBLEM_CONTENT`) and `catalog/router.py` (`_PROBLEM_CONTENT`).
- [ ] **Step 3: Move** `SearchQuery`, add `problem_response` and `PROBLEM_CONTENT`, replace every hand-built `{"model": ProblemDetails, "description": ..., "content": ...}` in the two routers and `api.py` with `problem_response(...)` (the catalog's local helper at line 14 goes). Do NOT re-export `openapi.json`.
- [ ] **Step 4: Run** the full suite (the snapshot test must pass on the unchanged `openapi.json`), ruff check and format, `tests/test_claude_md.py`. Expected: PASS.
- [ ] **Step 5: Commit.**

### Task 4: [low-and-slow-cooking-lab-efu.4] 1.4 `MeUpdate` refuses null

Worktree `.worktrees/harden-cooks/be`. Commit: `low-and-slow-cooking-lab-efu.4 harden-cooks: refuse a null language or units`.

**Files:**
- Modify: `src/low_and_slow_be/accounts/schemas.py` (`MeUpdate`, line 15), `openapi.json`
- Test: `tests/test_me.py`

**Interfaces:** `MeUpdate.language: Language = None`, `MeUpdate.units: Units = None` (no `| None` in the type, so the exported schema has no null). `update_me(db, user, language, units)` unchanged: absent fields reach it as `None`.

- [ ] **Step 1: Write the failing tests** `test_null_language_is_refused` (PATCH `{"language": None, "units": "us"}` → `422`, `errors` names `language`; a later GET still has the old `units`) and `test_null_units_is_refused` (PATCH `{"units": None}` → `422`, `errors` names `units`), plus `test_me_update_schema_is_not_nullable`: in `app.openapi()["components"]["schemas"]["MeUpdate"]["properties"]`, neither field has an `anyOf` with `{"type": "null"}`.
- [ ] **Step 2: Run** `uv run pytest tests/test_me.py -v`. Expected: the three FAIL.
- [ ] **Step 3: Implement:** drop `| None` from the two types; the model validator raises "give language or units" when `self.model_fields_set` is empty.
- [ ] **Step 4: Re-export** `openapi.json`; full suite, ruff. Expected: PASS (the existing empty-body test still gives `422`).
- [ ] **Step 5: Commit.**

### Task 5: [low-and-slow-cooking-lab-efu.5] 2.1 fe types and "No rating" sends null

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.5 harden-cooks: regenerate the API types`. After Tasks 1, 2, 4.

**Files:**
- Modify: `src/shared/api/schema.d.ts` (generated)
- Test: `src/features/cooks/components/CookedAgainDialog.test.tsx`

- [ ] **Step 1: Write the test** `sends a null rating when "No rating" is chosen`: open the dialog for `cookFixture` with `rating: 4`, choose the "No rating" radio, confirm; the stubbed `fetch` received `POST /api/cooks/<id>/cooked-again` with a JSON body whose `rating` is `null`.
- [ ] **Step 2: Run** `pnpm test src/features/cooks/components/CookedAgainDialog.test.tsx`. Expected: PASS (the dialog already sends `null`; the test pins it).
- [ ] **Step 3: Regenerate** `API_SCHEMA=../be/openapi.json pnpm gen:api`.
- [ ] **Step 4: Run** `API_SCHEMA=../be/openapi.json pnpm gen:api:check` (exit 0), `pnpm build`, `pnpm lint`, `pnpm test`. Expected: PASS with no code change outside `schema.d.ts`; if `tsc` flags a caller passing `null` to `MeUpdate`, stop and report it (it would contradict design H4).
- [ ] **Step 5: Commit.**

### Task 6: [low-and-slow-cooking-lab-efu.6] 2.2 Cook form draft across "Change cut"

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.6 harden-cooks: keep the cook form values through Change cut`.

**Files:**
- Create: `src/features/cooks/formDraft.ts`, `src/features/cooks/formDraft.test.ts`
- Modify: `src/features/cooks/components/CookFormPage.tsx` (lines 255-300, 370-380, 512-560), `CooksHomePage.tsx` (the two `pickCutHref()` links, lines 110 and 134), `CookPage.tsx` (Edit link, line 64), `CutCooks.tsx` ("New cook with this cut"), `src/locales/{en,it}.json` (remove `cooks.form.discardForCut`), fe `CLAUDE.md` § Layout (`formDraft.ts`; the "Change cut" sentence no longer mentions a confirm)
- Test: `CookFormPage.test.tsx`

**Interfaces:**
- `type FormDraft = { values: Values; rating: number | null; cutId: string; units: Units }` (export `Values` from `CookFormPage.tsx` or move it next to the draft, whichever keeps the import direction `components -> formDraft`).
- `draftKey(cookId?: string): string` → `lsl.cooks.draft.new` | `lsl.cooks.draft.<cookId>`.
- `saveDraft(key: string, draft: FormDraft): void`, `readDraft(key: string): FormDraft | null`, `dropDraft(key: string): void`; every `sessionStorage` access in `try`/`catch` (a throw means no draft); a value that does not parse is `null`.

Ruling (Review Focus 1): design H5 says "takes the draft on mount (read and delete)"; under StrictMode that loses it, so the form reads without deleting and the draft is dropped on save, "New cook" and "Edit".

- [ ] **Step 1: Write the failing tests:**
  - `formDraft.test.ts`: round trip; `readDraft` with a `sessionStorage` whose `getItem` throws → `null`; `saveDraft` whose `setItem` throws does not throw; malformed JSON → `null`.
  - `CookFormPage.test.tsx`, routes under `createMemoryRouter` (`/cooks/new`, `/cooks/:cookId/edit`, `/animals`) rendered in StrictMode:
    - `keeps the typed method through Change cut`: on `/cooks/new?cut=A` type "Smoker" in method, click "Change cut" (no `window.confirm` call: spy it), then navigate to `/cooks/new?cut=B` → cut B shown, method "Smoker".
    - `cancelling the pick keeps the cut picked before`: on `/cooks/c1/edit?cut=B` type notes, click "Change cut", navigate to `/cooks/c1/edit` → cut B and the notes.
    - `New cook starts clean`: save a draft for `new`, render the home, click the floating "New cook" link → `readDraft(draftKey())` is `null`.
    - `ignores a draft in other units`: a draft with `units: "us"` for a `metric` user → the prefill is shown.
- [ ] **Step 2: Run** `pnpm test src/features/cooks`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** `formDraft.ts`; in `CookForm`, `values` and `rating` start from `readDraft(draftKey(cook?.id))` when its `units` equal the user's, `initial` stays `prefill(...)` (so edit still sends only what differs from the cook); "Change cut" calls `saveDraft` with the current cut id and navigates, no confirm; a successful save calls `dropDraft`. `NewCook` and `EditCook` pick the cut from `?cut=`, else the draft's `cutId`, else the cook's (`NewCook` with neither keeps its "no cut" state). The two home links, `CutCooks`' link and the cook page's Edit link call `dropDraft(draftKey(...))` in `onClick`.
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`. Expected: PASS (`claude-md.test.ts` included).
- [ ] **Step 5: Commit.**

### Task 7: [low-and-slow-cooking-lab-efu.7] 2.3 Home search and chips in the URL

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.7 harden-cooks: keep the home search and chips in the URL`.

**Files:**
- Modify: `src/features/cooks/components/CooksHomePage.tsx` (lines 27-31 and their setters), fe `CLAUDE.md` § Layout (the home sentence: search and chips in the query string `q`, `animal`, `method`)
- Test: `CooksHomePage.test.tsx`

**Interfaces:** query parameters `q`, `animal`, `method` on `/`; absent = no filter. The order stays `readOrder`/`saveOrder`.

- [ ] **Step 1: Write the failing tests** under `createMemoryRouter` with `/` and `/cooks/:cookId`:
  - `keeps the search and chip after going back from a cook`: type "brisket", choose the beef chip, click a card, `router.navigate(-1)` → the field holds "brisket", the beef chip is pressed, `fetch` was last called with `q=brisket&animal=beef`.
  - `reads the search from the URL on load`: initial entry `/?q=brisket` → field holds "brisket" and the list request carries `q=brisket`.
  - `typing does not add history entries` (Review Focus 4): from initial entries `["/cooks/x", "/"]` at index 1, type "brisket", `router.navigate(-1)` → location is `/cooks/x`.
- [ ] **Step 2: Run** `pnpm test src/features/cooks/components/CooksHomePage.test.tsx`. Expected: FAIL.
- [ ] **Step 3: Implement** with `useSearchParams`: the text input reads `q` and writes it on change with `{ replace: true }` (the existing 300 ms debounce still feeds the list query); chips write `animal` / `method` the same way, an empty value deletes the parameter. The reorder condition (`hasFilter`) reads the same values.
- [ ] **Step 4: Run** the fe gates. Expected: PASS.
- [ ] **Step 5: Commit.**

### Task 8: [low-and-slow-cooking-lab-efu.8] 2.4 Wake lock: silent retry from `unavailable`

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.8 harden-cooks: stop the wake lock toggle flicker`.

**Files:**
- Modify: `src/features/cooks/hooks/useWakeLock.ts` (`createController`, `request`), fe `CLAUDE.md` § Layout (the `useWakeLock` sentence: a retry from `unavailable` stays `unavailable` until granted)
- Test: `src/features/cooks/hooks/useWakeLock.test.tsx`

- [ ] **Step 1: Write the failing tests** with the file's fake `navigator.wakeLock`, collecting every `state` the hook renders:
  - `stays unavailable when refused again after coming back`: reach `unavailable` (refuse, tap, refuse), fire `visibilitychange` hidden then visible with the fake refusing → the recorded states after `unavailable` contain only `unavailable`.
  - `becomes active when granted after coming back`: same start, the fake now grants → states go `unavailable` → `active` with no `requesting` or `waiting-for-tap` between.
- [ ] **Step 2: Run** `pnpm test src/features/cooks/hooks`. Expected: FAIL (`requesting`, `waiting-for-tap` appear).
- [ ] **Step 3: Implement:** the controller keeps its current state; `request` from `onVisibility`/`onRelease` while `unavailable` skips `set("requesting")` and, on refusal, stays `unavailable` (no `waitForTap`). The toggle's own `setOn(true)` path is unchanged.
- [ ] **Step 4: Run** the fe gates. Expected: PASS, existing wake lock tests included.
- [ ] **Step 5: Commit.**

### Task 9: [low-and-slow-cooking-lab-efu.9] 2.5 Account menu closes like a menu

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.9 harden-cooks: close the account menu on Escape, outside click and focus leaving`.

**Files:**
- Modify: `src/features/account/components/AccountMenu.tsx`, fe `CLAUDE.md` § Layout (the `AccountMenu` entry)
- Test: `src/features/account/components/AccountMenu.test.tsx`

- [ ] **Step 1: Write the failing tests** with `userEvent`:
  - `Escape closes the menu and focuses its toggle`: open, `keyboard("{Escape}")` → the menu content is gone, `document.activeElement` is the toggle.
  - `Escape from a units radio closes the menu` (Review Focus 5): open, focus the `us` radio, Escape → closed, toggle focused.
  - `a click outside closes the menu`: render a sibling `<p>` outside, open, `pointer` on it → closed.
  - `Tab past the last control closes the menu`: open, tab until focus leaves the menu (to a sibling button rendered after it) → closed.
- [ ] **Step 2: Run** `pnpm test src/features/account`. Expected: FAIL.
- [ ] **Step 3: Implement** per design H8: while open, `keydown` Escape on the menu root and on the toggle closes and focuses the toggle (ref); a `document` `pointerdown` listener closes when the target is outside root and toggle; `onBlur` on the root closes when `relatedTarget` is outside it and is not null. Add and remove the document listener in an effect keyed on `open`.
- [ ] **Step 4: Run** the fe gates. Expected: PASS.
- [ ] **Step 5: Commit.**

### Task 10: [low-and-slow-cooking-lab-efu.10] 2.6 Retry page when the backend is unreachable

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.10 harden-cooks: show the retry page when the backend is unreachable`.

**Files:**
- Modify: `src/shared/api/errors.ts`, `src/app/OfflineGate.tsx`, `src/app/RequireUser.tsx` (line 20), `src/locales/{en,it}.json` (`offline.unreachable.title`, `offline.unreachable.body`, Global Constraints texts), fe `CLAUDE.md` (§ Layout `errors.ts`/`OfflineGate`, § PWA sentence on `OfflineGate`)
- Test: `src/shared/api/errors.test.ts`, `src/app/OfflineGate.test.tsx`, `src/app/router.test.tsx`

**Interfaces:** `export function isUnreachable(error: unknown): boolean` in `shared/api/errors.ts`: `true` when `error` is not an `ApiError` and not null/undefined, or is an `ApiError` with `status` 502, 503 or 504.

- [ ] **Step 1: Write the failing tests:**
  - `errors.test.ts` `isUnreachable`: `TypeError("Failed to fetch")` → true; `ApiError` 502, 503, 504 → true; 500, 404, 401 → false; `null` → false.
  - `OfflineGate.test.tsx`: `/api/me` stubbed `502` with `navigator.onLine` true → heading "Service unreachable", button "Retry", children not rendered; Retry after the stub answers `200` with `meFixture` → children rendered; `navigator.onLine` false → heading "You're offline" (existing text).
  - `router.test.tsx`: `/` with `/api/me` → `503` renders the unreachable page, not `RouteError`'s "Something went wrong".
- [ ] **Step 2: Run** those files. Expected: FAIL.
- [ ] **Step 3: Implement:** `isUnreachable`; `OfflineGate` shows its section when `!online || (!data && isUnreachable(error))`, choosing `offline.*` when `!online`, else `offline.unreachable.*`; `RequireUser` re-throws only an `ApiError` that is not `isUnreachable`, else returns `null`.
- [ ] **Step 4: Run** the fe gates. Expected: PASS.
- [ ] **Step 5: Commit.**

### Task 11: [low-and-slow-cooking-lab-efu.11] 3.1 Committed end-to-end script

Worktree `.worktrees/harden-cooks/fe`. Commit: `low-and-slow-cooking-lab-efu.11 harden-cooks: add the end-to-end check script`. After Tasks 5, 6, 7, 10.

**Files:**
- Create: `scripts/e2e/harden-cooks.mjs`
- Modify: `package.json` (devDependency `playwright-core` `1.59.1`, script `"e2e:harden-cooks": "node scripts/e2e/harden-cooks.mjs"`), `pnpm-lock.yaml`, fe `CLAUDE.md` (§ Commands: the command, its env variables and the servers it needs)

**Interfaces:** env `E2E_BASE_URL` (default `http://localhost:5173`), `E2E_CHROMIUM` (path to a Chromium/headless-shell binary, required), `E2E_BE_START` and `E2E_BE_STOP` (shell commands the script runs to stop and start the be for the unreachable step; required). The header comment lists the setup: Postgres up, `uv run alembic upgrade head`, `uv run oidc-provider-mock --port 9400`, `uv run uvicorn low_and_slow_be.main:app --port 8000` in the be, `pnpm build` and `pnpm exec vite preview --port 5173 --strictPort --host 127.0.0.1` in the fe.

- [ ] **Step 1: Write the script**, exiting non-zero on the first failed check, each check printed as `ok <name>` / `FAIL <name>: <reason>`:
  1. sign in: `/` → link "Sign in / Sign up" → fill `#subject-input` with `e2e-<timestamp>` → click `#subject-input ~ button` → wait for the home;
  2. create a cook through "New cook" → an animal → its first cut in the list, method "Smoker", rating 4, save;
  3. on its page "Cooked again" → "No rating" → confirm → the page shows no flames;
  4. Edit → type notes "kept" → "Change cut" → pick another cut → the form shows the new cut and "kept"; save;
  5. home: type the cook's cut name in the search, wait for the list, open the cook, browser back → the search field still holds the text;
  6. run `E2E_BE_STOP`, reload `/` → heading "Service unreachable"; run `E2E_BE_START`, wait until `/api/health` answers `200`, click "Retry" → the home is shown.
- [ ] **Step 2: Run** it against the servers above with `E2E_CHROMIUM=/ms-playwright/chromium_headless_shell-1254/chrome-headless-shell-linux64/chrome-headless-shell`. Expected: six `ok` lines, exit 0. The servers are started by the controller or the implementer from the change worktrees and stopped afterwards.
- [ ] **Step 3: Run** `pnpm lint`, `pnpm format:check`, `pnpm test`. Expected: PASS.
- [ ] **Step 4: Commit.** The issue's close reason names `pnpm e2e:harden-cooks` with its env variables.
