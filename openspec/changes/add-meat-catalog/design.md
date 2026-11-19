# Design

## Context

- See `proposal.md` for the why. ADR-0007 puts catalog data in the be and drawings in the fe; ADR-0008 keeps custom animals and cuts in the same tables with a nullable owner, and fixes how numbering survives later releases.
- be: FastAPI with one package per feature (`router` → `service` → `models`), every new router under `protected_router` (`tests/test_protected_routes.py`), domain errors from `core/errors.py`, `SessionDep` for DB endpoints (ADR-0004), Alembic with a drift test, `openapi.json` committed and snapshot-tested (ADR-0005).
- fe: features under `src/features/<x>/` (`api.ts`, `hooks/`, `components/`, `routes.tsx`), pages composed in `app/router.tsx` under `RequireUser`, strings only in `src/locales/{it,en}.json`, semantic tokens in `app/theme.css`, `claude-md.test.ts` requiring every new feature folder in fe `CLAUDE.md` § Layout. `theme.css` has no `--chart-*` tokens yet; this change adds them.
- `users` rows are deleted by hand (account deletion is manual), so additions must cascade from `users`.

## Goals / Non-Goals

**Goals:**
- One table set for catalog and additions, so `add-cooks` adds one foreign key to `cuts`.
- Catalog content defined once (the data migrations) and checked against the drawings in the fe test suite without the fe needing a database.
- Search and the duplicate rule run as indexed lookups on precomputed keys, not on string functions over every row.

**Non-Goals:**
- Full-text search, ranking or typo tolerance: substring matching is enough for a few hundred names.
- Pagination: the catalog is small and each search kind is capped.
- An admin path to edit the catalog: it changes only with a release.

## Decisions

### D1. Identifiers: readable keys for the catalog, UUIDs for additions

Every `id` is a string. Catalog rows use stable keys written by the migrations: animals `beef`, `pork`, `lamb`, `chicken`; butchery styles `italian`, `american`; butcher charts `<animal>-<style>` (`beef-italian`); cuts `<chart>-<number>` (`beef-italian-12`). Additions use a UUID in text form. URLs and the API use the same ids.

Catalog keys are stable across databases, so frontend drawings, tests and future cook rows can name them, and the cut key follows ADR-0007's contract (chart key plus cut number). Custom cuts must not carry their number in their id, because a release may renumber them (ADR-0008). Alternative: integer surrogate keys for all: ids would differ between databases and the fe could not name a catalog cut.

### D2. Schema

- `butchery_styles(id, name_it, name_en, position)`.
- `animals(id, owner_id NULL → users ON DELETE CASCADE, name_it, name_en, position NULL, created_at)`. Catalog animals have a `position`; custom animals sort after them by `created_at`.
- `butcher_charts(id, animal_id → animals ON DELETE CASCADE, style_id NULL → butchery_styles, owner_id NULL → users ON DELETE CASCADE)`, unique `(animal_id, style_id)` with `NULLS NOT DISTINCT` (PostgreSQL 15+).
- `cuts(id, chart_id → butcher_charts ON DELETE CASCADE, owner_id NULL → users ON DELETE CASCADE, number, name_it, name_en, has_area, created_at)`, unique `(chart_id, owner_id, number)` with `NULLS NOT DISTINCT`, check `number >= 1`.
- `cut_synonyms(cut_id → cuts ON DELETE CASCADE, language, synonym)`, primary key on all three, check `language IN ('it','en')`.
- `cut_parts(cut_id → cuts ON DELETE CASCADE, part_id → cuts ON DELETE CASCADE)`, primary key on both: the parts of a catalog composite cut. Only the migrations write it; a be test checks that every part belongs to the composite's own chart and has an area, and that a composite has at least two parts.
- `name_keys(id, animal_id NULL → animals ON DELETE CASCADE, cut_id NULL → cuts ON DELETE CASCADE, chart_id NULL, owner_id NULL, name_key, search_key)`: one row per name and per synonym of every animal and cut, with a check that exactly one of `animal_id` and `cut_id` is set, an index on `name_key` and a `pg_trgm` GIN index on `search_key`. Rows are written with their entity in the same transaction: by the migrations for the catalog, by the service for additions. A rename replaces the entity's rows.
- `custom_cut_counters(chart_id → butcher_charts ON DELETE CASCADE, owner_id → users ON DELETE CASCADE, last_number)`, primary key `(chart_id, owner_id)`: the highest cut number that chart has ever given that user. The first add starts from the chart's highest catalog number.
- A custom name is stored in both `name_it` and `name_en`, so readers never branch on "custom".

`owner_id IS NULL` marks catalog rows; only migrations write them. A visibility predicate `owner_id IS NULL OR owner_id = :user` sits in one repository helper used by every query, so another user's rows always read as `404`.

Alternative for names: a single `names(entity, language, text, is_synonym)` table for everything. More uniform, but every read of a chart joins it twice; two name columns plus a synonyms table keep the common reads flat.

### D3. Name keys for duplicates and search

Two pure functions in `catalog/keys.py`:
- `name_key(text)`: Unicode NFKC, `casefold()`, all whitespace removed. Used by the duplicate rule (case and spacing do not matter, accents do).
- `search_key(text)`: `name_key`, then NFKD with combining marks dropped. Used by search (accents do not matter either).

Duplicate check: an addition's `name_key` must not equal any `name_keys.name_key` in its scope: for an animal, rows with `animal_id` set and visible to the user; for a cut, rows with `cut_id` set, of the same `chart_id` and visible to the user. Rename excludes the entity's own rows. Search: `search_key LIKE '%' || :q || '%'` over visible rows, with `exact` set when some matching row's `name_key` equals `name_key(q)`.

The migrations cannot import application code that may change later, so the catalog data migration carries its own copy of both functions, and a be test checks that every catalog `name_keys` row equals what `catalog/keys.py` computes today. Alternative: `unaccent` and `lower` in SQL: needs a second extension and an immutable wrapper function for indexing, and Python and SQL could disagree on what "spacing" means.

### D4. Numbering and its concurrency

Adding a custom cut runs `INSERT ... ON CONFLICT (chart_id, owner_id) DO UPDATE SET last_number = custom_cut_counters.last_number + 1 RETURNING last_number`, seeded with the chart's highest catalog number, so two concurrent adds by the same user never take the same number and a deleted number is never handed out again. The `(chart_id, owner_id, number)` unique constraint is the backstop.

### D5. Catalog content as data migrations, exported for the fe

- One schema migration creates the tables and enables `pg_trgm`. One data migration per butcher chart (eight in this change) inserts its animal and style if missing, the chart, its cuts, synonyms and `name_keys`. Each migration holds its data as Python literals: a later release adds a new migration and never edits an old one. Downgrades delete exactly the rows they inserted.
- `uv run python -m low_and_slow_be.catalog.export` writes `catalog.json` at the be root: every catalog butcher chart with its cuts (id, number, names, synonyms, `has_area`, `parts`), read from a migrated database. It is committed, and a be test fails when it differs from the migrated test database, like the `openapi.json` snapshot.
- fe `pnpm gen:catalog` copies the `has_area` view of it (`chart id → cut numbers with an area`) into `src/features/catalog/drawings/catalog-areas.json`, with `pnpm gen:catalog:check` mirroring `gen:api:check` (source `CATALOG_JSON`, default `../low-and-slow-cooking-lab-be/catalog.json`). The drawings test reads only the committed fe copy, so `pnpm test` needs no be checkout.

Alternative: a fixture file read by both repos at run time. The migrations would then depend on a mutable file, and old migrations would change their output when it is edited.

### D6. Cut content comes from the research note

The cut lists (numbers, Italian and English names, synonyms, areas, composite parts) are those of `docs/research/2026-11-17-meat-cuts-italian-american.md`, and the user reviews its unsourced rows before `/mra-track`. The data migrations transcribe the note's `#` numbering, which follows these rules:

- Numbering per chart: cuts with an area first, from the front of the animal to the back and top to bottom, then composite cuts, then offal, then the whole animal last.
- A part of the silhouette cooked as a piece is an area (feet, trotters, shanks, chicken neck); an organ or minor appendage is offal (snout, ear, tail, oxtail).
- Composite cuts exist only on the chicken charts: leg and half chicken in both styles, whole wing in the American one.
- Italian beef follows the Mipaaf 19-cut chart, with petto split into punta di petto and fiocco; costata is a synonym of lombata, not an area. Mipaaf numbers stay in the note's `Ref` column only.
- English names and synonyms are American; British names are left out. "Spinacino" is not a synonym of tri-tip.

### D7. Drawings

- `src/features/catalog/drawings/`: `<chart-id>.svg` (eight), `sprites/<animal-id>.svg` (four) and `sprites/custom.svg`. Each chart is a stylised side view: one `<path data-cut="N">` per cut with an area, an outline, nothing else. Fills and strokes use `var(--chart-area)`, `var(--chart-area-alt)`, `var(--chart-stroke)`, `var(--chart-highlight)` and `var(--chart-label)` from `theme.css`, defined from the ember palette for light and dark.
- `ButcherChart` imports a chart with Vite's `?raw`, renders it inline, and handles taps by delegation on `[data-cut]`; each area gets `role="link"`, `tabindex="0"` and an `aria-label` with the cut's name, and Enter opens it. A `highlight` prop takes a list of cut numbers and marks their areas with `--chart-highlight`: the cut's own area, or the areas of a composite cut's parts. Inline rendering is needed for tapping and theming; `?raw` adds no dependency (no SVGR).
- `drawings.test.ts` reads each SVG with `fs` and compares its `data-cut` numbers with `catalog-areas.json`: no unknown number, no duplicate, no missing area.
- The drawings are drawn by the agent in `/mra-build`, following the cut boundaries of the research note; the user approves them by eye in `/mra-verify`.

### D8. Frontend pages and state

- Feature `catalog` with routes `/animals`, `/animals/:animalId` and `/cuts/:cutId`, all under `RequireUser`. Query keys: `["catalog","animals"]`, `["catalog","chart",id]`, `["catalog","cut",id]`, `["catalog","search",q]`. Adds, renames and deletes invalidate `["catalog"]`.
- The animal page reads the animals list for the animal's charts, then the selected chart. The style choice is kept in `sessionStorage` (`lsl.catalog.style`), read in `try/catch`; without it the style follows the interface language (`it` → `italian`, `en` → `american`). A style the animal lacks falls back to its first chart.
- Search: a 300 ms debounce, the trimmed text sent only when 1 to 60 characters long, previous results kept while the next request runs. "Add as cut" opens a list of every butcher chart the user can see, labelled "animal · style".
- The add and rename form is one text field with `maxLength=60`. On `409` it shows the conflict message and a link to `existing` (D9 contract). "Delete" asks for confirmation with the native `confirm` dialog.
- Home: a "Browse cuts" link to `/animals`. The back arrow already shows on every page but the home and welcome.

## Contract: fe -> be

All endpoints are under `/api/catalog`, in `protected_router` (`401` Problem Details without a session), described in `openapi.json`. Unsafe methods are subject to the existing `Origin` check (`403`). Errors are Problem Details (ADR-0005).

Shared shapes:

```
Names     = { it: string, en: string }
Style     = { id: string, names: Names }
ChartRef  = { id: string, style: Style | null }
Animal    = { id: string, names: Names, custom: boolean, charts: ChartRef[] }
AnimalRef = { id: string, names: Names, custom: boolean }
Cut       = { id: string, number: int, names: Names,
              synonyms: { it: string[], en: string[] },
              custom: boolean, has_area: boolean,
              parts: string[] }   // ids of the parts of a composite cut, else []
CutDetail = Cut & { chart: { id: string, animal: AnimalRef, style: Style | null } }
NameIn    = { name: string }   // trimmed by the be; 1..60 chars after trimming, else 422
```

| Method and path | Success | Errors |
|---|---|---|
| `GET /animals` | `200 Animal[]`: catalog by `position`, then the user's custom animals by creation | |
| `POST /animals` (`NameIn`) | `201 Animal` (custom, one chart with `style: null`) | `409` duplicate, `422` |
| `PATCH /animals/{id}` (`NameIn`) | `200 Animal` | `403` catalog, `404`, `409`, `422` |
| `DELETE /animals/{id}` | `204` (chart and cuts go with it) | `403` catalog, `404` |
| `GET /charts/{id}` | `200 { id, animal: AnimalRef, style: Style \| null, cuts: Cut[] }`, cuts by `number` | `404` |
| `POST /charts/{id}/cuts` (`NameIn`) | `201 CutDetail` | `404`, `409`, `422` |
| `GET /cuts/{id}` | `200 CutDetail` | `404` |
| `PATCH /cuts/{id}` (`NameIn`) | `200 CutDetail`, number unchanged | `403` catalog, `404`, `409`, `422` |
| `DELETE /cuts/{id}` | `204` | `403` catalog, `404` |
| `GET /search?q=` | `200 { exact: boolean, animals: AnimalRef[], cuts: CutDetail[] }`, at most 20 of each, animals by catalog `position` then name, cuts by animal, chart, number | `422` when the trimmed `q` is not 1..60 chars |

- `404` covers both "does not exist" and "another user's": the be never reveals other users' additions.
- `403` is answered only for a catalog row, which every user can see.
- `409` Problem Details carries one extra member, `existing: { kind: "animal" | "cut", id: string }`. `ProblemDetails` in `core/errors.py` gains it as an optional field (absent elsewhere), and `Conflict` takes it; the fe `ApiError` keeps it as `existing`.
- Custom names come back in both `names.it` and `names.en`, identical; custom cuts have empty synonym and part lists.

## Risks / Trade-offs

- [The cut lists are long and domain-heavy, and a wrong cut number is costly once cooks reference it] → research note first, user review before `/mra-track`, and catalog numbers fixed from the first release.
- [Several Italian pork, lamb and chicken rows rest on common usage, not on an official chart] → marked "unsourced" in the note and reviewed by the user.
- [Hand-drawn stylised SVGs may look poor] → kept deliberately simple (flat areas, one outline); the user approves them at verify, and redrawing a chart never changes the data contract.
- [`NULLS NOT DISTINCT` needs PostgreSQL 15+] → the orchestrator `docker compose` runs `postgres:18.1`; any production server must be 15 or newer.
- [`name_keys` is a derived table that can drift from the names] → written only by the migrations and by the service in the same transaction as the name; a be test recomputes every row.
- [A future release adds a catalog animal that a user already added] → ADR-0008 settles cuts only; that release's migration decides how to fold the custom animal in. Not needed now.
- [Search results grow with users' additions] → each kind capped at 20; the trigram index keeps `LIKE '%q%'` fast.

## Migration Plan

- Deploy the be first: `alembic upgrade head` creates the tables and the catalog. The downgrade drops them, and with them every addition.
- Then the fe. Until it is deployed, nothing calls the new endpoints.

## Open Questions

- The unsourced rows of the research note (D6), which the user reviews before `/mra-track`. Corrections change the data migrations' content, not the specs or the tasks.
