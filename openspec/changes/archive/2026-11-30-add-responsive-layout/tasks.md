# Tasks

## 1. fe: desktop shell and two-column layout

- [x] 1.1 [fe] Add `src/shared/layout/TwoColumns.tsx` with its CSS module (`layout="sidebar" | "media"`, `start`, `end`; root marked `data-layout="two-columns"`; side by side with a sticky start column from 64rem, stacked start-first below) and name `shared/layout/` in the fe `CLAUDE.md` Layout; verify with a component test that both shapes render `start` before `end`, carry the marker and their shape class
  Covers: Pages can be laid out in two columns on desktop / Columns stack on the phone
- [x] 1.2 [fe] Widen the frame in `RootLayout.module.css`: one breakpoint at 64rem, frame up to 75rem with the header across it, `main` children in a centred 30rem column unless `main:has([data-layout="two-columns"])`, space above the content (1rem, 1.5rem from 64rem); add a test that reads `RootLayout.module.css` and `TwoColumns.module.css` and fails when their breakpoints differ; update the `RootLayout` entry of the fe `CLAUDE.md`
  Depends on: 1.1
- [x] 1.3 [fe] Turn the account menu into the main menu: rename `AccountMenu` to `MainMenu` (toggle named "Menu", key `frame.menu`), take a `nav` node rendered above the account block and hidden from 64rem, close the menu when a link in it is chosen; add `MAIN_NAV` in `src/app/` ("My cooks" `/`, "Browse cuts" `/animals`; it "Le mie cotture", "Sfoglia i tagli") rendered by `RootLayout` as header `NavLink`s (current marked with `aria-current="page"`, hidden below 64rem) and passed to the menu; signed out, neither is shown; update tests, locales and the fe `CLAUDE.md`; verify with `RootLayout` and `MainMenu` tests (header links and menu links present with their visibility classes, current page marked, Escape/outside/focus/link closing, sign out, units and language in the menu)
  Depends on: 1.2
  Covers: Frame has a main menu / Sign out from the menu
  Covers: Frame has a main menu / No account menu when signed out
  Covers: Frame has a main menu / Units selector in the menu
  Covers: Main menu closes like a menu / Escape closes the menu
  Covers: Main menu closes like a menu / Click outside closes the menu
  Covers: Main menu closes like a menu / Focus leaving closes the menu
  Covers: Main menu closes like a menu / Navigating closes the menu
  Covers: Frame offers navigation / Current page marked
  Covers: Frame offers navigation / No navigation when signed out
  Covers: Main menu sets the display units / Switch to US units
  Covers: Language selector switches the interface / Switch language
  Covers: A signed-in user's language follows them / Saved language on a new device
  Covers: A signed-in user's language follows them / Choice saved
- [x] 1.4 [fe] Lay out the home with `TwoColumns layout="sidebar"` (order, search and chips in `start`; alerts, empty state and cooks in `end`), the plain list as a card grid (`minmax(18rem, 1fr)`) from 64rem while `SortableCookList` stays one card per row, and remove the "Browse cuts" link from the home and its CLAUDE.md mention; verify with `CooksHomePage` tests (no "Browse cuts" link in the page, the grid class only on the plain list, the filters rendered before the cooks)
  Depends on: 1.1, 1.3
  Covers: Root address shows the home to a signed-in user / Signed-in user opens the root address
  Covers: Root address shows the home to a signed-in user / Browse cuts from the home
  Covers: Home lays out its controls beside the cooks on desktop / Single list while reordering
- [x] 1.5 [fe] Lay out the animal page with `TwoColumns layout="media"` (style selector and chart in `start`; cut list and "Add cut" in `end`) for animals with a drawing, the single list for custom animals; give `CutList` an optional `onActive(cutNumber | null)` on pointer enter/leave and focus/blur of each row, and pass the active cut to `ButcherChart highlight`; update the fe `CLAUDE.md` entries of `AnimalPage` and `CutList`; verify with `AnimalPage` tests (hovering and focusing a row marks its area, leaving clears it, a custom animal renders no `TwoColumns`)
  Depends on: 1.1
  Covers: A cut in the list marks its area on the chart / Hover a cut in the list
  Covers: A cut in the list marks its area on the chart / Focus a cut in the list
- [x] 1.6 [fe] Add the committed browser check `pnpm e2e:responsive-layout` (Playwright, `scripts/e2e/responsive-layout.mjs`, same setup as `e2e:harden-cooks`, documented in the fe `CLAUDE.md` Commands) that signs in, seeds cooks and checks at 375, 1000, 1280 and 1920 CSS pixels: frame and column widths, header links vs. menu links, the home grid vs. the reorder list, chart beside or above the list and sticky while the list scrolls; verify it prints `ok` for every check against a running be
  Depends on: 1.3, 1.4, 1.5
  Covers: Pages are laid out for the phone / Wide screen
  Covers: Pages are laid out for the phone / Frame stops growing
  Covers: Pages are laid out for the phone / Just under the breakpoint
  Covers: Frame has a main menu / Navigation in the menu on the phone
  Covers: Frame has a main menu / Account block only on desktop
  Covers: Frame offers navigation / Browse cuts from the header
  Covers: Frame offers navigation / No header links on the phone
  Covers: Pages can be laid out in two columns on desktop / Start column stays in view
  Covers: Home lays out its controls beside the cooks on desktop / Cards in a grid on desktop
  Covers: Home lays out its controls beside the cooks on desktop / One column on the phone
  Covers: Animal page lays out the chart beside the cuts on desktop / Chart beside the list
  Covers: Animal page lays out the chart beside the cuts on desktop / Chart above the list on the phone

## Workflow follow-up

- `/mra-verify add-responsive-layout` runs `/mra-qa-ui` (the change touches `ui_paths`) against the screenshots in `docs/prototypes/desktop-shell/`.
- Archive with `/mra-archive add-responsive-layout`; update the roadmap's slice 19 open points with the touch equivalent of hover tooltips.
