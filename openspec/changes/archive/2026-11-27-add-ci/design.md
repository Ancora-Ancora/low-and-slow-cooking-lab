# Design

## Context

See proposal.md - Why. Facts that shape the approach:

- `be` and `fe` are private repos of a GitHub organisation on the Free plan: GitHub Actions has 2,000 minutes a month, and branch protection or rulesets (required checks) are not available (the API answers `403`).
- The be test suite needs PostgreSQL: `tests/conftest.py` fails (does not skip) when `TEST_DATABASE_URL` cannot be reached, then runs `alembic downgrade base` and `upgrade head`. The first migration runs `CREATE EXTENSION IF NOT EXISTS pg_trgm`. The settings' defaults are `low_and_slow:low_and_slow@localhost:5432`, database `low-and-slow-cooking-lab-test` for tests; `DATABASE_URL` must differ from it. Development uses `postgres:18.1` (orchestrator `docker-compose.yaml`, ADR-0004).
- The be suite already contains the OpenAPI snapshot test (`api-contract` spec) and the catalog export test, so running it covers both.
- The fe's `gen:api:check` and `gen:catalog:check` read the be's committed `openapi.json` and `catalog.json`, from `API_SCHEMA` / `CATALOG_JSON` (default `../low-and-slow-cooking-lab-be/...`); in a change worktree the convention is `../be/...`.
- Toolchain pins already in the repos: `.python-version` (3.13) and `uv.lock` in be; `.nvmrc` (22), `"packageManager": "pnpm@10.34.9"` and `pnpm-lock.yaml` in fe. Corepack's default pnpm does not run on Node 22 (`bd memories corepack-pnpm-version`).
- Neither repo has a `.github/` folder yet.

## Goals / Non-Goals

**Goals:**

- One workflow file per repo, `.github/workflows/ci.yml`, workflow name `CI`, readable at a glance, whose run is the same set of commands the repo's `CLAUDE.md` already documents for local use.
- The workflow's shape (events, concurrency, runner, time limits, commands) pinned by a test in the repo's own suite, so a later edit cannot drop a check silently.

**Non-Goals:**

- Running end-to-end Playwright checks, `alembic check`, Dependabot, building or publishing images (slice `add-release-images`).
- Required checks enforced by GitHub (needs a paid plan; see Risks).

## Decisions

### Events and concurrency (both repos)

```yaml
on:
  pull_request:
    branches: [develop]
  push:
    branches: [develop]
  workflow_dispatch:
  # fe only:
  schedule:
    - cron: "17 3 * * *"   # nightly on the default branch (develop)

concurrency:
  group: ci-${{ github.event.pull_request.number || github.sha }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

permissions:
  contents: read
```

`push` is limited to `develop`, so `change/*` and `hotfix/*` branches run only through their pull request. Pull request runs share one group per pull request, so a newer push cancels the older run. Every other run (push to `develop`, nightly, manual) gets its own group keyed on the commit, because GitHub keeps only one pending run per group and would otherwise cancel a queued `develop` run when a third one arrives; so every merge commit gets a full result. A scheduled workflow runs on the default branch, which is `develop` in both repos. The cron minute is off the hour, when GitHub's scheduler is least busy. Alternatives: running on every branch push (doubles the minutes during `/mra-build`); `repository_dispatch` from be to fe (needs a second secret with write access to fe Actions; the nightly run and the archive order cover the same cases).

### One job per repo, fixed runner, time limit

Each workflow has one job, `checks`, on `ubuntu-24.04`, with `timeout-minutes: 15`. One job keeps setup (checkout, toolchain, install) paid once; the steps run in order and each is a separate line in the log, so a failure still names the failing check. Alternative: one job per check (parallel, but repeats install and Postgres start-up, using several times the minutes).

Actions are pinned to their major tag where the action publishes one (`actions/checkout@v7`, `actions/setup-node@v7`, `pnpm/action-setup@v6`). `astral-sh/setup-uv` stopped publishing floating major tags after v7, so it is pinned to a full version (`astral-sh/setup-uv@v10.4.0`), moved by hand. Alternative: pin to commit SHAs (more supply-chain safety, but without Dependabot nobody would move them).

### be job

1. `actions/checkout`.
2. `astral-sh/setup-uv` with a pinned `version` (the uv in use when the task is built, `0.13.x`), `enable-cache: true` keyed on `uv.lock`; Python comes from `.python-version` through `uv`.
3. `uv sync --locked` (fails when `uv.lock` is out of date with `pyproject.toml`).
4. `uv run ruff check`, then `uv run ruff format --check`.
5. `uv run pytest`.

A service container `postgres:18.1` (same image as development) with `POSTGRES_USER=low_and_slow`, `POSTGRES_PASSWORD=low_and_slow`, `POSTGRES_DB=low-and-slow-cooking-lab-test`, port `5432:5432` and a `pg_isready` health check, so the job waits for it. The job sets `TEST_DATABASE_URL` to that database and `DATABASE_URL` to a different database name on the same server (never created: the suite only connects to the test database, and the settings refuse equal URLs). `pg_trgm` ships in the official image's contrib modules, and the migration creates it as the database owner. Alternative: install PostgreSQL on the runner (slower, version drifts from development).

### fe job

1. `actions/checkout` of fe into `fe/`.
2. `actions/checkout` of `Ancora-Ancora/low-and-slow-cooking-lab-be`, `ref: develop`, into `be/`, with `token: ${{ secrets.BE_READ_TOKEN }}` and `persist-credentials: false` (both checkouts), so neither the read token nor the job token stays readable by later steps, which run third-party actions and dependency code. The fe sits next to the be as in a change worktree, so the steps use the same `API_SCHEMA=../be/openapi.json` and `CATALOG_JSON=../be/catalog.json` the fe `CLAUDE.md` gives for worktrees. Checking out into `fe/` keeps `be/` outside the fe tree, so ESLint, Prettier and Vitest never see it.
3. `pnpm/action-setup` (reads `packageManager`, no `version` input), then `actions/setup-node` with `node-version-file: fe/.nvmrc`, `cache: pnpm`, `cache-dependency-path: fe/pnpm-lock.yaml`.
4. In `fe/`: `pnpm install --frozen-lockfile`, `pnpm format:check`, `pnpm lint`, `pnpm test`, `pnpm build`, `pnpm gen:api:check`, `pnpm gen:catalog:check`.

A missing, expired or revoked `BE_READ_TOKEN` fails the be checkout step (an empty `token` input is rejected, and the job's own token cannot read another private repo), so the job fails rather than skipping the generated-file checks (spec: "Backend unreadable"). A pull request opened from a fork gets no secrets; the repos are private and have no forks, so this is accepted. Alternatives: an SSH deploy key (chosen first in `/mra-grill add-ci`, but the organisation disables deploy keys and only an owner can enable them: `gh repo deploy-key add` answers `422`); a GitHub App (needs an owner to install it); a classic personal access token (its `repo` scope writes to every repo the user can reach); a copy of the be files committed in fe (drifts silently).

### Workflow shape is pinned by a test

Each repo adds a test that loads `.github/workflows/ci.yml` and asserts the events, the concurrency rule, the runner, `timeout-minutes`, and that every check command above appears in the steps (be: `tests/test_ci_workflow.py`, with `pyyaml` as a dev dependency, today only a transitive one; fe: `ci-workflow.test.ts` at the root, Node environment, with `yaml` as a dev dependency and the file added to `tsconfig.node.json`). These tests prove the spec's event, cancellation, time-limit and check-list scenarios without a GitHub run; the actual run on the change's own pull requests in `/mra-archive` proves the rest. The workflow files are also linted with `actionlint` (run through Docker, `rhysd/actionlint`, no install), as a build-time check, not a CI step.

### Merge gate by convention

The rule goes into a new `## CI` section of each repo's `CLAUDE.md`: "Merge a pull request only when `gh pr checks <n>` is green on its latest commit; wait with `gh pr checks <n> --watch`. For a change spanning both repos, merge the be pull request first, then rerun the fe pull request's checks (`gh run rerun <run-id>` or a new push) and wait for green before merging it." It also names the workflow, its trigger events and the `BE_READ_TOKEN` secret, and how to run the same checks locally. The repo `CLAUDE.md` is where any session integrating that repo looks up its conventions, so `/mra-archive` and `/mra-hotfix` apply it without a change to the mra-flow skills.

## Contract: fe -> be

Not an HTTP interface: the fe CI reads two committed files of the be repo.

- **Access:** a fine-grained personal access token of the user, resource owner `Ancora-Ancora`, repository access only `low-and-slow-cooking-lab-be`, repository permission Contents: read-only (Metadata: read-only comes with it), named `fe CI`; it is the fe Actions secret `BE_READ_TOKEN`. No other secret is shared between the repos.
- **Ref:** the be's `develop` branch at the time of the fe run. The fe never pins a be commit.
- **Files** (paths at the be repo root; their formats are unchanged by this change):
  - `openapi.json`: the be's OpenAPI document (`api-contract` spec), input of `pnpm gen:api:check` through `API_SCHEMA`;
  - `catalog.json`: the be's catalog export, input of `pnpm gen:catalog:check` through `CATALOG_JSON`.
- **Order:** the be keeps both files current on `develop` (its own CI fails otherwise); a be change that alters either merges before the fe change that consumes it.
- **Failure:** an unreadable repo (missing, expired or revoked token) or a missing file fails the fe CI; the gen scripts exit `2` with `cannot read ...` in that case.

## Risks / Trade-offs

- [GitHub does not block a merge with red checks] → the convention in both `CLAUDE.md`, applied by `/mra-archive` and `/mra-hotfix`; moving to GitHub Team later turns it into a ruleset without changing the workflows.
- [Actions minutes run out (2,000 a month)] → one job per repo, caches, cancellation of superseded runs, no runs on branch pushes, 15-minute cap. The be job with Postgres and the fe job with the PWA build are expected to take a few minutes each.
- [The token expires or is revoked] → the fe CI fails loudly at the be checkout; GitHub emails its owner before it expires; rotating it is a new token and one `gh secret set`, kept in the fe `CLAUDE.md`.
- [The organisation requires an owner's approval of fine-grained tokens] → the token stays pending and the be checkout fails until an owner approves it in the organisation settings; its page shows this before the first run.
- [The token is tied to one person] → if that person leaves the organisation, the fe CI fails at checkout until another member creates a new token; moving to a deploy key once an owner enables them changes only the checkout input and the secret.
- [An fe pull request opened before its be counterpart merges shows a red `gen:api:check`] → expected; the archive order reruns it after the be merge.
- [The be suite starts `oidc-provider-mock` in a thread and the PWA test runs a real `vite build`] → both already pass locally without network access beyond package install; if either is slow on the runner, the time limit reports it.

## Migration Plan

1. Build: workflows, tests and `CLAUDE.md` on `change/add-ci` in both worktrees.
2. Before `/mra-archive`, the user creates the token and the secret (steps prepared in the fe `CLAUDE.md`):
   - at `https://github.com/settings/personal-access-tokens/new`: name `fe CI`, resource owner `Ancora-Ancora`, the longest expiration the organisation allows, repository access *Only select repositories* → `low-and-slow-cooking-lab-be`, repository permissions *Contents: Read-only*;
   - if the token's page shows it pending, an owner approves it (organisation settings → Personal access tokens → Pending requests);
   - `gh secret set BE_READ_TOKEN -R Ancora-Ancora/low-and-slow-cooking-lab-fe`, pasting the token at the prompt; the token is kept nowhere else.
3. `/mra-archive`: the be pull request runs the be CI for the first time; merge on green. The fe pull request runs the fe CI against the merged be; merge on green.
4. Rollback: delete `.github/workflows/ci.yml`; nothing else depends on it.

## Open Questions

- Exact major versions of the actions and the uv pin: taken at build time from the actions' current releases.
