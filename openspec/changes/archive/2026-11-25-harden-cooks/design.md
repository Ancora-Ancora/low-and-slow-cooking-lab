# Design

## Context

Eleven follow-ups from the final reviews of `add-cooks` and `add-user-accounts` (see proposal.md - Why). Each is small and local; they share a change because they touch the same two capabilities' code and one fe -> be contract. The archived `add-cooks` design (`openspec/changes/archive/2026-11-23-add-cooks/design.md`) holds the shapes and the wake lock state machine (D10) this design amends. The API stays OpenAPI-typed with Problem Details errors (ADR-0005); the proxy alone answers `502`/`503`/`504` (ADR-0003, `api-errors` spec).

## Goals / Non-Goals

**Goals:**
- Make the three API edges explicit in the schemas, so the OpenAPI document and the fe's generated types say what the be does.
- Keep the be's rule "a feature imports only from `core/`, never from another feature's router".
- Fix the fe flows without new libraries.

**Non-Goals:**
- No database change, no migration.
- No change to which statuses the be emits, nor to the error page for `502`/`503`/`504` on queries other than `/api/me`.
- No limit on how many cooks a user may have.

## Decisions

### H1. Cooked again: `null` clears (`cwv`)

`CookedAgain.rating` keeps `Rating = None` and the service keeps reading `model_fields_set`: a field sent as `null` clears, a field not sent is kept, as `notes` and `CookUpdate` already do. The change is the model's docstring and field description, so the OpenAPI document states it, and a test fixing the behaviour. The fe already sends `rating` every time, `null` for "No rating", so it needs no code change; a `CookedAgainDialog` test asserts that "No rating" sends `null`. Alternative: refuse `null` with `422`. Rejected: the dialog could no longer clear a rating.

### H2. Order list: bound and UUID comparison (`bj1`, `85n`)

- `CookOrder.ids` becomes `list[str]` with `max_length=1000` (`Field`), so FastAPI's validation answers `422` Problem Details with `errors` naming `ids`, like any other field. 1000 is far above a personal recipe book, so the bound guards the server without ever reaching a real user. Alternative: also cap the cooks per user. Rejected: a new domain rule and an fe message for no real case.
- `set_order` maps each id through `str(uuid.UUID(i))` before comparing with the user's cook ids (stored as UUID text in lower case). An id that is not a UUID cannot be one of the user's cooks, so it gives the existing `409`. Alternative: type `ids` and the `{cook_id}` path as `UUID`. Rejected: a malformed path id would become `422` instead of the specified `404`.

### H3. be module boundaries (`a4k`)

- `SearchQuery` (with its `_trimmed_query` validator) and the `has_control_char` it uses move from the catalog to a new `core/params.py`; both features import them from there, so `core` imports no feature.
- `core/errors.py` gains `openapi_problem(description: str) -> dict` (named so because `problem_response` already builds the Problem Details `JSONResponse`), the OpenAPI response entry `{model, description, content}` that `catalog/router.py:14` builds today, and renames `_PROBLEM_CONTENT` to `PROBLEM_CONTENT`. `catalog/router.py`, `cooks/router.py` and `api.py` use them.
- Pure refactor: a test compares `app.openapi()` with the committed OpenAPI document, which must stay byte-identical (the be already commits it; the check fails on any drift).

### H4. `MeUpdate`: no `null` (`4np`)

`language: Language = None` and `units: Units = None`, without `| None` in the type. Pydantic does not validate the default, so an absent field stays `None`, while an explicit `null` fails the type and gives `422` naming the field; the JSON schema no longer lists `null`. The "give language or units" check moves to `model_fields_set` being empty. The fe regenerates `schema.d.ts` (`pnpm gen:api`); its `PATCH /me` callers send one defined value, so the tightened types need no code change, which `pnpm typecheck` proves.

### H5. Cook form draft across the pick (`3ec`, `0xk`)

- A small module `features/cooks/formDraft.ts` with `saveDraft(key, draft)`, `readDraft(key)` and `dropDraft(key)`, over `sessionStorage`, each access in `try`/`catch` (a refused storage means no draft, as today). The key is `lsl.cooks.draft.new` or `lsl.cooks.draft.<cookId>`; the value is the form's values plus the cut id it shows.
- "Change cut" saves the draft and navigates to the pick; the `discardForCut` confirm and its locale key go.
- `CookFormPage` reads the draft on mount without deleting it (a React StrictMode double mount would lose a read-and-delete); the draft also records the display units, and one in other units is ignored. The cut shown is the `?cut=` just picked, else the draft's cut, else the cook's. So the pick banner's Cancel, which goes back to the bare form route, finds the cut picked earlier in the draft: `0xk` needs no change to `PickBanner`.
- The home's "New cook" link and the cook page's "Edit" link drop the matching draft before navigating, so a fresh visit starts clean; saving drops it too.
- Alternative: carry the values in router state through the catalog pages. Rejected: the catalog would carry cooks' form state.

### H6. Home filters in the URL (`5sd`)

`CooksHomePage` reads `q`, `animal` and `method` from `useSearchParams` instead of `useState`, and writes them with `setSearchParams(..., { replace: true })` as the user types (through the existing 300 ms debounce for the query) or picks a chip, so typing adds no history entries. The browser's back from a cook page and a reload restore them. The order choice stays in `localStorage` (`lsl.cooks.order`). Reordering stays offered only with no `q` and no chip, now read from the URL. Alternative: `sessionStorage`. Rejected: any later visit to `/` in the tab would come back filtered.

### H7. Wake lock: silent retry from `unavailable` (`vw1`; amends D10)

D10 is amended: a request made while the state is `unavailable` (the `visibilitychange` to `visible` or a sentinel `release`) does not set `requesting`; the state stays `unavailable` until the request resolves (→ `active`) and stays `unavailable` on a refusal, without going to `waiting-for-tap`. A tap on the toggle still requests from the click handler, as D10 says. In `createController`, `request` takes the state to fall back to and skips `set("requesting")` when the current state is `unavailable`. Tests drive it with the fake `navigator.wakeLock` already in use.

### H8. Account menu dismissal (`hax`)

`AccountMenu` adds, while open: a `keydown` handler for Escape that closes and focuses the toggle; a `pointerdown` listener on `document` that closes when the target is outside the menu and the toggle; a `focusout` handler on the menu root that closes when `relatedTarget` is outside it (null included, for a click on the page body, which the pointer listener already covers). Listeners are added on open and removed on close and unmount. Alternative: the HTML `popover` attribute. Rejected: jsdom does not implement it, so the behaviour would be untestable in Vitest.

### H9. Backend unreachable at open (`hs5`)

- `shared/api/errors.ts` gains `isUnreachable(error): boolean`, true for a network failure (not an `ApiError`) and for an `ApiError` with status `502`, `503` or `504`, the rule the fe `CLAUDE.md` already states.
- `OfflineGate` shows its page when `!navigator.onLine` or when `/api/me` has no data and `isUnreachable(error)`. Its text is `offline.*` when the device is offline, `offline.unreachable.*` otherwise; Retry is the same.
- `RequireUser` stops re-throwing such an error (returns `null`, as for a network failure), so it no longer reaches the route's `errorElement`.
- New locale keys `offline.unreachable.title` and `offline.unreachable.body` in `en` and `it` (texts in the UI section).

## Contract: fe -> be

Everything in the `add-cooks` contract stays, except these shapes and rows (all paths under `/api`, session required, Problem Details errors per ADR-0005):

```
CookedAgain { day: string, rating?: integer | null, notes?: string | null }
            # null clears the value, absent keeps it
CookOrder   { ids: string[] }          # 0..1000 items; compared as UUIDs, any letter case
MeUpdate    { language?: "it" | "en", units?: "metric" | "us" }
            # at least one; null is not a value (422)
```

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `POST /cooks/{id}/cooked-again` | `CookedAgain` | `200 Cook` | `404`; `422` |
| `PUT /cooks/order` | `CookOrder` | `204` | `409` ids not exactly the user's cooks; `422` non-favorite before favorite, or more than 1000 ids (`errors` names `ids`) |
| `PATCH /me` | `MeUpdate` | `200 Me` | `422` empty body, bad value or `null` (`errors` names the field) |

`502`, `503` and `504` are never sent by the be (`api-errors` spec); the fe reads them as "backend unreachable".

## UI

- `/cooks/new` and `/cooks/:cookId/edit` (cook form) - roles: signed-in user - states: values kept after "Change cut" and a pick; values and earlier picked cut kept after cancelling the pick; clean form from "New cook" or "Edit"; no discard confirmation - viewports: mobile, desktop
  - preview: none (no visible change: the screen looks the same, one confirmation dialog no longer appears)
- `/` (cooks home) - roles: signed-in user - states: search and chips restored after back from a cook page and after a reload; reorder hidden while filtered - viewports: mobile, desktop
  - preview: none (no visible change)
- `/cooks/:cookId` (cook page) - roles: signed-in user - states: toggle stays "Not available on this device" after leaving and coming back when refused again; toggle on when granted again - viewports: mobile
  - preview: none (no visible change: a flicker removed)
- frame account menu - roles: signed-in user - states: closed by Escape with focus on its toggle; closed by a click outside; closed by Tab past its last control - viewports: mobile, desktop
  - preview: none (no visible change)
- retry page (any route, inside the frame) - roles: anyone - states: device offline ("You're offline"); online with the backend answering `502`/`503`/`504` on `/api/me` ("Service unreachable"); retry once the backend is back shows the opened page - viewports: mobile, desktop
  - preview: sketch accepted

    ```
    Online, /api/me -> 502/503/504

    +--------------------------------------+
    |  [app frame]                         |
    +--------------------------------------+
    |                                      |
    |  Service unreachable                 |
    |                                      |
    |  The server isn't answering right    |
    |  now. Try again in a moment.         |
    |                                      |
    |  [ Retry ]                           |
    |                                      |
    +--------------------------------------+

    it: "Servizio non raggiungibile" / "Il server non risponde in questo
        momento. Riprova tra poco." / "Riprova"

    navigator.onLine = false (unchanged): "You're offline" /
    "This app needs a connection." / "Retry"
    ```

## Risks / Trade-offs

- [`MeUpdate` refusing `null` breaks a client that sends it] → the only client is the fe, which never does; `pnpm typecheck` after regenerating the types proves it.
- [A draft left in `sessionStorage` when the user abandons the pick and later opens the form by the browser's back button] → the draft is restored, which is what back should do; "New cook" and "Edit" start clean.
- [Filters in the URL make shared links carry them] → harmless: they only filter the viewer's own cooks.
- [The silent retry hides a pending request from `unavailable`] → the request either succeeds (toggle on) or changes nothing; no wrong state is shown.
- [The OpenAPI byte-identity check is strict] → it is the point of H3; regenerate the document only in the tasks that change the API (H1, H2, H4).

## Migration Plan

No data migration. Deploy be before fe, as usual. The `MeUpdate` and `CookOrder` tightening is safe for the deployed fe, which sends neither `null` nor more than 1000 ids.
