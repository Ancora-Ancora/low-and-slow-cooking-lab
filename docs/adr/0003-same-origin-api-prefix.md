---
status: accepted
---

# Backend serves everything under /api; frontend calls it same-origin

Binds: `be`, `fe`.

The backend exposes every endpoint under the `/api` path prefix. The frontend only ever calls relative `/api/...` URLs. In development the Vite dev server proxies `/api` to the backend without rewriting the path; in production a reverse proxy will do the same. Because the browser sees one origin, the backend enables no CORS, and the paths are identical in fe code, be code, dev and production.

## Considered Options

- Vite proxy that strips `/api` (backend serves `/health`): works, but fe and be paths differ and the rewrite rule must be kept in mind.
- Direct calls to the backend URL with CORS enabled: needs a per-environment backend URL in the fe and CORS configuration in the be.
