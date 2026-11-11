# add-persistence-foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task, with superpowers:test-driven-development for every task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give be and fe the shared plumbing every feature needs (settings, logging with request ids, Problem Details errors, SQLAlchemy + Alembic, a committed OpenAPI snapshot; a typed `openapi-fetch` client, `ApiError`, TanStack Query, React Router), with `health` as the only feature and its behaviour unchanged.

**Architecture:** be is reorganised by feature (`health/`) around a shared `core/`; a pure ASGI middleware owns request ids and the 500 safety net; the engine is lazy so liveness never needs PostgreSQL. fe is reorganised into `app/`, `features/health/`, `shared/`; its API types are generated from be's committed `openapi.json`.

**Tech Stack:** be: Python 3.13, FastAPI, pydantic-settings, SQLAlchemy 2.0 (sync), psycopg 3, Alembic, pytest, ruff, uv. fe: React 19, Vite, TypeScript 6, Vitest + Testing Library, openapi-typescript, openapi-fetch, @tanstack/react-query, react-router, pnpm 10.

**Spec:** `openspec/changes/add-persistence-foundation/proposal.md`, `openspec/changes/add-persistence-foundation/specs/` and `openspec/changes/add-persistence-foundation/design.md` (decisions D1-D13 and `## Contract: fe -> be`). The OpenSpec change is the binding authority; where this plan and the change disagree, the change wins and the implementer reports the conflict.

**Worktrees:** be = `/home/pc/source/repos/low-and-slow-cooking-lab/.worktrees/add-persistence-foundation/be`, fe = `/home/pc/source/repos/low-and-slow-cooking-lab/.worktrees/add-persistence-foundation/fe`, both on branch `change/add-persistence-foundation`. Paths below are relative to the task's worktree.

## Global Constraints

- The be never answers `502`, `503` or `504` (Contract; be `CLAUDE.md` Rules).
- Everything lives under `/api`; nothing is served outside it; no CORS (ADR-0003). The existing `tests/test_app.py` and `tests/test_health.py` keep passing unchanged.
- `GET /api/health`: `200`, `application/json`, `{"status":"ok"}`, never touches the database.
- Every `4xx`/`5xx` is `application/problem+json` with `type` (default `about:blank`), `title` (HTTP reason phrase), `status` (= HTTP status); `detail` when available, never on `500`; `errors: [{loc, msg, type}]` only on `422`.
- `X-Request-ID` valid iff it matches `^[A-Za-z0-9._-]{1,128}$`; otherwise generate `uuid4().hex`.
- Settings defaults: `database_url = postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-dev`, `test_database_url` = same with `low-and-slow-cooking-lab-test`, `log_level = INFO`, `log_format = text` (or `json`).
- Text log format: `%(asctime)s %(levelname)s %(name)s [%(request_id)s] %(message)s`; `request_id` is `-` outside a request. No `structlog`.
- DB endpoints are `def`, not `async def` (ADR-0004). No ORM model, no table, no `repository.py`: the baseline migration is empty.
- fe: pnpm stays pinned to 10 (`pnpm@10.34.9`); do not add `"strict"` options to tsconfigs; tests stub `fetch` with `vi.stubGlobal` and restore with `vi.unstubAllGlobals()`.
- fe dependency rules: a feature imports only from `shared/`; `app/` composes features; only `features/<x>/api.ts` calls the HTTP client.
- The status page texts stay exactly: `Checking backend…`, `Backend is up`, `Backend error: <detail>`, `Backend is unreachable`.
- Commit messages are `<bd-id> add-persistence-foundation: <summary>`, in English. The implementer commits; never push or merge.

## Review Focus

1. **A `500` after the response has started** (e.g. an exception while streaming): the middleware cannot send a second start; it must log with the request id and re-raise instead of emitting a broken response. Test in Task 4.
2. **`HTTPException` headers lost**: a `405` must keep Starlette's `Allow` header after reshaping into Problem Details. Test in Task 4.
3. **Request id on uvicorn's access log and on logs from `def` endpoints** (run in a threadpool): the context variable must be visible in both. Test in Task 3 (a `def` endpoint that logs).
4. **Health status mapping through `openapi-fetch`**: a `200` with an unparsable body (`<html>`) must still read `Unexpected response`, not `unreachable`. Test kept in Task 9.
5. **`downgrade base` against the dev database**: the fixture must refuse when `test_database_url == database_url`. Test in Task 5.

---

### Task 1: [low-and-slow-cooking-lab-e0y.1] Move health into the health/ feature package

**Worktree:** be. **Commit:** `low-and-slow-cooking-lab-e0y.1 add-persistence-foundation: move health into the health feature package`

**Files:**
- Create: `src/low_and_slow_be/health/__init__.py`, `src/low_and_slow_be/health/router.py`, `src/low_and_slow_be/health/schemas.py`
- Delete: `src/low_and_slow_be/health.py`
- Modify: `src/low_and_slow_be/api.py`, `CLAUDE.md` (Layout section)

**Interfaces:**
- Produces: `low_and_slow_be.health.router.router` (`APIRouter`, `GET /health`), `low_and_slow_be.health.schemas.HealthResponse`.

- [ ] **Step 1:** Move `HealthResponse` to `health/schemas.py` and `router` + `get_health` to `health/router.py`; `api.py` imports `from low_and_slow_be.health.router import router as health_router`.
- [ ] **Step 2:** Update the Layout section of `CLAUDE.md`: feature packages `<feature>/router.py|schemas.py|service.py|models.py`, `core/` (filled by later tasks), dependency rules of solution-design section 4 (router → service → models; services never import FastAPI).
- [ ] **Step 3:** Run `uv run pytest -q` → 7 passed, tests unchanged; `uv run ruff check` and `uv run ruff format --check` → clean.
- [ ] **Step 4:** Commit.

### Task 2: [low-and-slow-cooking-lab-e0y.2] Add pydantic-settings and core/config.py with Settings

**Worktree:** be. **Commit:** `low-and-slow-cooking-lab-e0y.2 add-persistence-foundation: add Settings and get_settings`

**Files:**
- Create: `src/low_and_slow_be/core/__init__.py`, `src/low_and_slow_be/core/config.py`, `.env.example`, `tests/test_config.py`
- Modify: `pyproject.toml` (`uv add pydantic-settings`), `.gitignore` (ensure `.env` is ignored)

**Interfaces:**
- Produces: `class Settings(BaseSettings)` with `database_url: str`, `test_database_url: str`, `log_level: str = "INFO"`, `log_format: Literal["text", "json"] = "text"`; `model_config = SettingsConfigDict(env_file=".env", extra="ignore")`. `get_settings() -> Settings`, `@lru_cache`.

- [ ] **Step 1: Failing tests** in `tests/test_config.py`:
  - `test_defaults_point_at_the_compose_databases`: `Settings(_env_file=None)` has the four defaults of Global Constraints.
  - `test_environment_overrides`: `monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u:p@db:5432/x")`, `setenv("LOG_FORMAT", "json")` → `Settings(_env_file=None)` reflects both.
  - `test_get_settings_is_cached`: `get_settings() is get_settings()`.
  - `test_invalid_log_format_is_rejected`: `LOG_FORMAT=xml` → `ValidationError`.
- [ ] **Step 2:** `uv run pytest tests/test_config.py -q` → FAIL (module missing).
- [ ] **Step 3:** Implement `core/config.py`; `.env.example` lists `DATABASE_URL`, `TEST_DATABASE_URL`, `LOG_LEVEL`, `LOG_FORMAT` with the default values and a one-line comment each.
- [ ] **Step 4:** `uv run pytest -q` → all pass; ruff clean.
- [ ] **Step 5:** Commit.

### Task 3: [low-and-slow-cooking-lab-e0y.3] Add core/logging.py with request-id middleware and log formatters

**Worktree:** be. **Commit:** `low-and-slow-cooking-lab-e0y.3 add-persistence-foundation: add request-id middleware and logging setup`

**Files:**
- Create: `src/low_and_slow_be/core/logging.py`, `tests/test_request_id.py`, `tests/test_logging.py`
- Modify: `src/low_and_slow_be/main.py`

**Interfaces:**
- Consumes: `Settings`, `get_settings` (Task 2).
- Produces:
  - `REQUEST_ID_HEADER = "X-Request-ID"`; `request_id_var: ContextVar[str]` (default `"-"`); `def current_request_id() -> str`.
  - `class RequestIdFilter(logging.Filter)`: sets `record.request_id = current_request_id()`; returns `True`.
  - `class JsonFormatter(logging.Formatter)`: one JSON object per line with keys `timestamp` (ISO 8601), `level`, `logger`, `message`, `request_id`, plus `exc_info` (formatted string) when present.
  - `def configure_logging(settings: Settings) -> None`: `dictConfig` with one stderr handler carrying `RequestIdFilter`, formatter chosen by `settings.log_format`, root level `settings.log_level`; `uvicorn`, `uvicorn.error`, `uvicorn.access` propagate to it with no own handlers. Idempotent (calling twice leaves one handler).
  - `class RequestIdMiddleware` (pure ASGI: `__init__(self, app)`, `async __call__(self, scope, receive, send)`): passes non-`http` scopes through; picks the incoming id or generates one; sets `request_id_var` for the call; adds the header to `http.response.start`. Task 4 adds the 500 safety net to it.
  - `create_app()` calls `configure_logging(get_settings())` and `app.add_middleware(RequestIdMiddleware)`.

- [ ] **Step 1: Failing tests** in `tests/test_request_id.py` (through `TestClient(create_app())`):
  - `test_valid_id_is_echoed`: header `abc-123` → response `X-Request-ID: abc-123`.
  - `test_missing_id_is_generated_and_unique`: two requests without header → non-empty, different values.
  - `test_invalid_id_is_replaced` (parametrized: `"a" * 129`, `"abc 123"`, `"abc/123"`, `""`): response header differs from the one sent and matches `^[0-9a-f]{32}$`.
  - `test_unknown_route_still_has_request_id`: `GET /api/does-not-exist` → has `X-Request-ID`.
- [ ] **Step 2: Failing tests** in `tests/test_logging.py`:
  - `test_json_lines_carry_the_request_id`: build an app with `create_app()`, add a test-only `def` route under `/api/_test/log` that logs `logging.getLogger("test").info("hello")`; `configure_logging(Settings(log_format="json", _env_file=None))`; request with `X-Request-ID: abc-123`; every captured stderr line (`capsys`) for that request parses as JSON with `timestamp`, `level`, `logger`, `message`, `request_id == "abc-123"`.
  - `test_text_format_has_request_id`: same in text mode → line contains `[abc-123]` and `hello`.
  - `test_outside_a_request_the_id_is_dash`: a log call outside any request → `[-]`.
  - `test_configure_logging_is_idempotent`: called twice → root logger has exactly one handler.
- [ ] **Step 3:** `uv run pytest -q` → new tests FAIL.
- [ ] **Step 4:** Implement `core/logging.py` and wire it in `create_app()`.
- [ ] **Step 5:** `uv run pytest -q` → all pass; ruff clean.
- [ ] **Step 6:** Commit.

### Task 4: [low-and-slow-cooking-lab-e0y.4] Add core/errors.py with Problem Details error handling

**Worktree:** be. **Commit:** `low-and-slow-cooking-lab-e0y.4 add-persistence-foundation: answer every error with Problem Details`

**Files:**
- Create: `src/low_and_slow_be/core/errors.py`, `tests/test_errors.py`
- Modify: `src/low_and_slow_be/core/logging.py` (safety net), `src/low_and_slow_be/main.py`, `src/low_and_slow_be/api.py`

**Interfaces:**
- Consumes: `RequestIdMiddleware`, `current_request_id` (Task 3).
- Produces:
  - `PROBLEM_JSON = "application/problem+json"`.
  - `class ValidationErrorItem(BaseModel)`: `loc: list[str | int]`, `msg: str`, `type: str`.
  - `class ProblemDetails(BaseModel)`: `type: str = "about:blank"`, `title: str`, `status: int`, `detail: str | None = None`, `errors: list[ValidationErrorItem] | None = None`; serialised with `exclude_none=True`.
  - `class DomainError(Exception)` with class attribute `status_code: int` and `__init__(self, detail: str)`; `class NotFound(DomainError)` (404); `class Conflict(DomainError)` (409). No FastAPI import in these classes.
  - `def problem_response(status: int, detail: str | None = None, errors: list[ValidationErrorItem] | None = None, headers: Mapping[str, str] | None = None) -> JSONResponse` (title = `HTTPStatus(status).phrase`, media type `PROBLEM_JSON`).
  - `def register_error_handlers(app: FastAPI) -> None`: handlers for `DomainError`, `starlette.exceptions.HTTPException` (keeps `exc.headers`, e.g. `Allow`) and `RequestValidationError` (422; `errors` from `exc.errors()` mapped to `loc`/`msg`/`type`).
  - `ERROR_RESPONSES: dict[int | str, dict]` = `{422: {...}, "default": {...}}` describing `ProblemDetails` with content `application/problem+json`; `api_router = APIRouter(prefix="/api", responses=ERROR_RESPONSES)`. FastAPI's default `HTTPValidationError` 422 must no longer appear for `/api` operations.
  - `RequestIdMiddleware` catches any exception escaping the app: logs it with `logger.exception` (record carries the request id), then, if `http.response.start` was not sent yet, answers `problem_response(500)` with `X-Request-ID`; if it was already sent, re-raises.

- [ ] **Step 1: Failing tests** in `tests/test_errors.py`. A fixture builds `create_app()` and includes a test-only router under `/api/_test` with: `GET /not-found` raising `NotFound("Recipe 42 not found")`, `GET /conflict` raising `Conflict("Recipe name already used")`, `POST /items` taking a body model `{name: str}` and a query `limit: int`, `GET /boom` raising `RuntimeError("secret internals")`. Use `TestClient(app, raise_server_exceptions=False)`.
  - `test_unknown_api_route_is_problem_details`: `GET /api/does-not-exist` → 404, content type `application/problem+json`, body `{"type": "about:blank", "title": "Not Found", "status": 404, ...}`.
  - `test_method_not_allowed_is_problem_details`: `POST /api/health` → 405, `status == 405`, `Allow` header present.
  - `test_validation_error_lists_fields`: `POST /api/_test/items?limit=x` with `{}` → 422; `errors` has entries for `["body", "name"]` and `["query", "limit"]`, each with `loc`, `msg`, `type`.
  - `test_not_found_maps_to_404` / `test_conflict_maps_to_409`: status and `detail` equal to the message.
  - `test_unexpected_failure_is_500_without_internals`: `GET /api/_test/boom` → 500, `status == 500`, no `detail`, response text contains neither `secret internals` nor `Traceback`, status not in `{502, 503, 504}`, has `X-Request-ID`.
  - `test_unexpected_failure_is_logged_with_request_id`: same request with `X-Request-ID: abc-123` → a captured log record (`caplog` plus `RequestIdFilter`, or stderr via `capsys`) at `ERROR` includes `abc-123` and the traceback.
  - `test_error_responses_have_request_id` (parametrized over 404, 405, 409, 422, 500 requests).
  - `test_failure_after_response_start_is_reraised`: a test-only streaming route that raises mid-stream → the client sees an error/incomplete response, no second response start; the failure is logged with the request id.
- [ ] **Step 2:** `uv run pytest tests/test_errors.py -q` → FAIL.
- [ ] **Step 3:** Implement `core/errors.py`, the safety net, `register_error_handlers(app)` in `create_app()`, and `responses=ERROR_RESPONSES` on `api_router`.
- [ ] **Step 4:** `uv run pytest -q` → all pass (including the unchanged `test_app.py`); ruff clean.
- [ ] **Step 5:** Commit.

### Task 5: [low-and-slow-cooking-lab-e0y.5] Add SQLAlchemy, psycopg and Alembic persistence core

**Worktree:** be. Needs the orchestrator's postgres: `docker compose up -d` in `/home/pc/source/repos/low-and-slow-cooking-lab` (already running at plan time). **Commit:** `low-and-slow-cooking-lab-e0y.5 add-persistence-foundation: add database session, models base and Alembic baseline`

**Files:**
- Create: `src/low_and_slow_be/core/db.py`, `src/low_and_slow_be/core/models.py`, `src/low_and_slow_be/models.py`, `alembic.ini`, `migrations/env.py`, `migrations/script.py.mako`, `migrations/versions/<rev>_baseline.py`, `tests/conftest.py`, `tests/test_migrations.py`, `tests/test_db_session.py`
- Modify: `pyproject.toml` (`uv add sqlalchemy "psycopg[binary]" alembic`), `CLAUDE.md` (Commands + Layout: registry step)

**Interfaces:**
- Consumes: `get_settings` (Task 2).
- Produces:
  - `core/models.py`: `NAMING_CONVENTION = {"ix": "ix_%(column_0_label)s", "uq": "uq_%(table_name)s_%(column_0_name)s", "ck": "ck_%(table_name)s_%(constraint_name)s", "fk": "fk_%(table_name)s_%(column_0_name)s_%(referred_table_name)s", "pk": "pk_%(table_name)s"}`; `class Base(DeclarativeBase)` with `metadata = MetaData(naming_convention=NAMING_CONVENTION)`.
  - `models.py` (registry): imports `Base` and, in future, each feature's `models`; exports `metadata = Base.metadata`.
  - `core/db.py`: `def get_engine() -> Engine` and `def get_sessionmaker() -> sessionmaker[Session]`, both `@lru_cache`, built from `get_settings().database_url` on first call only; `def get_session() -> Iterator[Session]`: yields, commits after the handler, rolls back and re-raises on exception, always closes.
  - `migrations/env.py`: uses `config.attributes["connection"]` when given, else `get_settings().database_url`; `target_metadata = low_and_slow_be.models.metadata`.
  - `tests/conftest.py` fixtures: `db_engine` (session scope; refuses with a clear error if `test_database_url == database_url`; on connection failure fails with a message naming `docker compose up -d` in the orchestrator, never skips; runs `downgrade base` then `upgrade head` once), `db_session` (function scope; connection + outer transaction + `Session(bind=conn, join_transaction_mode="create_savepoint")`; rolls back at the end), `client` (`create_app()` with `dependency_overrides[get_session]` yielding `db_session`). Helper `alembic_config(connection) -> Config`.

- [ ] **Step 1: Failing tests** in `tests/test_migrations.py` (own connection to `test_database_url`; leave the database at head):
  - `test_upgrade_from_empty_reaches_head`: `downgrade base`, `upgrade head` → current revision equals the script head.
  - `test_upgrade_at_head_changes_nothing`: at head, `upgrade head` again → succeeds, revision and table set unchanged.
  - `test_downgrade_and_upgrade_cycle`: `downgrade base` then `upgrade head` both succeed, ends at head.
  - `test_models_match_migrations`: `compare_metadata(MigrationContext.configure(conn), metadata) == []`.
  - `test_drift_check_reports_an_extra_table`: a copy of `metadata` with an extra `Table("drift_probe", ..., Column("id", Integer, primary_key=True))` → `compare_metadata` reports an `add_table` for `drift_probe`.
  - `test_fixture_refuses_dev_database`: calling the guard used by `db_engine` with equal URLs raises with a message naming both settings.
- [ ] **Step 2: Failing tests** in `tests/test_db_session.py`:
  - `test_session_commits_after_success` / `test_session_rolls_back_on_error`: drive `get_session()` as a generator over a session bound to the test connection (a scratch temp table created in the test), assert a row is visible after commit and absent after an exception thrown into the generator.
  - `test_health_ignores_an_unreachable_database`: `monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://x:y@127.0.0.1:1/none")`, clear `get_settings`, `get_engine`, `get_sessionmaker` caches, `TestClient(create_app()).get("/api/health")` → 200 `{"status": "ok"}`; restore caches after.
- [ ] **Step 3:** `uv run pytest -q` → new tests FAIL.
- [ ] **Step 4:** Implement; generate the baseline with `uv run alembic revision -m "baseline"` (empty `upgrade`/`downgrade` with `pass`).
- [ ] **Step 5:** Document in `CLAUDE.md`: `docker compose up -d` (orchestrator), `uv run alembic upgrade head`, `uv run alembic revision --autogenerate -m "..."`, and "a new feature's `models` module must be imported in `models.py`".
- [ ] **Step 6:** `uv run alembic upgrade head` against the dev database succeeds; `uv run pytest -q` → all pass; ruff clean.
- [ ] **Step 7:** Commit.

### Task 6: [low-and-slow-cooking-lab-e0y.6] Export and commit the OpenAPI snapshot with a drift test

**Worktree:** be. **Commit:** `low-and-slow-cooking-lab-e0y.6 add-persistence-foundation: commit the OpenAPI snapshot and its drift test`

**Files:**
- Create: `src/low_and_slow_be/export_openapi.py`, `openapi.json`, `tests/test_openapi_snapshot.py`
- Modify: `CLAUDE.md` (Commands, contract rule)

**Interfaces:**
- Consumes: `create_app()` with error responses (Task 4).
- Produces: `SNAPSHOT_PATH: Path` = be repo root `/openapi.json` (resolved from the module file); `def render(app: FastAPI) -> str` (JSON, `indent=2`, `sort_keys=True`, trailing newline); `main()` writes `render(create_app())` to `SNAPSHOT_PATH`; `python -m low_and_slow_be.export_openapi` runs `main()`.

- [ ] **Step 1: Failing tests:**
  - `test_snapshot_matches_the_app`: `json.loads(SNAPSHOT_PATH.read_text()) == create_app().openapi()`, failure message: `openapi.json is stale: run uv run python -m low_and_slow_be.export_openapi`.
  - `test_snapshot_documents_problem_details_for_health`: in the snapshot, `paths["/api/health"]["get"]["responses"]["default"]["content"]["application/problem+json"]["schema"]` references `#/components/schemas/ProblemDetails`; `ProblemDetails` and `ValidationErrorItem` exist in `components.schemas`.
  - `test_snapshot_detects_a_changed_endpoint`: an app with an extra test-only route → its `openapi()` differs from the committed snapshot.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement, run the export, commit `openapi.json`. **Step 4:** `uv run pytest -q` all pass; ruff clean.
- [ ] **Step 5:** `CLAUDE.md`: export command; "any API change re-exports `openapi.json` in the same commit".
- [ ] **Step 6:** Commit.

### Task 7: [low-and-slow-cooking-lab-e0y.7] Restructure fe src/ into app/, features/health/ and shared/

**Worktree:** fe. **Commit:** `low-and-slow-cooking-lab-e0y.7 add-persistence-foundation: restructure src into app, features and shared`

**Files (moves, contents unchanged except imports):**
- `src/main.tsx` → `src/app/main.tsx`; `index.html` script → `/src/app/main.tsx`
- `src/App.tsx`, `src/App.test.tsx` → `src/app/`
- `src/index.css` → `src/app/index.css`
- `src/api/health.ts`, `health.test.ts` → `src/features/health/api.ts`, `api.test.ts`
- `src/components/HealthStatus.tsx`, `.test.tsx` → `src/features/health/components/`
- Create: `src/shared/` (empty for now: add it in Task 8; do not commit an empty dir)
- Modify: `CLAUDE.md` (Layout and Conventions)

- [ ] **Step 1:** `git mv` the files, fix imports.
- [ ] **Step 2:** `CLAUDE.md` Layout: `app/` (shell), `features/<x>/` (`api.ts`, `hooks/`, `components/`, `routes.tsx`), `shared/` (`api/`, `ui/`), the three dependency rules of Global Constraints. Replace "relative `/api/...` URLs" with "same-origin `/api/...` URLs" (design D10).
- [ ] **Step 3:** `pnpm test` → 21 passed, unchanged; `pnpm lint`, `pnpm format:check`, `pnpm build` pass.
- [ ] **Step 4:** Commit.

### Task 8: [low-and-slow-cooking-lab-e0y.8] Add openapi-fetch client and generated schema.d.ts with gen:api

**Worktree:** fe. Sibling be snapshot: `../be/openapi.json` (Task 6). **Commit:** `low-and-slow-cooking-lab-e0y.8 add-persistence-foundation: add the typed API client generated from openapi.json`

**Files:**
- Create: `scripts/gen-api.mjs`, `src/shared/api/schema.d.ts` (generated), `src/shared/api/client.ts`
- Modify: `package.json` (`pnpm add openapi-fetch`, `pnpm add -D openapi-typescript`, scripts `gen:api` = `node scripts/gen-api.mjs`, `gen:api:check` = `node scripts/gen-api.mjs --check`), `.prettierignore` and `eslint.config.js` (ignore `src/shared/api/schema.d.ts`), `src/features/health/api.ts`, `src/features/health/api.test.ts`, `CLAUDE.md`

**Interfaces:**
- Consumes: be `openapi.json` (Task 6).
- Produces:
  - `scripts/gen-api.mjs`: source = `process.env.API_SCHEMA ?? "../low-and-slow-cooking-lab-be/openapi.json"` (path relative to cwd, or an `http(s):` URL); `openapiTS(source)` + `astToString`, prefixed with a `// Generated by pnpm gen:api from <source>. Do not edit.` line; without `--check` writes `src/shared/api/schema.d.ts`; with `--check` exits `1` with `schema.d.ts is stale: run pnpm gen:api` when it differs, `0` otherwise.
  - `src/shared/api/client.ts`: `export const api = createClient<paths>({ baseUrl: globalThis.location.origin, fetch: (request) => globalThis.fetch(request) })`.
  - `checkHealth(): Promise<HealthResult>` unchanged in signature and results, implemented on `api.GET("/api/health", { headers: { Accept: "application/json" } })`: network rejection → `unreachable`; rejection with `SyntaxError` (unparsable `200` body) → `{ kind: "error", detail: "Unexpected response" }`; `502/503/504` → `unreachable`; other non-ok → `HTTP <status>`; `200` with `data.status === "ok"` → `up`, else `Unexpected response`.

- [ ] **Step 1:** Update `api.test.ts`: the call assertion becomes `const request = fetchMock.mock.calls[0][0] as Request; expect(new URL(request.url).pathname).toBe("/api/health"); expect(request.headers.get("Accept")).toBe("application/json")`. All other cases (`500`, `404`, `502/503/504`, rejected fetch, the five unexpected `200` bodies) stay with the same expectations. Run → FAIL (still the old implementation's call shape).
- [ ] **Step 2:** Add deps and `gen-api.mjs`; `API_SCHEMA=../be/openapi.json pnpm gen:api`; add `client.ts`; rewrite `api.ts`.
- [ ] **Step 3:** `pnpm test` → all pass; `API_SCHEMA=../be/openapi.json pnpm gen:api:check` → exit 0; append a space to `schema.d.ts` → exit 1 with the message; restore.
- [ ] **Step 4:** `CLAUDE.md`: `pnpm gen:api`, `pnpm gen:api:check`, `API_SCHEMA` (in a worktree: `../be/openapi.json`), "never edit `schema.d.ts`"; `pnpm lint`, `pnpm format:check`, `pnpm build` pass.
- [ ] **Step 5:** Commit.

### Task 9: [low-and-slow-cooking-lab-e0y.9] Add shared/api/errors.ts with ApiError, toApiError and unwrap

**Worktree:** fe. **Commit:** `low-and-slow-cooking-lab-e0y.9 add-persistence-foundation: add ApiError and unwrap`

**Files:** Create `src/shared/api/errors.ts`, `src/shared/api/errors.test.ts`.

**Interfaces:**
- Consumes: `components["schemas"]["ValidationErrorItem"]` from `schema.d.ts` (Task 8).
- Produces:
  - `class ApiError extends Error` with `readonly status: number`, `readonly title?: string`, `readonly detail?: string`, `readonly errors?: ValidationErrorItem[]`; `name = "ApiError"`; `message` = `title` or `HTTP <status>`. Uses plain fields assigned in the constructor (`erasableSyntaxOnly`: no parameter properties).
  - `function toApiError(response: Response, body: unknown): ApiError`: Problem Details fields only when `body` is an object with numeric `status` and string `title`.
  - `function unwrap<T>(result: { data?: T; error?: unknown; response: Response }): T`: returns `data` when `response.ok`, else throws `toApiError(result.response, result.error)`.

- [ ] **Step 1: Failing tests:**
  - Problem Details body `{type:"about:blank", title:"Not Found", status:404, detail:"Recipe 42 not found", errors:[{loc:["body","name"], msg:"Field required", type:"missing"}]}` with a `404` response → `ApiError` with all four fields, `instanceof ApiError` and `Error`.
  - Non-Problem-Details body (`"boom"`, `{detail:"x"}`, `null`) with `500` → `status === 500`, `title`, `detail`, `errors` all `undefined`.
  - `unwrap` on `{data: {status:"ok"}, response: 200}` → returns the data.
  - `unwrap` through the real `api` client with `fetch` stubbed to reject `new TypeError("Failed to fetch")` → the promise rejects with that `TypeError`, not `ApiError`.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** `pnpm test`, `pnpm lint`, `pnpm build` pass.
- [ ] **Step 5:** Commit.

### Task 10: [low-and-slow-cooking-lab-e0y.10] Add TanStack Query providers and the useHealth hook

**Worktree:** fe. **Commit:** `low-and-slow-cooking-lab-e0y.10 add-persistence-foundation: serve health through TanStack Query`

**Files:**
- Create: `src/app/providers.tsx`, `src/features/health/hooks/useHealth.ts`, `src/test/render.tsx`
- Modify: `package.json` (`pnpm add @tanstack/react-query`), `src/features/health/components/HealthStatus.tsx`, `HealthStatus.test.tsx`, `src/app/main.tsx`, `src/app/App.test.tsx`

**Interfaces:**
- Produces:
  - `function createQueryClient(): QueryClient` with `defaultOptions.queries = { retry: false, refetchOnWindowFocus: false }`; `function AppProviders({ children, client }: { children: ReactNode; client?: QueryClient })`.
  - `function useHealth(): UseQueryResult<HealthResult>` with `queryKey: ["health"]`, `queryFn: checkHealth`.
  - `function renderWithProviders(ui: ReactElement): RenderResult` — fresh `createQueryClient()` per call, wrapped in `<StrictMode>`.

- [ ] **Step 1:** Switch `HealthStatus.test.tsx` and `App.test.tsx` to `renderWithProviders`; the five `HealthStatus` cases keep their exact expectations. Run → FAIL (helper missing).
- [ ] **Step 2:** Implement; `HealthStatus` maps `isPending` to `Checking backend…`, otherwise `describe(data)`. `main.tsx` wraps `<App/>` in `<AppProviders>`.
- [ ] **Step 3:** `pnpm test`, `pnpm lint`, `pnpm build` pass. **Step 4:** Commit.

### Task 11: [low-and-slow-cooking-lab-e0y.11] Add React Router with layout, not-found and error pages

**Worktree:** fe. **Commit:** `low-and-slow-cooking-lab-e0y.11 add-persistence-foundation: add routing with not-found and error pages`

**Files:**
- Create: `src/app/router.tsx`, `src/app/RootLayout.tsx`, `src/app/NotFound.tsx`, `src/app/RouteError.tsx`, `src/app/router.test.tsx`, `src/features/health/routes.tsx`, `src/features/health/components/StatusPage.tsx`
- Delete: `src/app/App.tsx`, `src/app/App.test.tsx` (the heading moves to `RootLayout`, its test to `router.test.tsx`)
- Modify: `package.json` (`pnpm add react-router`), `src/app/main.tsx`

**Interfaces:**
- Consumes: `ApiError` (Task 9), `AppProviders` (Task 10).
- Produces:
  - `features/health/routes.tsx`: `export const healthRoutes: RouteObject[] = [{ index: true, element: <StatusPage/> }]` (`StatusPage` renders `HealthStatus`); the file exports no components.
  - `app/router.tsx`: `export function appRoutes(pages: RouteObject[]): RouteObject[]` returning the D13 tree `[{ element: <RootLayout/>, children: [{ errorElement: <RouteError/>, children: [...pages, { path: "*", element: <NotFound/> }] }] }]`; `export const routes = appRoutes(healthRoutes)`. The file exports no components.
  - `RootLayout`: `<h1>Low &amp; Slow Cooking Lab</h1>` + `<Outlet/>`. `NotFound`: heading `Page not found` and `<Link to="/">Back to the status page</Link>`. `RouteError`: heading `Something went wrong`; for an `ApiError`, a line `<status> <title>` (title omitted when absent).
  - `main.tsx`: `<AppProviders><RouterProvider router={createBrowserRouter(routes)}/></AppProviders>`.

- [ ] **Step 1: Failing tests** in `router.test.tsx`, rendering `createMemoryRouter(..., { initialEntries })` inside `renderWithProviders`, `fetch` stubbed pending:
  - `/` → heading `Low & Slow Cooking Lab` and the `status` role with `Checking backend…`.
  - `/no-such-page` → heading, `Page not found`, link with `href="/"`.
  - `appRoutes([{ path: "boom", element: <Throws/> }])` at `/boom` (component throws `new Error("x")`) → heading still shown, `Something went wrong`.
  - same with a component throwing `new ApiError(...)` for status `404`, title `Not Found` → shows `404` and `Not Found`.
  - Silence the expected React error log in the throwing tests (`vi.spyOn(console, "error").mockImplementation(() => {})`, restored after).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** `pnpm test`, `pnpm lint` (no `react-refresh` warnings), `pnpm format:check`, `pnpm build` pass.
- [ ] **Step 5:** Commit.

### Task 12: [low-and-slow-cooking-lab-e0y.12] Integration check of be and fe in a browser

**Worktrees:** be and fe. No new code expected; a fix found here is a beads bug (mra-build step 9), not part of this task's commit. **Commit:** none unless a doc fix is needed (`low-and-slow-cooking-lab-e0y.12 add-persistence-foundation: <summary>`).

- [ ] **Step 1:** Orchestrator postgres up; in be: `uv run alembic upgrade head`, then `uv run uvicorn low_and_slow_be.main:app --port 8000` in the background. In fe: `pnpm dev` in the background (port 5173).
- [ ] **Step 2:** With Playwright from the session scratchpad (`playwright@1.65.0`, Chromium in `/ms-playwright`): `/` shows `Backend is up`; `/no-such-page` shows `Page not found` with the heading.
- [ ] **Step 3:** `curl -si http://localhost:5173/api/does-not-exist` → `404`, `content-type: application/problem+json`, an `x-request-id` header.
- [ ] **Step 4:** Stop the be; reload `/` → `Backend is unreachable`.
- [ ] **Step 5:** In fe: `API_SCHEMA=../be/openapi.json pnpm gen:api:check` → exit 0.
- [ ] **Step 6:** Stop both servers; report each check with its observed output.
