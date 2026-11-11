# Solution design: stack diagram

A top-to-bottom view of the whole stack described in [solution-design.md](solution-design.md), from the browser down to the database. Solid boxes exist in the code today (after the `scaffold-health-check` and `add-persistence-foundation` changes); dashed boxes are target architecture, coming with the first domain feature and the production deployment.

A rendered copy is in [solution-design-stack.svg](solution-design-stack.svg); regenerate it after editing the diagram (for example with `npx @mermaid-js/mermaid-cli -i solution-design-stack.md`).

```mermaid
flowchart TB
    user(["User · browser"])

    subgraph fe["1 · fe: React SPA (ADR-0002)"]
        direction TB
        fe_stack["low-and-slow-cooking-lab-fe<br/>TypeScript 6 · React 19 · Vite 8 · Node 22 · pnpm 10"]
        fe_app["app/<br/>main.tsx · providers.tsx · router.tsx<br/>React Router (data mode)"]
        fe_features["features/&lt;feature&gt;/<br/>routes.tsx · components/"]
        fe_hooks["features/&lt;feature&gt;/hooks/<br/>TanStack Query: server state, cache"]
        fe_api["features/&lt;feature&gt;/api.ts"]
        fe_shared["shared/api/<br/>client.ts: openapi-fetch, baseUrl /api<br/>schema.d.ts: generated types<br/>errors.ts: Problem Details → ApiError"]
        fe_stack ~~~ fe_app --> fe_features --> fe_hooks --> fe_api --> fe_shared
    end

    subgraph edge["2 · Boundary: same origin, /api (ADR-0003, ADR-0005)"]
        direction TB
        vite_proxy["Development: Vite dev server :5173<br/>proxy ^/api(/|$) → :8000, no rewrite<br/>502 when be is down"]
        rproxy["Production: reverse proxy (undecided)<br/>/ → fe dist · /api → be · no CORS"]
        contract["Contract: /api/openapi.json<br/>pnpm gen:api → schema.d.ts<br/>errors: application/problem+json"]
        vite_proxy ~~~ rproxy ~~~ contract
    end

    subgraph be["3 · be: FastAPI API (ADR-0001)"]
        direction TB
        be_stack["low-and-slow-cooking-lab-be<br/>Python 3.13 · FastAPI · uvicorn :8000 · uv"]
        be_main["main.py: create_app()<br/>api.py: api_router, prefix /api"]
        be_core["core/<br/>logging.py: request_id middleware<br/>errors.py: exceptions → Problem Details<br/>config.py: Settings (pydantic-settings)"]
        be_router["&lt;feature&gt;/router.py: HTTP only<br/>&lt;feature&gt;/schemas.py: Pydantic models"]
        be_service["&lt;feature&gt;/service.py<br/>application logic"]
        be_models["&lt;feature&gt;/models.py (+ repository.py)<br/>SQLAlchemy ORM models"]
        be_db["core/db.py: engine · get_session, one Session per request<br/>core/models.py: Base · models.py: registry for Alembic"]
        be_stack ~~~ be_main --> be_core --> be_router --> be_service --> be_models --> be_db
    end

    subgraph data["4 · Persistence (ADR-0004)"]
        direction TB
        orm["SQLAlchemy 2.0 (sync) · psycopg 3<br/>Alembic: alembic upgrade head"]
        pg[("PostgreSQL 18.1<br/>orchestrator docker-compose.yaml<br/>low-and-slow-cooking-lab-dev<br/>low-and-slow-cooking-lab-test")]
        pgadmin["pgAdmin 4 :5050<br/>dev admin UI, server pre-registered"]
        orm --> pg
        pgadmin --> pg
    end

    subgraph tooling["5 · Tooling and tests"]
        direction TB
        t_fe["fe: Vitest + Testing Library · ESLint · Prettier · tsc -b"]
        t_be["be: pytest · ruff · DB tests on low-and-slow-cooking-lab-test"]
        t_e2e["e2e: Playwright Chromium"]
        t_fe ~~~ t_be ~~~ t_e2e
    end

    user -->|HTTPS| fe_app
    fe_shared -->|"fetch /api/..."| vite_proxy
    contract -->|"/api/... path unchanged"| be_main
    be_db --> orm
    pg ~~~ t_fe

    classDef existing fill:#e8f4ea,stroke:#2e7d32,color:#1b1b1b
    classDef planned fill:#f5f5f5,stroke:#9e9e9e,stroke-dasharray:5 4,color:#1b1b1b
    classDef info fill:#ffffff,stroke:#ffffff,color:#1b1b1b

    class user,fe_app,fe_features,fe_hooks,fe_api,fe_shared,vite_proxy,contract,be_main,be_core,be_router,be_db,orm,t_fe,t_be,t_e2e,pg,pgadmin existing
    class rproxy,be_service,be_models planned
    class fe_stack,be_stack info
```

## Reading the diagram

- **Top to bottom is one request**: a component calls a TanStack Query hook, the hook calls the feature's `api.ts`, which uses the shared `openapi-fetch` client; the request leaves the browser as a same-origin `/api/...` call, reaches `be` through the Vite proxy (development) or the reverse proxy (production), and goes router → service → models → session → PostgreSQL. The full sequence is in section 7 of [solution-design.md](solution-design.md).
- **The contract box** in the boundary layer is not a runtime component: it is how `fe` gets its types from `be`'s OpenAPI schema.
- **Today** the only feature is `health`: in `fe` it already follows the full layout (route, component, `useHealth` hook, `api.ts` on the shared client); in `be` it has `router.py` and `schemas.py` only, because it has no application logic and no table. `service.py` and feature `models.py` arrive with the first domain feature.
- The persistence layer exists and is tested (session per request, empty Alembic baseline, migration drift test), but no table is defined yet, and `GET /api/health` does not touch the database.
