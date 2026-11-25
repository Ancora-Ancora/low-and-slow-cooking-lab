# Proposal

## Why

The final reviews of `add-cooks` and `add-user-accounts` left eleven small follow-ups (beads `cwv`, `bj1`, `85n`, `a4k`, `4np`, `3ec`, `0xk`, `5sd`, `vw1`, `hax`, `hs5`). Each is either an API edge the contract leaves vague (null values, unbounded lists, id spelling), a module boundary the be's layering forbids, or a frontend flow that loses what the user typed or shows a wrong state. Fixing them together now, while `add-cooks` is fresh, keeps the cooks feature solid before the next feature builds on it. The API stays typed by OpenAPI with Problem Details errors (per ADR-0005), and the proxy alone answers `502`/`503`/`504` (per ADR-0003 and the `api-errors` spec).

## What Changes

- **Cooked again with `rating: null`** clears the rating, like `notes: null` and like `PATCH`; the spec and the contract say so (`cwv`).
- **`PUT /api/cooks/order`** refuses a list longer than 1000 ids with `422` Problem Details (`bj1`), and compares ids as UUIDs, so an id in another spelling (upper case) is accepted (`85n`).
- **be module boundaries:** the cooks router no longer imports from the catalog router or a private name of `core/errors.py`; `SearchQuery` and a public Problem Details response helper move to `core/`. No behaviour change: the OpenAPI document stays identical (`a4k`).
- **`PATCH /api/me`** refuses an explicit `null` for `language` or `units` with `422`; the OpenAPI document no longer advertises them as nullable (`4np`). **BREAKING** only for a client sending `null`, which the fe never does.
- **Cook form "Change cut"** keeps the values typed so far instead of asking to discard them, and cancelling the pick returns to the form with the cut chosen before (`3ec`, `0xk`).
- **Home search and chips** survive going to a cook page and back, and a reload (`5sd`).
- **Wake lock toggle** no longer flickers on when a device that refused the lock is shown again and refuses again (`vw1`).
- **Account menu** closes on Escape (focus back on its toggle), on a click outside it, and when focus leaves it (`hax`).
- **Backend unreachable at open:** a `502`/`503`/`504` from `/api/me` shows the retry page, with a "service unreachable" text when the device is online, instead of the generic error page (`hs5`).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `cooks`: cooked again with a null rating; order list bound and id spelling; cook form keeps typed values through "Change cut" and its cancel; home search and chips kept across navigation.
- `user-accounts`: `PATCH /api/me` refuses a null `language` or `units`.
- `app-shell`: account menu closes on Escape, outside click and focus leaving it.
- `installable-app`: the retry page is shown when the backend is unreachable, with its own text.

## Impact

- **Code repos:** `be` (cooks schemas, service and router, `core/params.py`, `core/errors.py`, catalog router, `api.py`, accounts schemas) and `fe` (cook form and pick banner, cooks home, `useWakeLock`, account menu, `OfflineGate`, `RequireUser`, `shared/api/errors.ts`, locales, regenerated `schema.d.ts`). `fe` depends on `be`.
- **API:** `POST /api/cooks/{cook}/cooked-again` (documented null), `PUT /api/cooks/order` (new `422` for an over-long list), `PATCH /api/me` (null refused, OpenAPI schema no longer nullable).
- **Out of scope:** session hygiene (`cmp`), the `add-meat-catalog` leftovers, and the manual wake lock check `10q`.
