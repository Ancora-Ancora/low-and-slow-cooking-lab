# Solution design

## 1. Scope and status

This document describes the technical architecture of Low & Slow Cooking Lab: its components, stack, local development setup and production constraints. Product scope and domain language are out of scope here; they live in `GLOSSARY.md` and in the OpenSpec specs.

Every architectural decision is recorded in `docs/adr/`; this document refers to the ADRs and does not restate their reasoning (see [Decisions](#10-decisions)). Feature-level design lives in each OpenSpec change's `design.md`.

Status: target architecture. Today the code implements only the scaffold (the `service-health` spec). Persistence, the generated API client, TanStack Query, React Router, Problem Details, logging and the dev compose file come with future changes.

## 2. System context

```mermaid
flowchart LR
    user([User]) -->|HTTPS| browser[Browser running the fe SPA]
    browser -->|same-origin /api| system[Low & Slow Cooking Lab]
```

A single kind of user works through the browser. The system has no external integrations yet.

## 3. Container view

The whole stack, top to bottom, in one picture: [solution-design-stack.md](solution-design-stack.md).

| Container | Repo | Tech | Role |
|---|---|---|---|
| `fe` | `low-and-slow-cooking-lab-fe` | TypeScript, React, Vite (ADR-0002) | Single-page app; static files in production, no server code |
| `be` | `low-and-slow-cooking-lab-be` | Python 3.13, FastAPI, Pydantic, SQLAlchemy, Alembic (ADR-0001, ADR-0004) | HTTP API under `/api` (ADR-0003) |
| `postgres` | none (container image) | PostgreSQL, pinned version | Persistent data, owned by `be` |
| reverse proxy | production only, undecided | | Serves `fe` and forwards `/api` to `be` |

### Development

```mermaid
flowchart LR
    browser[Browser] --> vite["Vite dev server<br/>(pnpm dev)"]
    vite -->|"proxy /api, no rewrite"| be["be: uvicorn --reload<br/>(uv run)"]
    be -->|psycopg| pg[("postgres<br/>orchestrator docker-compose.yaml")]
```

### Production (constraints only; see section 9)

```mermaid
flowchart LR
    browser[Browser] --> proxy[Reverse proxy]
    proxy -->|"/ : static fe build"| static[fe dist]
    proxy -->|"/api, no rewrite"| be[be]
    be --> pg[(PostgreSQL)]
```

## 4. Backend components

### Layout

The backend is organised by feature; each feature is layered. Shared plumbing lives in `core/`.

```
low-and-slow-cooking-lab-be/
├── migrations/                  # Alembic env and versions
├── src/low_and_slow_be/
│   ├── main.py                  # app factory: routers, middleware, exception handlers
│   ├── api.py                   # mounts every feature router under /api
│   ├── core/
│   │   ├── config.py            # Settings (pydantic-settings)
│   │   ├── db.py                # engine, sessionmaker, get_session dependency
│   │   ├── models.py            # declarative Base
│   │   ├── errors.py            # domain exceptions + Problem Details handlers
│   │   └── logging.py           # logging setup, request_id middleware
│   └── <feature>/               # e.g. health/, recipes/
│       ├── router.py            # HTTP only: path, status, dependencies
│       ├── schemas.py           # Pydantic request/response models
│       ├── service.py           # application logic, raises domain exceptions
│       ├── models.py            # SQLAlchemy ORM models
│       └── repository.py        # optional: only when queries become non-trivial
└── tests/
```

### Dependency rules

- `router` → `service` → `models` (and `repository` when present). Nothing depends upward.
- A router never builds queries; a service never imports FastAPI or raises `HTTPException`.
- ORM models never leave the API: responses are always `schemas.py` models.
- A feature may use `core/`; cross-feature calls go through the other feature's `service`, never its `models` directly.

### Persistence (ADR-0004)

- SQLAlchemy 2.0, synchronous `Session`, driver `psycopg` v3; DB endpoints are `def`, not `async def`.
- `core/db.py` exposes `get_session`, a FastAPI dependency yielding one session per request: commit on success, rollback on error.
- Schema changes go only through Alembic migrations in `migrations/`; `alembic upgrade head` is the one way to bring a database up to date.

### Validation and errors (ADR-0005)

- Pydantic validates every request body, query and path parameter; FastAPI's 422 is reshaped into Problem Details with `errors: [{loc, msg, type}]`.
- Services raise domain exceptions from `core/errors.py` (`NotFound`, `Conflict`, ...). One handler maps them to `application/problem+json` with the matching status.
- Unexpected exceptions become a 500 Problem Details with no internal detail; the full trace goes to the log with the `request_id`.

### Configuration and logging

- `core/config.py` defines one `Settings` class (`pydantic-settings`) read from the environment or a `.env` file (`DATABASE_URL`, `LOG_LEVEL`, `LOG_FORMAT`, ...). A `.env.example` is committed; `.env` is not. Code gets settings through a dependency, never from `os.environ` directly.
- Stdlib `logging`, configured in `core/logging.py`: human-readable output in development, JSON in production (`LOG_FORMAT`).
- A middleware assigns each request a `request_id` (taken from the `X-Request-ID` header or generated), adds it to every log record and echoes it in the response.
- Metrics and tracing are out of scope (see [Open questions](#11-open-questions)).

## 5. Frontend components

### Layout

The frontend is organised by feature, with the same feature names as the backend: an end-to-end change touches `fe/src/features/<x>/` and `be/src/low_and_slow_be/<x>/`.

```
low-and-slow-cooking-lab-fe/src/
├── app/                         # app shell
│   ├── main.tsx                 # entry point
│   ├── providers.tsx            # QueryClientProvider, future AuthProvider
│   └── router.tsx               # createBrowserRouter, composes feature routes
├── features/
│   └── <feature>/               # e.g. health/, recipes/
│       ├── api.ts               # typed calls to /api/<feature> via the shared client
│       ├── hooks/               # TanStack Query hooks: useRecipes, useCreateRecipe
│       ├── components/
│       └── routes.tsx           # the feature's route objects
└── shared/
    ├── api/
    │   ├── schema.d.ts          # generated by openapi-typescript, committed
    │   ├── client.ts            # openapi-fetch client, baseUrl "/api"
    │   └── errors.ts            # Problem Details → typed ApiError
    └── ui/                      # generic components
```

### Dependency rules

- A feature imports from `shared/`, never from another feature.
- `app/` composes features; features do not import from `app/`.
- Only `features/<x>/api.ts` calls the HTTP client; components use the feature's hooks.

### Server state

- TanStack Query owns all server state: caching, refetch, loading and error states, invalidation after mutations.
- UI state stays local (`useState`, `useReducer`). There is no global store.

### Routing

- React Router in data mode (`createBrowserRouter`), not its framework mode: the app stays a pure SPA (ADR-0002).
- Each feature exports its routes from `routes.tsx`; `app/router.tsx` composes them.
- Route `loader`s are not used: data loading belongs to TanStack Query.
- Route error boundaries render errors, including `ApiError`. There is no error-tracking service.

## 6. FE↔BE contract (ADR-0003, ADR-0005)

- Every endpoint lives under `/api`; the frontend calls relative `/api/...` URLs only; no CORS.
- The backend's OpenAPI schema (`/api/openapi.json`) is the contract. `pnpm gen:api` regenerates `fe/src/shared/api/schema.d.ts`; a check fails when the committed file is stale.
- Errors are Problem Details everywhere. `shared/api/errors.ts` turns them into a typed `ApiError`, which TanStack Query hands to components.

## 7. Request flow

A typical read, from component to database and back:

```mermaid
sequenceDiagram
    participant C as Component
    participant Q as TanStack Query hook
    participant F as openapi-fetch client
    participant P as Vite proxy / reverse proxy
    participant R as be router
    participant S as be service
    participant D as PostgreSQL

    C->>Q: useRecipes()
    Q->>F: GET /api/recipes
    F->>P: same-origin request
    P->>R: /api/recipes (path unchanged)
    R->>S: list_recipes(session)
    S->>D: SELECT ...
    D-->>S: rows
    S-->>R: ORM objects
    R-->>P: 200, Pydantic response schema
    P-->>F: JSON
    F-->>Q: typed data
    Q-->>C: data (cached)
```

On failure the service raises a domain exception, the handler answers with Problem Details, and the hook exposes a typed `ApiError`.

## 8. Local development and testing

### Infrastructure

- The orchestrator repo holds a `docker-compose.yaml` that starts infrastructure only: `postgres` (pinned version, named volume) and `pgadmin` (web admin UI on `localhost:5050`, server pre-registered). This is development infrastructure, not application code, so it is the one exception to "the orchestrator holds no application code".
- `be` and `fe` run as local processes, from the main checkout or from any `.worktrees/<change-id>/<key>`: `uv run uvicorn ... --reload` and `pnpm dev`. The compose file does not know which checkout is running.
- The backend reads `DATABASE_URL` from its `.env`; `uv run alembic upgrade head` prepares the database.
- `scripts/dev.sh [<change-id>]` starts postgres, `be` and `fe` of one checkout in one go. `.devcontainer/` packages the whole toolchain (workflow tools, both stacks, Playwright); see the README.

### Backend tests

- Persistence tests run against real PostgreSQL: a dedicated `low-and-slow-cooking-lab-test` database in the same compose container.
- A session-scoped fixture runs `alembic upgrade head` once, so the migrations are tested too.
- Each test runs inside a transaction that is rolled back at the end; `app.dependency_overrides` replaces `get_session` with the test session.
- Service unit tests that do not need the database run without it.

### Frontend tests

- Vitest + Testing Library, as today. Hooks and components are tested against mocked `openapi-fetch` responses typed by `schema.d.ts`.

## 9. Production constraints

The hosting choice is open (see section 11). Whatever is chosen must satisfy:

- One origin: the reverse proxy serves the static `fe` build at `/` (falling back to `index.html` for client routes) and forwards `/api` to `be` without rewriting the path (ADR-0003).
- No CORS is configured.
- `alembic upgrade head` runs as a separate step before a new `be` version starts serving.
- Configuration comes from environment variables; logs are JSON on stdout.
- PostgreSQL data is on persistent storage and backed up.

Reference option, not decided: one host running Docker Compose with Caddy (proxy, static files, automatic HTTPS), a `be` container (uvicorn) and a `postgres` container.

## 10. Decisions

| ADR | Decision | Binds |
|---|---|---|
| [0001](adr/0001-python-fastapi-backend.md) | Python + FastAPI backend | `be` |
| [0002](adr/0002-react-vite-spa-frontend.md) | React + Vite SPA, no server code | `fe` |
| [0003](adr/0003-same-origin-api-prefix.md) | Everything under `/api`, same-origin, no CORS | `be`, `fe` |
| [0004](adr/0004-postgresql-sqlalchemy-alembic.md) | PostgreSQL, synchronous SQLAlchemy 2.0, Alembic | `be` |
| [0005](adr/0005-openapi-typed-contract-and-problem-details.md) | Types generated from OpenAPI, errors as Problem Details | `be`, `fe` |

Library choices described here without their own ADR, because they stay inside one repo and are cheap to replace: TanStack Query, React Router (data mode), `pydantic-settings`, stdlib `logging`.

## 11. Open questions

- **Production deployment.** Hosting, reverse proxy and how PostgreSQL is run are undecided; decide them with an ADR when the first release is planned. Constraints: section 9.
- **Authentication.** No requirement yet says whether the app is multi-user. Hook points: a `get_current_user` dependency in `be/core/` and an `AuthProvider` with route guards in `fe/app/`. Recommended direction when it arrives: server-side sessions with an `HttpOnly`, `Secure`, `SameSite=Lax` cookie, which the same-origin setup makes simple.
- **Observability.** Metrics, tracing and frontend error tracking are out of scope until there is a production deployment to observe.
