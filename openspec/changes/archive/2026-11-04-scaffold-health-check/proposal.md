# Proposal

## Why

Both code repos are empty: there is no backend to call, no frontend to load, and no build, test or lint commands for agents to run. This change lays down the agreed stacks (per ADR-0001 and ADR-0002) and proves the FE↔BE wiring of ADR-0003 end to end with the smallest possible feature: a health check the frontend can display. It is also the pilot change for the mra-flow workflow.

## What Changes

- New backend project in `be`: an HTTP API that answers `GET /api/health`, with test, lint and format tooling and a `CLAUDE.md` listing its commands.
- New frontend project in `fe`: a page that calls the health endpoint and shows whether the backend is up, with test, lint and format tooling, a dev proxy for `/api`, and a `CLAUDE.md` listing its commands.
- Out of scope, left for later changes: CI, Docker/devcontainer, deployment, types generated from the OpenAPI schema, any database.

## Capabilities

### New Capabilities

- `service-health`: reporting whether the backend is alive, through the API and on a frontend status page.

### Modified Capabilities

None.

## Impact

- Code repos: both, `be` (low-and-slow-cooking-lab-be) and `fe` (low-and-slow-cooking-lab-fe).
- API: introduces `GET /api/health` and the `/api` prefix all future endpoints share.
- Dependencies: Python 3.13 toolchain for `be`, Node 22 toolchain for `fe` (see design.md).
