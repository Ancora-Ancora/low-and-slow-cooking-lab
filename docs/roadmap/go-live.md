---
initiative: go-live
title: Low & Slow Cooking Lab
status: active
epic: low-and-slow-cooking-lab-349
created: 2026-11-26
---

# Low & Slow Cooking Lab

## Destination

A signed-in user browses the meat catalog and keeps their cooks, on a React/Vite fe and a FastAPI/PostgreSQL be joined by a typed OpenAPI contract (slices 1–7, done). Then the app runs on a public domain over HTTPS with real sign-in through Zitadel, used by the operator and a few invited people as an installed PWA, with nightly backups, uptime alerts and error tracking; a new version goes live with one command (slices 8–15). Before going live (slices 16–22), every cut keeps its cooks and each cook its cooking sessions; each animal has one butcher chart whose cuts nest on levels and sectionings; a cut has many names that search and the cut cloud all match; and the app has a desktop layout as well as the phone one. Nothing chosen here blocks opening the app to anyone later.

## Scope

- In: the be and fe scaffold with a health check; persistence, errors and the typed contract; the status page's health timeout; user accounts and the app frame (languages, theme, installable app); the meat catalog with custom animals and cuts; cooks, display units and wake lock; hardening of the cooks API edges and frontend flows; CI on every pull request; versioned container images; one EU server running the stack; a release script with rollback; nightly encrypted backups with a tested restore; an external uptime monitor; error tracking in be and fe; a basic privacy policy page; the running version shown in the app; session hygiene in the be (`cmp`); the installed-PWA wake lock check on Android (`10q`); cooks with cooking sessions (cut → cook → session, identity by cut, method and the three parameters; "Cooked again" with editable parameters; compact numeric fields); one nested butcher chart per animal (US/IT merged, sectionings, zoom, tooltip, a new look for cuts not highlighted, missing areas, custom cuts placed by pointing, a generated chart for a custom animal); several names per cut; a cut cloud weighted by cooking sessions with type-ahead search; "Browse cuts" in the hamburger menu; a responsive desktop layout.
- Out (opening the app to anyone, later): open sign-up, terms of use, abuse limits (fine-grained rate limiting, CAPTCHA), self-service account deletion and data export, scaling beyond one server, a separate staging environment, point-in-time recovery, zero-downtime releases, automatic deploy on tag, the error id shown to the user.
- Out (after go-live): comparing a cut's cooks in a table or chart; photos and structured fields (rub, timeline) on a cooking session; well-known sub-cuts of lamb and chicken (catalog content for a later release).
- Out (unrelated): `k4u` (wake lock tap lost during a silent retry) stays a triage issue for `/mra-hotfix`.

## Actors and constraints

- Actors: the **user** (the only role in the app, signing in through the OpenID Connect provider: a mock locally, Zitadel in production), who owns their cooks and their custom animals and cuts; the **operator** (outside the app: releases, alerts, backups and restore, invites created by hand in the Zitadel console). No admin role in the app.
- Constraints: fe calls the be same-origin under `/api` (ADR-0003), no CORS; the contract is the be's OpenAPI document, errors are Problem Details; PostgreSQL with Alembic migrations, `alembic upgrade head` before a new be serves; configuration from environment variables; JSON logs on stdout.
- Production (`docs/solution-design.md` section 9): Caddy serves the fe at `/` and forwards `/api` without rewriting; PostgreSQL on persistent, backed-up storage; secrets only in a `.env` on the server (mode `600`), with a copy in the operator's password manager; the `infra` repo commits a `.env.example` naming every variable.
- Error events carry no personal data (`send_default_pii=False`, no emails, cookies or cook notes).
- Recovery targets: at most one day of data lost (nightly dump; retention 7 daily, 4 weekly, 3 monthly); restore on a fresh server in under an hour, tested once; uptime checked every 5 minutes on `/api/health` with an email alert; a release may interrupt service for a few seconds.
- Existing local data is migrated, not reset: each cook becomes a cook with one cooking session, cooks equal in all five identity fields merge, and the two charts of an animal merge into one through a correspondence table (ADR-0010).
- Every slice from 16 on gets a `/mra-prototype` in its `/mra-grill`, tried live with the user at phone and desktop widths, before `/mra-propose`.
- No deadline.

## Decisions

- ADR-0001 Python + FastAPI for the backend
- ADR-0002 React + Vite single-page app for the frontend
- ADR-0003 Backend serves everything under /api; frontend calls it same-origin
- ADR-0004 PostgreSQL with synchronous SQLAlchemy 2.0 and Alembic migrations
- ADR-0005 Typed FE↔BE contract from OpenAPI, errors as Problem Details
- ADR-0006 User accounts through a managed OpenID Connect identity provider
- ADR-0007 Meat catalog: data in the backend, drawings in the frontend
- ADR-0008 Custom animals and cuts share the catalog tables, owned by one user
- ADR-0009 Production on one EU VPS with Docker Compose and Caddy: one server, Caddy + be + PostgreSQL containers, encrypted dumps to external object storage.
- ADR-0010 One nested butcher chart per animal, areas computed in the frontend: one chart per animal, cuts on levels and sectionings, structure in the be, areas computed in the fe; supersedes in part ADR-0007 and ADR-0008.
- Glossary (2026-11-30): **Cook** identified by cut, cooking method, cooking temperature, core temperature and cooking time; **Cooking session**; **Level**, **Sub-cut**, **Sectioning**, **Cut name**; **Butchery style** retired.
- Release flow (carried decision): CI on every PR; a tag `vX.Y.Z` on `develop` builds the images and publishes them to GHCR; the operator runs a release script on the server (pull, migrate, up, health check, roll back to the previous version on failure).
- Repos (carried decision): a new `infra` repo (`depends_on` be and fe) holds Compose, the Caddyfile, the release and backup scripts and the runbook; the be repo builds and publishes the be image, the fe repo the web image (Caddy with the fe build).
- Error tracking (carried decision): Sentry SaaS in its EU region, free plan, DSN from the environment, so the vendor can change (e.g. GlitchTip) without code changes.
- Invites (carried decision): users are created by hand in Zitadel; opening sign-up later is a Zitadel setting, not code.

## Slicing rule

Slices 1–7 (reconstructed): each archived change is one slice, in the order it was built. Foundation first (scaffold, persistence and contract), then the user-facing chain `add-user-accounts` → `add-meat-catalog` → `add-cooks`, then the hardening of their follow-ups.

Slices 8–15: each slice is verifiable and shippable on its own and leaves the system better even if the work stops there. Preparation in be and fe first (independent, verified locally), then the `infra` assembly, then protection (backups, monitoring), then go-live; no real user signs in before backups and monitoring are active. A contract change ships in the repo that provides it (be, fe) before the one that consumes it (`infra`). No slice is XL.

Slices 16–22 (cooks, chart and layout, from `FIXES.md`): vertical slices, each shippable alone, all before `go-live` so their data migrations run before any real user. The desktop layout comes first, so every later prototype is drawn at both widths; cut names come before the chart merge, which needs them; the cut cloud needs both cooking sessions and cut names. A contract change ships in the be before the fe, inside each slice.

## Size scale

| Size | Hours | Meaning |
|---|---|---|
| S | 2–4 | one repo, no contract change, no new screen |
| M | 4–8 | one or two repos, or one or two new screens, or a small optional contract addition |
| L | 8–14 | several repos with a contract change, or a new pattern (lists, upload, role-scoped editing), or a new capability |
| XL | > 14 | too large for one change: split it |

Slices 8–15 sit well under this scale: the done slices 1–7 took 1–5 h each, about a third of their retro estimates.

## Slices

| # | Change id | Goal | Repos | Contract | Depends on | UI preview | Size | Estimate (h) | Confidence | Revised (h) | Status | Epic | Start (UTC) | End (UTC) | Actual (h) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | scaffold-health-check | be and fe scaffold, wired end to end by a health check | be, fe | yes | – | none recorded | M | 4–8 | retro |  | done | low-and-slow-cooking-lab-vkr | 2026-11-03 23:27 | 2026-11-04 00:18 | 0.9 |
| 2 | add-persistence-foundation | database access, Problem Details errors, typed API client, fe routing | be, fe | yes | 1 | none recorded | L | 8–14 | retro |  | done | low-and-slow-cooking-lab-e0y | 2026-11-10 22:21 | 2026-11-13 04:57 | 2.5 |
| 3 | add-health-request-timeout | the status page's health check gives up after 5 seconds | fe | no | 1 | none recorded | S | 2–4 | retro |  | done | low-and-slow-cooking-lab-w1n | 2026-11-14 17:47 | 2026-11-16 19:00 | 1.2 |
| 4 | add-user-accounts | users, sign-in and the app frame (languages, theme, installable app) | be, fe | yes | 2 | none recorded | L | 8–14 | retro |  | done | low-and-slow-cooking-lab-bo9 | 2026-11-12 22:29 | 2026-11-17 21:19 | 3.9 |
| 5 | add-meat-catalog | meat catalog with butcher charts and custom animals and cuts | be, fe | yes | 4 | none recorded | L | 8–14 | retro |  | done | low-and-slow-cooking-lab-ei9 | 2026-11-17 21:23 | 2026-11-19 09:47 | 3.7 |
| 6 | add-cooks | a user's cooks, display units and wake lock | be, fe | yes | 5 | none recorded | L | 8–14 | retro |  | done | low-and-slow-cooking-lab-xs1 | 2026-11-19 09:47 | 2026-11-23 19:06 | 4.9 |
| 7 | harden-cooks | harden the cooks API edges and frontend flows | be, fe | yes | 6 | sketch | M | 4–8 | retro |  | done | low-and-slow-cooking-lab-efu | 2026-11-23 19:06 | 2026-11-25 11:28 | 2.7 |
| 8 | add-ci | CI on every PR: be pytest with PostgreSQL, ruff; fe test, lint, build, gen:api:check | be, fe | no | – | – | S | 1–3 | medium |  | done | low-and-slow-cooking-lab-mje.1 | 2026-11-25 13:41 | 2026-11-27 01:50 | 2.8 |
| 9 | add-release-images | be image (uvicorn, one-off migrate) and web image (Caddy + fe build) published to GHCR on a `vX.Y.Z` tag; image, environment, port and health contract | be, fe | yes | 8 | – | M | 2–5 | medium |  | planned | low-and-slow-cooking-lab-mje.2 |  |  |  |
| 10 | add-error-tracking | Sentry (EU) in be and fe, DSN from the environment, no personal data, release set to the tag | be, fe | no | 9 | – | M | 2–4 | medium |  | planned | low-and-slow-cooking-lab-mje.3 |  |  |  |
| 11 | add-session-hygiene | `cmp`: purge expired sessions, delete the replaced session row at sign-in, clear an unknown or expired cookie on 401 | be | no | – | – | S | 1–2 | high |  | planned | low-and-slow-cooking-lab-mje.4 |  |  |  |
| 12 | add-privacy-and-version | public `/privacy` page linked from the welcome page and the account menu; the running version in the account menu | fe | no | 9 | prototype | M | 2–4 | medium |  | planned | low-and-slow-cooking-lab-mje.5 |  |  |  |
| 13 | add-production-stack | new `infra` repo: production Compose, Caddyfile, release script with rollback, `.env.example`, server setup (firewall, Docker), runbook | infra | yes | 9 | – | L | 4–8 | low |  | planned | low-and-slow-cooking-lab-mje.6 |  |  |  |
| 14 | add-backups-and-monitoring | nightly encrypted `pg_dump` to external storage (7/4/3), restore tested on a fresh server, uptime monitor on `/api/health` | infra | no | 13 | – | M | 2–5 | medium |  | planned | low-and-slow-cooking-lab-mje.7 |  |  |  |
| 15 | go-live | domain and DNS, production Zitadel project, first tagged release, first invites, `10q` checked on Android | infra | no | 10, 11, 12, 13, 14, 16, 17, 18, 19, 20, 21, 22 | – | S | 1–4 | low |  | planned | low-and-slow-cooking-lab-mje.8 |  |  |  |
| 16 | add-responsive-layout | desktop layout (breakpoints, two columns) on the mobile-first shell; "Browse cuts" in the hamburger menu | fe | no | – | prototype | M | 2–4 | medium | 3–5 | done | low-and-slow-cooking-lab-349.1 | 2026-11-30 14:33 | 2026-11-30 15:53 | 1.3 |
| 17 | add-cooking-sessions | cut → cook → cooking session: identity by cut, method and three parameters, "Cooked again" with editable parameters, compact numeric fields, cooks migrated to cook + session | be, fe | yes | 16 | prototype `docs/prototypes/cut-cooks-sessions.md` | L | 4–7 | medium | 5–8 | planned | low-and-slow-cooking-lab-349.2 |  |  |  |
| 18 | add-cut-names | several names per cut, optional country or region, a default name the user can change, search on every name | be, fe | yes | – | prototype | M | 2–4 | medium |  | planned | low-and-slow-cooking-lab-349.3 |  |  |  |
| 19 | merge-butcher-charts | one butcher chart per animal for all four catalog animals: level 1 and US/IT sectionings, no chart picker, hover tooltip, new look for cuts not highlighted, missing areas, cuts and cooks migrated | be, fe | yes | 16, 18 | prototype | L | 5–9 | low |  | planned | low-and-slow-cooking-lab-349.4 |  |  |  |
| 20 | add-sub-cuts | levels and sub-cuts: zoom in and out, switching sectioning, strip areas computed in the fe, catalog sub-cuts of beef and pork, cooks at any level | be, fe | yes | 19 | prototype | L | 5–9 | low |  | planned | low-and-slow-cooking-lab-349.5 |  |  |  |
| 21 | add-cut-placement | custom cuts placed and moved by pointing at the chart, level proposed from the parent; a custom animal gets a generic chart with base cuts | be, fe | yes | 20 | prototype | L | 4–7 | low |  | planned | low-and-slow-cooking-lab-349.6 |  |  |  |
| 22 | add-cut-cloud | cut cloud weighted by cooking sessions, with type-ahead search on every cut name | be, fe | yes | 17, 18 | prototype | M | 2–4 | medium |  | planned | low-and-slow-cooking-lab-349.7 |  |  |  |

## Actuals by phase

Effective hours per phase, written by `mra-effort record` at archive.

| Change id | grill | prototype | research | propose | track | build | verify | fix | update | archive | hotfix | other | Total |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| scaffold-health-check | 0.2 |  |  | 0.1 | 0 | 0.4 | 0.2 |  |  | 0 |  |  | 0.9 |
| add-persistence-foundation |  |  |  | 0.3 | 0 | 0.9 | 0.2 | 0 |  | 0.5 | 0.5 |  | 2.5 |
| add-health-request-timeout |  |  |  | 0.1 | 0 | 0.3 | 0.2 | 0.1 |  | 0.5 |  |  | 1.2 |
| add-user-accounts | 1.7 |  |  |  | 0.1 | 1.4 | 0.2 | 0.2 | 0.1 | 0.1 | 0.2 |  | 3.9 |
| add-meat-catalog | 0.3 |  | 0.5 | 0.2 | 0 | 1.9 | 0.4 | 0.1 | 0.2 | 0.1 |  |  | 3.7 |
| add-cooks | 0.3 |  | 0.1 | 0.2 | 0.1 | 2.3 | 0.8 | 0.6 |  | 0.6 |  |  | 4.9 |
| harden-cooks | 0.6 |  |  | 0.1 | 0 | 1.3 | 0.3 | 0.1 |  | 0.2 |  |  | 2.7 |
| add-ci | 0.2 |  |  | 0.1 | 0.1 | 0.6 | 0.7 | 0.1 |  | 1 |  |  | 2.8 |
| add-responsive-layout | 0.2 | 0.1 |  | 0.1 |  | 0.7 | 0.1 | 0.1 |  | 0.1 |  |  | 1.3 |

## Total

- Estimate: 81–155 h
- Forecast: 60.9–96.9 h
- Progress: 9/22 slices; actual 23.9 h vs. estimated 45–83 h
- Period: 2026-11-03 23:27 → in progress (UTC)

## Assumptions

- The estimates are retroactive (confidence `retro`): written after the work, from the size scale and each change's drivers (repos, contract, capabilities, screens), without looking at the actuals. They calibrate the scale, not the accuracy of a forecast.
- Slices 8–15 were first estimated in person-days (2026-11-25, see Log) and re-estimated in effective hours from the actuals of slices 1–7.
- One developer working with the agent, from `/mra-grill` to `/mra-archive`, on the mra-flow workflow as used so far.
- The server, the object storage, the domain and the Sentry and Zitadel accounts can be created within a day each; waiting for DNS or provider approval is not counted as effort.
- GitHub Actions and GHCR are available on the existing GitHub organisation at no cost for this volume.
- No change to the fe -> be API contract is needed for slices 8–15; the be already reads its configuration from the environment and logs JSON.
- Actuals are effective hours from the session logs (`mra-effort measure`, gap 10 min), with aliases for grill topics, research questions and hotfix ids that did not name the change, and three stretches assigned by hand: harden-cooks build +1.2 h (a `/mra-build` with no change id, 2026-11-24), add-persistence-foundation archive +0.5 h (a `/mra-archive` with no change id, 2026-11-11), add-user-accounts grill +0.9 h (the resumed "progettazione delle pagine dell'app" grill, 2026-11-14).
- Not counted: work on mra-flow and the tooling, and the review follow-ups `a1r`, `v73`, `7bz`, `zjt`, `dhe` (2026-11-14), done outside any `/mra-*` command.
- The "progettazione delle pagine dell'app" grill designed the screens of slices 4–6; its hours are all on slice 4.
- UI preview: slices 1–6 predate the preview rule; none was recorded.
- Slices 16–22 are sized from the actuals of slices 4–7 (L slices took 2.5–4.9 h) plus a live prototype in each; 19–21 are `low` confidence because the computed chart geometry and the catalog content (correspondence tables for four animals, beef and pork sub-cuts) are new work.
- The notes these slices come from are in `FIXES.md` at the orchestrator root (untracked); each slice's `/mra-grill` starts from its items there.

## Risks and open points

- [8] Running the be tests in CI needs a PostgreSQL service container and the test database URL; the fe gen checks need the be's `openapi.json` and `catalog.json` from the sibling repo (checkout both, or a pinned copy).
- [9] Where the fe build gets its version and the Caddyfile lives in the web image vs. mounted from `infra`; whether the be serves behind the proxy with forwarded headers; image names and tags.
- [10] Which errors the fe reports (render errors, failed queries other than 401); sampling; how the release is passed to the fe build.
- [11] Purge schedule for expired sessions (at sign-in, a periodic job, or both).
- [12] Text of the privacy policy (written by the operator or from a template); its languages (it, en); where the version comes from.
- [13] Create the `infra` GitHub repo and register it with `mra-repo add infra ... --depends-on be --depends-on fe`; choose the VPS provider and size; hardening baseline (SSH keys only, firewall, unattended upgrades).
- [14] Object storage provider and encryption key custody; the restore test procedure.
- [15] Domain name; the Zitadel production project, redirect URIs and session cookie settings (`SESSION_COOKIE_SECURE=true`, `PUBLIC_ORIGIN`); `10q` needs a phone with Chrome on Android.
- [16] Breakpoints and what goes in each desktop column; the touch equivalent of hover tooltips.
- [17] Which name, notes and favorite a cook keeps when an edit merges it into another (proposed: the migration's merge rules, the target keeps its number); everything else settled by the grill (ADR-0011, `docs/prototypes/cut-cooks-sessions.md`).
- [18] How cut names relate to today's per-language names and search synonyms (ADR-0007): one list of names per cut with an optional country or region, or names per language plus regional names; which name is the default for catalog cuts in each app language.
- [19] The correspondence table per animal (which US and IT cuts are the same cut, which become alternative sectionings); which level-1 division each chart draws; which catalog cuts lack an area today and why; the look of cuts not highlighted. Module design: chart structure and area computation (`.mra-flow/docs/agents/module-design.md`), reused by 20 and 21.
- [19] **Composite cut** (chicken leg = thigh + drumstick) may become a parent cut with sub-cuts; settle it with the chart model.
- [20] How the user switches sectioning; how overlapping sub-cuts (brisket flat under point) stay selectable; zoom on the phone (pinch vs. tap to open).
- [21] How the system splits a parent area when a custom sub-cut is added or moved; the generic silhouette and base cuts for a custom animal.
- [22] How the cloud weighs cuts with no cooking session; desktop vs. phone layout of the cloud; where the cloud lives (catalog page, home).
- [all] Infrastructure work is new to this project (low confidence on 13 and 15): first-time provider setup and external waits can stretch calendar time beyond effort.
- [6] `low-and-slow-cooking-lab-k4u` (fe: a toggle tap during a pending silent wake lock request is lost) is still open: fix it with `/mra-hotfix`.

## Log

- 2026-11-26 reconstructed (retro) from the seven archived changes; initiative done
- 2026-11-26 retroactive estimates added from the size scale (confidence `retro`), so the effort report shows the variance of every slice
- 2026-11-25 (roadmap `go-live`, merged here) created: add-ci S 1–2 d, add-release-images M 2–4 d, add-error-tracking M 2–3 d, add-session-hygiene S 1–2 d, add-privacy-and-version M 2–3 d, add-production-stack L 4–7 d, add-backups-and-monitoring M 2–4 d, go-live S 1–3 d (total 15–28 d)
- 2026-11-26 merged roadmap `go-live` as slices 8–15 (one initiative per project); their day estimates re-estimated in effective hours from the actuals of slices 1–7; initiative active again
- 2026-11-27 start and end of every slice from the session logs (mra-flow 0.1.36), widened to the stretches assigned by hand
- 2026-11-27 add-ci done: actual 2.8 h vs. estimate 1–3 h (-7%)
- 2026-11-27 renamed from `low-and-slow-cooking-lab` to `go-live`, the default name of the project's one initiative (mra-flow 0.1.38)
- 2026-11-30 revised: new topic, cooks with sessions, butcher chart rework and desktop layout (`FIXES.md`); added slices 16–22 before go-live (24–44 h), go-live now depends on them; ADR-0010 and glossary terms from the breadth grill
- 2026-11-30 add-responsive-layout proposed: revised 3–5 h, above the original 2–4 h: the account menu rename reaches the display-units and ui-language specs, and the width-dependent scenarios need a committed browser check (`e2e:responsive-layout`)
- 2026-11-30 add-responsive-layout done: actual 1.3 h vs. estimate 2–4 h (-68%); fe PR #12 open (merge after green CI)
- 2026-12-04 add-cooking-sessions: processed roadmap impact (grill 2026-12-04): larger: revised 5–8 h, above the original 4–7 h: the grill added merging cooks on edit (409 / merge contract), editing and deleting sessions on a new session page, the cook page removed (home cards open the cut page, wake lock moved there) and session notes in the home search (ADR-0011, prototype `cut-cooks-sessions`); still L, sized against add-cooks (4.9 h actual), no split, no other slice changes
