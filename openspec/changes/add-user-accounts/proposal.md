# Proposal

## Why

The app has many users, and every **cook** will belong to exactly one of them (ADR-0006), so people have to sign in before any cook can be stored. This change is the first of three (`add-user-accounts`, then `add-meat-catalog`, then `add-cooks`). It gives the app its users, and the frame every later page lives in: two interface languages, the phone layout, the theme and the installable app. Per ADR-0006 a managed OpenID Connect provider (Zitadel Cloud, EU region) handles the accounts, the backend is the only OIDC client, and the browser holds only an `HttpOnly` session cookie on the app's own origin (ADR-0003).

## What Changes

- **Sign-in through the provider.** The backend runs the OIDC authorization code flow (with PKCE) against the configured provider. On the first sign-in it creates its own user record, keyed by the provider's issuer and subject, and then opens a server-side session held in an `HttpOnly`, `Secure`, `SameSite=Lax` cookie. Email and password and the social accounts are all offered by the provider's hosted page.
- **Session lifetime and sign-out.** A session expires after 30 days without use. "Sign out" ends it in the backend and at the provider.
- **Current user API.** The backend exposes the signed-in user (name and interface language), lets the user change the language, and answers `401` Problem Details to every protected `/api` call without a valid session. Health and the sign-in endpoints stay public.
- **Welcome page.** A person who is not signed in sees a welcome page with "Sign in / Sign up". After signing in they land on the page they asked for, or on the home.
- **Home page.** The home is the app's only main page. Until `add-cooks` it shows an empty state that greets the user.
- **App frame.** The frame now has the app name, a back arrow on every page except the home, and an account menu with the language selector and "Sign out". Account deletion stays manual.
- **Status page moved.** The backend status page moves from `/` to `/status` and stays public.
- **Interface languages.** The interface is in Italian and English, with every interface string in translation files. The first language comes from the browser: Italian if the browser prefers Italian, English otherwise. A language chosen with the selector is saved on the user, and a choice made on the welcome page is saved at sign-in.
- **Phone layout and theme.** The layout is phone-first, and wider screens show the phone column centred. A light and a dark theme follow the system setting, both built from an ember palette of shared design tokens that later drawings will use too.
- **Installable app (PWA).** The app has a web app manifest and icons and opens standalone. When the network is gone it shows an offline page; it keeps no offline data.
- **Local development without an account.** The backend gains a mock OIDC provider for tests and local development, so neither needs a Zitadel account or the internet.

## Capabilities

### New Capabilities

- `user-accounts`: signing in through the OIDC provider, the backend's user record, sessions and their expiry, signing out, the current-user API with its language preference, and `401` on protected API calls.
- `ui-language`: the interface languages, how the first one is chosen, the selector, and keeping the choice across devices and across sign-in.
- `installable-app`: the web app manifest, icons, standalone display and the offline page.

### Modified Capabilities

- `app-shell`: the root address shows the home to a signed-in user and the welcome page to anyone else. The status page moves to `/status`. The frame gains the back arrow and the account menu. Pages are laid out for the phone and follow the system's light or dark theme.

## Impact

- **Repos:** `be` and `fe` (`fe` depends on `be`). The fe↔be contract gains the auth endpoints, the current-user endpoints and the `401` behaviour, all described in the committed OpenAPI document (ADR-0005).
- **be:** a new `accounts` feature package, `users` and `sessions` tables with their migration, new settings (provider issuer, client id and secret, public origin, cookie options), and dependencies on `authlib`, with `oidc-provider-mock` as a dev dependency.
- **fe:** an auth guard on the router, new `welcome`, `home` and `account` features, i18n (`i18next`, `react-i18next`), the theme tokens, and `vite-plugin-pwa`. Every existing interface string moves to the translation files.
- **Prerequisite (met):** beads issue `low-and-slow-cooking-lab-dhe` (how the test-database guard recognises the test database) is merged into be `develop` (PR #4, `4493679`): the guard now compares the parsed host, port and database name. This change does not touch the guard.
- **Operations:** a production deployment needs a Zitadel Cloud project (EU), whose free plan and limits must be checked before the account is registered, and the app registered as a confidential web client with the callback URL. No deployment happens in this change.
- **Out of scope:**
  - account deletion and data export (manual for now);
  - the shared area;
  - tablet and desktop layouts;
  - offline data and a theme switch inside the app;
  - the "+" button and keeping the screen awake, which arrive with `add-cooks`.
