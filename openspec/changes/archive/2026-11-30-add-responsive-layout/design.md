# Design

## Context

See proposal.md - Why. Today `RootLayout` (`src/app/RootLayout.tsx`) wraps every page in a `.frame` capped at `max-width: 30rem`, with a header holding `BackButton`, the title and `AccountMenu` (a `≡` toggle with a popover: name, language, units, sign out). No CSS has a width breakpoint; `theme.css` only switches the colour scheme. "Browse cuts" is a link inside `CooksHomePage`. `ButcherChart` already takes a `highlight` list of cut numbers (used by the cut page). The prototype on fe branch `prototype/desktop-shell` (`a90351e`) tried three navigation variants on the real pages; the user chose variant B (`docs/prototypes/desktop-shell.md`).

## Goals / Non-Goals

**Goals:**
- One shared breakpoint and frame width, owned by the shell.
- A two-column layout module that later slices adopt by rendering it, with no change to the shell.
- Navigation always in view on desktop, in the menu on the phone.

**Non-Goals:**
- Desktop layouts for the cut page, the cook page, the cook form and the animals page: they keep the centred phone column until their slices (17, 19–22).
- A tablet layout: one breakpoint only.
- Touch equivalents of hover (the chart tooltip is slice 19); the list-to-chart mark also works on focus, which covers keyboards.

## Decisions

1. **One breakpoint, 64rem, written in the two stylesheets that use it.** The shell (`RootLayout.module.css`) and the two-column module (`TwoColumns.module.css`) are the only places that use it; CSS Modules cannot share a `@media` value without a build plugin, so the number appears twice with a comment pointing at the other file. Alternative: a PostCSS custom-media plugin - a new build dependency for two uses.
2. **Narrow by default, wide by opt-in through `:has()`.** `main` keeps its children in a centred 30rem column at every width; on desktop, `main:has([data-layout="two-columns"])` lifts that cap so a page rendering `TwoColumns` uses the 75rem frame. A page opts in by rendering the module, nothing else (see Module design). Alternative: a route `handle` read by `RootLayout` - rejected there. `:has()` is supported by every browser the PWA targets (evergreen Chrome, Safari 15.4+, Firefox 121+).
3. **Navigation rendered twice, shown by width.** `RootLayout` renders header links (`NavLink`, `end` on `/`, current one underlined via `aria-current="page"`) hidden below 64rem; the main menu renders the same two links above the account block, hidden at 64rem and wider. Both lists come from one `MAIN_NAV` array in `src/app/`, so labels and targets cannot diverge. CSS visibility, not a `matchMedia` hook: no re-render on resize and nothing to mock in tests beyond checking both are present with the right class. Alternative: a `useMediaQuery` hook choosing one place - extra state, flashes on first render.
4. **The account menu becomes the main menu in place.** `features/account/components/AccountMenu.tsx` is renamed `MainMenu.tsx` and stays in the account feature (the account block is its content), its toggle's accessible name becomes "Menu" (`frame.menu`, replacing `account.menu`). The navigation links are passed in by `RootLayout` as a `nav` node, so the account feature does not import routes or the app's navigation (dependency rule: features import only `shared/`). Choosing a link closes the menu.
5. **Home: grid only when not reordering.** `CooksHomePage` renders `TwoColumns layout="sidebar"` with the order, search and chips as `start` and the results as `end`. The plain list gets a grid class (`repeat(auto-fill, minmax(18rem, 1fr))`) at 64rem and wider; `SortableCookList` keeps its single column, since dnd-kit's vertical list strategy and the "Move up/down" semantics assume one card per row. "Browse cuts" is removed from the home (the empty state keeps "New cook" only).
6. **Animal page: list drives the chart's existing `highlight`.** `AnimalPage` keeps a `hoveredCut: number | null` state; `CutList` gets an optional `onActive(number | null)` called on pointer enter/leave and focus/blur of each row. The page passes `[hoveredCut]` (or nothing) to `ButcherChart highlight`. Custom animals (no drawing) skip `TwoColumns` and keep the single list (meat-catalog *Custom animal page shows only the list*). The dimmed look of the other areas while one is marked is today's behaviour and is reworked in slice 19.
7. **Space above content** is `padding-block-start` on `main`: 1rem, 1.5rem from 64rem.

## Contract

N/A - no dependent repos touched (fe only).

## UI

- `/` (home) - roles: signed-in user - states: no cooks (invitation with "New cook", no "Browse cuts"), cooks in custom order with no filter (single sortable list), cooks in last cooked or rating order (card grid on desktop), filter with no match - viewports: desktop, mobile
  preview: prototype docs/prototypes/desktop-shell.md
- Frame header and main menu (every page) - roles: signed-in user, signed-out visitor - states: signed out (no links, no menu), signed in on desktop (header links "My cooks" / "Browse cuts", current marked; menu with account block only), signed in on the phone (no header links; menu with navigation above the account block), menu open and closed by Escape, outside click, focus leaving, choosing a link - viewports: desktop, mobile
  preview: prototype docs/prototypes/desktop-shell.md
- `/animals/:animalId` (animal page) - roles: signed-in user - states: catalog animal (chart beside list on desktop, chart sticky; hover or focus on a list row marks its area), custom animal (list only, single column), pick mode banner - viewports: desktop, mobile
  preview: prototype docs/prototypes/desktop-shell.md
- `/cooks/:cookId`, `/cuts/:cutId`, `/cooks/new`, `/animals`, `/welcome`, `/status` (single-column pages) - roles: signed-in user (welcome, status: anyone) - states: content in a centred 30rem column under a full-width header on desktop; unchanged on the phone except the space above the content - viewports: desktop, mobile
  preview: prototype docs/prototypes/desktop-shell.md

## Module design

### TwoColumns

- **Interface:** `<TwoColumns layout="sidebar" | "media" start={ReactNode} end={ReactNode} />`, exported from `src/shared/layout/TwoColumns.tsx`. `sidebar` is a 16rem start column beside a flexible end column; `media` is 3fr beside 2fr. At 64rem and wider the columns are side by side and the start column is sticky (top offset inside the frame); below 64rem they stack, `start` first. Rendering it is the page's whole opt-in to the wide frame: its root carries `data-layout="two-columns"`, which the shell's `main:has(...)` rule reads. Invariants: one `TwoColumns` per page, as the page's top-level content (nested use is not supported); no props for widths or breakpoint. No error modes.
- **Seam:** `src/shared/layout/` (a new shared folder, named in the fe `CLAUDE.md` Layout). One adapter (the CSS grid implementation); tests render it and check the `data-layout` marker, the column order in the DOM and the layout class per shape. The breakpoint and sticky rules are internal to `TwoColumns.module.css`.
- **Rejected:**
  - Route `handle: { wide: true }` read by `RootLayout`, plus a free grid in each page: the "this page is wide" fact lives in the router and in the page, and drifts.
  - Free CSS props (`template`, `sticky`, `breakpoint`): shallow; every caller learns the breakpoint and the sticky rules, and the next slice copies them.
- **Callers:** now `CooksHomePage` (`sidebar`) and `AnimalPage` (`media`); later the cut page (slice 17, `add-cooking-sessions`), the chart and cut list (slices 19–21) and the cut cloud (slice 22).

## Risks / Trade-offs

- [The 64rem breakpoint is written in two stylesheets] → a comment in each names the other; a test reads both CSS files and fails if the two values differ.
- [`:has()` unsupported in an old browser] → the page still renders, in the narrow column: a graceful fallback, not a breakage.
- [Navigation rendered twice] → screen readers see only the visible one (`display: none` hides the other from the accessibility tree); tests query by role within the header and within the open menu.
- [Sticky start column taller than the window, e.g. many filter chips on a short screen] → the column scrolls with the page only after its own end; acceptable for now, revisited if the cut cloud (slice 22) needs it.
- [Renaming `AccountMenu` touches several tests and the `display-units` and `ui-language` specs] → done in one task, with the spec deltas in this change.
