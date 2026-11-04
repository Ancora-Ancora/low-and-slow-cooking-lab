# Scaffold the be and fe repos with a health check: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task, with superpowers:test-driven-development for every task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two runnable, tested, linted code repos where the fe status page shows the be's `GET /api/health` result through the `/api` dev proxy.

**Architecture:** be is a FastAPI app whose every route hangs off one `/api` router; fe is a React SPA whose only page fetches the relative URL `/api/health` through a small API module returning a discriminated result. In development, Vite proxies `/api` to the be unchanged and answers `502` when the be is down.

**Tech Stack:** be: Python 3.13, uv, FastAPI, uvicorn, pytest + httpx (`TestClient`), ruff. fe: Node 22, pnpm 10.34.9, Vite, React, TypeScript, Vitest + Testing Library (jsdom), ESLint (flat) + Prettier.

**Spec:** `openspec/changes/scaffold-health-check/proposal.md`, `openspec/changes/scaffold-health-check/specs/`, `openspec/changes/scaffold-health-check/design.md` (FE↔BE Contract is binding). ADRs: `docs/adr/0001-python-fastapi-backend.md`, `docs/adr/0002-react-vite-spa-frontend.md`, `docs/adr/0003-same-origin-api-prefix.md`.

## Global Constraints

- Every file, code comment, UI string and commit message is in English.
- Code goes only in the task's worktree: `.worktrees/scaffold-health-check/be` or `.worktrees/scaffold-health-check/fe` (paths relative to the orchestrator root `/home/pc/source/repos/low-and-slow-cooking-lab`). Branch `change/scaffold-health-check`. Never touch the code repos' `main`.
- Commit message format: `<bd-id> scaffold-health-check: <summary>`, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. No push.
- be serves nothing outside `/api` (ADR-0003). be never emits `502`, `503`, `504` (FE↔BE Contract).
- fe calls only the relative URL `/api/health`; no CORS anywhere (ADR-0003).
- Toolchain: `uv` and `pnpm` are in `~/.local/bin`. pnpm must stay on 10.x: set `"packageManager": "pnpm@10.34.9"` (corepack's default pnpm 12 does not run on Node 22.22).
- Ports: be `8000`, fe dev server `5173`. Proxy target overridable by env variable `API_PROXY_TARGET` (read in `vite.config.ts` via `process.env`, not exposed to client code).
- Out of scope: CI, Docker, deployment, OpenAPI type generation, router, styling libraries, database.

## Review Focus

1. A `200` whose body is not JSON (e.g. an HTML page from a misconfigured proxy) must give `error` "Unexpected response", not throw. → Task 4 test.
2. A `200` whose JSON body is `null`, an array, or lacks `status` must give `error` "Unexpected response", not crash on property access. → Task 4 test.
3. A path typo or missing route on the be (`404`) must show as an error with the code, not as unreachable. → Task 4 test.
4. `GET /health` (without `/api`) must be `404`, so nothing accidentally lives outside the prefix. → Task 2 test.
5. React StrictMode double-invokes effects in dev; the page must still settle on the right state. → Task 5 test renders inside `<StrictMode>`.

---

### Task 1: [low-and-slow-cooking-lab-vkr.1] Scaffold the be Python project

Worktree: `.worktrees/scaffold-health-check/be`
Commit: `low-and-slow-cooking-lab-vkr.1 scaffold-health-check: scaffold FastAPI project with uv, ruff and pytest`

**Files:**
- Create: `pyproject.toml`, `uv.lock`, `.python-version` (`3.13`), `.gitignore` (`.venv/`, `__pycache__/`, `.pytest_cache/`, `.ruff_cache/`)
- Create: `src/low_and_slow_be/__init__.py`, `src/low_and_slow_be/main.py`, `src/low_and_slow_be/api.py`
- Create: `tests/test_app.py`
- Create: `CLAUDE.md`

**Interfaces:**
- Produces: `low_and_slow_be.api.api_router: APIRouter` (prefix `/api`); `low_and_slow_be.main.create_app() -> FastAPI` and module-level `app = create_app()`. Later routers are included into `api_router`.

- [ ] **Step 1: Initialize the project**

Run `uv init --package --name low-and-slow-be --python 3.13 --vcs none` in the worktree (keep the existing `.git`), then `uv add fastapi "uvicorn[standard]"` and `uv add --dev pytest httpx ruff`. `pyproject.toml` sets `requires-python = ">=3.13"`, `[tool.ruff] line-length = 100, target-version = "py313"`, `[tool.ruff.lint] select = ["E", "F", "I", "UP", "B"]`, `[tool.pytest.ini_options] testpaths = ["tests"]`. Remove any demo code `uv init` generated.

- [ ] **Step 2: Write the failing tests** in `tests/test_app.py`

```python
from fastapi.testclient import TestClient
from low_and_slow_be.main import app

client = TestClient(app)

def test_openapi_schema_is_served_under_api():
    assert client.get("/api/openapi.json").status_code == 200

def test_docs_are_served_under_api():
    assert client.get("/api/docs").status_code == 200

def test_nothing_is_served_outside_api():
    assert client.get("/docs").status_code == 404
    assert client.get("/openapi.json").status_code == 404
    assert client.get("/redoc").status_code == 404
```

- [ ] **Step 3: Run** `uv run pytest` — Expected: FAIL (import error).

- [ ] **Step 4: Implement** `api_router = APIRouter(prefix="/api")` in `api.py`; `create_app()` in `main.py` builds `FastAPI(title="Low & Slow Cooking Lab API", docs_url="/api/docs", openapi_url="/api/openapi.json", redoc_url=None)` and includes `api_router`.

- [ ] **Step 5: Verify** `uv run pytest` PASS; `uv run ruff check` and `uv run ruff format --check` clean; `uv run uvicorn low_and_slow_be.main:app --port 8000` starts and `curl -s -o /dev/null -w '%{http_code}' localhost:8000/api/docs` prints `200` (stop the server afterwards).

- [ ] **Step 6: Write `CLAUDE.md`**: stack (cite ADR-0001, ADR-0003 by name: "orchestrator docs/adr"), layout (`src/low_and_slow_be/`, `tests/`, all routes under `api_router`), commands: `uv sync`, `uv run uvicorn low_and_slow_be.main:app --reload --port 8000`, `uv run pytest`, `uv run ruff check`, `uv run ruff format` / `--check`. Rule: never return `502`/`503`/`504` from the be.

- [ ] **Step 7: Commit** all files above.

---

### Task 2: [low-and-slow-cooking-lab-vkr.2] Add GET /api/health

Worktree: `.worktrees/scaffold-health-check/be`
Commit: `low-and-slow-cooking-lab-vkr.2 scaffold-health-check: add GET /api/health liveness endpoint`

**Files:**
- Create: `src/low_and_slow_be/health.py`, `tests/test_health.py`
- Modify: `src/low_and_slow_be/api.py` (include the health router)

**Interfaces:**
- Consumes: `api_router` from Task 1.
- Produces: `GET /api/health` → `200`, `{"status":"ok"}` (the FE↔BE Contract). `HealthResponse(BaseModel)` with `status: Literal["ok"]`, so the OpenAPI schema documents the shape.

- [ ] **Step 1: Write the failing tests** in `tests/test_health.py`

```python
def test_health_returns_ok():
    r = client.get("/api/health")
    assert r.status_code == 200
    assert r.headers["content-type"].startswith("application/json")
    assert r.json() == {"status": "ok"}

def test_health_is_not_served_outside_api():
    assert client.get("/health").status_code == 404
```

- [ ] **Step 2: Run** `uv run pytest tests/test_health.py` — Expected: FAIL (404 on `/api/health`).
- [ ] **Step 3: Implement** `router = APIRouter()` with `@router.get("/health", response_model=HealthResponse) def get_health() -> HealthResponse` in `health.py`; `api_router.include_router(router)`.
- [ ] **Step 4: Verify** `uv run pytest`, `uv run ruff check`, `uv run ruff format --check` all pass.
- [ ] **Step 5: Commit.**

---

### Task 3: [low-and-slow-cooking-lab-vkr.3] Scaffold the fe Vite app

Worktree: `.worktrees/scaffold-health-check/fe`
Commit: `low-and-slow-cooking-lab-vkr.3 scaffold-health-check: scaffold Vite React app with tooling and /api proxy`

**Files:**
- Create: the `create-vite` `react-ts` template files (generate into a temp dir and move them in, keeping `.git`); remove the demo counter, logos and demo CSS.
- Create: `.nvmrc` (`22`), `.prettierrc.json` (`{}` defaults), `.prettierignore` (`dist`, `pnpm-lock.yaml`), `src/test/setup.ts`, `vite-proxy.ts`, `vite-proxy.test.ts`, `src/App.test.tsx`, `CLAUDE.md`
- Modify: `package.json`, `vite.config.ts`, `eslint.config.js`, `src/App.tsx`

**Interfaces:**
- Produces: `vite-proxy.ts` exports `answerBadGateway(err: Error, req: IncomingMessage, res: ServerResponse | Socket): void` — if `res` is a `ServerResponse` and headers are not sent, writes `502` with `Content-Type: text/plain` and body `Bad Gateway: backend unreachable`; otherwise destroys the socket. `src/App.tsx` exports `App` rendering `<h1>Low & Slow Cooking Lab</h1>` (Task 5 adds the status component).

- [ ] **Step 1: Generate and install.** `package.json`: `"packageManager": "pnpm@10.34.9"`, `"engines": { "node": ">=22 <23" }`, scripts `dev` (`vite`), `build` (`tsc -b && vite build`), `preview`, `test` (`vitest run`), `lint` (`eslint .`), `format` (`prettier --write .`), `format:check` (`prettier --check .`). Dev deps added: `vitest`, `jsdom`, `@testing-library/react`, `@testing-library/jest-dom`, `@testing-library/user-event`, `prettier`, `eslint-config-prettier` (last in the ESLint flat config). `pnpm install`.

- [ ] **Step 2: Write the failing tests.** `vite-proxy.test.ts` (with `// @vitest-environment node`): `answerBadGateway` on a real `ServerResponse` (built over a fake `IncomingMessage`) sets `statusCode` `502` and ends with body `Bad Gateway: backend unreachable`; when `headersSent` is true it does not write a status. `src/App.test.tsx`: renders `App` and finds heading `Low & Slow Cooking Lab`.

- [ ] **Step 3: Run** `pnpm test` — Expected: FAIL.

- [ ] **Step 4: Implement** `answerBadGateway`, the placeholder `App`, and `vite.config.ts`: `server: { port: 5173, proxy: { "/api": { target: process.env.API_PROXY_TARGET ?? "http://localhost:8000", configure: (proxy) => proxy.on("error", answerBadGateway) } } }` (no `rewrite`); `test: { environment: "jsdom", setupFiles: ["./src/test/setup.ts"] }`; `src/test/setup.ts` imports `@testing-library/jest-dom/vitest`. Make sure `vite-proxy.ts` is covered by a `tsconfig.node.json` include so `tsc -b` type-checks it.

- [ ] **Step 5: Verify** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build` all succeed. With no be running, `pnpm dev` + `curl -s -o /dev/null -w '%{http_code}' localhost:5173/api/health` prints `502` (stop the dev server afterwards).

- [ ] **Step 6: Write `CLAUDE.md`**: stack (ADR-0002, ADR-0003), layout (`src/api/` fetch modules, `src/components/`), the proxy and the `502`/`503`/`504` = unreachable rule, `API_PROXY_TARGET`, commands (`pnpm install`, `pnpm dev`, `pnpm test`, `pnpm lint`, `pnpm format` / `format:check`, `pnpm build`), and the pnpm 10 pin.

- [ ] **Step 7: Commit** (include `pnpm-lock.yaml`).

---

### Task 4: [low-and-slow-cooking-lab-vkr.4] Health API module

Worktree: `.worktrees/scaffold-health-check/fe`
Commit: `low-and-slow-cooking-lab-vkr.4 scaffold-health-check: add health API module`

**Files:**
- Create: `src/api/health.ts`, `src/api/health.test.ts`

**Interfaces:**
- Consumes: the FE↔BE Contract (`GET /api/health` → `200 {"status":"ok"}`; `502/503/504` = unreachable).
- Produces:
  ```ts
  export type HealthResult =
    | { kind: "up" }
    | { kind: "error"; detail: string }
    | { kind: "unreachable" };
  export function checkHealth(): Promise<HealthResult>;
  ```
  Calls global `fetch("/api/health", { headers: { Accept: "application/json" } })`. Never rejects.

- [ ] **Step 1: Write the failing tests** (stub `fetch` with `vi.stubGlobal`, restore after each):
  - `200` `{"status":"ok"}` → `{ kind: "up" }`, and `fetch` was called with `"/api/health"`
  - `500` → `{ kind: "error", detail: "HTTP 500" }`; `404` → `{ kind: "error", detail: "HTTP 404" }`
  - `it.each([502, 503, 504])` → `{ kind: "unreachable" }`
  - `fetch` rejects with `TypeError("Failed to fetch")` → `{ kind: "unreachable" }`
  - `200` with body `{"status":"down"}`, `null`, `[]`, `{}`, and non-JSON text `<html>` → `{ kind: "error", detail: "Unexpected response" }`
- [ ] **Step 2: Run** `pnpm test src/api` — Expected: FAIL.
- [ ] **Step 3: Implement** `checkHealth`: status `502/503/504` → unreachable; other non-ok → `HTTP <status>`; parse JSON in a try, accept only a non-null object with `status === "ok"`.
- [ ] **Step 4: Verify** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build` pass.
- [ ] **Step 5: Commit.**

---

### Task 5: [low-and-slow-cooking-lab-vkr.5] Status page component

Worktree: `.worktrees/scaffold-health-check/fe`
Commit: `low-and-slow-cooking-lab-vkr.5 scaffold-health-check: add backend status page`

**Files:**
- Create: `src/components/HealthStatus.tsx`, `src/components/HealthStatus.test.tsx`
- Modify: `src/App.tsx` (render `<HealthStatus />` under the heading)

**Interfaces:**
- Consumes: `checkHealth()` and `HealthResult` from Task 4.
- Produces: `export function HealthStatus(): JSX.Element` — calls `checkHealth()` once on mount and renders an element with `role="status"` whose text is exactly:
  - checking: `Checking backend…`
  - up: `Backend is up`
  - error: `Backend error: <detail>` (e.g. `Backend error: HTTP 500`)
  - unreachable: `Backend is unreachable`

- [ ] **Step 1: Write the failing tests** (stub global `fetch`; render inside `<StrictMode>`):
  - fetch never resolves → status text `Checking backend…`
  - `200 {"status":"ok"}` → eventually `Backend is up`
  - `500` → `Backend error: HTTP 500`
  - fetch rejects → `Backend is unreachable`
  - `502` → `Backend is unreachable`
- [ ] **Step 2: Run** `pnpm test src/components` — Expected: FAIL.
- [ ] **Step 3: Implement** with `useState` over `{ kind: "checking" } | HealthResult` and `useEffect` (ignore a result that arrives after unmount).
- [ ] **Step 4: Verify** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build` pass.
- [ ] **Step 5: Commit.**

---

### Task 6: [low-and-slow-cooking-lab-vkr.6] End-to-end check

Worktrees: both (run be from `.worktrees/scaffold-health-check/be`, fe from `.worktrees/scaffold-health-check/fe`).
Commit: none expected. If the check exposes a defect, fix it in the owning worktree with a regression test and commit as `low-and-slow-cooking-lab-vkr.6 scaffold-health-check: <fix summary>`.

- [ ] **Step 1:** Start be (`uv run uvicorn low_and_slow_be.main:app --port 8000`) and fe (`pnpm dev`) in the background.
- [ ] **Step 2:** `curl -s localhost:5173/api/health` prints `{"status":"ok"}`.
- [ ] **Step 3:** Load `http://localhost:5173/` (headless browser if available, else fetch the page and confirm via the component tests that the same code path renders) and confirm `Backend is up`.
- [ ] **Step 4:** Stop the be. `curl -s -o /dev/null -w '%{http_code}' localhost:5173/api/health` prints `502`; reloading the page shows `Backend is unreachable`.
- [ ] **Step 5:** Stop both servers; report each check's output.
