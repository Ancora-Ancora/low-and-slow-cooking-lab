# Proposal

## Why

Today every check (tests, lint, format, the contract checks of the `api-contract` spec) runs only on the developer's machine, so nothing proves that a branch merged into `develop` is green. The `go-live` roadmap (`docs/roadmap/go-live.md`, slice 1) needs that proof before anything is released: the release images of slice 2 are built from tags on `develop` (per ADR-0009), and must start from a tree that passed every check. The be and fe repos are private and the GitHub organisation is on the Free plan, so GitHub cannot refuse a merge with failing checks; the gate is a workflow convention instead.

## What Changes

- **be CI workflow** on every pull request to `develop`, every push to `develop` and on demand: install from the lockfile, lint, format check, and the full test suite against a PostgreSQL 18 service (the same major version as development, ADR-0004), so the DB tests, the OpenAPI snapshot and the catalog export checks run.
- **fe CI workflow** on the same events plus a nightly run on `develop`: install from the lockfile, format check, lint, tests, production build, and the two generated-file checks (`gen:api:check`, `gen:catalog:check`) against the be's `develop`, checked out with a read-only fine-grained personal access token.
- A newer push to the same pull request cancels its running workflow; branches without a pull request do not run CI.
- Toolchain versions come from the files the repos already have (`.python-version`, `.nvmrc`, `packageManager`), with dependency caches; jobs run on a fixed runner image with a time limit.
- **Merge gate by convention:** before the user is handed a merge command, `/mra-archive` and `/mra-hotfix` wait for the pull request's checks to pass; the be PR merges first, then the fe PR's checks run (again) against the merged be. Written in the be and fe `CLAUDE.md`.
- Out of scope: the end-to-end Playwright checks, `alembic check`, Dependabot, building or publishing images (slice 2).

## Capabilities

### New Capabilities

- `continuous-integration`: which checks run automatically on the code repos, on which events, against which version of the other repo, and how a failing check stops a merge.

### Modified Capabilities

None.

## Impact

- **Code repos:** `be` (new `.github/workflows/ci.yml`, `CLAUDE.md`) and `fe` (new `.github/workflows/ci.yml`, `CLAUDE.md`). `fe` depends on `be`: the fe workflow reads the be's committed `openapi.json` and `catalog.json`.
- **GitHub settings (manual, by the user):** a fine-grained personal access token with read-only access to the be repo's contents, as the fe secret `BE_READ_TOKEN` (the organisation disables deploy keys, and only an owner can enable them).
- **Cost:** GitHub Actions minutes of the Free plan (2,000 per month for private repos).
- **No application behaviour changes;** no API change.
