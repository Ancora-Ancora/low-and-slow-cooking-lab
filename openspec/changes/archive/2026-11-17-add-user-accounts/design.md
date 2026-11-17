# Design

## Context

See proposal.md - Why. The current state:

- **be:** FastAPI with feature packages, `SessionDep` (ADR-0004), Problem Details errors with `DomainError` subclasses (ADR-0005), settings from `pydantic-settings`, an empty Alembic baseline, and a committed `openapi.json`. There is no user, no table and no auth yet. Since `low-and-slow-cooking-lab-dhe` (be PR #4), the test-database guard in `tests/conftest.py` compares the parsed host (loopback normalised), port and database name.
- **fe:** React Router in data mode (`appRoutes([...])`), TanStack Query, the typed `openapi-fetch` client with `ApiError`/`unwrap`, and one feature (`health`) whose status page is mounted at `/`. Strings are hard-coded in English, and the CSS is a few lines.
- **ADR-0006:** fixes the shape: the be is the only OIDC client, keeps its own users keyed by issuer and subject, and uses an `HttpOnly` cookie session. The ADR says the fe "redirects to the backend's login endpoint when a call answers 401". The grill later refined this: a signed-out person first sees a welcome page whose button starts that login (D11). The ADR's wording should be aligned (see Open Questions).

## Goals / Non-Goals

**Goals:**
- Every protected endpoint is protected by default, so a future router cannot forget it.
- The whole sign-in flow is testable offline against a real OIDC server process, without mocking the OIDC library.
- The fe has one place that knows who is signed in, and one place that turns a `401` into the welcome page.

**Non-Goals:**
- Storing or refreshing provider access tokens: the app calls no provider API after sign-in.
- Roles or permissions: every signed-in user has the same rights over their own data.
- Production deployment, HTTPS and the reverse proxy (solution-design §9).

## Decisions

### D1. be `accounts` feature package and an auth dependency in `core`

`accounts/` holds:
- `router.py`, with two routers: `auth_router` (`/auth/login`, `/auth/callback`, `/auth/logout`) and `me_router` (`/me`);
- `service.py`: sign-in, sessions, users;
- `oidc.py`: the provider client;
- `models.py`: `User`, `Session`, `SignInAttempt`;
- `schemas.py`.

`core/auth.py` defines `CurrentUser` (an `Annotated` dependency that resolves the session cookie to a `User`, or raises the new `Unauthorized` `DomainError`, status 401) and `core/errors.py` gains `Unauthorized` and `Forbidden`.

`api.py` mounts two groups. The public group has `health` and `auth_router`. The protected group is an `APIRouter(dependencies=[Depends(require_user)])` that contains `me_router` and every later feature. A test walks `app.routes` and fails if any `/api` route outside the public allowlist lacks the dependency.

*Alternatives:* a per-endpoint `CurrentUser` only (easy to forget on a new route); a middleware that checks the cookie (outside FastAPI's dependency system, so it can't reach `SessionDep` and isn't visible in OpenAPI).

### D2. OIDC client: Authlib on httpx, discovery, PKCE and nonce

`oidc.py` wraps `authlib.integrations.httpx_client.OAuth2Client`, the synchronous client: the login and callback endpoints also write to the database, so they are plain `def` like every be endpoint that does (ADR-0004), and a plain `def` cannot await an async client.
- It reads `{issuer}/.well-known/openid-configuration` once and caches it in the process, together with the JWKS. The JWKS is reloaded once when the `kid` of an ID token is unknown.
- It builds the authorization URL with `response_type=code`, `scope=openid profile email`, PKCE `S256`, a random `state` and `nonce`, and `ui_locales` set to the shown language.
- It redeems the code with `client_secret_basic` (a confidential client).
- It validates the ID token with `joserfc` (the successor of `authlib.jose`, by the same authors, which Authlib 1.9 depends on and deprecates `authlib.jose` for): signature against the JWKS, `iss`, `aud`, `exp` and `nonce`.

Only the claims `sub`, `name` and `email` are used, and the tokens are discarded at the end of the callback.

*Alternatives:* Authlib's Starlette integration (needs `SessionMiddleware` and a signing secret just for the flow state); a hand-written flow on httpx plus PyJWT (more code on the security-critical path).

### D3. Sign-in attempts are database rows

`GET /api/auth/login` purges expired attempts and inserts a `sign_in_attempts` row with:
- `state` (unique), `nonce`, `code_verifier`;
- the normalised `return_to`;
- `language`, `set_language`;
- `created_at`.

It sets the cookie `lsl_signin` holding the row id (`HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/api/auth`, `Max-Age=600`), and answers `302` to the provider.

The callback loads the attempt named by the cookie, requires it to be younger than 10 minutes and its `state` to equal the query's `state`, and deletes it whatever the outcome. So an attempt can be used once, and a callback without the browser's own cookie fails.

*Alternative:* a signed cookie holding the whole state. That needs a long-lived secret, and the cookie can be replayed until it expires.

### D4. Server-side sessions with an opaque token

On a successful sign-in the be:
- creates a random 32-byte token;
- stores its SHA-256 in `sessions.token_hash` (unique), with `user_id`, `created_at` and `last_used_at`;
- sets `lsl_session=<token>` with `HttpOnly`, `Secure` (setting `session_cookie_secure`, default true), `SameSite=Lax`, `Path=/` and `Max-Age` of 30 days.

`require_user` hashes the cookie, loads the session and its user, and rejects the request if `last_used_at` is more than 30 days old. When `last_used_at` is older than one hour it updates it and re-sets the cookie's `Max-Age`, so a request costs a write at most once an hour.

Sign-out deletes the row. Deleting a user cascades to their sessions, which is how a manual account deletion is done.

*Alternatives:* a signed or JWT cookie with no server state (a session cannot be ended before it expires); storing the raw token (a database leak would hand out live sessions).

### D5. Data model and migration

- `users`:
  - `id` (UUID PK), `issuer`, `subject`, unique `(issuer, subject)`;
  - `email` (nullable), `display_name`;
  - `language` (nullable, check `in ('it','en')`);
  - `created_at`, `last_sign_in_at`.
- `sessions`: `id` (UUID PK), `token_hash` (unique), `user_id` (FK to `users`, `ON DELETE CASCADE`, indexed), `created_at`, `last_used_at`.
- `sign_in_attempts`: as in D3.

Timestamps are `timestamptz`, set by the service with an injectable clock so the expiry tests need no sleeping. `display_name` and `email` are refreshed from the claims at each sign-in, and `display_name` falls back to `email` and then to `subject`.

There is one Alembic revision, autogenerated and then reviewed, and the models are imported in `models.py`. This is the first real table; the test-database guard it runs against was hardened by `dhe`, already in be `develop` (see Migration Plan).

### D6. Return paths and language at sign-in

`return_to` is kept only if it starts with a single `/`, does not start with `//` or `/\`, contains no control characters, and is at most 2048 characters. Anything else becomes `/`.

`language` (`it`/`en`, anything else ignored) is the language the fe is showing; it is sent to the provider as `ui_locales`. When `set_language=true` (a choice made on the welcome page), the callback overwrites `users.language`. Otherwise it only fills a `null` language. This gives the two rules of the `ui-language` "Welcome page choice is kept at sign-in" requirement.

### D7. Sign-out ends the provider session too

`POST /api/auth/logout` deletes the session (if there is one), clears `lsl_session`, and returns `200 {"redirect_to": ...}`. The address is the provider's `end_session_endpoint` with `client_id` and `post_logout_redirect_uri=<public_origin>/welcome`, or `/welcome` when the provider has none. It is not protected, so it is idempotent. The fe then sets `window.location` to `redirect_to`.

No `id_token_hint` is sent, because no token is kept (D2). RP-Initiated Logout allows `client_id` in its place, and Zitadel accepts it.

*Alternative:* ending only the app session. On a shared phone the next "Sign in" would then silently reuse the previous person's provider session.

### D8. Origin check for state-changing requests

A small pure-ASGI middleware, mounted before the router, answers `403` Problem Details to `POST`/`PUT`/`PATCH`/`DELETE` on `/api` when `Origin` is present and differs from `public_origin`. A missing `Origin` (non-browser clients, tests) passes.

Together with `SameSite=Lax` this closes cross-site request forgery without CSRF tokens, because the fe only ever calls the same origin (ADR-0003).

### D9. Settings

New settings:
- `oidc_issuer` (default `http://localhost:9400`, the mock of D10), `oidc_client_id`, `oidc_client_secret`;
- `public_origin` (default `http://localhost:5173`), from which the redirect URI `<public_origin>/api/auth/callback` is derived;
- `session_cookie_secure` (default `true`).

`.env.example` documents them, with the mock values for local development. The Vite proxy already forwards `/api/auth/*` unchanged, and cookies are not scoped to a port, so the cookies the be sets reach the browser on `localhost:5173`.

### D10. Mock provider: `oidc-provider-mock`

`oidc-provider-mock` is a dev dependency of the be. It is a real OIDC server with discovery, JWKS, PKCE and end-session, and its authorization page lets you type a subject and claims.

- **Tests:** a session-scoped fixture starts it in a thread on a free port, points `oidc_issuer` at it, and drives the authorization step with httpx (posting the subject and claims). The tests therefore cover discovery, the code exchange and ID-token validation for real.
- **Local development:** `uv run oidc-provider-mock --port 9400`, documented in the be `CLAUDE.md`.

Unit tests of `return_to` normalisation, the session expiry rule and the claim mapping do not need it.

*Alternatives:* a Zitadel Cloud dev project (needs internet and an account for every test run); `mock-oauth2-server` in Docker (one more container in the orchestrator's compose).

### D11. fe: one `useMe`, one `401` handler, one guard

`features/account/`:
- `api.ts`: `getMe`, `setLanguage`, `logout`;
- `hooks/useMe.ts`: query key `["me"]`. A `401` resolves to `null`, not to an error, so the hook returns `Me | null`;
- `components/AccountMenu.tsx`.

`app/`:
- `RequireUser`: a layout route; while `me` is loading it shows the frame, when `me` is `null` it renders `<Navigate to="/welcome?next=<current path>" replace />`, and otherwise it renders `<Outlet context={me} />`, from which the pages under it (the home) read the user, because a feature cannot import another feature;
- `RedirectSignedIn`: the layout route around `/welcome` that sends a signed-in user to `next` (or `/`), for the same reason;
- the query client gets a `QueryCache`/`MutationCache` `onError` that, for `ApiError.status === 401`, sets `["me"]` to `null`. A session that expires mid-use therefore lands on the welcome page through the same guard.

`features/welcome/`:
- `/welcome` is public. Under `RedirectSignedIn` it is left for `next` (or `/`) when `me` is set. It shows the `signin=failed` message, and its "Sign in / Sign up" is a plain link to `/api/auth/login?return_to=<next>&language=<shown>[&set_language=true]`, a full-page navigation.

`features/home/`:
- `/`, under `RequireUser`: the greeting (the user comes from `RequireUser`'s outlet context) and the empty state.

`health`'s route moves to `/status` and stays outside the guard, and so does `NotFound`.

*Alternative:* sending every `401` straight to `/api/auth/login`, as ADR-0006 words it. A first-time visitor would then land on the provider's domain with no idea why (grill decision).

### D12. i18n: i18next with bundled JSON

`i18next` and `react-i18next`. `src/locales/it.json` and `src/locales/en.json` are imported statically, with no loading at run time, and typed through a `i18next.d.ts` declaration, so an unknown key fails `tsc`.

`shared/i18n/` holds:
- `resolveLanguage({ saved, choice, browser })`: the order is the user's saved language, then the welcome choice, then `navigator.languages`, where a first entry starting with `it` gives `it` and anything else gives `en`;
- `useLanguageSwitch()`: switches i18next and sets `<html lang>`;
- `LanguageSelector`, and the helpers that read, save and clear the welcome choice.

`features/account/hooks/useLanguage()` builds on `useLanguageSwitch()`: it applies the saved language when `me` loads, and when signed in a change calls `PATCH /api/me`, updating `["me"]`. It lives in the feature because only `features/<x>/api.ts` calls the HTTP client and `shared/` cannot import a feature.

A welcome-page choice is kept in `localStorage` key `lsl.languageChoice`, and cleared once the signed-in `me` has a language.

Every existing string, health included, moves to the files. A unit test fails when the two files' key sets differ. `eslint-plugin-i18next` (`no-literal-string`, JSX text only) stops new hard-coded strings.

*Alternative:* a hand-written context and dictionary (no plurals or interpolation; we would reinvent them for "3 cooks").

### D13. Theme: CSS custom properties, light and dark

`src/app/theme.css` defines the ember palette as raw tokens: charcoal shades, flame orange, ember red and cream. On top of them it defines semantic tokens: `--color-bg`, `--color-surface`, `--color-text`, `--color-muted`, `--color-accent`, `--color-accent-contrast`, `--color-border`, `--color-focus`.

It also sets `color-scheme: light dark`, with the dark values under `@media (prefers-color-scheme: dark)`. Components style themselves with CSS Modules and the semantic tokens only. The butcher chart SVGs of `add-meat-catalog` will use `fill="var(--chart-...)"` tokens added there, which is the drawing spec's hook (grill Q35).

The manifest's `theme_color`/`background_color` cannot read CSS variables, so they repeat two hex values, with a comment that points to `theme.css`.

*Alternative:* Tailwind (a new toolchain and class vocabulary for a handful of components).

### D14. Frame and phone layout

`RootLayout` becomes the frame:
- a header with the back arrow (hidden on `/` and `/welcome`): `navigate(-1)` when `location.key !== "default"`, otherwise `navigate("/")`;
- the heading "Low & Slow Cooking Lab";
- the `AccountMenu` when `me` is set: a button that opens a popover with the name, the language selector and "Sign out";
- then the `<Outlet/>`.

The content column is `max-width: 30rem; margin-inline: auto`. Touch targets are at least `44px`.

### D15. PWA with `vite-plugin-pwa`

`vite-plugin-pwa` in `generateSW` mode with `registerType: "autoUpdate"`:
- it precaches the built shell (`index.html`, JS, CSS, icons);
- `navigateFallback: "/index.html"` with `navigateFallbackDenylist: [/^\/api\//]`, and no runtime caching rule for `/api`, so every API call is network-only;
- the manifest as in the `installable-app` spec.

The icons are generated from one hand-drawn `public/icon.svg` (a flat flame) with `@vite-pwa/assets-generator` (192, 512 and maskable 512, plus `apple-touch-icon`), and the PNGs are committed.

The offline page is a component, not a file. Because the shell is precached, the SPA starts without a network. `app/OfflineGate` shows the offline page when `navigator.onLine` is false (it listens to `online`/`offline`), or when `useMe` fails with a network error. Its "Retry" re-runs the query.

## Contract: fe -> be

The fe implements against exactly this; the be guarantees it. Everything not listed is unchanged from the add-persistence-foundation contract (Problem Details, `X-Request-ID`, no `502`/`503`/`504` from the be).

**Cookies (set by the be; the fe never reads them)**
- `lsl_session`: opaque token; `HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=2592000`.
- `lsl_signin`: sign-in attempt id; `HttpOnly; Secure; SameSite=Lax; Path=/api/auth; Max-Age=600`; cleared by the callback.

**Public endpoints**
- `GET /api/health`: unchanged.
- `GET /api/auth/login?return_to=<path>&language=<it|en>&set_language=<true|false>`: all parameters optional. `302` to the provider. A bad `return_to` becomes `/`, and a bad `language` is ignored. Opened by browser navigation, never by `fetch`.
- `GET /api/auth/callback?code=…&state=…` (or `?error=…`): `302` to the attempt's `return_to` with `lsl_session` set. On any failure it answers `302` to `/welcome?signin=failed` and sets no session.
- `POST /api/auth/logout`: no body. `200 {"redirect_to": "<absolute URL or /welcome>"}`, with `lsl_session` cleared. It answers `200` also without a session.

**Protected endpoints** (missing, unknown or expired session → `401`)
- `GET /api/me`: `200 {"display_name": string, "language": "it" | "en" | null}`.
- `PATCH /api/me`, body `{"language": "it" | "en"}`: `200`, same body as `GET`; `422` with `errors[].loc` `["body","language"]` for any other value.

**Errors added**
- `401`: Problem Details, `title` `Unauthorized`, `detail` `Sign-in required`. The fe treats it as "signed out" (D11).
- `403`: Problem Details, `title` `Forbidden`, for a state-changing request whose `Origin` is foreign (D8). The fe never triggers it.

**OpenAPI**
- `openapi.json` gains the operations above, with the schemas `Me`, `MeUpdate` and `LogoutResponse`. The `401` response is declared on the protected group, and the redirects are declared as `302` with no body. The fe regenerates `schema.d.ts`.

## Risks / Trade-offs

- [Safari did not accept `Secure` cookies over `http://localhost`] → Set `SESSION_COOKIE_SECURE=false` in a local `.env` only when testing on Safari; the default stays `true`.
- [Testing on a real phone over the LAN (`http://192.168.x.x`) loses `Secure` cookies and the service worker] → Out of scope; use a tunnel with HTTPS when needed. This goes in the be `CLAUDE.md`.
- [The mock provider behaves differently from Zitadel] → The flow uses only standard OIDC (discovery, PKCE, `client_secret_basic`, RP-Initiated Logout with `client_id`). A manual check against a Zitadel dev project happens before the first deployment (Open Questions).
- [`sign_in_attempts` grows with abandoned sign-ins] → Expired rows are purged at each `GET /api/auth/login`.
- [A stale service worker keeps an old build] → `autoUpdate` reloads on a new version. The production proxy must serve `sw.js` with `Cache-Control: no-cache`, which is added to solution-design §9.
- [JSDOM has no service worker and no `matchMedia` changes] → PWA behaviour is checked in the integration task (Chromium's installability check through CDP `Page.getInstallabilityErrors`, since Lighthouse 12 dropped its "installable" audit; offline in devtools). The theme is checked through the `prefers-color-scheme` emulation in a browser. Unit tests cover `OfflineGate` with stubbed `navigator.onLine`.

## Migration Plan

1. `dhe` is already in be `develop`, so the `change/add-user-accounts` be branch, created from `develop`, starts with the hardened guard.
2. Locally:
   - `docker compose up -d` (orchestrator);
   - `uv run alembic upgrade head` and `uv run oidc-provider-mock --port 9400` (be);
   - `scripts/dev.sh add-user-accounts`.
3. Orchestrator follow-up, an orchestrator commit that needs the user's confirmation and is not a code-repo task: make `scripts/dev.sh` start the mock provider next to the be.
4. Rollback: drop the change branches. `alembic downgrade -1` removes the three tables.

## Open Questions

- Align ADR-0006's sentence on `401` with D11 (the welcome page instead of a direct redirect to the backend login). This is wording only, and it does not change the specs.
- Check the Zitadel Cloud free plan and limits, and run a manual sign-in against a Zitadel dev project before the first deployment.
