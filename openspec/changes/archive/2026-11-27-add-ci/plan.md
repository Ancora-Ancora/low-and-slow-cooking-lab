# add-ci Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A GitHub Actions `CI` workflow in be and fe that runs every documented check on pull requests to `develop`, on `develop` and on demand (fe also nightly), with its shape pinned by a test and the merge gate written in each repo's `CLAUDE.md`.

**Architecture:** One workflow file per repo, `.github/workflows/ci.yml`, one job `checks`. The be job runs against a `postgres:18.1` service container; the fe job checks out fe into `fe/` and the be's `develop` into `be/` with a read-only fine-grained token (`BE_READ_TOKEN`; the deploy key of Tasks 3 and 4 is superseded by Task 6), so the generated-file checks read `../be/openapi.json` and `../be/catalog.json`. A test in each repo's own suite loads the YAML and asserts its shape.

**Tech Stack:** GitHub Actions; be: uv, pytest, ruff, PyYAML; fe: pnpm 10, Node 22, Vitest, `yaml` package; `actionlint` through Docker.

**Spec:** `openspec/changes/add-ci/proposal.md`, `openspec/changes/add-ci/specs/continuous-integration/spec.md`, `openspec/changes/add-ci/design.md` (binding authority). Beads epic `low-and-slow-cooking-lab-mje.1`.

## Global Constraints

- Workflow name `CI`, file `.github/workflows/ci.yml`, one job `checks`, `runs-on: ubuntu-24.04`, `timeout-minutes: 15`, `permissions: contents: read`.
- Events: `pull_request` with `branches: [develop]`; `push` with `branches: [develop]` (no other branch); `workflow_dispatch`; fe only: `schedule` with `cron: "17 3 * * *"`.
- Concurrency: `group: ci-${{ github.event.pull_request.number || github.sha }}` (amended after the final review, bugs mje.1.7/mje.1.10), `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`.
- Actions at their current major tag: `actions/checkout@v7`, `actions/setup-node@v7`, `astral-sh/setup-uv@v10.4.0` (setup-uv has no floating major tag after v7; amended after the final review, bug mje.1.6), `pnpm/action-setup@v6`.
- uv pinned to `0.13.7` (the version in use).
- be Postgres service: image `postgres:18.1`, `POSTGRES_USER=low_and_slow`, `POSTGRES_PASSWORD=low_and_slow`, `POSTGRES_DB=low-and-slow-cooking-lab-test`, port `5432:5432`, health check `pg_isready`. Job env: `TEST_DATABASE_URL=postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-test`, `DATABASE_URL=postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-ci-unused`.
- be check commands, in order: `uv sync --locked`, `uv run ruff check`, `uv run ruff format --check`, `uv run pytest`.
- fe be checkout: `repository: Ancora-Ancora/low-and-slow-cooking-lab-be`, `ref: develop`, `path: be`, `token: ${{ secrets.BE_READ_TOKEN }}` (amended by `/mra-update`: was `ssh-key: ${{ secrets.BE_DEPLOY_KEY }}`, Task 6); fe checkout `path: fe`; both with `persist-credentials: false` (amended after the final review, bug mje.1.9); no `continue-on-error` anywhere.
- fe check commands in `fe/`, in order: `pnpm install --frozen-lockfile`, `pnpm format:check`, `pnpm lint`, `pnpm test`, `pnpm build`, `pnpm gen:api:check`, `pnpm gen:catalog:check`; the last two with `API_SCHEMA: ../be/openapi.json` and `CATALOG_JSON: ../be/catalog.json`.
- Every workflow file passes `docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint:latest -color` (run from the worktree root) with no output.
- Repo content in English. No push, no PR: the implementer commits on `change/add-ci` only.

## Review Focus

1. `pnpm/action-setup` looks for `package.json` at the workspace root, but fe is checked out into `fe/`: it must be given `package_json_file: fe/package.json`, or it fails with "no pnpm version". Pinned in Task 3's test.
2. Prettier's `format:check` covers YAML: the new fe `ci.yml` must be Prettier-formatted, or the fe CI fails on its own file. Task 3 runs `pnpm format:check`.
3. `setup-node`'s `cache: pnpm` needs pnpm on the PATH, so `pnpm/action-setup` must come before `actions/setup-node`. Pinned in Task 3's test (step order).
4. A test that pins "no other push branches" must fail when someone adds `branches: [develop, "change/**"]`, not only when `push` disappears. Both shape tests assert the exact list `["develop"]`.
5. `DATABASE_URL` equal to `TEST_DATABASE_URL` makes the suite refuse to run (`check_test_database`); the job must set two different URLs. Pinned in Task 1's test.

---

### Task 1: [low-and-slow-cooking-lab-mje.1.1] be CI workflow and its shape test

Worktree: `.worktrees/add-ci/be`. Commit message: `low-and-slow-cooking-lab-mje.1.1 add-ci: add CI workflow and pin its shape`.

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `tests/test_ci_workflow.py`
- Modify: `pyproject.toml` (`[dependency-groups] dev`: add `"pyyaml>=6.0.3"`), `uv.lock` (via `uv add --dev pyyaml`)

**Interfaces:**
- Produces: the be workflow (Task 2 documents it; Task 5 relies on the be keeping `openapi.json` and `catalog.json` at the repo root, unchanged).

- [ ] **Step 1: `uv add --dev "pyyaml>=6.0.3"`**; check `uv sync --locked` passes.
- [ ] **Step 2: Write `tests/test_ci_workflow.py`** (no DB fixtures). Load `.github/workflows/ci.yml` with `yaml.safe_load` (note: PyYAML parses the key `on` as `True`; read `wf[True]`). Tests, each with its assertions:
  - `test_triggers`: `set(on) == {"pull_request", "push", "workflow_dispatch"}`; `on["pull_request"]["branches"] == ["develop"]`; `on["push"] == {"branches": ["develop"]}`.
  - `test_concurrency_cancels_only_pull_requests`: `wf["concurrency"] == {"group": "ci-${{ github.event.pull_request.number || github.ref }}", "cancel-in-progress": "${{ github.event_name == 'pull_request' }}"}`.
  - `test_job_runner_limit_permissions`: `wf["permissions"] == {"contents": "read"}`; `list(wf["jobs"]) == ["checks"]`; job `runs-on == "ubuntu-24.04"`, `timeout-minutes == 15`; no step has `continue-on-error`.
  - `test_postgres_service`: service `postgres` image `postgres:18.1`, env as Global Constraints, ports `["5432:5432"]`, `options` contains `pg_isready`; job env `TEST_DATABASE_URL` as Global Constraints, `DATABASE_URL` present and `!= TEST_DATABASE_URL`.
  - `test_toolchain`: a step `uses: astral-sh/setup-uv@v10` with `with.version == "0.13.7"` and `with.enable-cache` true; first step `uses: actions/checkout@v7`.
  - `test_checks_in_order`: the `run` values, in order, equal `["uv sync --locked", "uv run ruff check", "uv run ruff format --check", "uv run pytest"]`.
- [ ] **Step 3: Run `uv run pytest tests/test_ci_workflow.py -q`**; expected FAIL (file missing).
- [ ] **Step 4: Write `.github/workflows/ci.yml`** per Global Constraints; step names: `Check out`, `Set up uv`, `Install`, `Lint`, `Format`, `Test`.
- [ ] **Step 5: Run** `uv run pytest tests/test_ci_workflow.py -q` → PASS; then `uv run ruff check && uv run ruff format --check && uv run pytest -q` → all green (dev Postgres up); then the actionlint command → no output.
- [ ] **Step 6: Commit** `pyproject.toml uv.lock .github/workflows/ci.yml tests/test_ci_workflow.py` with the message above.

### Task 2: [low-and-slow-cooking-lab-mje.1.2] be CLAUDE.md CI section and merge gate

Worktree: `.worktrees/add-ci/be`. Commit message: `low-and-slow-cooking-lab-mje.1.2 add-ci: document CI and the merge gate`.

**Files:**
- Modify: `CLAUDE.md` (new `## CI` section, after `## Commands`; add `tests/test_ci_workflow.py` to the Layout's tests notes if it lists test files)
- Modify: `tests/test_claude_md.py`

**Interfaces:**
- Consumes: Task 1's workflow (name `CI`, events, commands).

- [ ] **Step 1: Add tests to `tests/test_claude_md.py`**: a helper `_section(title)` returning the text from `## <title>` to the next `\n## `; `test_ci_section_names_the_merge_gate` asserts the `CI` section exists and contains `gh pr checks`, `--watch`, `.github/workflows/ci.yml`, and the words `merge` and `fe` (the be-first rule).
- [ ] **Step 2: Run** `uv run pytest tests/test_claude_md.py -q` → FAIL.
- [ ] **Step 3: Write `## CI`** in `CLAUDE.md`: the workflow file and its events (pull requests to `develop`, pushes to `develop`, manual; superseded PR runs cancelled; no runs on branches without a PR); the job (Postgres 18.1 service, 15-minute limit) and its four commands, which are the same as the local ones in `## Commands`; the merge gate verbatim in substance: "Merge a pull request only when `gh pr checks <n>` is green on its latest commit; wait with `gh pr checks <n> --watch`. GitHub does not enforce this (private repos on the Free plan have no required checks). For a change spanning be and fe, merge the be pull request first; the fe pull request's checks then run again against the merged be." And: "`tests/test_ci_workflow.py` pins the workflow's shape: update both together."
- [ ] **Step 4: Run** `uv run pytest tests/test_claude_md.py -q` → PASS; delete the section locally and rerun → FAIL; restore. `uv run ruff check && uv run ruff format --check`.
- [ ] **Step 5: Commit** `CLAUDE.md tests/test_claude_md.py`.

### Task 3: [low-and-slow-cooking-lab-mje.1.3] fe CI workflow and its shape test

> Superseded in part by Task 6: the be checkout's `ssh-key: ${{ secrets.BE_DEPLOY_KEY }}` below became `token: ${{ secrets.BE_READ_TOKEN }}`.

Worktree: `.worktrees/add-ci/fe`. Commit message: `low-and-slow-cooking-lab-mje.1.3 add-ci: add CI workflow and pin its shape`.

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `ci-workflow.test.ts` (root; first line `// @vitest-environment node`)
- Modify: `package.json`, `pnpm-lock.yaml` (`pnpm add -D yaml`), `tsconfig.node.json` (`include` adds `"ci-workflow.test.ts"`), `CLAUDE.md` (the Layout's "Root TS files" list adds `ci-workflow.test.ts`)

**Interfaces:**
- Consumes (contract fe -> be, design § Contract): be repo `Ancora-Ancora/low-and-slow-cooking-lab-be`, branch `develop`, root files `openapi.json` and `catalog.json`; secret `BE_DEPLOY_KEY`.
- Produces: the fe workflow (Task 4 documents it).

- [ ] **Step 1: `pnpm add -D yaml`**; add the test file to `tsconfig.node.json` and to the CLAUDE.md root-files list.
- [ ] **Step 2: Write `ci-workflow.test.ts`** with `parse` from `yaml` over `readFileSync(join(import.meta.dirname, ".github/workflows/ci.yml"), "utf8")` (the `yaml` package keeps `on` as a string key). Tests:
  - "runs on pull requests, develop, on demand and nightly": keys of `on` equal `["pull_request", "push", "workflow_dispatch", "schedule"]` (any order); `pull_request.branches` `["develop"]`; `push` equals `{ branches: ["develop"] }`; `schedule` equals `[{ cron: "17 3 * * *" }]`.
  - "cancels superseded pull request runs only": concurrency as Global Constraints.
  - "one job, fixed runner, time limit, read-only": as be Task 1; no step has `continue-on-error`.
  - "checks out fe and the be's develop side by side": a checkout step with `with.path === "fe"`; a checkout step with `with` equal to `{ repository: "Ancora-Ancora/low-and-slow-cooking-lab-be", ref: "develop", path: "be", "ssh-key": "${{ secrets.BE_DEPLOY_KEY }}" }`; both `uses: actions/checkout@v7`.
  - "sets up pnpm from package.json before node": the `pnpm/action-setup@v6` step has `with` equal to `{ package_json_file: "fe/package.json" }` (no `version`) and comes before the `actions/setup-node@v7` step, whose `with` equals `{ "node-version-file": "fe/.nvmrc", cache: "pnpm", "cache-dependency-path": "fe/pnpm-lock.yaml" }`.
  - "runs every check in fe, in order": the `run` steps all have `working-directory: fe` (or a job default `defaults.run.working-directory: fe`), and their `run` values equal the list in Global Constraints; the two gen steps carry `env` `{ API_SCHEMA: "../be/openapi.json" }` and `{ CATALOG_JSON: "../be/catalog.json" }`.
- [ ] **Step 3: Run** `pnpm test ci-workflow.test.ts` → FAIL.
- [ ] **Step 4: Write `.github/workflows/ci.yml`** per Global Constraints; then `pnpm exec prettier --write .github/workflows/ci.yml`.
- [ ] **Step 5: Run** `pnpm test ci-workflow.test.ts` → PASS; `pnpm format:check && pnpm lint && pnpm build && pnpm test` → green; the actionlint command → no output. Rehearse the gen steps locally the way CI lays them out: `API_SCHEMA=../be/openapi.json pnpm gen:api:check && CATALOG_JSON=../be/catalog.json pnpm gen:catalog:check` (the be worktree is the sibling `../be`) → exit 0.
- [ ] **Step 6: Commit** `.github/workflows/ci.yml ci-workflow.test.ts package.json pnpm-lock.yaml tsconfig.node.json CLAUDE.md`.

### Task 4: [low-and-slow-cooking-lab-mje.1.4] fe CLAUDE.md CI section, deploy key and merge gate

> Superseded in part by Task 6: the deploy key text and its three commands below became the fine-grained token `BE_READ_TOKEN`.

Worktree: `.worktrees/add-ci/fe`. Commit message: `low-and-slow-cooking-lab-mje.1.4 add-ci: document CI, the deploy key and the merge gate`.

**Files:**
- Modify: `CLAUDE.md` (new `## CI` section after `## Commands`)
- Modify: `claude-md.test.ts`

**Interfaces:**
- Consumes: Task 3's workflow.

- [ ] **Step 1: Add a `describe("CLAUDE.md CI")`** to `claude-md.test.ts` with a section helper like `layoutSection` generalised to a title; one test asserting the section contains `.github/workflows/ci.yml`, `BE_DEPLOY_KEY`, `gh repo deploy-key add`, `gh secret set BE_DEPLOY_KEY`, `gh pr checks`, `--watch` and `nightly`.
- [ ] **Step 2: Run** `pnpm test claude-md.test.ts` → FAIL.
- [ ] **Step 3: Write `## CI`**: workflow file, events (with the nightly run at 03:17 UTC on `develop` to catch the fe falling behind a be change), the job's checkout layout (`fe/` and `be/` side by side) and commands; the secret `BE_DEPLOY_KEY` with design § Migration Plan step 2's three commands (`ssh-keygen -t ed25519 -N "" -C "fe CI" -f <tmp>/be_deploy_key`; `gh repo deploy-key add <tmp>/be_deploy_key.pub -R Ancora-Ancora/low-and-slow-cooking-lab-be -t "fe CI"`, read-only by default; `gh secret set BE_DEPLOY_KEY -R Ancora-Ancora/low-and-slow-cooking-lab-fe < <tmp>/be_deploy_key`; then delete both files); a missing or revoked key fails the job at checkout; the merge gate (merge only on green `gh pr checks <n>`, wait with `--watch`; GitHub does not enforce it; for a change spanning be and fe, merge the be pull request first, then rerun this repo's pull request checks with `gh run rerun <run-id>` and wait for green); `ci-workflow.test.ts` pins the shape.
- [ ] **Step 4: Run** `pnpm test claude-md.test.ts` → PASS; remove the section locally → FAIL; restore. `pnpm format:check && pnpm lint`.
- [ ] **Step 5: Commit** `CLAUDE.md claude-md.test.ts`.

### Task 5: [low-and-slow-cooking-lab-mje.1.5] Integration: gen checks against the be's origin/develop

Worktree: `.worktrees/add-ci/fe`. Commit message: `low-and-slow-cooking-lab-mje.1.5 add-ci: script the gen checks against the be develop`.

**Files:**
- Create: `scripts/ci/gen-checks-against-be.sh` (POSIX `sh`, `set -eu`, executable)
- Modify: `CLAUDE.md` (`## CI`: one bullet naming the script and its variables); `package.json` only if adding a script entry `ci:gen-checks` (optional; if added, document it)

**Interfaces:**
- Consumes: Task 3's layout and env names (`API_SCHEMA`, `CATALOG_JSON`); the be's `origin/develop` root files.

- [ ] **Step 1: Write the script.** Header comment: purpose (rehearses the CI's generated-file checks against what the be has on `origin/develop`), variables `BE_REPO` (be clone, default `../low-and-slow-cooking-lab-be`, relative to the fe repo root) and `BE_REF` (default `origin/develop`). Behaviour: `cd` to the fe repo root (the script's `../..`); fail with `cannot read be repo at <path>` and exit `2` when `git -C "$BE_REPO" rev-parse` fails; `git -C "$BE_REPO" fetch -q origin develop` (skip fetch when `BE_REF` is not `origin/*`); `mktemp -d`, `trap` to remove it; `git -C "$BE_REPO" show "$BE_REF:openapi.json" > "$tmp/be/openapi.json"` and the same for `catalog.json`; run `API_SCHEMA="$tmp/be/openapi.json" pnpm -s gen:api:check` and `CATALOG_JSON="$tmp/be/catalog.json" pnpm -s gen:catalog:check`; exit with the first non-zero status, else `0`, printing `ok gen:api:check` / `ok gen:catalog:check` per check.
- [ ] **Step 2: Verify the three cases and record the output:**
  - `BE_REPO=../be BE_REF=HEAD sh scripts/ci/gen-checks-against-be.sh` → exit `0` (the change's own be branch); and with `BE_REPO=/home/pc/source/repos/low-and-slow-cooking-lab/low-and-slow-cooking-lab-be` and the default `BE_REF` (`origin/develop` of the main be clone; the default `BE_REPO` only resolves in the main fe clone, not in this worktree) → exit `0`.
  - Stale contract: a throwaway be branch is not needed: run `gen:api:check` with `API_SCHEMA` pointing at a copy of `openapi.json` with one extra path added under `paths` (e.g. via `node -e`) → exit `1` with `schema.d.ts is stale`. Then make the script fail the same way by pointing `BE_REPO` at a temporary `git init` repo whose single commit holds that modified `openapi.json` and the real `catalog.json`, `BE_REF=HEAD` → exit `1`.
  - `BE_REPO=/nonexistent sh scripts/ci/gen-checks-against-be.sh` → exit `2`, message `cannot read be repo at /nonexistent`.
- [ ] **Step 3: Document** in `## CI` of `CLAUDE.md`: the command, `BE_REPO`, `BE_REF`, exit codes. `pnpm test claude-md.test.ts && pnpm format:check`.
- [ ] **Step 4: Commit** `scripts/ci/gen-checks-against-be.sh CLAUDE.md` (and `package.json` if changed). The task's close reason names the command `sh scripts/ci/gen-checks-against-be.sh` (from the fe repo root).

### Task 6: [low-and-slow-cooking-lab-mje.1.15] fe CI reads the be with the fine-grained token BE_READ_TOKEN

Worktree: `.worktrees/add-ci/fe`. Commit message: `low-and-slow-cooking-lab-mje.1.15 add-ci: read the be with a fine-grained token`.

Why: the organisation `Ancora-Ancora` disables deploy keys (`gh repo deploy-key add` answers `422`), so design § fe job and § Contract: fe -> be now use a fine-grained personal access token. The spec is unchanged.

**Files:**
- Modify: `.github/workflows/ci.yml` (the be checkout step)
- Modify: `ci-workflow.test.ts` (test "checks out fe and the be's develop side by side")
- Modify: `CLAUDE.md` (`## CI` deploy-key bullet, Layout bullet of `claude-md.test.ts`)
- Modify: `claude-md.test.ts` (`describe("CLAUDE.md CI")`)

**Interfaces:**
- Consumes: Task 3's workflow and test, Task 4's `## CI` section; contract fe -> be (design § Contract): secret `BE_READ_TOKEN`, a fine-grained token, resource owner `Ancora-Ancora`, only `low-and-slow-cooking-lab-be`, Contents: read-only.

- [ ] **Step 1: Change the tests first.**
  - `ci-workflow.test.ts`, "checks out fe and the be's develop side by side": the be checkout's `with` equals `{ repository: "Ancora-Ancora/low-and-slow-cooking-lab-be", ref: "develop", path: "be", "persist-credentials": false, token: "${{ secrets.BE_READ_TOKEN }}" }`; add `expect(steps.filter((step) => step.with && "ssh-key" in step.with)).toEqual([])`.
  - `claude-md.test.ts`, the CI test (rename it "documents the workflow, the read token and the merge gate"): the required list replaces `BE_DEPLOY_KEY`, `gh repo deploy-key add`, `gh secret set BE_DEPLOY_KEY` with `BE_READ_TOKEN`, `https://github.com/settings/personal-access-tokens/new`, `Contents: Read-only`, `gh secret set BE_READ_TOKEN`; add a test "names no deploy key" asserting the section contains none of `BE_DEPLOY_KEY`, `ssh-keygen`, `deploy-key`.
- [ ] **Step 2: Run** `pnpm test ci-workflow.test.ts claude-md.test.ts` → FAIL (the old `ssh-key` input and the old secret name).
- [ ] **Step 3: Workflow.** In the be checkout step of `.github/workflows/ci.yml`, replace `ssh-key: ${{ secrets.BE_DEPLOY_KEY }}` with `token: ${{ secrets.BE_READ_TOKEN }}`; keep `persist-credentials: false`.
- [ ] **Step 4: `CLAUDE.md` § CI.** Replace the deploy-key bullet with a `Read token` bullet: the be repo is private, so the checkout of `be/` uses the secret `BE_READ_TOKEN`, a fine-grained personal access token (the organisation disables deploy keys); a missing, expired or revoked token, or one still pending an owner's approval, fails the job at that checkout; it is not kept on the runner after checkout (`persist-credentials: false`). To create or rotate it (design § Migration Plan step 2):
  - at `https://github.com/settings/personal-access-tokens/new`: name `fe CI`, resource owner `Ancora-Ancora`, the longest expiration the organisation allows, repository access *Only select repositories* → `low-and-slow-cooking-lab-be`, repository permissions *Contents: Read-only*;
  - if its page shows it pending, an owner approves it (organisation settings → Personal access tokens → Pending requests);
  - `gh secret set BE_READ_TOKEN -R Ancora-Ancora/low-and-slow-cooking-lab-fe`, pasting the token at the prompt; GitHub emails the token's owner before it expires.
  In the Layout bullet of `claude-md.test.ts`, "the deploy key" becomes "the read token".
- [ ] **Step 5: Run** `pnpm test ci-workflow.test.ts claude-md.test.ts` → PASS; `pnpm format:check && pnpm lint && pnpm test && pnpm build` → green; the actionlint command → no output; `grep -rn "BE_DEPLOY_KEY\|ssh-key\|deploy-key" .github CLAUDE.md *.test.ts` → only the two negative assertions.
- [ ] **Step 6: Commit** `.github/workflows/ci.yml ci-workflow.test.ts claude-md.test.ts CLAUDE.md`.
