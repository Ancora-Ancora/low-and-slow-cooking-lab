# add-responsive-layout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the fe a desktop layout (one 64rem breakpoint, frame up to 75rem), a reusable two-column module, a main menu with header navigation on desktop, and two-column home and animal pages.

**Architecture:** The shell (`RootLayout`) owns the frame width and keeps page content in a centred 30rem column; a page opts in to the wide frame by rendering `TwoColumns` (`src/shared/layout/`), detected with `main:has([data-layout="two-columns"])`. Navigation is one `MAIN_NAV` list rendered twice, in the header (desktop) and in the main menu (phone), shown by CSS. The animal page drives `ButcherChart`'s existing `highlight` from the cut list.

**Tech Stack:** React 19, React Router (data mode), CSS Modules, Vitest + Testing Library (jsdom), Playwright (`playwright-core`) for the browser check.

**Spec:** `openspec/changes/add-responsive-layout/proposal.md`, `openspec/changes/add-responsive-layout/specs/` (app-shell, cooks, meat-catalog, display-units, ui-language), `openspec/changes/add-responsive-layout/design.md` (Decisions 1–7, `## UI`, `## Module design` → `TwoColumns`). Visual reference: `docs/prototypes/desktop-shell.md` and its screenshots (orchestrator root). The OpenSpec change is the binding authority.

**Worktree (every task):** `/home/pc/source/repos/low-and-slow-cooking-lab/.worktrees/add-responsive-layout/fe`, branch `change/add-responsive-layout`. Run every command there. Gates before each commit: `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build`.

## Global Constraints

- One breakpoint: `@media (min-width: 64rem)`; nothing else switches layout.
- Frame: `max-width: 30rem` below the breakpoint, `75rem` from it; page content not in `TwoColumns` stays `max-width: 30rem`, centred, at every width.
- Space above content: `main` `padding-block-start: 1rem`, `1.5rem` from 64rem.
- `TwoColumns` shapes: `sidebar` = `16rem 1fr`; `media` = `3fr 2fr`; start column `position: sticky` from 64rem; stacked start-first below.
- Home card grid from 64rem: `grid-template-columns: repeat(auto-fill, minmax(18rem, 1fr))`, only on the plain list, never on `SortableCookList`.
- Labels: `frame.menu` en "Menu" / it "Menu"; `frame.nav.cooks` en "My cooks" / it "Le mie cotture"; `frame.nav.browse` en "Browse cuts" / it "Sfoglia i tagli" (moved from `cooks.home.browse`, which is removed). `account.menu` is removed.
- Touch targets stay at least `var(--touch-target)` (44px) high.
- fe rules: no literal JSX text (`i18next/no-literal-string`); a feature imports only from `shared/`; every module of `src/app/` and `src/shared/` is named in the fe `CLAUDE.md` Layout (`claude-md.test.ts`).

## Review Focus

1. **Pick mode on the animal page** (`?pick=…`, PickBanner shown): in two columns the banner and the pick links must still work, and choosing a cut from the list or chart must still go to the cook form. → test in Task 5.
2. **Custom animal (no drawing)**: no `TwoColumns`, list in one column, so the page stays narrow on desktop. → test in Task 5.
3. **Signed-out pages** (welcome, status): no header links and no menu; content narrow. → test in Task 3.
4. **Choosing the link of the page already shown** in the open menu (e.g. "My cooks" while on `/`): the menu still closes. → test in Task 3.
5. **Empty home with no cooks**: the empty state ("New cook", no "Browse cuts") sits in the end column; no grid class without a list. → test in Task 4.

---

### Task 1: [low-and-slow-cooking-lab-349.1.1] TwoColumns layout module

**Files:**
- Create: `src/shared/layout/TwoColumns.tsx`, `src/shared/layout/TwoColumns.module.css`
- Test: `src/shared/layout/TwoColumns.test.tsx`
- Modify: `CLAUDE.md` (Layout: `src/shared/` gains `layout/`)

**Interfaces:**
- Produces: `export function TwoColumns(props: { layout: "sidebar" | "media"; start: ReactNode; end: ReactNode }): JSX.Element` — root `<div data-layout="two-columns" className={styles.root + " " + styles[layout]}>`, children `<div className={styles.start}>` then `<div className={styles.end}>`. CSS classes `root`, `sidebar`, `media`, `start`, `end`.

- [ ] **Step 1: Write the failing tests** in `TwoColumns.test.tsx`: `renders start before end with the two-columns marker` (render with `start={<p>A</p>} end={<p>B</p>}`, assert the root has `data-layout="two-columns"`, and `A` precedes `B` via `compareDocumentPosition`); `applies the shape class` (for `"sidebar"` and `"media"`, root `toHaveClass(styles.sidebar)` / `styles.media`).
- [ ] **Step 2: Run** `pnpm test src/shared/layout` — expected FAIL (module missing).
- [ ] **Step 3: Implement** `TwoColumns` and its CSS: below 64rem `.root` is a flex column with `gap: 1rem`; in `@media (min-width: 64rem)` `.root` is `display: grid; gap: 1rem 2rem; align-items: start`, `.sidebar { grid-template-columns: 16rem 1fr }`, `.media { grid-template-columns: 3fr 2fr }`, `.start { position: sticky; top: 1rem }`. Comment at the media query: "Same breakpoint as src/app/RootLayout.module.css".
- [ ] **Step 4: Add** `layout/` (`TwoColumns.tsx`: the two-column page layout, `sidebar` 16rem | 1fr and `media` 3fr | 2fr, sticky start column from 64rem, stacked below; its `data-layout="two-columns"` root widens the frame) to the `src/shared/` entry of `CLAUDE.md`.
- [ ] **Step 5: Run** `pnpm test`, `pnpm lint`, `pnpm format:check`, `pnpm build` — all pass.
- [ ] **Step 6: Commit** `low-and-slow-cooking-lab-349.1.1 add-responsive-layout: add the TwoColumns layout`

### Task 2: [low-and-slow-cooking-lab-349.1.2] Wide frame and breakpoint

**Files:**
- Modify: `src/app/RootLayout.module.css`, `src/app/RootLayout.tsx` (`<main className={styles.main}>`), `CLAUDE.md` (RootLayout entry)
- Create test: `src/app/breakpoint.test.ts`

**Interfaces:**
- Consumes: the `data-layout="two-columns"` marker of Task 1.
- Produces: `RootLayout.module.css` classes `main` (and, for Task 3, the place to add `headerNav` / `menuNav`).

- [ ] **Step 1: Write the failing test** `breakpoint.test.ts` (`// @vitest-environment node`): read both CSS files with `node:fs`; collect every `@media (min-width: X)` value; `expect` the set of values across both files to equal `["64rem"]` and each file to have at least one.
- [ ] **Step 2: Run** `pnpm test src/app/breakpoint` — FAIL (RootLayout has no media query).
- [ ] **Step 3: Implement** in `RootLayout.module.css`: `.main { padding-block-start: 1rem }`, `.main > * { max-width: 30rem; margin-inline: auto }` (use `:global(*)` as CSS Modules needs), and in `@media (min-width: 64rem)`: `.frame { max-width: 75rem; padding-inline: 2rem }`, `.main { padding-block-start: 1.5rem }`, `.main:has([data-layout="two-columns"]) > * { max-width: none }`. Comment: "Same breakpoint as src/shared/layout/TwoColumns.module.css".
- [ ] **Step 4: Update** the `RootLayout.tsx` entry of `CLAUDE.md` (no longer "the phone-column frame": the frame up to 75rem from 64rem, content in a 30rem column unless the page renders `TwoColumns`) and name `breakpoint.test.ts`.
- [ ] **Step 5: Run** the four gates — pass.
- [ ] **Step 6: Commit** `low-and-slow-cooking-lab-349.1.2 add-responsive-layout: widen the frame from 64rem`

### Task 3: [low-and-slow-cooking-lab-349.1.3] Main menu and header navigation

**Files:**
- Rename: `src/features/account/components/AccountMenu.tsx` → `MainMenu.tsx`, `AccountMenu.module.css` → `MainMenu.module.css`, `AccountMenu.test.tsx` → `MainMenu.test.tsx`
- Create: `src/app/MainNav.tsx`; test `src/app/MainNav.test.tsx`
- Modify: `src/app/RootLayout.tsx`, `src/app/RootLayout.module.css`, `src/app/RootLayout.test.tsx`, `src/locales/en.json`, `src/locales/it.json`, `CLAUDE.md`

**Interfaces:**
- Consumes: `RootLayout.module.css` from Task 2.
- Produces: `export const MAIN_NAV: readonly { to: "/" | "/animals"; label: "frame.nav.cooks" | "frame.nav.browse" }[]` and `export function MainNav(props: { className?: string }): JSX.Element` in `src/app/MainNav.tsx` (a `<nav>` of `NavLink`s, `end` on `/`, `aria-current="page"` from `NavLink`); `export function MainMenu(props: { nav?: ReactNode }): JSX.Element | null` in `features/account/components/MainMenu.tsx` (toggle `aria-label={t("frame.menu")}`; `nav` rendered above the account block; a click on an `<a>` inside the popover closes it). `RootLayout` renders `<MainNav className={styles.headerNav} />` in the header and `<MainMenu nav={<MainNav className={styles.menuNav} />} />`, both only when `useMe()` has a user.

- [ ] **Step 1: Rename** the three files with `git mv`, rename the component and its test `describe`, switch the toggle name to `frame.menu`, move "Browse cuts" to `frame.nav.browse`, add `frame.menu` and `frame.nav.cooks` in both locales, drop `account.menu` and `cooks.home.browse` (the home's link is removed in Task 4; keep its JSX compiling by pointing it at `frame.nav.browse` until then). Run `pnpm test` — the existing menu tests pass under the new names.
- [ ] **Step 2: Write the failing tests:**
  - `MainNav.test.tsx`: `links to the home and the animals page` (links "My cooks" → `/`, "Browse cuts" → `/animals`); `marks the current page` (at `/`, "My cooks" has `aria-current="page"`, "Browse cuts" has none; at `/animals/beef`, "Browse cuts" is current).
  - `MainMenu.test.tsx`: `test the toggle is named Menu`; `test nav renders above the account block` (pass `nav={<a href="/x">Go</a>}`, assert it precedes the display name); `test choosing a link closes the menu` (click "Go", popover gone); `test choosing the current page's link closes the menu` (with `MainNav` inside a router at `/`, click "My cooks", popover gone).
  - `RootLayout.test.tsx`: `shows header links with the desktop class when signed in` (header contains "My cooks" and "Browse cuts" inside an element with `styles.headerNav`); `puts the navigation in the menu with the phone class` (open "Menu": its links sit inside `styles.menuNav`); `shows no navigation and no menu when signed out` (on `/welcome` with `me` 401: no "My cooks", no "Menu").
- [ ] **Step 3: Run** them — FAIL.
- [ ] **Step 4: Implement** `MainNav`, the `nav` prop and link-closing in `MainMenu`, and in `RootLayout.module.css`: `.headerNav { display: none }`, header links styled like the prototype (`min-height: var(--touch-target)`, bold, `border-bottom: 3px solid transparent`, `[aria-current="page"]` → `border-bottom-color: var(--color-accent)`); `.menuNav` as a column of links with a rule below; in `@media (min-width: 64rem)`: `.headerNav { display: flex; gap: 1.5rem }`, `.menuNav { display: none }`. Reference: prototype branch `prototype/desktop-shell` (`a90351e`), files `src/app/RootLayout.*` and `src/features/account/components/AccountMenu.*`, for look only: rewrite, do not copy.
- [ ] **Step 5: Update** `CLAUDE.md`: `features/account/components/MainMenu.tsx` (replaces the AccountMenu entry, with `nav` and link-closing), `src/app/MainNav.tsx`, `RootLayout` (header links and menu navigation). Run the four gates — pass.
- [ ] **Step 6: Commit** `low-and-slow-cooking-lab-349.1.3 add-responsive-layout: turn the account menu into the main menu with navigation`

### Task 4: [low-and-slow-cooking-lab-349.1.4] Home in two columns

**Files:**
- Modify: `src/features/cooks/components/CooksHomePage.tsx`, `CooksHomePage.module.css`, `CooksHomePage.test.tsx`, `src/locales/{en,it}.json` (only if a key is left unused), `CLAUDE.md` (CooksHomePage entry)

**Interfaces:**
- Consumes: `TwoColumns` (Task 1); "Browse cuts" now lives in the frame (Task 3).

- [ ] **Step 1: Write the failing tests** in `CooksHomePage.test.tsx`: replace `opens the animals page from Browse cuts` with `offers no Browse cuts link` (`queryByRole("link", { name: "Browse cuts" })` is null); `lays out the filters before the cooks in two columns` (the search field precedes the first card; the page contains `[data-layout="two-columns"]`); `uses the grid only for the plain list` (order "Last cooked" → the list has `styles.grid`; custom order with no filter → the sortable list has no `styles.grid`); `keeps the empty state in the end column without a grid` (no cooks: "New cook" shown, no element with `styles.grid`).
- [ ] **Step 2: Run** them — FAIL.
- [ ] **Step 3: Implement**: `<TwoColumns layout="sidebar" start={order fieldset, search, CookFilters} end={alerts, empty state, list} />` inside the page's `<section>`, the floating "New cook" link after it, the `grid` class on the plain list (`@media (min-width: 64rem)` grid rule from Global Constraints), remove the "Browse cuts" link.
- [ ] **Step 4: Update** the CooksHomePage entry of `CLAUDE.md` (no "Browse cuts"; two columns; grid only on the plain list). Run the four gates — pass.
- [ ] **Step 5: Commit** `low-and-slow-cooking-lab-349.1.4 add-responsive-layout: lay out the home in two columns`

### Task 5: [low-and-slow-cooking-lab-349.1.5] Animal page in two columns with list-to-chart mark

**Files:**
- Modify: `src/features/catalog/components/AnimalPage.tsx`, `AnimalPage.module.css`, `CutList.tsx`, `src/features/catalog/components/AnimalPage.test.tsx`, `CLAUDE.md` (AnimalPage, CutList entries)

**Interfaces:**
- Consumes: `TwoColumns` (Task 1); `ButcherChart`'s `highlight?: number[]` (existing; areas get `ButcherChart.module.css` `highlight`).
- Produces: `CutList` prop `onActive?: (cutNumber: number | null) => void`, called on `pointerenter`/`focus` (number) and `pointerleave`/`blur` (null) of each row link.

- [ ] **Step 1: Write the failing tests** in `AnimalPage.test.tsx`: `marks a cut's area while the pointer is over its row` (hover the row of cut 7 → area 7 has the chart's `highlight` class; unhover → not); `marks a cut's area while its row has the focus`; `keeps pick mode in two columns` (with `?pick=new`: banner shown, choosing a list row goes to the pick target as today); `renders a custom animal without two columns` (no `[data-layout="two-columns"]`).
- [ ] **Step 2: Run** them — FAIL.
- [ ] **Step 3: Implement**: for an animal whose selected chart has a butchery style (`ref.style !== null`, the same condition that shows `ButcherChart` today), render `<TwoColumns layout="media" start={style selector + ButcherChart highlight={active === null ? [] : [active]}} end={CutList onActive + Add cut} />` under the title, banner and actions; otherwise the current single column. `active` is `useState<number | null>(null)`.
- [ ] **Step 4: Update** `CLAUDE.md` (AnimalPage: two columns, the list marks the chart; CutList: `onActive`). Run the four gates — pass.
- [ ] **Step 5: Commit** `low-and-slow-cooking-lab-349.1.5 add-responsive-layout: lay out the animal page in two columns`

### Task 6: [low-and-slow-cooking-lab-349.1.6] Browser check `pnpm e2e:responsive-layout`

**Files:**
- Create: `scripts/e2e/responsive-layout.mjs`
- Modify: `package.json` (`"e2e:responsive-layout": "node scripts/e2e/responsive-layout.mjs"`), `CLAUDE.md` (Commands)

**Interfaces:**
- Consumes: everything above; same setup as `scripts/e2e/harden-cooks.mjs` (Postgres, be with `oidc-provider-mock --port 9400` and uvicorn on 8000; fe `pnpm build` + `pnpm exec vite preview --port 5173 --strictPort --host 127.0.0.1`). Env: `E2E_BASE_URL` (default `http://localhost:5173`), `E2E_CHROMIUM` (required). No be stop/start.

- [ ] **Step 1: Write** the script in the style of `harden-cooks.mjs` (header comment with the setup, `check(name, fn)` printing `ok <name>` / `FAIL <name>: <reason>`, exit 1 on the first failure, console errors other than the expected 401 on `/api/me` fail the run). Sign in with a fresh subject, seed six cooks over three animals through `fetch('/api/cooks', …)` from the page, then check:
  - 1280: header links visible, "My cooks" current on `/`; open "Menu": no "My cooks" inside it; a cook page's `main > *` is ≤ 30rem wide while the header is wider; "Browse cuts" in the header opens `/animals`.
  - 1920: frame width ≤ 75rem (1200px at 16px root), centred.
  - 1000 and 375: no visible header links; the menu shows "My cooks" and "Browse cuts" above the display name; content column ≤ 30rem.
  - Home at 1280, order "Last cooked": search field left of the first card; two cards share a row (same `top`); custom order: every card on its own row.
  - Home at 375: search field above the first card; one card per row.
  - Beef page at 1280: chart left of the list; scroll to the last list row, the chart's bounding box stays in the viewport. At 375: chart above the list.
- [ ] **Step 2: Run** it against the running stack — every line `ok`.
- [ ] **Step 3: Add** the command to `CLAUDE.md` `## Commands` (what it checks, the env, the setup shared with `e2e:harden-cooks`). Run the four gates — pass.
- [ ] **Step 4: Commit** `low-and-slow-cooking-lab-349.1.6 add-responsive-layout: add the responsive layout browser check`
