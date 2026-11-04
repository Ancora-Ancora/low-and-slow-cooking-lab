# Tasks

## 1. Backend: project and health endpoint

- [x] 1.1 [be] Scaffold the Python 3.13 project with uv (`pyproject.toml`, `uv.lock`, `src/` package, `tests/`), ruff and pytest configured, a FastAPI app with an `/api`-prefixed router and docs under `/api/docs`, and a `CLAUDE.md` listing install, run, test, lint and format commands; verify `uv run ruff check`, `uv run ruff format --check` and `uv run pytest` all succeed and `uv run uvicorn` starts the app
- [x] 1.2 [be] Add `GET /api/health` returning `200` with `{"status":"ok"}`; verify with a pytest test using `TestClient` that asserts status and exact body
  Depends on: 1.1
  Covers: Health endpoint reports liveness / Backend is running

## 2. Frontend: project and status page

- [x] 2.1 [fe] Scaffold the Vite + React + TypeScript app with pnpm and Node 22 (`.nvmrc`, `engines`), Vitest + Testing Library (jsdom), ESLint + Prettier, a Vite proxy forwarding `/api` to `http://localhost:8000` without rewriting (target overridable by env variable) and answering `502` when the backend is unreachable, and a `CLAUDE.md` listing install, run, test, lint and format commands; verify `pnpm lint`, `pnpm format:check`, `pnpm test` and `pnpm build` all succeed
- [x] 2.2 [fe] Add the health API module (`src/api/health.ts`) that calls `/api/health` and returns a discriminated result (`up`, `error` with detail, `unreachable`, where `502`/`503`/`504` map to `unreachable`); verify with Vitest unit tests mocking `fetch` for a `200` ok body, a non-2xx status such as `500`, a `200` with an unexpected body, a network failure, and each of `502`, `503`, `504`
  Depends on: 1.2, 2.1
  Covers: Status page shows a healthy backend / Backend answers ok
  Covers: Status page shows an unhealthy backend / Backend answers with an error status
  Covers: Status page shows an unhealthy backend / Backend answers with an unexpected body
  Covers: Status page shows an unreachable backend / Network failure
  Covers: Status page shows an unreachable backend / Proxy reports backend unreachable
- [x] 2.3 [fe] Add the status page component, rendered as the app's only page, that shows `checking`, `up`, `error` (with detail) and `unreachable`; verify with Testing Library component tests, mocking `fetch`, that each state is rendered, including the in-flight state before the response resolves and `unreachable` both for a network failure and for a `502` response
  Depends on: 2.2
  Covers: Status page shows a pending check / Request in flight
  Covers: Status page shows a healthy backend / Backend answers ok
  Covers: Status page shows an unhealthy backend / Backend answers with an error status
  Covers: Status page shows an unreachable backend / Network failure
  Covers: Status page shows an unreachable backend / Proxy reports backend unreachable

## 3. Integration

- [x] 3.1 [fe] Verify end to end: with the be running on `:8000` and the fe dev server on `:5173`, opening the page shows the backend as up; with the be stopped, reloading shows it as unreachable; `curl http://localhost:5173/api/health` returns `{"status":"ok"}` through the proxy, and returns `502` with the be stopped
  Depends on: 1.2, 2.3

## Workflow follow-up

- Run `/mra-verify scaffold-health-check`, then `/mra-archive scaffold-health-check` once verification passes.
