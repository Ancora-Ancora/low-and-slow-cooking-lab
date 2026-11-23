# Design

## Context

- See `proposal.md` for the why and `specs/` for the behaviour. ADR-0006 gives every cook one owner; ADR-0008 makes a cook reference any cut, catalog or custom, through one foreign key to `cuts`; ADR-0005 makes the committed `openapi.json` the contract both repos generate from.
- be: one package per feature (`router` → `service` → `models`, optional `repository`), new routers under `protected_router`, domain errors from `core/errors.py`, `SessionDep` (ADR-0004), Alembic with a drift test, `openapi.json` snapshot-tested. `catalog/keys.py` already has `name_key` (NFKC, casefold, whitespace removed, accents kept) and `search_key` (also drops accents), and every catalog and custom name or synonym already has a `name_keys` row with its `search_key`.
- fe: features under `src/features/<x>/`; **a feature imports only from `shared/`** and `app/` composes features. Today `features/home/` owns `/` and the signed-in `Me` reaches pages through `RequireUser`'s outlet context. `AnimalSprite`, `localName` and `useDebounced` live inside `features/catalog/`. Catalog deletes call their `leave` callback only after the request succeeds. `ButcherChart` renders areas as links only for the numbers in `cuts`.
- Wake lock facts come from `docs/research/2026-11-19-screen-wake-lock-support.md` (cited as "the research note").

## Goals / Non-Goals

**Goals:**
- Cook search follows renames of custom cuts and animals without rewriting cooks.
- The custom order survives concurrent edits from two devices without corrupting positions.
- Units are a pure display concern: the be and the database know only °C, kg and minutes.

**Non-Goals:**
- Pagination of `GET /api/cooks`: a user has tens of cooks, not thousands.
- Offline editing: the existing `OfflineGate` behaviour applies to the new pages unchanged.
- Remembering the wake lock toggle: it is on each time a cook page opens.

## Decisions

### D1. The `cooks` table

`cooks(id uuid, owner_id → users ON DELETE CASCADE, cut_id → cuts ON DELETE NO ACTION, name NULL, method, method_key, cooking_temperature_c numeric(5,2) NULL, cooking_time_min int NULL, core_temperature_c numeric(5,2) NULL, weight_kg numeric(6,3) NULL, notes NULL, rating smallint NULL, favorite bool, position int, last_cooked date, created_at, updated_at)`, indexed on `owner_id` and `cut_id`. Check constraints mirror the ranges of the spec (`rating BETWEEN 1 AND 5`, temperatures, time, weight), so a bug in validation cannot store an impossible value. `users` gains `units text NOT NULL DEFAULT 'metric'` with a check `units IN ('metric','us')`. One migration adds both; the model goes into `models.py` so the drift test sees it.

**`NO ACTION`, not `RESTRICT`, on `cut_id`.** Deleting a user cascades both to their custom cuts and to their cooks. PostgreSQL checks `RESTRICT` at the moment the cut row goes, so the delete fails or succeeds depending on which cascade runs first; `NO ACTION` is checked at the end of the statement, when the cooks are gone too. Both refuse a direct delete of a cut in use, which is the backstop behind D5. A test deletes a user owning a cook of their custom cut (spec "Cooks go with their user").

Alternative: denormalise the cut's chart and animal into `cooks` for filtering. Rejected: one join `cuts → butcher_charts` is cheap, and copies would go stale when a cook's cut changes.

### D2. Method identity

`method_key = name_key(method)`: case and whitespace are ignored, hyphens and accents count, exactly as the glossary and the custom-cut duplicate rule. On create and edit the service looks for another cook of the same user with the same `method_key` (excluding the cook being edited) and, when it finds one, stores that cook's `method` spelling. Because every save does this, all of a user's cooks with one key share one spelling. The `method` filter and `GET /api/cooks/facets` group by `method_key`.

Alternative: a `methods` table per user. Rejected for now: renaming or merging methods is out of scope, and a table would only add a join.

### D3. Cook search

`GET /api/cooks?q=` takes `skey = search_key(q)` (an empty key, from combining marks only, matches nothing, as in catalog search) and keeps a cook when `skey` is a substring (`LIKE '%' || :skey || '%'`, with `%` and `_` escaped) of any of:
- `search_key` of the cook's `name`, `method` and `notes`, computed in Python on save and stored in three columns `name_search`, `method_search`, `notes_search`;
- any `name_keys.search_key` of the cook's cut (`name_keys.cut_id = cooks.cut_id`) or of its animal (`name_keys.animal_id` = the chart's animal), through `EXISTS`.

Cut and animal names are read through `name_keys`, which the catalog already rewrites on rename, so a renamed custom cut is found by its new name at once. No trigram index: the scan is limited to one user's rows by `owner_id`. Alternative: one denormalised `search_text` column per cook. Rejected: it goes stale on every custom-cut rename.

### D4. Custom order storage

`position` is an integer per cook, compared only within one user; the custom order is `favorite DESC, position ASC, created_at ASC`. A new cook, and a cook whose `favorite` flag changes, gets `max(position) + 1` over the user's cooks, so it goes last in its group. `PUT /api/cooks/order` rewrites positions `1..n` in the given order after checking that the ids are exactly the user's cooks (`409` otherwise: the client's list is stale) and that no non-favorite precedes a favorite (`422`). Every write that takes or rewrites positions first locks the user's row (`SELECT ... FROM users WHERE id = :me FOR UPDATE`), so two devices reordering at once serialise instead of interleaving.

The other orders are `last_cooked DESC` and `rating DESC NULLS LAST`, each followed by the custom order as tie-break.

Alternative: fractional or gap-based positions so a move updates one row. Rejected: a user's list is short, and rewriting it whole keeps the endpoint idempotent and the check for staleness trivial.

### D5. Deleting an addition in use

`catalog.service.delete_cut` and `delete_animal` count the user's cooks of that cut, or of any cut of that animal's chart, before deleting; a non-zero count raises `Conflict` carrying `cooks_in_use`. `ProblemDetails` gains the optional member `cooks_in_use: int`, beside `existing`. The `catalog` package queries the `cooks` table through a small function in `cooks/repository.py` (`count_for_cuts`), so `catalog` does not import the cooks ORM model directly; a race that slips past the count still hits the foreign key (D1) and fails as a 500, which is acceptable for a single user deleting their own data.

### D6. Cook API shapes

A cook is answered with its cut as the catalog's existing `CutDetail` (names, synonyms, number, custom flag, chart with style and `AnimalRef`), so the fe draws names with `localName` and picks the sprite by animal id without a second request. Routes: static paths `/api/cooks/facets` and `/api/cooks/order` are declared before `/api/cooks/{cook_id}`. A `cook_id` that is not a visible cook, malformed or not, answers `404` (catalog rule). `PATCH` bodies use `extra="forbid"`, so `last_cooked` in an edit answers `422`. The full shapes are in the contract below.

### D7. Dates

Days are ISO `YYYY-MM-DD` with no time zone. The fe defaults the day to the device's local date. The be refuses a day later than its UTC date plus one, which allows every time zone ahead of UTC and blocks real future dates.

### D8. Units

Conversion lives in `fe/src/shared/units/`: `cToF`/`fToC`, `kgToLb`/`lbToKg`, formatters (°F whole, °C to one decimal, lb two decimals, kg three, trailing zeros dropped; time as `h`/`min`), and each field's range expressed in both systems from the be's metric ranges. The cook form converts on submit and stores two decimals for temperatures and three for weight, which round-trips every whole °F and every 0.01 lb input. The current units come from `Me` in `RequireUser`'s outlet context; the account menu's selector calls `PATCH /api/me` with `{units}` and writes the answer into the `["me"]` query, which re-renders every page. `MeUpdate` makes `language` and `units` both optional, with a model validator refusing a body with neither.

### D9. Frontend structure

- `features/cooks/` (new): `api.ts` (`listCooks`, `getCook`, `createCook`, `updateCook`, `cookedAgain`, `deleteCook`, `setCookOrder`, `getCookFacets`), `hooks/useCooks.ts` (`COOKS_QUERY_KEY = ["cooks"]`, every mutation invalidates it), `hooks/useWakeLock.ts` (D10), and the pages: `CooksHomePage` at `/`, `CookPage` at `/cooks/:cookId`, `CookFormPage` at `/cooks/new?cut=<id>` and `/cooks/:cookId/edit[?cut=<id>]`, `CookedAgainDialog` (a native `<dialog>`), `CutCooks` (the "Your cooks" section).
- `features/home/` is removed: `/` becomes `CooksHomePage`, which keeps the "Browse cuts" link.
- Cross-feature pieces move to `shared/`: `AnimalSprite` with its sprites and `localName` to `shared/catalog/`, `useDebounced` to `shared/hooks/`. The catalog imports them from there.
- **Slot for the cut page.** `catalogRoutes({ cutPageExtra })` takes a component that `CutPage` renders under the cut's facts; `app/router.tsx` passes `CutCooks`. This keeps "a feature imports only from `shared/`".
- **Order choice:** `localStorage` key `lsl.cooks.order` (`custom` | `last_cooked` | `rating`), read in a `try` with `custom` as fallback.
- **Search and chips:** the search field reuses the 300 ms debounce; chips come from `GET /api/cooks/facets`; the list query key carries `{order, q, animal, method}` with `keepPreviousData`.
- **Reorder:** `@dnd-kit/core` and `@dnd-kit/sortable`, one sortable context per group so a drag cannot cross from favorites to the others, a touch sensor with a 250 ms press delay so a plain swipe still scrolls, plus "Move up" / "Move down" buttons on each card for keyboard and screen-reader users. The list is updated optimistically, then `PUT /api/cooks/order`; a `409` refetches. Reordering is rendered only in the custom order with no `q` and no chip. Alternative: hand-written pointer events. Rejected: autoscroll, touch delay and keyboard support are what dnd-kit already gets right.
- **Method field:** an `<input list>` with a `<datalist>`: the user's methods (from facets, most used first) then the translated starter list (`cooks.methods.starter.*`), leaving out starter entries whose key equals a user method's key. The fe's key mirrors `name_key` (`normalize("NFKC")`, `toLocaleLowerCase("und")`, whitespace removed); the be stays authoritative.
- **Rating:** five radio buttons drawn as flames, with a "No rating" choice.
- **Delete** of a cook uses `window.confirm` like the catalog, then navigates to `/`.
- Dates are shown with `Intl.DateTimeFormat` in the interface language.

### D10. Wake lock state machine

`useWakeLock(enabled)` on `CookPage` holds one `WakeLockSentinel` ref and a state:

| State | Meaning | Toggle |
|---|---|---|
| `unsupported` | `!("wakeLock" in navigator)` | hidden |
| `requesting` | a `request("screen")` is pending | on |
| `active` | a live sentinel is held | on |
| `waiting-for-tap` | the first request was refused with `NotAllowedError` | on |
| `unavailable` | a request made after a tap was refused | "Not available on this device" |
| `off` | the user switched it off | off |

Transitions:
- mount → `requesting`; resolve → `active`; reject `NotAllowedError` → `waiting-for-tap` and one `pointerdown`/`keydown` listener on `document`, which requests again (WebKit needs transient activation, research note §3); a reject there → `unavailable`.
- the sentinel's `release` event, or `visibilitychange` to `visible`, while not `off` → request again (research note §3: the browser releases on hidden and the spec never re-acquires); a `NotAllowedError` goes back to `waiting-for-tap`.
- toggle off → release the sentinel, `off`; toggle on → request from the click handler, which is itself a user activation.
- unmount → release and remove the listeners.

Detection is `"wakeLock" in navigator` only, because the research note (§5) found it necessary but not sufficient: on iOS before 18.4 in a Home Screen app the lock resolves but does nothing, which no API can detect (§2). Tests drive the hook with a fake `navigator.wakeLock`.

## Contract: fe -> be

All paths are under `/api`, need a session (`401` Problem Details otherwise, ADR-0006) and, for unsafe methods, the app's `Origin`. Errors are Problem Details (ADR-0005); `422` carries `errors` naming the field. The OpenAPI document is regenerated and committed by the be, and the fe regenerates `src/shared/api/schema.d.ts` from it (`pnpm gen:api`).

**Shapes**

```
Units = "metric" | "us"

Cook {
  id: string                         # UUID text
  name: string | null                # null: show the cut's name
  cut: CutDetail                     # the catalog shape, with chart.animal and chart.style
  method: string                     # 1..40, the user's spelling (D2)
  cooking_temperature_c: number | null   # 0..500
  cooking_time_min: integer | null       # 1..20160
  core_temperature_c: number | null      # 0..150
  weight_kg: number | null               # 0.01..200
  notes: string | null                   # up to 10000
  rating: integer | null                 # 1..5
  favorite: boolean
  last_cooked: string                    # "YYYY-MM-DD"
  created_at: string                     # ISO date-time
  updated_at: string
}

CookCreate { cut_id, method, last_cooked, name?, cooking_temperature_c?, cooking_time_min?,
             core_temperature_c?, weight_kg?, notes?, rating? }
CookUpdate { cut_id?, name?, method?, cooking_temperature_c?, cooking_time_min?,
             core_temperature_c?, weight_kg?, notes?, rating?, favorite? }
             # extra fields refused (422); null clears an optional value; method and cut_id cannot be null
CookedAgain { day: string, rating?: integer, notes?: string | null }
CookOrder { ids: string[] }
CookFacets { animals: AnimalRef[], methods: string[] }   # methods most used first, then alphabetical
ProblemDetails += { cooks_in_use?: integer }
Me { display_name, language: "it" | "en" | null, units: Units }
MeUpdate { language?: "it" | "en", units?: Units }      # at least one
```

**Endpoints**

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `GET /cooks?order=&q=&animal=&method=&cut=` | `order`: `custom` (default) \| `last_cooked` \| `rating`; `q`: 1..60 trimmed, no control characters; `animal`: animal id; `method`: text compared by key; `cut`: cut id | `200 Cook[]` | `422` bad `order` or `q` |
| `GET /cooks/facets` | | `200 CookFacets` | |
| `PUT /cooks/order` | `CookOrder` | `204` | `409` ids not exactly the user's cooks; `422` non-favorite before favorite |
| `POST /cooks` | `CookCreate` | `201 Cook` | `422` invalid field, or a `cut_id` the user cannot see (`errors` names `cut_id`) |
| `GET /cooks/{id}` | | `200 Cook` | `404` |
| `PATCH /cooks/{id}` | `CookUpdate` | `200 Cook` | `404`; `422` as for create |
| `POST /cooks/{id}/cooked-again` | `CookedAgain` | `200 Cook` | `404`; `422` |
| `DELETE /cooks/{id}` | | `204` | `404` |
| `DELETE /catalog/cuts/{id}`, `DELETE /catalog/animals/{id}` | unchanged | `204` | new: `409` with `cooks_in_use` |
| `GET /me` | | `200 Me` (now with `units`) | |
| `PATCH /me` | `MeUpdate` | `200 Me` | `422` empty body or bad value |

Unknown `animal` or `cut` filter ids are not errors: they match no cooks (`200 []`).

## Risks / Trade-offs

- [iOS before 18.4 in a Home Screen app: the lock resolves but the screen still sleeps] → accepted; nothing detects it (research note §2). The toggle shows "on".
- [Wake lock on Chrome Android with the app installed has no source] → manual release check (proposal Impact). Task 3.2 was dropped at archive (no Android device); the check is tracked outside this change as `low-and-slow-cooking-lab-10q`.
- [`<datalist>` rendering differs across mobile browsers] → it is only a suggestion aid; typing still works everywhere.
- [dnd-kit is a new fe dependency] → it is maintained, has no runtime dependencies of note and is confined to the home list; the Move up/down buttons work without it.
- [A count-then-delete race in D5 surfaces as a 500] → only the owner can create cooks of their additions, so the race needs the same user on two devices at once.
- [Notes search without whitespace ("a b" matches "ab")] → same rule as catalog search; harmless for finding cooks.
- [Moving `AnimalSprite`, `localName` and `useDebounced` to `shared/` touches catalog imports] → mechanical; the catalog tests guard it.

## Migration Plan

One Alembic revision: create `cooks` with its constraints and indexes, add `users.units` with its default and check. Downgrade drops both. No data migration: there are no cooks yet. Deploy be before fe; the fe tolerates a missing `units` on `/me` only during that window by treating it as `metric`.

## Open Questions

- The Italian wording of the starter methods ("affumicatore", "forno", "barbecue", "kamado", "slow cooker", "sous-vide") is settled when the locale keys are written; it changes no behaviour.
