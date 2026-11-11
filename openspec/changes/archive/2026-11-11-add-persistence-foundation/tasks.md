# Tasks

## 1. be: core, errors, persistence, contract snapshot

- [x] 1.1 [be] Move health into the `health/` feature package (`router.py`, `schemas.py`) and mount it from `api.py`; update the Layout section of `CLAUDE.md`; verify `uv run pytest` and `uv run ruff check` pass with the existing tests unchanged
- [x] 1.2 [be] Add `pydantic-settings` and `core/config.py` with `Settings` and cached `get_settings()` (design D1), plus a committed `.env.example`; verify unit tests show the defaults and an environment override of `DATABASE_URL` and `LOG_FORMAT`
  Depends on: 1.1
- [x] 1.3 [be] Add `core/logging.py`: pure ASGI request-id middleware, context variable, logging filter, text and JSON formatters, idempotent `configure_logging` (design D7), wired in `create_app()`; verify tests for echoed, generated and rejected `X-Request-ID` and for JSON log lines carrying the request id pass
  Depends on: 1.2
  Covers: Every response carries a request identifier / Client sends a valid request identifier
  Covers: Every response carries a request identifier / Client sends no request identifier
  Covers: Every response carries a request identifier / Client sends an invalid request identifier
  Covers: Log format is selectable / JSON log output
- [x] 1.4 [be] Add `core/errors.py`: `ProblemDetails`, `ValidationErrorItem`, `DomainError`/`NotFound`/`Conflict`, handlers for domain, HTTP and validation errors, and the 500 safety net in the request-id middleware (design D6); declare `ProblemDetails` as the `422` and `default` responses of the `/api` router; verify tests, using test-only routes for domain errors, validation and a raising endpoint, pass for every status, for the absence of internals in a 500, for `X-Request-ID` on error responses and for the logged failure carrying the request id
  Depends on: 1.3
  Covers: Error responses use Problem Details / Unknown API route
  Covers: Error responses use Problem Details / Method not allowed
  Covers: Validation errors list the invalid fields / Invalid request input
  Covers: Domain errors map to their HTTP status / Resource not found
  Covers: Domain errors map to their HTTP status / Conflicting request
  Covers: Unexpected failures reveal no internals / Unhandled exception
  Covers: Backend never answers with gateway statuses / Unexpected failure status
  Covers: Every response carries a request identifier / Error response
  Covers: Log records carry the request identifier / Failure is logged with the identifier
- [x] 1.5 [be] Add `sqlalchemy`, `psycopg[binary]` and `alembic`; `core/db.py` (lazy engine, `get_session`), `core/models.py` (`Base` with naming convention), the `models.py` registry, `alembic.ini` + `migrations/` with an empty baseline revision (design D2-D4), and the test fixtures of design D5; document `docker compose up -d`, `uv run alembic upgrade head` and the registry step in `CLAUDE.md`; verify with the orchestrator's postgres running that the migration, drift and session commit/rollback tests pass, and that `GET /api/health` answers `200` with an unreachable `DATABASE_URL`
  Depends on: 1.2
  Covers: One command brings a database to the current schema / Empty database
  Covers: One command brings a database to the current schema / Database already up to date
  Covers: Migrations can be reverted / Full downgrade and upgrade
  Covers: Data model and migrations stay in step / Model changed without a migration
  Covers: Liveness does not depend on the database / Database down
- [x] 1.6 [be] Add `low_and_slow_be/export_openapi.py`, commit the generated `openapi.json` and a test comparing it with `app.openapi()` (design D8); document the export command in `CLAUDE.md`; verify the test passes, fails after an endpoint change without re-export, and that the document lists `ProblemDetails` as an error response of `GET /api/health`
  Depends on: 1.4
  Covers: Backend publishes a committed API description / Endpoint changed without updating the snapshot
  Covers: Backend publishes a committed API description / Snapshot up to date
  Covers: Error schema is part of the API description / Error responses documented

## 2. fe: layout, typed client, server state, routing

- [x] 2.1 [fe] Restructure `src/` into `app/` (with `main.tsx`, `index.html` updated), `features/health/` (`api.ts`, `components/HealthStatus.tsx`) and `shared/`, keeping behaviour and tests unchanged; update the Layout section of `CLAUDE.md` with the feature and import rules; verify `pnpm test`, `pnpm lint` and `pnpm build` pass
- [x] 2.2 [fe] Add `openapi-fetch` and `openapi-typescript`, `scripts/gen-api.mjs` with `pnpm gen:api` / `pnpm gen:api:check` reading `API_SCHEMA` (design D9), the committed `src/shared/api/schema.d.ts` (excluded from Prettier and ESLint) and `shared/api/client.ts` (design D10); rewrite `features/health/api.ts` on the client with the same results; document the commands in `CLAUDE.md`; verify the health API tests pass, `gen:api:check` passes against the be snapshot and fails after editing `schema.d.ts`
  Depends on: 1.6, 2.1
  Covers: Frontend types are generated from the API description / Generated types are stale
  Covers: Frontend types are generated from the API description / Generated types are current
- [x] 2.3 [fe] Add `shared/api/errors.ts` with `ApiError`, `toApiError` and `unwrap` (design D11); verify unit tests for a Problem Details body, a non-Problem-Details error body, a successful result and a network failure pass
  Depends on: 2.2
  Covers: Frontend exposes API failures as one typed error / Problem Details response
  Covers: Frontend exposes API failures as one typed error / Error response without Problem Details
- [x] 2.4 [fe] Add `@tanstack/react-query`, `app/providers.tsx` with the defaults of design D12, `features/health/hooks/useHealth.ts` and the `renderWithProviders` test helper; move `HealthStatus` onto the hook; verify every existing `HealthStatus` test (checking, up, error, unreachable) passes through the providers
  Depends on: 2.2
- [x] 2.5 [fe] Add `react-router`, `app/router.tsx` with `RootLayout`, `NotFound`, `RouteError` and `features/health/routes.tsx` (design D13), and render the router from `app/main.tsx`; verify memory-router tests for the heading, the status page at `/`, the not-found page with its link, a throwing page and a page failing with an `ApiError` pass
  Depends on: 2.3, 2.4
  Covers: Every page shares the app frame / Any page
  Covers: Root address shows the status page / Open the root address
  Covers: Unknown addresses show a not-found page / Unknown address
  Covers: Page failures show an error page / Page throws while rendering
  Covers: Page failures show an error page / Page fails with an API error

## 3. Integration

- [x] 3.1 [fe] With the orchestrator's postgres up, `uv run alembic upgrade head` and the be dev server running, and `pnpm dev`: verify in a browser that `/` shows "Backend is up" and `/no-such-page` shows the not-found page, that `GET /api/does-not-exist` through the Vite proxy returns `application/problem+json` with an `X-Request-ID`, that stopping the be makes `/` show "Backend is unreachable", and that `API_SCHEMA=../be/openapi.json pnpm gen:api:check` passes
  Depends on: 1.5, 1.6, 2.5

## Workflow follow-up

- `/mra-verify add-persistence-foundation`, then `/mra-archive add-persistence-foundation`.
- After archive, align the text of ADR-0003 ("relative `/api/...` URLs") with design D10 if the user wants it worded as "same-origin".
