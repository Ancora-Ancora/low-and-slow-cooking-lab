# Tasks

## 1. be: users, sessions, sign-in

- [x] 1.1 [be] Add `Unauthorized` (401) and `Forbidden` (403) to `core/errors.py`, the origin-check ASGI middleware (design D8) wired in `create_app()`, and the new settings `oidc_issuer`, `oidc_client_id`, `oidc_client_secret`, `public_origin` and `session_cookie_secure` with the mock defaults in `.env.example` (design D9); document them in the Configuration section of `CLAUDE.md`; verify unit tests, using a test-only `POST` route, show `403` Problem Details for a foreign `Origin` and pass-through for the app's origin and for a missing `Origin`, and show the settings' defaults and environment overrides
  Covers: State-changing calls must come from the app's origin / Cross-site sign-out attempt
- [x] 1.2 [be] Add `accounts/models.py` with `User`, `Session` and `SignInAttempt` (design D3, D5), register it in `models.py`, and add one reviewed Alembic revision for `users`, `sessions` and `sign_in_attempts`. The test-database guard (hardened by `low-and-slow-cooking-lab-dhe`, already in be `develop`) stays as it is: do not modify it here. Verify the migration, downgrade/upgrade and drift tests pass with the orchestrator's postgres up
- [x] 1.3 [be] Add sessions to `accounts/service.py` (opaque token, SHA-256 hash, 30-day sliding expiry with at most one `last_used_at` write per hour, injectable clock; design D4), `core/auth.py` with `require_user`/`CurrentUser`, the public and protected router groups in `api.py` with a test that walks `app.routes` and fails on any unprotected route outside the allowlist (design D1), and `GET`/`PATCH /api/me` with the `Me` and `MeUpdate` schemas; re-export `openapi.json`; verify DB tests, which create users and sessions directly, pass for every scenario listed here
  Depends on: 1.1, 1.2
  Covers: Protected API calls need a session / No session
  Covers: Protected API calls need a session / Health stays public
  Covers: Sessions expire after 30 days without use / Session in use
  Covers: Sessions expire after 30 days without use / Session unused for 30 days
  Covers: Current user is readable / Read the current user
  Covers: User can set the interface language / Choose English
  Covers: User can set the interface language / Unsupported language
- [x] 1.4 [be] Add `authlib` and the dev dependency `oidc-provider-mock`. Add `accounts/oidc.py` (discovery and JWKS cache, PKCE S256, nonce, `ui_locales`, `client_secret_basic`, ID-token validation; design D2), and `GET /api/auth/login` and `GET /api/auth/callback`, which handle sign-in attempts, `return_to` normalisation, the language rules (`set_language` overwrites, otherwise it only fills `null`), the user upsert by issuer and subject with the display-name fallback, and the `lsl_session` cookie (design D3, D5, D6). Add the session-scoped mock-provider fixture (design D10). Re-export `openapi.json`, and document `uv run oidc-provider-mock --port 9400` and the LAN/Safari cookie caveats in `CLAUDE.md`. Verify:
  - unit tests of `return_to` normalisation and claim mapping pass;
  - DB tests that drive the full flow against the mock provider pass for every scenario listed here;
  - those tests also show that both language rules hold;
  - those tests assert that no response body, header or cookie carries an access, refresh or ID token.
  Depends on: 1.3
  Covers: Sign-in starts at the identity provider / Start sign-in
  Covers: Sign-in starts at the identity provider / Return path on another origin
  Covers: Successful sign-in opens a session / Sign-in completes
  Covers: Failed sign-in opens no session / Provider reports an error
  Covers: Failed sign-in opens no session / State does not match
  Covers: One user record per provider account / First sign-in
  Covers: One user record per provider account / Second sign-in
  Covers: The browser never receives provider tokens / Sign-in response
- [x] 1.5 [be] Add `POST /api/auth/logout` with the `LogoutResponse` schema: delete the session, clear the cookie, return the provider's end-session URL with `client_id` and `post_logout_redirect_uri`, or `/welcome` when the provider has none, and answer `200` also without a session (design D7). Re-export `openapi.json`, and bring the be `CLAUDE.md` layout section up to date with `accounts/` and `core/auth.py`. Verify:
  - a DB test against the mock provider shows that the old cookie value then gets `401` on `GET /api/me`;
  - the response points at the mock provider's end-session endpoint;
  - the OpenAPI snapshot test passes.
  Depends on: 1.4
  Covers: Signing out ends the session / Sign out

## 2. fe: frame, languages, sign-in pages, PWA

- [x] 2.1 [fe] Add `src/app/theme.css` with the ember raw and semantic tokens, light and dark (design D13), switch components to CSS Modules, and turn `RootLayout` into the frame: back arrow (hidden on `/` and `/welcome`, `navigate(-1)` or `/`), heading, and a centred column of at most 30rem with 44px touch targets (design D14). Verify memory-router tests show the back arrow returning to `/` when a page is opened directly and no back arrow on `/`, and `pnpm lint` and `pnpm build` pass
  Covers: Frame offers a way back / Back from a page opened directly
  Covers: Frame offers a way back / No back arrow on the home
- [x] 2.2 [fe] Add `i18next` and `react-i18next`, `src/locales/it.json` and `en.json` typed through `i18next.d.ts`, and `shared/i18n/` with `resolveLanguage` and a `LanguageSelector` component that switches the language without a reload and sets `<html lang>` (design D12). Move every existing string, health included, to the files. Add `eslint-plugin-i18next` for JSX text, and a test that fails when the two files' key sets differ. Verify tests show the interface in English and in Italian, `it-IT` giving Italian and `de-DE` giving English, the selector switching the shown texts, and `pnpm lint` failing on a new hard-coded JSX string
  Depends on: 2.1
  Covers: Interface is available in Italian and English / Interface in English
  Covers: Interface is available in Italian and English / Interface in Italian
  Covers: First language comes from the browser / Italian browser
  Covers: First language comes from the browser / Other browser language
  Covers: Language selector switches the interface / Switch language
- [x] 2.3 [fe] Regenerate `schema.d.ts` (`API_SCHEMA=../be/openapi.json pnpm gen:api`). Add:
  - `features/account/` with `api.ts` and `useMe` (a `401` resolves to `null`);
  - the query and mutation cache `onError` that sets `["me"]` to `null` on `401`;
  - `app/RequireUser`;
  - `features/welcome/`, at `/welcome`, with `next`, the `signin=failed` message, the redirect for signed-in users and the "Sign in / Sign up" link to `/api/auth/login` with `return_to`;
  - `features/home/`, at `/`, with the greeting and the empty state;
  - the move of the status page to `/status`, outside the guard (design D11).

  Update the routing section of `CLAUDE.md`. Verify memory-router tests with stubbed `fetch` pass for every scenario listed here and `pnpm gen:api:check` passes
  Depends on: 1.5, 2.2
  Covers: Root address shows the home to a signed-in user / Signed-in user opens the root address
  Covers: Signed-out visitors are sent to the welcome page / Signed-out visitor opens the root address
  Covers: Signed-out visitors are sent to the welcome page / Session expires while using the app
  Covers: Welcome page offers sign-in / Start sign-in from the welcome page
  Covers: Welcome page offers sign-in / Sign-in failed
  Covers: Welcome page offers sign-in / Signed-in user opens the welcome page
  Covers: Status page is public at its own address / Open the status page signed out
- [x] 2.4 [fe] Add `AccountMenu` in the frame for signed-in users (name, `LanguageSelector`, "Sign out": `POST /api/auth/logout`, then `window.location` set to `redirect_to`) and `features/account/hooks/useLanguage`, built on `shared/i18n`'s `useLanguageSwitch` (design D12):
  - the saved language wins;
  - a selector change while signed in calls `PATCH /api/me`;
  - a welcome-page choice is kept in `localStorage` (`lsl.languageChoice`) and sent as `language` with `set_language=true` on the sign-in link, then cleared once `me` has a language;
  - without a choice, the link carries the shown `language` only.

  Verify component and router tests pass for every scenario listed here, including the sign-in link's parameters with and without a welcome choice
  Depends on: 2.3
  Covers: Frame has an account menu / Sign out from the menu
  Covers: Frame has an account menu / No account menu when signed out
  Covers: A signed-in user's language follows them / Saved language on a new device
  Covers: A signed-in user's language follows them / Choice saved
  Covers: Welcome page choice is kept at sign-in / Choice before sign-in
  Covers: Welcome page choice is kept at sign-in / No choice, no saved language
- [x] 2.5 [fe] Add `vite-plugin-pwa` (`generateSW`, `autoUpdate`, `navigateFallback` with the `/api` denylist, no runtime caching for `/api`) with the manifest of the `installable-app` spec. Add `public/icon.svg` (a flat flame in the ember palette) and the PNG icons generated by `@vite-pwa/assets-generator`, and `app/OfflineGate` with the translated offline page and "Retry" (design D15). Document the PWA and icon commands in `CLAUDE.md`. Verify:
  - a test reading the built `dist/manifest.webmanifest` checks `display`, `start_url` and the 192, 512 and maskable icons;
  - a test of the generated workbox config shows that no route matches `/api`;
  - `OfflineGate` unit tests with a stubbed `navigator.onLine` show the offline page and its retry.
  Depends on: 2.1, 2.2
  Covers: App can be installed / Manifest is published
  Covers: Offline page replaces browser errors / Open the app offline
  Covers: No API data is kept offline / API call while offline

## 3. Integration

- [x] 3.1 [fe] With the orchestrator's postgres up, `uv run alembic upgrade head`, `uv run oidc-provider-mock --port 9400` and the be dev server running, and `pnpm dev`, verify in a browser:
  - signed out, `/` shows the welcome page;
  - signing in through the mock provider lands on the home with the greeting, and `lsl_session` is `HttpOnly`;
  - choosing English on the welcome page before signing in saves English (`GET /api/me`);
  - the account menu's language change survives a sign-out and sign-in from a browser profile with another language;
  - "Sign out" goes through the mock provider's end-session and back to `/welcome`;
  - `/status` works signed out;
  - devtools `prefers-color-scheme` emulation switches the theme live, and a 1280px window shows the centred column.

  Then with `pnpm build && pnpm preview` and the be behind it, verify that Chromium reports no installability errors (CDP `Page.getInstallabilityErrors`; Lighthouse 12 has no installable audit any more), that devtools "Offline" shows the offline page, and that `/api` calls fail instead of being served from the cache.
  Depends on: 1.5, 2.4, 2.5
  Covers: Successful sign-in opens a session / Sign-in completes
  Covers: Welcome page choice is kept at sign-in / Choice before sign-in
  Covers: Theme follows the system setting / System in dark mode
  Covers: Theme follows the system setting / Setting changes while the app is open
  Covers: Pages are laid out for the phone / Wide screen
  Covers: Offline page replaces browser errors / Open the app offline
  Covers: No API data is kept offline / API call while offline

## Workflow follow-up

- Orchestrator (needs the user's confirmation):
  - make `scripts/dev.sh` start `oidc-provider-mock` next to the be;
  - add the `sw.js` `Cache-Control: no-cache` constraint to `docs/solution-design.md` §9, and replace its "Authentication" open question with a pointer to ADR-0006;
  - align ADR-0006's sentence on `401` with design D11.
- Before the first deployment: check the Zitadel Cloud free plan and limits, register the confidential web client (EU region) and run a manual sign-in against it.
- `/mra-verify add-user-accounts`, then `/mra-archive add-user-accounts`.
