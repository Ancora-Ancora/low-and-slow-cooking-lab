# Design

## Context

Both code repos hold only an empty initial commit on `main`; there are no existing conventions to follow. The stacks are fixed by ADR-0001 (be: Python + FastAPI) and ADR-0002 (fe: React + Vite SPA in TypeScript), and the wiring between them by ADR-0003 (`/api` prefix, same-origin, no CORS). See proposal.md for motivation; requirements are in `specs/service-health/spec.md`.

## Goals / Non-Goals

**Goals:**
- Each repo builds, tests, lints and runs from a clean clone with the commands listed in its own `CLAUDE.md`.
- A running fe dev server shows the be's health through the `/api` proxy.

**Non-Goals:**
- CI, containers, deployment, production reverse-proxy configuration.
- Types generated from the OpenAPI schema (deferred until the first real contract).
- Routing, styling system, state management libraries, database.

## Decisions

### be tooling
- **uv** manages Python 3.13, the virtualenv and dependencies (`pyproject.toml` + `uv.lock`). Alternatives: poetry, pip + venv; uv is faster and also pins the interpreter.
- **FastAPI** app served in development by **uvicorn** on port `8000`.
- **ruff** for lint and format; **pytest** with FastAPI's `TestClient` for tests.
- All routes are mounted on a router with prefix `/api` (ADR-0003). FastAPI's docs and schema move under the prefix too (`/api/docs`, `/api/openapi.json`), so nothing the be serves lives outside `/api`.
- Layout: a `src/` package (e.g. `src/low_and_slow_be/`) with `main.py` creating the app; tests in `tests/`.

### fe tooling
- **pnpm** for packages, **Node 22 LTS** (pinned via `.nvmrc` and `engines`).
- **Vite** + **React** + **TypeScript**, dev server on port `5173`.
- **Vitest** + **Testing Library** (jsdom) for tests; the health request is stubbed by mocking `fetch`, so fe tests never need a running be.
- **ESLint** (flat config, typescript-eslint, react-hooks) + **Prettier**.
- Vite `server.proxy` forwards `/api` to `http://localhost:8000` without path rewriting (ADR-0003). The target URL is overridable by an env variable (e.g. `VITE_API_PROXY_TARGET`) for non-default ports. When the proxy cannot reach the backend it answers `502` instead of Vite's default `500` (a `configure` hook on `proxy.on('error')`), so the fe sees the same signal a production reverse proxy gives. Without this, a stopped backend would show up as "error 500" although the backend never answered.

### fe status page
- A single page (no router yet) renders a status component with four states: `checking`, `up`, `error` (with detail), `unreachable`. The pending state is an assumption added during propose: without it the page would show nothing meaningful before the response arrives.
- The fetch logic lives in a small API module (`src/api/health.ts`) that returns a discriminated result, so the component only maps result → view and the module can be tested without rendering.
- Response type `{ status: "ok" }` is written by hand.

### Per-repo CLAUDE.md
Each repo's `CLAUDE.md` lists install, run, test, lint and format commands, plus the stack and layout above. The orchestrator `CLAUDE.md` already defers build/test conventions to these files.

## FE↔BE Contract

| | |
|---|---|
| Endpoint | `GET /api/health` |
| Request | no body, no query parameters, no headers required |
| Success | `200`, `Content-Type: application/json`, body `{"status":"ok"}` |
| Errors | none defined by the be. `502`, `503`, `504` are reserved for the proxy in front of the be and mean "backend unreachable": the be never emits them. Any other non-2xx is treated by the fe as an error, and any `200` body whose `status` is not `"ok"` as an unexpected response |
| Auth | none |
| Origin | same-origin: the fe calls the relative URL `/api/health`; no CORS (ADR-0003) |

Dev topology: browser → Vite dev server `:5173` → proxy `/api/*` → be `:8000/api/*`.

## Risks / Trade-offs

- [Hand-written response type can drift from the be] → Acceptable for a one-field contract; the generated-types decision is deferred to the first CRUD change.
- [fe tests mock `fetch`, so they cannot catch a contract mismatch] → The integration task checks the real be through the real proxy.
- [The 502/503/504 rule relies on the production reverse proxy behaving like the dev proxy] → Common proxies (e.g. nginx) answer `502`/`504` for an unreachable upstream; confirm when deployment is designed.
- [Ports 8000/5173 may be taken on a dev machine] → Both are overridable: uvicorn `--port`, and the proxy target env variable in the fe.

## ADR candidates

None: the hard-to-reverse choices are already ADR-0001…0003; everything here is tooling that can be swapped cheaply.
