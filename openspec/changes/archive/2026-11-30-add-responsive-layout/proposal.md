# Proposal

## Why

The frontend is laid out for the phone only: on a monitor every page is a 30rem column in the middle of the screen, and the way to browse the cuts is a link at the bottom of the home. The coming slices of the go-live roadmap (cooking sessions, the nested butcher chart, the cut cloud) all need a larger drawing and room for two panes on desktop, so the shell and a shared two-column layout come first, before their prototypes are drawn at both widths. The layout stays mobile-first within the React single-page app (ADR-0002); no backend or contract change is involved (ADR-0003, ADR-0005 untouched).

## What Changes

- One breakpoint at 64rem: below it the pages stay today's 30rem phone column; above it the frame grows up to 75rem with a full-width header.
- A reusable two-column layout for pages that opt in, in two shapes: a narrow sidebar beside the content, or a media pane beside a list. The start column stays in view while the page scrolls; on the phone the two columns stack. Pages that do not use it keep a centred 30rem column on desktop too.
- The account menu becomes the **main menu**: on the phone it holds the navigation ("My cooks", "Browse cuts") above the account block; on desktop the navigation moves into the header as links, the current one marked, and the menu keeps the account block only. Its accessible name becomes "Menu".
- **BREAKING (UI):** the "Browse cuts" link leaves the home; it is reached from the navigation.
- The home on desktop: order, search and filter chips in a side column, cooks as a card grid; while reordering is offered the single sortable list stays.
- The animal page on desktop: the butcher chart (with its style selector) beside the cut list; hovering or focusing a cut in the list marks its area on the chart.
- A little space between the header and the page content on every page.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `app-shell`: the frame gets a desktop layout and the main menu with navigation; the home loses "Browse cuts"; the account menu requirements are renamed to the main menu.
- `cooks`: the home lays out its filters and cards in two columns on desktop.
- `meat-catalog`: the animal page shows chart and cut list side by side on desktop, and a cut in the list marks its area on the chart.
- `display-units`: the units selector is in the main menu (renamed from the account menu).
- `ui-language`: the language selector is in the main menu (renamed from the account menu).

## Impact

- Repos: `fe` only (`low-and-slow-cooking-lab-fe`); `be` is not touched and the fe → be contract does not change.
- fe code: `src/app/RootLayout.tsx` and its CSS (frame, header navigation, breakpoint), `src/features/account/components/AccountMenu.tsx` (main menu), a new `src/shared/layout/` module (two-column layout), `src/features/cooks/components/CooksHomePage.tsx`, `src/features/catalog/components/AnimalPage.tsx` and `CutList.tsx`, `src/locales/{en,it}.json`, the fe `CLAUDE.md` Layout section.
- Visual reference: `docs/prototypes/desktop-shell.md` (variant B), fe branch `prototype/desktop-shell` at `a90351e`.
- No data, API or dependency change.
