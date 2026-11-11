# Proposal

## Why

`docs/solution-design.md` sets the target architecture, but the code is still the bare scaffold: no database access, no shared error format, no typed client, no frontend routing. Every future domain feature needs these pieces. Building them once now, without any domain feature on top, keeps the first feature changes small and makes them all follow the same patterns: persistence per ADR-0004, the typed contract and Problem Details errors per ADR-0005, and the same-origin `/api` boundary per ADR-0003.

## What Changes

- **be**:
  - Reorganise the code by feature (`health/`) with a shared `core/`: settings (`pydantic-settings`), database engine and `get_session` dependency (sync SQLAlchemy 2.0 + `psycopg` v3), declarative base, domain exceptions, logging.
  - Add Alembic in `migrations/` with an empty baseline revision.
  - Every error response becomes Problem Details (RFC 9457), including validation errors, unknown routes and unexpected failures.
  - Every response carries an `X-Request-ID`, which also appears in every log record of that request.
  - Commit a snapshot of the OpenAPI schema (`openapi.json`), checked by a test against the running app.
  - Tests that touch persistence run against the `low-and-slow-cooking-lab-test` database of the orchestrator's `docker-compose.yaml`.
- **fe**:
  - Reorganise into `app/`, `features/health/` and `shared/`.
  - Add TanStack Query for server state and React Router in data mode for navigation, with a not-found page and a route error page.
  - Generate `src/shared/api/schema.d.ts` from the backend's OpenAPI snapshot with `openapi-typescript`, and call the API through `openapi-fetch`. Add `pnpm gen:api` and a staleness check, `pnpm gen:api:check`.
  - Turn Problem Details responses into a typed `ApiError`.
- Not in scope: domain features, authentication, production deployment, metrics and tracing. The status page and `GET /api/health` keep their current behaviour; `/api/health` still does not touch the database.

## Capabilities

### New Capabilities
- `api-errors`: the shape of every error the backend returns (Problem Details) and how the frontend exposes it to its code.
- `request-correlation`: the `X-Request-ID` header on every response and its presence in the backend's logs.
- `database-migrations`: how the backend's database schema is created and evolved through Alembic, and kept in step with the ORM models.
- `api-contract`: how the committed OpenAPI snapshot and the frontend's generated types stay in step with the backend.
- `app-shell`: the frontend's client-side routes, its not-found page and its route error page.

### Modified Capabilities
<!-- none: service-health requirements are unchanged -->

## Impact

- Repos: `be` and `fe` (keys in `mra-flow.toml`). `fe` depends on `be`: it consumes the OpenAPI snapshot and the Problem Details shape.
- be dependencies added: `sqlalchemy`, `psycopg[binary]`, `alembic`, `pydantic-settings`.
- fe dependencies added: `@tanstack/react-query`, `react-router`, `openapi-fetch`; dev dependency `openapi-typescript`.
- Error bodies change from FastAPI's `{"detail": ...}` to `application/problem+json`. No client consumes them yet.
- Prerequisite, outside this change: the orchestrator's `docker-compose.yaml` (PostgreSQL with `low-and-slow-cooking-lab-dev` and `low-and-slow-cooking-lab-test`), already in place. Running the backend tests requires Docker on the developer's machine.
- Docs: `CLAUDE.md` of both code repos (layout, commands).
