# Proposal

## Why

The app exists to keep, for each **cut**, the ways it has been cooked. `add-user-accounts` gave it users and `add-meat-catalog` gave it cuts; this third change (`add-user-accounts`, `add-meat-catalog`, `add-cooks`) brings the **cook** itself: one way of cooking a cut, owned by one user, with its parameters and notes, kept up to date each time it is cooked again (GLOSSARY). Per ADR-0008 a cook references a catalog cut or one of its user's custom cuts through a single foreign key to `cuts`, and per ADR-0006 every cook belongs to exactly one user.

## What Changes

- **Cooks.** A signed-in user can create, read, edit and delete their cooks. A cook has a cut (required), an optional name (the cut's name when empty), a **cooking method** (required, free text), optional cooking temperature, cooking time, final core temperature, weight and notes, an optional **rating** from 1 to 5, a **last cooked** day and a **favorite** flag. Several phases of a cook go in its notes. Only its user sees a cook.
- **Cooked again.** "Cooked again" on a cook records the day it was cooked (today by default) and may update its rating and notes at the same time. Last cooked moves only forward, and only through this action: editing a cook never moves it. A cook keeps no history of earlier cookings.
- **Home with the user's cooks.** The home lists the user's cooks as cards (name, cut and animal, method, rating, last cooked, the animal's sprite). Three orders, remembered on the device: the **custom order** (default: favorites first, then the others, each group in the order the user sets by dragging or with move up/down), last cooked, and rating. A search field (name, cut and its synonyms, animal, method, notes) and filter chips for animal and method narrow the list. With no cooks the home invites the user to create the first one.
- **Creating a cook.** A floating "+" opens a pick flow: the animals page in pick mode (each animal shown by its butcher chart in miniature), then the animal's butcher chart where tapping a cut, or a row of its list, picks it (adding a custom cut stays possible), then the cook form with that cut. A cut page also offers "New cook with this cut".
- **Animals page.** `/animals` shows each catalog animal by its butcher chart in miniature, in the session's butchery style, instead of its sprite; custom animals keep the generic sprite.
- **Cut page.** A cut's page lists the user's cooks of that cut, by last cooked, and offers "New cook with this cut".
- **Cuts in use.** A custom cut, or a custom animal any of whose cuts, is used by a cook cannot be deleted; the answer says how many cooks use it. A cook's cut can be changed when editing it.
- **Cooking methods.** The method field suggests the methods the user already used plus a translated starter list. Methods that differ only in letter case or spacing are the same method, and a cook is saved with the spelling the user already has.
- **Keep the screen awake.** On a cook's page the screen stays on while the page is visible, through the Screen Wake Lock API (research note `docs/research/2026-11-19-screen-wake-lock-support.md`), with a toggle to switch it off; where the device cannot keep it on, the toggle says so.
- **Display units.** Cooks are stored in °C and kg. Each user chooses metric or US units (°F and lb) in the account menu; the choice is saved on the user like the interface language and starts as metric.

## Capabilities

### New Capabilities

- `cooks`: a user's cooks, their fields, rating, favorite, last cooked and "cooked again", the cook API, the home list with its orders, search and filters, the pick flow and cook pages, cooking methods and their suggestions, and keeping the screen awake on a cook's page.
- `display-units`: the user's choice between metric and US units, and how cook values are shown and entered in that choice.

### Modified Capabilities

- `app-shell`: the home shows the user's cooks instead of the empty greeting; the account menu gains the units selector.
- `meat-catalog`: the animals page shows butcher chart miniatures instead of sprites; a cut's page lists the user's cooks of that cut and offers "New cook with this cut".
- `custom-cuts`: deleting an addition used by a cook is refused.
- `user-accounts`: the current user carries the display units, and `PATCH /api/me` can set them.

## Impact

- **Repos:** `be` and `fe` (`fe` depends on `be`). The fe↔be contract gains the cook endpoints, the cook-order endpoint, the method suggestions, the `409` on deleting an addition in use, and `units` on `/api/me`, all in the committed OpenAPI document (ADR-0005).
- **be:** a new `cooks` feature package under `protected_router`; a `cooks` table with a foreign key to `cuts` that refuses deleting a cut in use (`ON DELETE NO ACTION`, design D1) and to `users` (`ON DELETE CASCADE`), its search keys and order position; a `units` column on `users`; the catalog delete paths check cooks first.
- **fe:** a new `cooks` feature (home list, cook page, form, cooked-again dialog, pick flow, wake lock), the animals page and cut page changes in `catalog`, the units selector in the account menu, a units conversion module in `shared/`, and new translation keys.
- **Release check:** a manual test of the wake lock on Chrome Android with the app installed (the research note found no source for it).
- **Out of scope:**
  - a history of cookings, photos, timers and alarms;
  - structured cooking phases;
  - sharing cooks between users;
  - a managed list of cooking methods (renaming or merging methods);
  - the ADR-0008 release migration that folds a custom cut into a new catalog cut (not needed until a release adds catalog cuts).
