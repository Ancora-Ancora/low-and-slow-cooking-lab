---
status: accepted
---

# User accounts through a managed OpenID Connect identity provider

Binds: `be`, `fe`.

The app has many users, and every cook belongs to exactly one user and is private by default (a shared area where users publish cooks is planned for later). People sign in with email and password or with a social account (Google, Apple, Microsoft, Facebook, ...). We do not build that ourselves: a managed identity provider handles sign-up, passwords, email verification, password recovery, the social providers and the linking of several of them to one account.

The backend is the only OpenID Connect client. It runs the authorization code flow with the provider, keeps its own user record keyed by the provider's issuer and subject, and opens a session for the browser with an `HttpOnly`, `Secure`, `SameSite` cookie on the app's own origin (ADR-0003). The frontend never sees a token: it sends the cookie with its same-origin `/api` calls and redirects to the backend's login endpoint when a call answers 401. The backend speaks plain OIDC only, so the provider can be replaced, or moved to a self-hosted one, without changing the data model.

The initial provider is Zitadel Cloud, in its EU region: it covers every sign-in method above, keeps user data in the EU, and is open source, so moving to a self-hosted Zitadel is the planned way out rather than a migration to another product.

## Considered Options

- Accounts written in the backend (`fastapi-users`, `authlib`): full control, but password storage, recovery, email delivery and each social provider become our security-critical code.
- Self-hosted identity provider (Keycloak, Zitadel, Authentik): no third party holding the accounts, but one more service to run, upgrade and back up.
- Tokens held by the SPA (OIDC in the browser): no backend session, but tokens exposed to page scripts and refresh logic in the frontend.
- Single user without login: simplest, but rules out the planned shared area.
