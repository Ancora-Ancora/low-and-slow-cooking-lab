# Spec Delta

## MODIFIED Requirements

### Requirement: Animals page shows every animal
The frontend SHALL show at `/animals`, to a signed-in user, every animal the user can see as a tappable tile with its name in the interface language: catalog animals first, each shown by its butcher chart in miniature in the session's butchery style, then custom animals with a generic sprite. Choosing a tile SHALL open that animal's page.

#### Scenario: Open an animal
- **WHEN** a signed-in user on `/animals` chooses "Manzo"
- **THEN** the beef page is shown

#### Scenario: Custom animal tile
- **WHEN** a signed-in user who added "Cinghiale" opens `/animals`
- **THEN** "Cinghiale" is shown after the catalog animals with the generic sprite

#### Scenario: Animals page signed out
- **WHEN** a person who is not signed in opens `/animals`
- **THEN** the welcome page is shown

#### Scenario: Miniature in the session's style
- **WHEN** a signed-in user who picked the American style in this browser session opens `/animals`
- **THEN** the beef tile shows the American beef butcher chart in miniature

## ADDED Requirements

### Requirement: Cut page lists the user's cooks of the cut
The page of a cut SHALL list, under "Your cooks", the user's cooks of that cut by last cooked (latest first), each opening its cook's page, and SHALL offer "New cook with this cut", which opens the cook form with that cut.

#### Scenario: Cooks of a cut
- **WHEN** a signed-in user with two cooks of "Punta di petto" opens its page
- **THEN** "Your cooks" lists both, the one cooked most recently first

#### Scenario: Cut with no cooks
- **WHEN** a signed-in user opens the page of a cut they never cooked
- **THEN** "Your cooks" says there are none yet

#### Scenario: New cook from the cut page
- **WHEN** a signed-in user chooses "New cook with this cut" on the page of "Punta di petto"
- **THEN** the new-cook form is shown with the cut "Punta di petto"

### Requirement: Pick mode chooses a cut instead of opening it
In pick mode the animals page and the animal page SHALL keep pick mode when moving between them, choosing a cut SHALL open the cook form with that cut instead of the cut's page, and the pages SHALL say that a cut is being picked for a new cook.

#### Scenario: Pick mode survives the animal page
- **WHEN** a signed-in user in pick mode opens the beef page and switches to the American style
- **THEN** the page is still in pick mode

#### Scenario: Add a cut while picking
- **WHEN** a signed-in user in pick mode adds the cut "Spider steak" to the American beef butcher chart and chooses it in the list
- **THEN** the new-cook form is shown with the cut "Spider steak"
