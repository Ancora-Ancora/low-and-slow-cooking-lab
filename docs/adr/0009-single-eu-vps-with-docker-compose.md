---
status: accepted
---

# Production on one EU VPS with Docker Compose and Caddy

Binds: `be`, `fe`.

Production runs on one virtual server in the EU. Docker Compose starts three containers: Caddy, which terminates HTTPS with automatic certificates, serves the static `fe` build at `/` (falling back to `index.html`) and forwards `/api` to `be` without rewriting the path (ADR-0003); the `be` container (uvicorn); and PostgreSQL, with its data on a persistent volume. Migrations (`alembic upgrade head`) run as a one-off container before a new `be` starts serving. Database backups are encrypted dumps sent to object storage outside the server.

The first users are the operator and a few invited people; the setup is meant to grow into an app open to anyone. That path keeps the application unchanged: a larger server first, then PostgreSQL moved to a managed EU service, each a configuration change.

## Considered Options

- Managed platform (Fly.io, Render, Railway) with managed PostgreSQL: no server to run and database backups included, but two to five times the cost, limited EU regions, a single `/api` origin to bend to the platform's routing, and more lock-in.
- VPS for the app with a managed EU PostgreSQL (Neon, Supabase): backups handled for the data that matters most, but a second provider and network latency between `be` and the database, for a load that one server carries easily.

## Consequences

- Operating the server (OS updates, firewall, backups and their restore, uptime alerts) is the operator's job; it needs its own runbook.
- User data stays in the EU, as with the identity provider (ADR-0006).
