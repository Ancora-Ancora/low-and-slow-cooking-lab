# Design

## Context

`docs/solution-design.md` describes the target layout and stack; ADR-0003, ADR-0004 and ADR-0005 hold the decisions. This design does not restate them; it settles how to get from the current scaffold to that layout. See proposal.md - Why.

Current state:

- **be**: three flat modules (`main.py` with `create_app()`, `api.py` with the `/api` router, `health.py`), plus tests through `TestClient` that check everything lives under `/api`. Dependencies: `fastapi`, `uvicorn` only.
- **fe**: `src/api/health.ts` (`checkHealth`, a discriminated result that never rejects), `src/components/HealthStatus.tsx` (`useEffect` + `useState`), `src/App.tsx` with the heading. Tests stub `fetch` with `vi.stubGlobal`.
- **Orchestrator**: `docker-compose.yaml` already starts `postgres:18.1` on `127.0.0.1:5432` with the databases `low-and-slow-cooking-lab-dev` and `low-and-slow-cooking-lab-test` (user and password `low_and_slow`). Docker is not installed on the current host yet.

## Goals / Non-Goals

**Goals:**
- Reach the layouts of solution-design sections 4 and 5, with `health` as the only feature.
- Make every pattern a future feature needs usable and tested: session dependency, migrations, domain exceptions, typed client, query hooks, feature routes.

**Non-Goals:**
- No ORM model and no table: the baseline migration is empty.
- No `repository.py` anywhere: it is optional and nothing needs it yet.
- No CI pipeline: the checks are commands and tests that `/mra-verify` runs.

## Decisions

### D1. Settings with local-development defaults

`core/config.py` defines `Settings(BaseSettings)` reading the environment and `.env`:

| Setting | Default |
|---|---|
| `database_url` | `postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-dev` |
| `test_database_url` | the same URL with `low-and-slow-cooking-lab-test` |
| `log_level` | `INFO` |
| `log_format` | `text` (or `json`) |

`get_settings()` is cached with `lru_cache` and used as a dependency.

The defaults point at the orchestrator's compose file, so `uv run uvicorn ...` and `uv run pytest` work with no `.env`. `.env.example` documents every variable. Production overrides them from the environment (solution-design section 9).

Alternative rejected: a required `DATABASE_URL` with no default. It is safer against misconfiguration, but every fresh checkout and worktree would need a `.env` before the app even starts.

### D2. Lazy engine, one session per request

`core/db.py` builds the engine and the `sessionmaker` on first use, cached, never at import or in `create_app()`. This keeps `GET /api/health` and every non-database test independent of PostgreSQL (spec: Liveness does not depend on the database).

`get_session()` yields one `Session` per request: it commits after the handler returns and rolls back on any exception. Endpoints that use it are `def` (ADR-0004).

### D3. Declarative base with a naming convention, one model registry

`core/models.py` defines `Base(DeclarativeBase)` whose `MetaData` sets a constraint naming convention (`ix`, `uq`, `ck`, `fk`, `pk`). Alembic then generates stable, reversible constraint names.

`low_and_slow_be/models.py` imports every feature's `models` module. It is the single import Alembic and the drift test use to see the full metadata. Today it imports nothing but `Base`.

### D4. Alembic at the repo root, configured from Settings

- `alembic.ini` and `migrations/` live at the be repo root.
- `migrations/env.py` takes its URL from `get_settings().database_url`, unless the caller passes a connection through `config.attributes["connection"]`, as the tests do. Its `target_metadata` is `Base.metadata` from the registry.
- There is one empty baseline revision.
- Migrations must implement `downgrade()` (spec: Migrations can be reverted).

### D5. Database tests: real PostgreSQL, savepoint per test

In `tests/conftest.py`:

- A session-scoped `db_engine` fixture connects to `test_database_url`. It drops everything to an empty schema (`downgrade base`), runs `upgrade head` once, and yields.
- If the database is unreachable, the fixture fails with a message naming `docker compose up -d` in the orchestrator. It does not skip, so a missing database is never mistaken for green.
- A function-scoped `db_session` fixture opens a connection and an outer transaction, and binds a `Session` with `join_transaction_mode="create_savepoint"`. It rolls the outer transaction back at the end, so code that commits stays isolated.
- A `client` fixture overrides `get_session` with that session through `app.dependency_overrides`.
- Tests that need the database use these fixtures; all other tests never touch them and run without PostgreSQL.

The migration tests (upgrade from empty, idempotent upgrade, downgrade/upgrade cycle) run on their own connection. They leave the database at head.

The drift check uses `alembic.autogenerate.compare_metadata` against the migrated test database and asserts no differences. A second test proves the check bites: it builds a copy of the metadata with an extra table and asserts the difference is reported.

### D6. Errors: domain exceptions, handlers, and an outer safety net

`core/errors.py` holds:

- **The models**: `ProblemDetails` (`type`, default `about:blank`; `title`; `status`; optional `detail`; optional `errors: list[ValidationErrorItem]`) and `ValidationErrorItem` (`loc: list[str | int]`, `msg`, `type`).
- **The domain exceptions**: `DomainError` with `NotFound` (404) and `Conflict` (409). They carry a `detail` and nothing HTTP-specific beyond the status mapping held by the handler.
- **The handlers**, registered in `create_app()`:
  - `DomainError` → its status;
  - Starlette's `HTTPException` → its status, which covers unknown routes (404) and wrong methods (405);
  - `RequestValidationError` → 422 with `errors`.

  All three answer `application/problem+json`, with `title` set to the HTTP reason phrase.

Unexpected exceptions are **not** handled with `app.exception_handler(Exception)`. Starlette routes those to `ServerErrorMiddleware`, which sits outside every user middleware, so the response would lose `X-Request-ID`. Instead the request-correlation middleware (D7) catches any exception escaping the app, logs it with the request id and the traceback, and answers 500 Problem Details itself, without `detail`. This also guarantees no 502/503/504 ever comes from the backend.

In the OpenAPI document, the `/api` router declares `ProblemDetails` as the `422` response (replacing FastAPI's `HTTPValidationError`) and as the `default` error response, both with media type `application/problem+json`.

Alternative rejected: keeping FastAPI's `{"detail": ...}` (see ADR-0005).

### D7. Request correlation as a pure ASGI middleware

`core/logging.py` holds the middleware, a `ContextVar` with the current request id, a `logging.Filter` that copies it onto every record (`-` outside a request), and `configure_logging(settings)`.

The middleware:
- validates the incoming `X-Request-ID` against `^[A-Za-z0-9._-]{1,128}$` and generates `uuid4().hex` otherwise;
- sets the context variable;
- adds the header to every response it sends, including its own 500.

It is pure ASGI, not `BaseHTTPMiddleware`, so it does not buffer responses or break the context variable across tasks.

`configure_logging` uses `logging.config.dictConfig`:
- a text formatter (`%(asctime)s %(levelname)s %(name)s [%(request_id)s] %(message)s`);
- a small JSON formatter written in the module (timestamp, level, logger, message, request_id, plus `exc_info` when present).

No `structlog`; uvicorn's loggers go through the same handler. The function is idempotent, because `create_app()` runs once per test module.

### D8. OpenAPI snapshot committed in be

`openapi.json` at the be repo root is the contract artifact.

- `uv run python -m low_and_slow_be.export_openapi` writes `create_app().openapi()` as JSON (2-space indent, sorted keys, trailing newline).
- A be test compares the parsed file with `app.openapi()`, with a failure message naming the command.

Alternative rejected: having the fe fetch `/api/openapi.json` from a running backend. Generation and the staleness check would then need a live backend, and the result would depend on which branch happens to be running.

### D9. fe type generation from a path, defaulting to the sibling checkout

- `pnpm gen:api` runs `scripts/gen-api.mjs`. The script reads the schema from `API_SCHEMA` (a path or URL; default `../low-and-slow-cooking-lab-be/openapi.json`), generates it with `openapi-typescript`'s programmatic API and writes `src/shared/api/schema.d.ts`.
- `pnpm gen:api:check` runs the same generation in memory and exits non-zero if it differs from the committed file.
- In a worktree the sibling is `../be`, so `/mra-build` and `/mra-verify` run `API_SCHEMA=../be/openapi.json pnpm gen:api:check`.
- `schema.d.ts` is excluded from Prettier and ESLint: it is generated.

### D10. One `openapi-fetch` client with a late-bound `fetch` and an absolute same-origin base

`shared/api/client.ts` exports `api = createClient<paths>({ baseUrl: globalThis.location.origin, fetch: (request) => globalThis.fetch(request) })`.

- The schema paths already start with `/api`, so feature code writes `api.GET("/api/health")`.
- **Late-bound `fetch`**: `openapi-fetch` captures `globalThis.fetch` when the client is created, which would ignore `vi.stubGlobal("fetch", ...)` in tests. The wrapper reads it at call time.
- **`location.origin` as base**: `openapi-fetch` builds a `Request`, and Node's `Request` (the one tests use) rejects relative URLs.

  This does **not** contradict ADR-0003, and here is why. The URL is still the page's own origin + `/api/...`: no per-environment backend URL, no CORS, same paths everywhere. Only the literal string sent to `fetch` is absolute. The text of ADR-0003 ("relative `/api/...` URLs") describes the intent this keeps, and the fe `CLAUDE.md` is updated to say "same-origin `/api/...` URLs".

Consequence for tests: `fetch` now receives one `Request` argument instead of `(url, init)`. The tests assert on `request.url` and on its headers.

### D11. `ApiError` and the `unwrap` helper

`shared/api/errors.ts` holds the following.

- **`class ApiError extends Error`** with `status`, and optional `title`, `detail` and `errors`.
- **`toApiError(response, body)`**: builds the error and fills the Problem Details fields only when the body is an object with a numeric `status` and a string `title`.
- **`unwrap(result)`**: takes an `openapi-fetch` result and returns `data`, or throws `ApiError`. Network failures still reject with the original `TypeError`.

Feature hooks call `unwrap` inside their `queryFn`, so TanStack Query exposes the `ApiError` as the query's `error`.

`health` is the exception. It keeps its existing behaviour, a discriminated result that never rejects (service-health spec): `features/health/api.ts` maps the client result itself, with the same 502/503/504 → unreachable rule.

### D12. TanStack Query defaults

`app/providers.tsx` creates one `QueryClient` with `retry: false` and `refetchOnWindowFocus: false`. Retries hide failures and make loading states and tests timing-dependent; a feature can opt in per query.

`useHealth()` in `features/health/hooks/` wraps `checkHealth` with the query key `["health"]`. `HealthStatus` maps pending to "Checking backend…" and otherwise keeps today's texts.

Tests render through a `renderWithProviders` helper in `src/test/`, which creates a fresh `QueryClient` per test.

### D13. Routes: the frame outside, the error boundary inside

`app/router.tsx` exports `routes`:

```
{ element: <RootLayout/>,                 // heading + <Outlet/>
  children: [
    { errorElement: <RouteError/>,        // pathless: errors render inside the frame
      children: [...healthRoutes, { path: "*", element: <NotFound/> }] } ] }
```

- `healthRoutes` (`features/health/routes.tsx`) contributes the index route with the status page.
- `RootLayout`, `NotFound` and `RouteError` live in `app/`.
- `RouteError` reads `useRouteError()` and, for an `ApiError`, shows its status and title.
- `main.tsx` uses `createBrowserRouter(routes)`; tests use `createMemoryRouter(routes, { initialEntries })`.
- No `loader`s.
- `src/main.tsx` moves to `src/app/main.tsx`, and `index.html` points to it.

## Contract: fe -> be

The fe implements against exactly this; the be guarantees it.

**Endpoints**
- `GET /api/health`: unchanged. `200`, `application/json`, `{"status":"ok"}`; never touches the database.

**Error body**: every `4xx`/`5xx`, content type `application/problem+json`:

```json
{
  "type": "about:blank",
  "title": "Unprocessable Content",
  "status": 422,
  "detail": "optional human-readable text",
  "errors": [{ "loc": ["body", "name"], "msg": "Field required", "type": "missing" }]
}
```

- `type`, `title`, `status`: always present; `status` equals the HTTP status.
- `detail`: present when there is an explanation; never present on `500`.
- `errors`: present only on `422`.
- Statuses the fe may see from the be: `404` (unknown route or `NotFound`), `405`, `409` (`Conflict`), `422`, `500`. The be never sends `502`, `503` or `504`; from the proxy those mean "backend unreachable" (unchanged).

**Headers**
- Every response has `X-Request-ID`. The fe does not send one yet and does not read it yet.

**Contract artifact**
- `openapi.json` at the be repo root, equal to `/api/openapi.json`.
- Component schemas `ProblemDetails` and `ValidationErrorItem`; `422` and `default` responses reference `ProblemDetails`.
- The fe reads it through `API_SCHEMA` (D9).

## Risks / Trade-offs

- [Docker is not installed on the host, so database tests cannot run] → The `/mra-build` toolchain preflight checks `docker compose version` for `be` and stops with the install hint. The non-database tests still run on their own.
- [Session-scoped `downgrade base` wipes the test database] → It only ever targets `test_database_url`. The fixture refuses to run if that URL equals `database_url`.
- [The `openapi-fetch` + `Request` + jsdom combination differs from the browser] → D10's late-bound `fetch` and absolute base. The integration task checks the real browser path through the Vite proxy.
- [`eslint-plugin-react-refresh` warns on `routes.tsx` files that export route objects] → Feature `routes.tsx` files export only route objects whose components live in their own files, or that file pattern is exempted in the ESLint config.
- [`openapi.json` differs only by key order or formatting] → The be test compares parsed JSON. The export is deterministic (sorted keys), so diffs stay readable.
- [A future feature forgets to import its models in the registry] → The drift test then reports a missing table only once a migration exists. The be `CLAUDE.md` names the registry step.

## Migration Plan

Nothing is deployed yet. Locally, run `docker compose up -d` in the orchestrator, then `uv run alembic upgrade head` in be. Rollback: drop the `change/add-persistence-foundation` branches; the database volume can be reset with `docker compose down -v`.
