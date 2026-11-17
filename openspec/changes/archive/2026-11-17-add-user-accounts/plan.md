# add-user-accounts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Users sign in through an OIDC provider (the be is the only client, the browser holds an `HttpOnly` session cookie), and the fe gets its frame: welcome and home pages, Italian and English, the ember theme, the phone column and an installable PWA.

**Architecture:** be: a new `accounts` feature package (models, sessions, OIDC client, auth/me routers), `core/auth.py` with `require_user`, a protected router group that every non-public route must join, and an origin-check middleware. fe: `features/account` owns `useMe`, the guard and the `401` handling live in `app/`, i18n and the theme live in `shared/` and `app/`, and `vite-plugin-pwa` builds the manifest and the service worker.

**Tech Stack:** be: Python 3.13, FastAPI, SQLAlchemy 2, Alembic, Authlib (httpx client), `oidc-provider-mock` (dev). fe: React 19, React Router 8 (data mode), TanStack Query 5, openapi-fetch, i18next + react-i18next, CSS Modules, vite-plugin-pwa, Vitest + Testing Library.

**Spec:** `openspec/changes/add-user-accounts/proposal.md`, `openspec/changes/add-user-accounts/specs/` (`user-accounts`, `ui-language`, `installable-app`, `app-shell`), `openspec/changes/add-user-accounts/design.md` (its `## Contract: fe -> be` first). These are the binding authority; this plan only decides what they leave open.

**Worktrees:** be tasks run in `.worktrees/add-user-accounts/be`, fe tasks in `.worktrees/add-user-accounts/fe` (both on branch `change/add-user-accounts`, paths relative to the orchestrator root). Each repo's `CLAUDE.md` holds its commands and conventions.

## Global Constraints

- Commit message: `<bd-id> add-user-accounts: <summary>`, one commit per task (fix rounds may add commits with the same prefix).
- Cookies, verbatim from the contract: `lsl_session` = `HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=2592000`; `lsl_signin` = `HttpOnly; Secure; SameSite=Lax; Path=/api/auth; Max-Age=600`, cleared by the callback. `Secure` follows the setting `session_cookie_secure` (default `true`).
- Sessions: 30 days after the last use; `last_used_at` written at most once per hour. Sign-in attempts: valid 10 minutes, single use.
- `return_to`: kept only if it starts with one `/`, not `//` or `/\`, has no control characters and is at most 2048 characters; otherwise `/`.
- Languages: exactly `it` and `en`; anything else is ignored (login) or `422` (`PATCH /api/me`, `errors[].loc` = `["body","language"]`).
- `401` Problem Details: `title` `Unauthorized`, `detail` `Sign-in required`. `403`: `title` `Forbidden`.
- The be never answers `502`/`503`/`504`. Every be API change re-exports `openapi.json` in the same commit.
- be: endpoints that touch the database are plain `def` with `session: SessionDep`; services never import FastAPI; DB tests use `db_session`/`client`, other HTTP tests use `app_client`.
- fe: a feature imports only from `shared/`; `app/` composes features; only `features/<x>/api.ts` calls the HTTP client. pnpm stays on 10. New root TS files go into `tsconfig.node.json` `include`.
- No provider token (access, refresh, ID) ever reaches the browser.
- Everything written to the repos is in English.

## Rulings (where the design and the repo conventions meet)

All four were folded into `design.md` (D2, D11, D12, Risks) and `tasks.md` (2.4, 3.1) on 2026-11-16, so the design is again the binding text; they stay here as a summary.

- **R1 (be, D2):** `oidc.py` uses Authlib's synchronous `authlib.integrations.httpx_client.OAuth2Client`, not `AsyncOAuth2Client`: the login and callback endpoints touch the database, so they are plain `def` (be `CLAUDE.md`), and an async client cannot be awaited there. Same library and flow.
- **R2 (fe, D12):** `shared/i18n/` holds `resolveLanguage`, `useLanguageSwitch()` (i18next + `<html lang>`), `LanguageSelector` and the `lsl.languageChoice` storage helpers. The part of D12's `useLanguage()` that calls `PATCH /api/me` lives in `features/account/hooks/useLanguage.ts`, because only `features/<x>/api.ts` may call the HTTP client and `shared/` cannot import a feature.
- **R3 (fe, D11):** features cannot import each other, so the welcome page's "redirect when signed in" is the `app/RedirectSignedIn` layout route, and the home page reads the user from `RequireUser`'s outlet context (`useOutletContext<Me>()`), not from `useMe`.
- **R4 (task 3.1):** Lighthouse 12 no longer has an "installable" audit. The installability check is Chromium's own: CDP `Page.getInstallabilityErrors` returns no errors (the check Lighthouse used to run).

## Review Focus

1. `return_to` values that look like paths but leave the origin: `//evil.example`, `/\evil.example`, a tab or newline inside, 2049 characters. Each must become `/` (Task 4 test).
2. A replayed callback (the same `code`/`state` URL opened twice) must fail the second time and open no session (Task 4 test).
3. A callback without the browser's own `lsl_signin` cookie, or with an attempt older than 10 minutes, must fail (Task 4 tests).
4. A cross-site `POST /api/auth/logout` must leave the session working (Task 5 test).
5. A welcome `next` that leaves the origin (`//evil.example`) must not end up in the sign-in link (Task 8 test).

---

### Task 1: [low-and-slow-cooking-lab-bo9.1] Add 401/403 errors, the origin-check middleware and the OIDC settings

Worktree: `.worktrees/add-user-accounts/be`. Commit: `low-and-slow-cooking-lab-bo9.1 add-user-accounts: add 401/403 errors, the origin check and the OIDC settings`.

**Files:**
- Modify: `src/low_and_slow_be/core/errors.py` (add `Unauthorized`, `Forbidden`)
- Create: `src/low_and_slow_be/core/origin.py`
- Modify: `src/low_and_slow_be/core/config.py`, `src/low_and_slow_be/main.py`, `.env.example`, `CLAUDE.md` (Configuration)
- Test: `tests/test_origin.py`, `tests/test_config.py`, `tests/test_errors.py`

**Interfaces:**
- Produces: `class Unauthorized(DomainError): status_code = 401`; `class Forbidden(DomainError): status_code = 403`.
- Produces: `class OriginCheckMiddleware` (pure ASGI, `__init__(self, app: ASGIApp, public_origin: str)`), added in `create_app()` with `get_settings().public_origin`.
- Produces: `Settings.oidc_issuer: str = "http://localhost:9400"`, `oidc_client_id: str = "low-and-slow-dev"`, `oidc_client_secret: str = "dev-secret"`, `public_origin: str = "http://localhost:5173"`, `session_cookie_secure: bool = True`, and the property `Settings.redirect_uri -> str` = `f"{public_origin}/api/auth/callback"`.

- [ ] **Step 1: Write the failing tests.** In `tests/test_origin.py`, build `app = create_app()`, add a test-only route `@app.post("/api/_probe")` returning `{"ok": True}`, and use `TestClient(app)`:
  - `test_foreign_origin_is_refused`: `POST /api/_probe` with `Origin: https://evil.example` → `403`, content type `application/problem+json`, body `title == "Forbidden"`, `status == 403`.
  - `test_own_origin_passes`: `Origin: http://localhost:5173` → `200`.
  - `test_missing_origin_passes`: no `Origin` → `200`.
  - `test_safe_methods_are_not_checked`: `GET /api/health` with `Origin: https://evil.example` → `200`.
  - `test_paths_outside_api_are_not_checked`: `POST /other` with a foreign `Origin` → not `403`.
  In `tests/test_config.py`: `test_auth_settings_defaults` (the five defaults above, `redirect_uri == "http://localhost:5173/api/auth/callback"`) and `test_auth_settings_from_environment` (`monkeypatch.setenv` for `OIDC_ISSUER`, `PUBLIC_ORIGIN`, `SESSION_COOKIE_SECURE=false`). In `tests/test_errors.py`: `Unauthorized("Sign-in required")` raised from a route maps to `401` with that `detail`, `Forbidden` to `403`.
- [ ] **Step 2: Run** `uv run pytest tests/test_origin.py tests/test_config.py tests/test_errors.py -q`. Expected: FAIL (import errors / `200` instead of `403`).
- [ ] **Step 3: Implement.** The middleware checks `scope["type"] == "http"`, a method in `{"POST","PUT","PATCH","DELETE"}`, a path equal to `/api` or starting with `/api/`, and an `Origin` header that is present and `!= public_origin`; then it sends `problem_response(403, detail="Cross-origin request refused")`. Add it in `create_app()` so it runs before routing. Document the five settings in `.env.example` (mock values) and in the `CLAUDE.md` Configuration section.
- [ ] **Step 4: Run** the full suite `uv run pytest -q`, then `uv run ruff check` and `uv run ruff format --check`. Expected: all pass. (No API operation changed: `openapi.json` must still match.)
- [ ] **Step 5: Commit** with the message above.

### Task 2: [low-and-slow-cooking-lab-bo9.2] Add the User, Session and SignInAttempt models and their Alembic revision

Worktree: `.worktrees/add-user-accounts/be`. Commit: `low-and-slow-cooking-lab-bo9.2 add-user-accounts: add users, sessions and sign-in attempts tables`.

**Files:**
- Create: `src/low_and_slow_be/accounts/__init__.py`, `src/low_and_slow_be/accounts/models.py`
- Modify: `src/low_and_slow_be/models.py` (import `accounts.models`)
- Create: `migrations/versions/<rev>_add_users_sessions_and_sign_in_attempts.py`
- Test: `tests/test_accounts_models.py`

**Interfaces:**
- Produces (all `Mapped[...]`, UUID PKs with `default=uuid.uuid4`, timestamps `DateTime(timezone=True)`, no DB defaults: the service sets them):
  - `User` (`users`): `id`, `issuer: str`, `subject: str` (unique together), `email: str | None`, `display_name: str`, `language: str | None` (check `language IN ('it','en')`, constraint name `language`), `created_at`, `last_sign_in_at`; relationship `sessions` with `cascade="all, delete-orphan"`, `passive_deletes=True`.
  - `Session` (`sessions`): `id`, `token_hash: str` (unique), `user_id` (FK `users.id`, `ondelete="CASCADE"`, indexed), `created_at`, `last_used_at`; relationship `user`.
  - `SignInAttempt` (`sign_in_attempts`): `id`, `state: str` (unique), `nonce: str`, `code_verifier: str`, `return_to: str` (`String(2048)`), `language: str | None`, `set_language: bool`, `created_at`.
  - The class is named `Session` as in design D1; modules that also use SQLAlchemy's session import it as `from sqlalchemy.orm import Session as DbSession`.

- [ ] **Step 1: Write the failing tests** (DB tests, `db_session`): `test_tables_exist` (inspector sees `users`, `sessions`, `sign_in_attempts`); `test_unknown_language_is_rejected` (flush a `User` with `language="fr"` raises `IntegrityError`); `test_issuer_and_subject_are_unique` (two users with the same pair raise `IntegrityError`); `test_deleting_a_user_deletes_their_sessions` (delete through SQL `DELETE FROM users`, the session row is gone); `test_downgrade_one_step_drops_the_tables` (on a connection from `db_engine`: `command.downgrade(config, "-1")` → none of the three tables; then `upgrade head`).
- [ ] **Step 2: Run** `uv run pytest tests/test_accounts_models.py -q` with the orchestrator's postgres up. Expected: FAIL (no module / no tables).
- [ ] **Step 3: Implement** the models, register them in `models.py`, run `uv run alembic revision --autogenerate -m "add users, sessions and sign-in attempts"` against the dev database, then review the file: three `create_table`, the check constraint, the unique constraints, the index on `sessions.user_id`, the FK with `ondelete="CASCADE"`, and a `downgrade` that drops all three in reverse order. Do not touch the test-database guard in `tests/conftest.py`.
- [ ] **Step 4: Run** `uv run pytest -q` (the existing `test_models_match_migrations` and the downgrade/upgrade tests must pass too), `uv run ruff check`, `uv run ruff format --check`.
- [ ] **Step 5: Commit.**

### Task 3: [low-and-slow-cooking-lab-bo9.3] Add sessions, require_user, the protected router group and GET/PATCH /api/me

Worktree: `.worktrees/add-user-accounts/be`. Commit: `low-and-slow-cooking-lab-bo9.3 add-user-accounts: add sessions, require_user and /api/me`.

**Files:**
- Create: `src/low_and_slow_be/accounts/service.py`, `src/low_and_slow_be/accounts/schemas.py`, `src/low_and_slow_be/accounts/router.py` (`me_router` only in this task), `src/low_and_slow_be/core/auth.py`, `src/low_and_slow_be/core/clock.py`
- Modify: `src/low_and_slow_be/api.py`, `tests/routes.py`, `openapi.json`
- Test: `tests/test_sessions.py`, `tests/test_me.py`, `tests/test_protected_routes.py`, `tests/accounts_factory.py` (helpers)

**Interfaces:**
- Consumes: Task 1 `Unauthorized`, settings; Task 2 models.
- Produces in `core/clock.py`: `Clock = Callable[[], datetime]`, `def utcnow() -> datetime` (aware UTC), `def get_clock() -> Clock` (a FastAPI dependency returning `utcnow`; tests override it).
- Produces in `accounts/service.py`: `SESSION_MAX_AGE = timedelta(days=30)`, `SESSION_TOUCH_INTERVAL = timedelta(hours=1)`; `def hash_token(token: str) -> str` (SHA-256 hex); `def create_session(db: DbSession, user: User, now: datetime) -> str` (returns the raw token, `secrets.token_urlsafe(32)`); `def resolve_session(db: DbSession, token: str, now: datetime) -> tuple[User, bool] | None` (`None` when unknown or `now - last_used_at > SESSION_MAX_AGE`; the bool is `True` when it wrote `last_used_at` because it was older than `SESSION_TOUCH_INTERVAL`); `def delete_session(db: DbSession, token: str) -> None`; `def set_language(db: DbSession, user: User, language: Language) -> User`; `Language = Literal["it", "en"]`.
- Produces in `core/auth.py`: `SESSION_COOKIE = "lsl_session"`; `def set_session_cookie(response: Response, token: str, settings: Settings) -> None` and `def clear_session_cookie(response: Response, settings: Settings) -> None` (the contract's attributes); `def require_user(request: Request, response: Response, session: SessionDep, settings: Annotated[Settings, Depends(get_settings)], clock: Annotated[Clock, Depends(get_clock)]) -> User` (raises `Unauthorized("Sign-in required")`; re-sets the cookie when the session was touched); `CurrentUser = Annotated[User, Depends(require_user)]`.
- Produces in `accounts/schemas.py`: `Me(display_name: str, language: Language | None)`, `MeUpdate(language: Language)`.
- Produces in `api.py`: `public_router` (health; Task 4 adds `auth_router`), `protected_router = APIRouter(dependencies=[Depends(require_user)], responses={401: <Problem Details response>})` containing `me_router`, both included in `api_router`; `PUBLIC_PATHS: frozenset[str]` = `/api/health`, `/api/auth/login`, `/api/auth/callback`, `/api/auth/logout`, `/api/docs`, `/api/docs/oauth2-redirect`, `/api/openapi.json`.
- Produces in `tests/routes.py`: `def unprotected_routes(app: FastAPI, allowlist: Iterable[str]) -> list[str]`: the paths of every route under `/api` (including hidden ones in included routers) that is not in `allowlist` and whose dependant tree does not include `require_user`.
- Produces in `tests/accounts_factory.py`: `def make_user(db, *, subject="matteo", display_name="Matteo", language=None, now) -> User` and `def make_session(db, user, *, last_used_at) -> str` (inserts a row, returns the raw token).

- [ ] **Step 1: Write the failing tests.**
  - `tests/test_sessions.py` (DB, service level, fixed `now`): `test_session_used_29_days_later_is_valid_and_touched` (resolve returns the user and `True`; `last_used_at == now`); `test_session_unused_for_more_than_30_days_is_rejected` (`now - 30 days - 1 s` → `None`); `test_touch_happens_at_most_once_an_hour` (`last_used_at = now - 59 min` → `(user, False)`, row unchanged); `test_unknown_token_is_rejected`; `test_only_the_hash_is_stored` (the raw token is not in any `sessions` column).
  - `tests/test_me.py` (DB, `client` with `get_clock` overridden, cookie set on the client): `test_me_without_session_is_401` (`401`, Problem Details `status == 401`, `detail == "Sign-in required"`); `test_health_stays_public` (`200` without a cookie); `test_read_the_current_user` (user "Matteo" with `language="it"` → `200 {"display_name": "Matteo", "language": "it"}`); `test_expired_session_is_401` (`last_used_at = now - 31 days`); `test_touched_session_resets_the_cookie` (`last_used_at = now - 29 days` → `200` and a `Set-Cookie` for `lsl_session` with `Max-Age=2592000`); `test_choose_english` (`PATCH /api/me {"language": "en"}` → `200` with `"en"`, then `GET` → `"en"`); `test_unsupported_language_is_422` (`"fr"` → `422`, some `errors[].loc == ["body", "language"]`).
  - `tests/test_protected_routes.py` (no DB): `test_every_api_route_is_public_or_protected` (`unprotected_routes(create_app(), PUBLIC_PATHS) == []`); `test_checker_reports_an_unprotected_route` (an app with an extra `@app.get("/api/_open")` → `["/api/_open"]`).
- [ ] **Step 2: Run** `uv run pytest tests/test_sessions.py tests/test_me.py tests/test_protected_routes.py -q`. Expected: FAIL.
- [ ] **Step 3: Implement** as in the interfaces. `GET /me` and `PATCH /me` are plain `def` taking `user: CurrentUser` and `session: SessionDep`. Re-export `openapi.json`.
- [ ] **Step 4: Run** `uv run pytest -q` (the OpenAPI snapshot included), `uv run ruff check`, `uv run ruff format --check`.
- [ ] **Step 5: Commit.**

### Task 4: [low-and-slow-cooking-lab-bo9.4] Add OIDC sign-in: GET /api/auth/login and GET /api/auth/callback

Worktree: `.worktrees/add-user-accounts/be`. Commit: `low-and-slow-cooking-lab-bo9.4 add-user-accounts: add OIDC sign-in against the provider`.

**Files:**
- Modify: `pyproject.toml` / `uv.lock` (`uv add authlib`, `uv add --dev oidc-provider-mock`)
- Create: `src/low_and_slow_be/accounts/oidc.py`
- Modify: `src/low_and_slow_be/accounts/service.py`, `src/low_and_slow_be/accounts/router.py` (`auth_router`), `src/low_and_slow_be/api.py`, `openapi.json`, `CLAUDE.md`
- Test: `tests/oidc_provider.py` (fixtures, imported by `conftest.py`), `tests/test_sign_in_unit.py`, `tests/test_sign_in_flow.py`

**Interfaces:**
- Consumes: Task 3 `create_session`, `set_session_cookie`, `get_clock`, `Language`.
- Produces in `accounts/oidc.py` (R1: synchronous `OAuth2Client`): `class OidcClient` with `__init__(self, settings: Settings)`; `def authorization_url(self, *, state: str, nonce: str, code_verifier: str, language: Language | None) -> str` (`response_type=code`, `scope="openid profile email"`, PKCE `S256`, `ui_locales` when a language is given, `redirect_uri=settings.redirect_uri`); `def redeem(self, *, code: str, code_verifier: str, nonce: str) -> dict[str, Any]` (token request with `client_secret_basic`, ID-token validation of signature, `iss`, `aud`, `exp`, `nonce`; returns the claims; raises `SignInFailed` on any failure); `def end_session_endpoint(self) -> str | None`. Discovery and JWKS are cached on the instance; the JWKS is reloaded once on an unknown `kid`. `def get_oidc_client(settings: Annotated[Settings, Depends(get_settings)]) -> OidcClient` returns one cached instance per issuer.
- Produces in `accounts/service.py`: `class SignInFailed(Exception)`; `SIGN_IN_ATTEMPT_MAX_AGE = timedelta(minutes=10)`; `def normalise_return_to(value: str | None) -> str`; `def normalise_language(value: str | None) -> Language | None`; `def start_sign_in(db, *, return_to: str | None, language: str | None, set_language: bool, now: datetime) -> SignInAttempt` (purges attempts older than 10 minutes first); `def finish_sign_in(db, *, attempt_id: str | None, state: str | None, code: str | None, error: str | None, oidc: OidcClient, now: datetime) -> tuple[str, str]` (returns `(session_token, return_to)`; always deletes the attempt it loaded; raises `SignInFailed`); `def upsert_user(db, *, issuer: str, claims: Mapping[str, Any], language: Language | None, set_language: bool, now: datetime) -> User`; `def display_name_from(claims: Mapping[str, Any]) -> str` (`name`, else `email`, else `sub`).
- Produces in `accounts/router.py`: `auth_router` with `GET /auth/login` (`return_to: str | None`, `language: str | None`, `set_language: bool = False`; `302` to the provider, sets `lsl_signin`) and `GET /auth/callback` (`code`, `state`, `error`, all optional; `302` to `return_to` with `lsl_session` set and `lsl_signin` cleared, or `302` to `/welcome?signin=failed` with `lsl_signin` cleared and no session). Both declared in OpenAPI as `302` with no body.
- Produces in `tests/oidc_provider.py`: session fixture `oidc_provider` (`run_server_in_thread(port=0, user_claims=[User(sub="matteo", claims={"name": "Matteo", "email": "matteo@example.com"})])`, yields the issuer `http://localhost:<port>`); fixture `auth_client` (a DB `TestClient` with `base_url="https://testserver"` so `Secure` cookies are sent, `get_settings` overridden with `oidc_issuer=<issuer>`, `public_origin="https://testserver"`); helper `def sign_in(client, issuer, *, sub="matteo", deny=False, **login_params) -> Response`: `GET /api/auth/login` without following redirects, `POST` the provider's authorization URL with form `{"sub": sub}` (or `{"action": "deny"}`) using httpx, then `GET` the callback's path and query on `client`; returns the callback response.

- [ ] **Step 1: Write the failing tests.**
  - `tests/test_sign_in_unit.py` (no DB, no provider): `normalise_return_to` keeps `/status`, `/a?b=c`; turns `None`, `""`, `https://evil.example/`, `//evil.example`, `/\evil.example`, `"/a\tb"`, `"/a\nb"`, `"/" + "a" * 2048` into `/`. `normalise_language` keeps `it`/`en`, drops `de`, `IT`, `None`. `display_name_from`: `{"sub":"s","name":"Matteo","email":"e"}` → `Matteo`; without `name` → `e`; only `sub` → `s`.
  - `tests/test_sign_in_flow.py` (DB + `oidc_provider`):
    - `test_start_sign_in_redirects_to_the_provider`: `302`, `Location` starts with the provider's `authorization_endpoint`; query has `response_type=code`, the client id, `code_challenge_method=S256`, a `state`, a `nonce`; `lsl_signin` is set with `Path=/api/auth`, `Max-Age=600`, `HttpOnly`, `Secure`, `SameSite=lax`.
    - `test_sign_in_completes`: `return_to=/status` → callback `302` to `/status`; `lsl_session` set with `HttpOnly`, `Secure`, `SameSite=lax`, `Path=/`, `Max-Age=2592000`; then `GET /api/me` → `200 {"display_name": "Matteo", ...}`.
    - `test_return_path_on_another_origin`: `return_to=https://evil.example/` → callback `302` to `/`.
    - `test_provider_reports_an_error`: `deny=True` → `302` to `/welcome?signin=failed`, no `lsl_session` cookie.
    - `test_state_does_not_match`: change `state` in the callback URL → `302` to `/welcome?signin=failed`, no session.
    - `test_callback_replayed_fails` (Review Focus 2): the same callback URL a second time → failed, no new session row.
    - `test_callback_without_the_signin_cookie_fails` (Review Focus 3): clear `lsl_signin` before the callback → failed.
    - `test_expired_attempt_fails` (Review Focus 3): clock moved 10 min 1 s between login and callback → failed.
    - `test_first_sign_in_creates_a_user` and `test_second_sign_in_reuses_the_user` (one `users` row for `(issuer, "matteo")`, the second session's `user_id` equals it).
    - `test_choice_overwrites_saved_language`: user with `language="it"`, sign in with `language=en&set_language=true` → `users.language == "en"`.
    - `test_shown_language_fills_only_a_missing_one`: new user, `language=it` → `"it"`; existing user with `"en"`, `language=it` without `set_language` → stays `"en"`.
    - `test_no_provider_token_reaches_the_browser`: across the login and callback responses, no header value, body or cookie value contains `eyJ` (a JWT) or the strings `access_token`, `refresh_token`, `id_token`; the only cookies set are `lsl_signin` and `lsl_session`.
- [ ] **Step 2: Run** `uv run pytest tests/test_sign_in_unit.py tests/test_sign_in_flow.py -q`. Expected: FAIL.
- [ ] **Step 3: Implement** as in the interfaces. Re-export `openapi.json`. In `CLAUDE.md`: `uv run oidc-provider-mock --port 9400` for local development, and the caveats (Safari over `http://localhost` needs `SESSION_COOKIE_SECURE=false` in `.env`; a phone over the LAN loses `Secure` cookies, use an HTTPS tunnel).
- [ ] **Step 4: Run** `uv run pytest -q`, `uv run ruff check`, `uv run ruff format --check`.
- [ ] **Step 5: Commit.**

### Task 5: [low-and-slow-cooking-lab-bo9.5] Add POST /api/auth/logout

Worktree: `.worktrees/add-user-accounts/be`. Commit: `low-and-slow-cooking-lab-bo9.5 add-user-accounts: add sign-out with the provider's end-session`.

**Files:**
- Modify: `src/low_and_slow_be/accounts/router.py`, `src/low_and_slow_be/accounts/schemas.py`, `src/low_and_slow_be/accounts/service.py`, `openapi.json`, `CLAUDE.md` (Layout: `accounts/`, `core/auth.py`, `core/clock.py`, `core/origin.py`)
- Test: `tests/test_sign_out.py`

**Interfaces:**
- Consumes: Task 3 `delete_session`, `clear_session_cookie`; Task 4 `OidcClient.end_session_endpoint`, `sign_in` helper.
- Produces: `LogoutResponse(redirect_to: str)`; `def logout_redirect(settings: Settings, end_session_endpoint: str | None) -> str` = `end_session_endpoint + "?" + urlencode({"client_id": ..., "post_logout_redirect_uri": f"{public_origin}/welcome"})`, or `/welcome` when the endpoint is `None`; `POST /auth/logout` (public, plain `def`, `200 LogoutResponse`, deletes the session if the cookie names one, clears `lsl_session`).

- [ ] **Step 1: Write the failing tests** (`tests/test_sign_out.py`): `test_sign_out` (after `sign_in`, `POST /api/auth/logout` → `200`; `Set-Cookie` clears `lsl_session` (`Max-Age=0`); `redirect_to` starts with the mock's `end_session_endpoint` and has `client_id` and `post_logout_redirect_uri=https://testserver/welcome`; `GET /api/me` with the old cookie value → `401`); `test_sign_out_without_session_is_200`; `test_logout_redirect_without_end_session_endpoint` (unit: `logout_redirect(settings, None) == "/welcome"`); `test_cross_site_sign_out_keeps_the_session` (Review Focus 4: `Origin: https://evil.example` → `403`, then `GET /api/me` with the same cookie → `200`).
- [ ] **Step 2: Run** `uv run pytest tests/test_sign_out.py -q`. Expected: FAIL.
- [ ] **Step 3: Implement**; re-export `openapi.json`; update the `CLAUDE.md` Layout section.
- [ ] **Step 4: Run** `uv run pytest -q`, `uv run ruff check`, `uv run ruff format --check`.
- [ ] **Step 5: Commit.**

### Task 6: [low-and-slow-cooking-lab-bo9.6] Add the ember theme, CSS Modules and the RootLayout frame

Worktree: `.worktrees/add-user-accounts/fe`. Commit: `low-and-slow-cooking-lab-bo9.6 add-user-accounts: add the ember theme and the frame`.

**Files:**
- Create: `src/app/theme.css`, `src/app/RootLayout.module.css`, `src/app/BackButton.tsx`
- Modify: `src/app/RootLayout.tsx`, `src/app/main.tsx` (import `theme.css`), `src/app/index.css` (body uses the tokens)
- Test: `src/app/RootLayout.test.tsx`

**Interfaces:**
- Produces: raw tokens `--charcoal-900 #1c1917`, `--charcoal-800 #292524`, `--charcoal-600 #57534e`, `--charcoal-400 #a8a29e`, `--cream-50 #fdf8f0`, `--cream-100 #f5ecdc`, `--cream-300 #e7dcc8`, `--flame-500 #f97316`, `--flame-600 #ea580c`, `--ember-700 #991b1b`; semantic tokens (light / dark): `--color-bg` cream-50 / charcoal-900, `--color-surface` cream-100 / charcoal-800, `--color-text` charcoal-900 / cream-50, `--color-muted` charcoal-600 / charcoal-400, `--color-accent` flame-600 / flame-500, `--color-accent-contrast` charcoal-900 / charcoal-900, `--color-border` cream-300 / charcoal-600, `--color-focus` ember-700 / flame-500; `--touch-target: 44px`; `:root { color-scheme: light dark }` with the dark values under `@media (prefers-color-scheme: dark)`.
- Produces: `RootLayout` = header (`BackButton`, `<h1>`, a slot where Task 9 puts `AccountMenu`) + `<main>` with `max-width: 30rem; margin-inline: auto`; `BackButton` is hidden on `/` and `/welcome`, calls `navigate(-1)` when `location.key !== "default"`, else `navigate("/")`; accessible name "Back" (moved to i18n in Task 7).

- [ ] **Step 1: Write the failing tests** (`RootLayout.test.tsx`, memory router over `appRoutes([...])` with test pages `{ index: true, element: <p>home</p> }` and `{ path: "x", element: <p>page x</p> }`): `test back from a page opened directly returns home` (start at `/x`, click "Back" → "home" shown); `test back returns to the previous page` (start at `/`, navigate to `/x`, click "Back" → "home"); `test no back arrow on the home` (at `/`, no button named "Back"); `test no back arrow on the welcome page` (a `/welcome` test page).
- [ ] **Step 2: Run** `pnpm test src/app/RootLayout.test.tsx`. Expected: FAIL.
- [ ] **Step 3: Implement.** Components style themselves with CSS Modules and semantic tokens only; buttons and links in the frame have `min-height` and `min-width` of `var(--touch-target)`.
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`.
- [ ] **Step 5: Commit.**

### Task 7: [low-and-slow-cooking-lab-bo9.7] Add Italian and English (i18next), LanguageSelector and the JSX-string lint

Worktree: `.worktrees/add-user-accounts/fe`. Commit: `low-and-slow-cooking-lab-bo9.7 add-user-accounts: add Italian and English with i18next`.

**Files:**
- Modify: `package.json`/`pnpm-lock.yaml` (`i18next`, `react-i18next`; dev `eslint-plugin-i18next`), `eslint.config.js`, `eslint-config.test.ts`, `src/app/main.tsx`, `src/test/setup.ts`, every component with a string (`RootLayout`, `BackButton`, `NotFound`, `RouteError`, `HealthStatus`, `StatusPage`)
- Create: `src/locales/en.json`, `src/locales/it.json`, `src/i18next.d.ts`, `src/shared/i18n/index.ts`, `src/shared/i18n/resolveLanguage.ts`, `src/shared/i18n/LanguageSelector.tsx`, `src/shared/i18n/languageChoice.ts`
- Test: `src/shared/i18n/resolveLanguage.test.ts`, `src/shared/i18n/LanguageSelector.test.tsx`, `src/locales/locales.test.ts`, existing tests updated

**Interfaces (R2):**
- Produces: `type Language = "it" | "en"`; `LANGUAGES: readonly Language[]`; `function resolveLanguage(input: { saved: Language | null; choice: Language | null; browser: readonly string[] }): Language` (saved, then choice, then `browser[0]` starting with `it` (case-insensitive) → `it`, else `en`); `function initI18n(language: Language): i18n` (resources from both JSON files, `fallbackLng: "en"`, `interpolation.escapeValue: false`); `function useLanguageSwitch(): { language: Language; switchTo(next: Language): void }` (calls `i18n.changeLanguage` and sets `document.documentElement.lang`); `function LanguageSelector(props: { value: Language; onChange(next: Language): void })` (a labelled `<select>`, label key `language.label`, options shown in their own language: "Italiano", "English"); `getLanguageChoice(): Language | null`, `saveLanguageChoice(l: Language): void`, `clearLanguageChoice(): void` (key `lsl.languageChoice`, invalid stored values read as `null`).
- Produces: translation keys used by later tasks (en / it): `app.title` "Low & Slow Cooking Lab" (both); `frame.back` "Back" / "Indietro"; `language.label` "Language" / "Lingua"; `notFound.title` "Page not found" / "Pagina non trovata"; `notFound.back` and `routeError.back` "Back to the home" / "Torna alla home"; `routeError.title` "Something went wrong" / "Qualcosa è andato storto"; `health.checking` "Checking backend…" / "Verifica del backend…"; `health.up` "Backend is up" / "Il backend è attivo"; `health.error` "Backend error: {{detail}}" / "Errore del backend: {{detail}}"; `health.unreachable` "Backend is unreachable" / "Il backend non è raggiungibile". Later tasks add their own keys to both files.
- `src/test/setup.ts` calls `initI18n("en")` so existing English assertions keep working.

- [ ] **Step 1: Write the failing tests:** `resolveLanguage` (`saved: "en"` beats `choice: "it"` and `browser: ["it-IT"]`; `choice` beats browser; `["it-IT"]` → `it`; `["it"]` → `it`; `["de-DE"]` → `en`; `[]` → `en`); `locales.test.ts` (`test the two files have the same keys`, comparing flattened key sets); `LanguageSelector.test.tsx` (`test interface in English` and `test interface in Italian`: render the status page with `initI18n` in each language and assert `health.checking` text; `test switch language without a reload`: Italian shown, choose "English" in the selector wired to `useLanguageSwitch`, English text shown, `document.documentElement.lang === "en"`); `eslint-config.test.ts` gets `test reports a hard-coded JSX string` (`<p>Hello</p>` in a `src/` `.tsx` file → rule `i18next/no-literal-string`).
- [ ] **Step 2: Run** `pnpm test src/shared/i18n src/locales eslint-config.test.ts`. Expected: FAIL.
- [ ] **Step 3: Implement**; move every existing string to the files; `eslint-plugin-i18next` with `no-literal-string` in `mode: "jsx-text-only"` for `src/**/*.tsx`, test files excluded. `main.tsx` calls `initI18n(resolveLanguage({ saved: null, choice: getLanguageChoice(), browser: navigator.languages }))`.
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`.
- [ ] **Step 5: Commit.**

### Task 8: [low-and-slow-cooking-lab-bo9.8] Add useMe, RequireUser, the welcome and home pages; move status to /status

Worktree: `.worktrees/add-user-accounts/fe`. Commit: `low-and-slow-cooking-lab-bo9.8 add-user-accounts: add the welcome and home pages behind a sign-in guard`.

**Files:**
- Modify: `src/shared/api/schema.d.ts` (regenerated: `API_SCHEMA=../be/openapi.json pnpm gen:api`), `src/app/queryClient.ts`, `src/app/router.tsx`, `src/app/router.test.tsx`, `src/features/health/routes.tsx`, `CLAUDE.md` (Layout and routing)
- Create: `src/features/account/api.ts`, `src/features/account/hooks/useMe.ts`, `src/app/RequireUser.tsx`, `src/app/RedirectSignedIn.tsx`, `src/features/welcome/{routes.tsx,components/WelcomePage.tsx,signInHref.ts}`, `src/features/home/{routes.tsx,components/HomePage.tsx}`
- Test: `src/features/account/api.test.ts`, `src/features/welcome/signInHref.test.ts`, `src/app/router.test.tsx`

**Interfaces:**
- Consumes: the be contract (Tasks 3-5); Task 7 i18n.
- Produces: `type Me = components["schemas"]["Me"]`; `getMe(): Promise<Me | null>` (`401` → `null`, other errors → `ApiError` via `unwrap`); `setLanguage(language: Language): Promise<Me>`; `logout(): Promise<{ redirect_to: string }>`; `ME_QUERY_KEY = ["me"] as const`; `useMe(): UseQueryResult<Me | null>`.
- Produces: `createQueryClient()` adds `QueryCache` and `MutationCache` `onError` that set `ME_QUERY_KEY` to `null` when the error is an `ApiError` with `status === 401`.
- Produces: `RequireUser` (layout route: `null` while pending or on error, `<Navigate to={"/welcome?next=" + encodeURIComponent(pathname + search)} replace />` when `me === null`, else `<Outlet context={me} />`); `RedirectSignedIn` (layout route: when `me` is set, `<Navigate to={safeNext} replace />`, else `<Outlet />`).
- Produces: `function safeNext(value: string | null): string` (in `features/welcome/signInHref.ts`: the `return_to` rule of the Global Constraints; else `/`); `function signInHref(input: { next: string; language: Language; choice: Language | null }): string` = `/api/auth/login?return_to=<next>&language=<language>` plus `&set_language=true` and `language=<choice>` when a choice exists (Task 9 relies on it).
- Produces: route tree `appRoutes([{ element: <RequireUser />, children: homeRoutes }, { element: <RedirectSignedIn />, children: welcomeRoutes }, ...healthRoutes])`, `healthRoutes` at `path: "status"`; `NotFound` stays outside the guard. Keys: `welcome.intro` "Keep track of every low and slow cook." / "Tieni traccia di ogni cottura lenta."; `welcome.signIn` "Sign in / Sign up" / "Accedi / Registrati"; `welcome.signInFailed` "Sign-in did not succeed. Please try again." / "L'accesso non è riuscito. Riprova."; `home.greeting` "Hello, {{name}}!" / "Ciao, {{name}}!"; `home.empty` "No cooks yet." / "Ancora nessuna cottura.".

- [ ] **Step 1: Write the failing tests** (memory router, `stubFetch`/`vi.stubGlobal("fetch", ...)` routing by URL): `test signed-in user opens the root address` (`/api/me` → `200 {"display_name":"Matteo","language":"en"}` → text "Hello, Matteo!"); `test signed-out visitor opens the root address` (`401` → "Sign in / Sign up" shown, router location `/welcome?next=%2F`); `test session expires while using the app` (signed in at `/`, then a query fails with `401`: `["me"]` becomes `null`, the welcome page shows, and its link's `return_to` is `/`); `test start sign-in from the welcome page` (the link's `href` is `/api/auth/login?return_to=%2F&language=en`); `test sign-in failed` (`/welcome?signin=failed` → the failure text and the link); `test signed-in user opens the welcome page` (`200` → the home); `test open the status page signed out` (`/status` with `/api/me` `401` → `role="status"` element shown, no redirect); `safeNext` keeps `/status`, turns `//evil.example`, `/\evil.example`, `https://evil.example` and `null` into `/` (Review Focus 5); `getMe` returns `null` on `401` and throws `ApiError` on `500`.
- [ ] **Step 2: Run** `pnpm test src/app src/features`. Expected: FAIL.
- [ ] **Step 3: Implement.** Regenerate `schema.d.ts` first; `pnpm gen:api:check` with `API_SCHEMA=../be/openapi.json` must pass.
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`, `API_SCHEMA=../be/openapi.json pnpm gen:api:check`.
- [ ] **Step 5: Commit.**

### Task 9: [low-and-slow-cooking-lab-bo9.9] Add AccountMenu and useLanguage

Worktree: `.worktrees/add-user-accounts/fe`. Commit: `low-and-slow-cooking-lab-bo9.9 add-user-accounts: add the account menu and the saved language`.

**Files:**
- Create: `src/features/account/hooks/useLanguage.ts`, `src/features/account/components/AccountMenu.tsx` (+ `.module.css`), `src/shared/navigation.ts`
- Modify: `src/app/RootLayout.tsx` (mounts `useLanguage` and the menu), `src/features/welcome/components/WelcomePage.tsx` (selector saves the choice), locales
- Test: `src/features/account/hooks/useLanguage.test.tsx`, `src/features/account/components/AccountMenu.test.tsx`, `src/features/welcome/components/WelcomePage.test.tsx`

**Interfaces (R2):**
- Consumes: Task 7 `useLanguageSwitch`, `LanguageSelector`, choice helpers; Task 8 `useMe`, `setLanguage`, `logout`, `signInHref`.
- Produces: `function navigateTo(url: string): void` (`window.location.assign`; tests mock the module); `function useLanguage(): { language: Language; change(next: Language): void }`: when `me` loads with a language, switch to it and `clearLanguageChoice()`; `change` switches at once and, when `me` is set, calls `setLanguage` and writes the result into `ME_QUERY_KEY`. `AccountMenu` (only when `me` is set): a button named "Account" (`aria-expanded`) opening a popover with the display name, `LanguageSelector` bound to `useLanguage`, and "Sign out" (`logout()`, then `navigateTo(redirect_to)`). Welcome selector: `switchTo` + `saveLanguageChoice`. Keys: `account.menu` "Account" (both); `account.signOut` "Sign out" / "Esci".

- [ ] **Step 1: Write the failing tests:** `test sign out from the menu` (`POST /api/auth/logout` called, `navigateTo` called with its `redirect_to`); `test no account menu when signed out` (on `/welcome`, no button named "Account"); `test saved language on a new device` (browser Italian, `me.language = "en"` → English texts); `test choice saved` (signed in, choose "Italiano" → `PATCH /api/me` with `{"language":"it"}`, Italian texts); `test choice before sign-in` (on `/welcome`, choose "English" → `localStorage["lsl.languageChoice"] === "en"` and the link has `language=en&set_language=true`); `test no choice, no saved language` (Italian shown, no choice → link has `language=it` and no `set_language`); `test the choice is cleared once me has a language`.
- [ ] **Step 2: Run** `pnpm test src/features/account src/features/welcome`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`.
- [ ] **Step 5: Commit.**

### Task 10: [low-and-slow-cooking-lab-bo9.10] Add the installable PWA, its icons and OfflineGate

Worktree: `.worktrees/add-user-accounts/fe`. Commit: `low-and-slow-cooking-lab-bo9.10 add-user-accounts: make the app installable with an offline page`.

**Files:**
- Modify: `package.json`/`pnpm-lock.yaml` (dev: `vite-plugin-pwa`, `@vite-pwa/assets-generator`; script `gen:icons`), `vite.config.ts`, `tsconfig.node.json` (`pwa.config.ts`, `pwa.test.ts`, `pwa-assets.config.ts`), `index.html` (theme-color meta, apple-touch-icon link), `src/app/RootLayout.tsx`, locales, `CLAUDE.md` (PWA and icon commands)
- Create: `pwa.config.ts`, `pwa-assets.config.ts`, `public/icon.svg`, the generated PNGs in `public/`, `src/app/OfflineGate.tsx`
- Test: `pwa.test.ts` (`// @vitest-environment node`), `src/app/OfflineGate.test.tsx`

**Interfaces:**
- Produces: `export const pwaOptions: Partial<VitePWAOptions>` in `pwa.config.ts`: `registerType: "autoUpdate"`, `strategies: "generateSW"`, `workbox.navigateFallback: "/index.html"`, `workbox.navigateFallbackDenylist: [/^\/api\//]`, no `workbox.runtimeCaching`; manifest `name` "Low & Slow Cooking Lab", `short_name` "Low & Slow", `display: "standalone"`, `start_url: "/"`, `theme_color: "#1c1917"`, `background_color: "#fdf8f0"` (comment pointing at `src/app/theme.css`), icons `pwa-192x192.png`, `pwa-512x512.png`, `maskable-icon-512x512.png` (`purpose: "maskable"`). `pwa-assets.config.ts` uses `minimal2023Preset` on `public/icon.svg` (a flat flame in the ember palette).
- Produces: `OfflineGate({ children })`: shows the offline page when `navigator.onLine` is false (listens to `online`/`offline`) or when `useMe` failed with a non-`ApiError`; "Retry" re-reads `navigator.onLine` and refetches `ME_QUERY_KEY`. Wraps the `<main>` content in `RootLayout`. Keys: `offline.title` "You're offline" / "Sei offline"; `offline.body` "This app needs a connection." / "Quest'app ha bisogno di una connessione."; `offline.retry` "Retry" / "Riprova".

- [ ] **Step 1: Write the failing tests:** `pwa.test.ts`: `test manifest is published` (in `beforeAll` with a 60 s timeout, `build()` from `vite` into a temp `outDir`; the built `manifest.webmanifest` has `display === "standalone"`, `start_url === "/"`, icons with sizes `192x192` and `512x512`, one with `purpose` containing `maskable`; the built `index.html` links it); `test no route serves /api from the cache` (`pwaOptions.workbox.navigateFallbackDenylist` matches `/api/health` and `/api/me`; `runtimeCaching` is undefined). `OfflineGate.test.tsx`: `test open the app offline` (`navigator.onLine` stubbed `false` → "You're offline" and "Retry"); `test retry shows the page once online`; `test a network failure of useMe shows the offline page`.
- [ ] **Step 2: Run** `pnpm test pwa.test.ts src/app/OfflineGate.test.tsx`. Expected: FAIL.
- [ ] **Step 3: Implement**; `pnpm gen:icons` and commit the PNGs.
- [ ] **Step 4: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`.
- [ ] **Step 5: Commit.**

### Task 11: [low-and-slow-cooking-lab-bo9.11] Check sign-in, languages, theme and PWA in a browser end to end

Worktree: `.worktrees/add-user-accounts/fe` (no code change expected; a defect found here is filed as a bug under the epic, not fixed in this task). Commit: none unless a fix is needed; then `low-and-slow-cooking-lab-bo9.11 add-user-accounts: <fix>`.

**Interfaces:**
- Consumes: everything above. Browser: Playwright with `executablePath` of the Chromium in `/ms-playwright` (see `bd recall playwright-wsl`); the script lives in the session scratchpad, not in a repo.

- [ ] **Step 1: Start the stack:** orchestrator postgres up; in be `uv run alembic upgrade head`, `uv run oidc-provider-mock --port 9400`, `uv run uvicorn low_and_slow_be.main:app --port 8000` (with `SESSION_COOKIE_SECURE=false` only if the browser refuses `Secure` cookies on `http://localhost`); in fe `pnpm dev`.
- [ ] **Step 2: Drive the dev server** and record each check's evidence:
  - signed out, `/` shows the welcome page;
  - sign-in through the mock (subject `matteo`) lands on the home with "Hello, …", and the `lsl_session` cookie is `httpOnly`;
  - choosing English on the welcome page, then signing in, gives `GET /api/me` `language: "en"`;
  - the account menu's language change survives sign-out and sign-in from a context with `locale: "de-DE"`;
  - "Sign out" goes through the mock's end-session page and back to `/welcome`;
  - `/status` works signed out;
  - `colorScheme: "dark"` then `"light"` emulation changes `--color-bg` live; a 1280px viewport keeps `<main>` at most 480px wide and centred.
- [ ] **Step 3: Drive the production build** (`pnpm build && pnpm preview` with the be behind it): CDP `Page.getInstallabilityErrors` returns no errors (R4); a service worker is registered; with `context.setOffline(true)` a reload shows "You're offline", and an `/api/me` fetch fails instead of being answered from a cache.
- [ ] **Step 4: Report** the evidence of every check to the controller, which records it on `low-and-slow-cooking-lab-bo9.11` and closes the issue.
