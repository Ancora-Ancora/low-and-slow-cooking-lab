# What is the desktop shell of add-responsive-layout?

- Verdict: variant B: on desktop the navigation links "My cooks" and "Browse cuts" sit in the header (the current one underlined), and the ≡ menu keeps only the account block (name, language, units, sign out); on the phone the ≡ menu holds both, navigation on top. Animal page: butcher chart sticky in the left column (3fr), cut list and "Add cut" in the right one (2fr); hovering or focusing a cut in the list highlights its area on the chart. Home: order, search and filter chips in a sticky left column (16rem), cooks as a card grid (`minmax(18rem, 1fr)`), back to a single list in the custom order where reordering is offered; "Browse cuts" leaves the home; the floating "New cook" stays. One breakpoint at 64rem: below it today's 30rem phone column, above it a frame up to 75rem; pages that do not opt in to the wide layout keep a centred 30rem column under a full-width header. Space above the content: 1rem on the phone, 1.5rem on desktop.
- Why: on desktop the navigation is always in view and one click away, without opening a menu; the account is used rarely, so it stays behind ≡. Rejected: A (≡ only, navigation hidden on desktop too) and C (a sidebar with navigation and account, which takes a fixed column from the content).
- Branch: fe `prototype/desktop-shell` at `a90351e`
- Screens:
  - `/` - home: filter column and card grid on desktop (list while reordering); single column on the phone; no "Browse cuts" link
  - `/` with the menu open - ≡ menu: account block only on desktop; My cooks, Browse cuts, then the account block on the phone
  - `/animals/:animalId` - animal page: sticky chart left, cut list right, list hover highlights the chart area; unchanged on the phone
  - `/cooks/:cookId` - a page that does not opt in: full-width header with the nav links, content in a centred 30rem column
- Screenshots: `docs/prototypes/desktop-shell/1-home-desktop.png`, `1-home-mobile.png`, `2-home-reorder-desktop.png`, `3-menu-desktop.png`, `3-menu-mobile.png`, `4-animal-desktop.png`, `4-animal-mobile.png`, `5-cook-desktop.png`
- Recorded as: carried decision for `add-responsive-layout`
