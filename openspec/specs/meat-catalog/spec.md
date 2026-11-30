# meat-catalog Specification

## Purpose

Gives the app its closed catalog of animals, butchery styles, butcher charts and cuts, served read-only by the backend, and lets a signed-in user browse it through the animals, butcher chart and cut pages with their drawings.

## Requirements

### Requirement: Catalog holds eight butcher charts
The catalog SHALL hold the animals beef, pork, lamb and chicken, the butchery styles Italian and American, and one butcher chart for each pair of those animals and styles. Each butcher chart SHALL have its cuts, numbered from 1 without gaps: first the cuts with an area, then its composite cuts, then its offal, and its whole animal last.

#### Scenario: Charts of an animal
- **WHEN** a signed-in user lists the animals
- **THEN** beef, pork, lamb and chicken are catalog animals
- **AND** each of them has an Italian and an American butcher chart

#### Scenario: Cut numbers have no gaps
- **WHEN** a signed-in user reads any catalog butcher chart
- **THEN** its catalog cut numbers run from 1 to the number of its catalog cuts

### Requirement: Catalog names exist in every interface language
Every catalog animal, butchery style and cut SHALL have a name in Italian and a name in English. A catalog cut MAY have search synonyms in either language.

#### Scenario: Names of a catalog cut
- **WHEN** a signed-in user reads a catalog cut
- **THEN** the answer has its Italian name, its English name and its synonyms in each language

### Requirement: Catalog changes only with a release
The catalog SHALL be created and changed only by the backend's migrations. No API request SHALL add, rename or delete a catalog animal, butchery style, butcher chart or cut.

#### Scenario: Catalog after migrating an empty database
- **WHEN** the migrations run on an empty database
- **THEN** the catalog holds the eight butcher charts with all their cuts

#### Scenario: Rename a catalog cut
- **WHEN** a signed-in user asks to rename a catalog cut
- **THEN** the backend answers `403` with Problem Details
- **AND** the cut keeps its name

### Requirement: Backend lists the animals
The backend SHALL answer `GET /api/catalog/animals`, for a signed-in user, with `200` and the catalog animals followed by the user's custom animals, each with its names, whether it is custom, and its butcher charts with their butchery styles.

#### Scenario: List the animals with a custom animal
- **WHEN** a signed-in user who added the custom animal "Cinghiale" lists the animals
- **THEN** the four catalog animals come first, then "Cinghiale" marked as custom
- **AND** "Cinghiale" has one butcher chart with no butchery style

#### Scenario: Animals without a session
- **WHEN** a request without a session asks for `GET /api/catalog/animals`
- **THEN** the backend answers `401` with Problem Details

### Requirement: Backend serves a butcher chart with its cuts
The backend SHALL answer `GET /api/catalog/charts/{chart}` with `200`, the chart's animal and butchery style, and all its cuts the user can see in cut-number order, each with its number, names, synonyms, whether it is custom, and whether it has an area on the picture. It SHALL answer `404` for a chart the user cannot see.

#### Scenario: Chart with composite cuts, offal and the whole animal
- **WHEN** a signed-in user reads the Italian chicken butcher chart
- **THEN** its cuts come in cut-number order
- **AND** the cuts with an area come first, then the composite cuts, then the offal, and the whole chicken last
- **AND** only the cuts of the first group are marked as having an area

#### Scenario: Unknown chart
- **WHEN** a signed-in user reads a butcher chart that does not exist
- **THEN** the backend answers `404` with Problem Details

### Requirement: Backend serves one cut
The backend SHALL answer `GET /api/catalog/cuts/{cut}` with `200` and the cut's number, names, synonyms, whether it is custom, whether it has an area, and its butcher chart with animal and butchery style. It SHALL answer `404` for a cut the user cannot see.

#### Scenario: Read a catalog cut
- **WHEN** a signed-in user reads the catalog cut "Punta di petto" of the Italian beef butcher chart
- **THEN** the answer names its cut number, the animal beef and the Italian butchery style

#### Scenario: Unknown cut
- **WHEN** a signed-in user reads a cut that does not exist
- **THEN** the backend answers `404` with Problem Details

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

### Requirement: Animal page shows a butcher chart and its cuts
An animal's page SHALL show a selector of its butchery styles, the butcher chart of the selected style with every cut that has an area tappable, and the list of all the chart's cuts in cut-number order, each with number and name. Choosing a cut, on the picture or in the list, SHALL open the cut's page.

#### Scenario: Tap an area of the chart
- **WHEN** a signed-in user on the beef page with the Italian style taps the area numbered with the cut "Punta di petto"
- **THEN** the page of "Punta di petto" is shown

#### Scenario: Cuts with no area are in the list
- **WHEN** a signed-in user is on the beef page with the Italian style
- **THEN** the list shows every cut of that chart, the offal and the whole animal included

### Requirement: Butchery style choice lasts for the session
The animal page SHALL open on the butchery style last chosen in the current browser session, and on the style of the interface language otherwise (Italian for Italian, American for English).

#### Scenario: Style kept across animals
- **WHEN** a signed-in user picks the American style on the beef page and then opens the pork page
- **THEN** the pork page shows the American butcher chart

#### Scenario: First style follows the interface language
- **WHEN** a signed-in user with the English interface opens the beef page for the first time in a browser session
- **THEN** the American butcher chart is shown

### Requirement: Custom animal page shows only the list
The page of a custom animal SHALL show no butchery style selector and no picture, only the list of its cuts in cut-number order.

#### Scenario: Open a custom animal
- **WHEN** a signed-in user opens the page of their custom animal "Cinghiale"
- **THEN** the list of its cuts is shown with no picture and no style selector

### Requirement: Composite cuts show their parts
A catalog composite cut SHALL be made of two or more cuts of its own butcher chart. The backend SHALL name a cut's parts whenever it answers with the cut, and the cut page of a composite cut SHALL show its butcher chart with the areas of all its parts highlighted.

#### Scenario: Parts of a composite cut
- **WHEN** a signed-in user reads the composite cut "Coscia" of the Italian chicken butcher chart
- **THEN** the answer names "Sovraccoscia" and "Fuso" as its parts

#### Scenario: Composite cut page
- **WHEN** a signed-in user opens the page of "Coscia" of the Italian chicken butcher chart
- **THEN** the chart is shown with the areas of "Sovraccoscia" and "Fuso" highlighted

### Requirement: Cut page describes the cut
The page of a cut SHALL show its name in the interface language, its cut number, its animal, its butchery style when it has one, and its synonyms. When the cut has an area, the page SHALL show its butcher chart with that area highlighted.

#### Scenario: Cut with an area
- **WHEN** a signed-in user opens the page of "Punta di petto"
- **THEN** the Italian beef butcher chart is shown with that cut's area highlighted

#### Scenario: Cut page of an unknown cut
- **WHEN** a signed-in user opens the page of a cut that does not exist
- **THEN** the error page shows `404`

### Requirement: Butcher chart drawings match the catalog
Every catalog butcher chart SHALL have a drawing in which each cut with an area has exactly one area marked with its cut number. The frontend's test suite SHALL fail when a drawing has an area whose number is not a cut of that chart, or when a cut that should have an area has none.

#### Scenario: Drawing with an unknown number
- **WHEN** the Italian beef drawing has an area marked with a number that is not one of its cuts
- **THEN** the frontend's test suite fails

#### Scenario: Cut without its area
- **WHEN** a cut of the Italian beef butcher chart that should have an area has none in the drawing
- **THEN** the frontend's test suite fails

### Requirement: Drawings follow the theme
The animal sprites and the butcher chart drawings SHALL take their colours from the theme, so they show in the light and in the dark theme with the theme's colours.

#### Scenario: Chart in dark mode
- **WHEN** the device prefers a dark colour scheme and a butcher chart is shown
- **THEN** the chart is drawn with the dark theme's chart colours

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

### Requirement: Animal page lays out the chart beside the cuts on desktop
On screens 64rem wide or wider an animal's page SHALL be laid out in two columns (see `app-shell`, *Pages can be laid out in two columns on desktop*): the butchery style selector and the butcher chart in the wider start column, which stays in view while the list scrolls, and the list of cuts with "Add cut" in the end column. A custom animal's page, which has no chart, SHALL keep its list in a single column.

#### Scenario: Chart beside the list
- **WHEN** a signed-in user opens the beef page in a window 1280 CSS pixels wide
- **THEN** the butcher chart is beside the list of cuts
- **AND** it stays in view while the user scrolls the list to its last cut

#### Scenario: Chart above the list on the phone
- **WHEN** a signed-in user opens the beef page in a window 375 CSS pixels wide
- **THEN** the butcher chart is above the list of cuts

### Requirement: A cut in the list marks its area on the chart
While the pointer is over a cut in an animal page's list, or the focus is on it, the page SHALL mark that cut's area on the butcher chart as it marks a highlighted cut, and SHALL remove the mark when the pointer or the focus leaves it. A cut with no area marks nothing.

#### Scenario: Hover a cut in the list
- **WHEN** a signed-in user on the beef page with the Italian style moves the pointer over "Punta di petto" in the list
- **THEN** the area of "Punta di petto" is marked on the chart
- **AND** the mark goes when the pointer leaves the row

#### Scenario: Focus a cut in the list
- **WHEN** a signed-in user on the beef page moves the keyboard focus to a cut of the list that has an area
- **THEN** that cut's area is marked on the chart
