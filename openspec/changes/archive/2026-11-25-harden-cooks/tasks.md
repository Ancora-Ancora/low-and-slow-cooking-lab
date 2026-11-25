# Tasks

Each be task that changes the API re-exports and commits `openapi.json` (`tests/test_openapi_snapshot.py` fails until it does); task 2.1 regenerates the fe's `src/shared/api/schema.d.ts` with `pnpm gen:api` from the be branch of this change.

## 1. be: API edges and module boundaries

- [x] 1.1 [be] Document on `CookedAgain` (docstring and field descriptions) that `rating` or `notes` sent as `null` clears the value and an absent one is kept (design H1); re-export `openapi.json`. Verify: endpoint tests in `tests/` for both rating scenarios pass, with the existing cooked-again tests.
  Covers: User records cooking again / Cooked again with no rating clears it; User records cooking again / Cooked again keeps the rating when none is sent; User records cooking again / Cooked again today; User records cooking again / Earlier day does not move last cooked back; User records cooking again / Cooked again keeps the notes when none are sent
- [x] 1.2 [be] Bound `CookOrder.ids` to 1000 items and compare ids in `set_order` as `str(uuid.UUID(i))`, a non-UUID id giving the existing `409` (design H2); re-export `openapi.json`. Verify: endpoint tests for both scenarios (1001 ids → `422` naming `ids`; upper-case ids → `204` and the new order), plus one for a malformed id → `409`; the existing order tests pass.
  Covers: User sets the custom order / Ids in upper case; User sets the custom order / List too long; User sets the custom order / Reorder the other cooks; User sets the custom order / Stale list; User sets the custom order / Favorite after another cook
- [x] 1.3 [be] Move `SearchQuery` to `core/params.py`, add `openapi_problem(description)` and the public `PROBLEM_CONTENT` to `core/errors.py`, and use them from `catalog/router.py`, `cooks/router.py` and `api.py` (design H3); update be `CLAUDE.md` § Layout for `core/params.py`. Verify: `tests/test_openapi_snapshot.py` passes without re-exporting `openapi.json`, no module imports `catalog.router` outside the catalog and `api.py`, and `ruff check`, `ruff format --check` and the full suite pass.
  Depends on: 1.2
- [x] 1.4 [be] Make `MeUpdate.language` and `MeUpdate.units` optional but not nullable, with the "give language or units" check on `model_fields_set` (design H4); re-export `openapi.json`. Verify: `tests/test_me.py` covers both null scenarios (`422` naming the field, units unchanged) and the existing `PATCH /api/me` tests pass; the exported schema lists no `null` for either field.
  Covers: User can set the interface language / Null language; User can set the display units / Null units; User can set the interface language / Choose English; User can set the interface language / Unsupported language; User can set the display units / Choose US units; User can set the display units / Unsupported units; User can set the display units / Empty update

## 2. fe: types, cook form, home, wake lock, account menu, retry page

- [x] 2.1 [fe] Regenerate `src/shared/api/schema.d.ts` from the be branch (`pnpm gen:api`) and add a `CookedAgainDialog` test that choosing "No rating" sends `rating: null`. Verify: `pnpm gen:api:check`, `tsc -b`, lint and the new test pass.
  Depends on: 1.1, 1.2, 1.4
  Covers: User records cooking again / Cooked again with no rating clears it
- [x] 2.2 [fe] Add `features/cooks/formDraft.ts` over `sessionStorage` (design H5): "Change cut" saves the draft instead of asking `discardForCut` (remove the confirm and its locale keys), `CookFormPage` takes the draft on mount with the cut from `?cut=`, else the draft, else the cook, and "New cook", "Edit" and saving drop the draft; update fe `CLAUDE.md` § Layout. Verify: `CookFormPage` tests for the three scenarios, a `formDraft` test for a storage that throws, and the existing form tests pass.
  Covers: Changing the cut keeps the typed values / Change cut keeps the typed values; Changing the cut keeps the typed values / Cancel the pick keeps the earlier picked cut; Changing the cut keeps the typed values / New cook starts clean
- [x] 2.3 [fe] Keep the home's `q`, `animal` and `method` in the URL with `replace` (design H6), reorder still offered only with no search and no chip. Verify: `CooksHomePage` tests rendering under a memory router for back from a cook page and for a fresh mount with the query string; the existing home tests pass.
  Covers: Home search and chips survive navigation / Back from a cook keeps the search; Home search and chips survive navigation / Reload keeps the search
- [x] 2.4 [fe] In `useWakeLock`, retry from `unavailable` without showing `requesting` and stay `unavailable` on a refusal (design H7, amending D10). Verify: hook tests with the fake `navigator.wakeLock` record every state the toggle shows, for both scenarios; the existing wake lock tests pass.
  Covers: Cook page keeps the screen awake / Refused again after switching apps; Cook page keeps the screen awake / Available again after switching apps; Cook page keeps the screen awake / Screen kept awake on open; Cook page keeps the screen awake / Lock comes back after switching apps; Cook page keeps the screen awake / First request refused until a tap; Cook page keeps the screen awake / Device refuses the lock; Cook page keeps the screen awake / Toggle off; Cook page keeps the screen awake / No support
- [x] 2.5 [fe] Close the account menu on Escape (focus back on its toggle), on a `pointerdown` outside it and on focus leaving it (design H8). Verify: `AccountMenu` tests for the three scenarios with `@testing-library/user-event`; the existing menu tests pass.
  Covers: Account menu closes like a menu / Escape closes the menu; Account menu closes like a menu / Click outside closes the menu; Account menu closes like a menu / Focus leaving closes the menu
- [x] 2.6 [fe] Add `isUnreachable(error)` to `shared/api/errors.ts`, use it in `OfflineGate` (offline text when `!navigator.onLine`, else `offline.unreachable.*` in `en` and `it` with the texts of design § UI) and stop `RequireUser` re-throwing it (design H9). Verify: unit tests for `isUnreachable` (network error, `502`, `503`, `504`, `500`, `404`), `OfflineGate` tests for the three scenarios, and the existing `RequireUser` and router tests pass.
  Covers: Retry page when the backend is unreachable / Backend down behind the proxy; Retry page when the backend is unreachable / Retry after the backend is back; Retry page when the backend is unreachable / Device offline keeps the offline text

## 3. Integration

- [x] 3.1 [fe] Commit an end-to-end script `scripts/e2e/harden-cooks.mjs` (Playwright through a `playwright-core` dev dependency, browser path from an environment variable, documented in fe `CLAUDE.md` with the command to run it) that, against `vite preview`, a running be and the mock provider: records cooking again with "No rating" and sees the rating gone; types a method, changes the cut and sees the method kept; searches on the home, opens a cook, goes back and sees the search kept; and, with the be stopped, sees "Service unreachable", then, with the be started again, retries and sees the home. Verify: the script exits `0`; the close reason names its command.
  Depends on: 2.1, 2.2, 2.3, 2.6

## Workflow follow-up

- Run the manual wake lock check on a real device only through issue `low-and-slow-cooking-lab-10q`, outside this change.
