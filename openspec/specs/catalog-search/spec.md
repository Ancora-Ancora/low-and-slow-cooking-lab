# catalog-search Specification

## Purpose

Lets a signed-in user find any animal or cut they can see by a part of any of its names or synonyms, in any interface language, and add what the search does not find.

## Requirements

### Requirement: Backend searches animals and cuts
The backend SHALL answer `GET /api/catalog/search?q=<text>`, for a signed-in user, with `200` and the animals and the cuts the user can see whose name or synonym, in any interface language, contains the text. Letter case, spacing and accents SHALL not matter. Animals SHALL come before cuts, and each cut SHALL come with its animal and butchery style.

#### Scenario: Search by a synonym in the other language
- **WHEN** a signed-in user with the Italian interface searches "brisket"
- **THEN** the results include the cut "Punta di petto" of the Italian beef butcher chart

#### Scenario: Search by part of a name, ignoring accents
- **WHEN** a signed-in user searches "PÉTTO"
- **THEN** the results include "Punta di petto"

#### Scenario: Animals first
- **WHEN** a signed-in user searches "manzo"
- **THEN** the animal beef comes before any cut in the results

#### Scenario: Custom cuts are found only by their user
- **WHEN** one user has the custom cut "Spider steak" and another signed-in user searches "spider steak"
- **THEN** the other user's results do not include it

### Requirement: Search reports an exact match
The search answer SHALL say whether one of its results has a name or synonym equal to the searched text, ignoring letter case and spacing.

#### Scenario: No exact match
- **WHEN** a signed-in user searches "cinghiale" and has no animal or cut with that name
- **THEN** the answer says there is no exact match

### Requirement: Search text has a valid length
The search text, without leading and trailing spaces, SHALL be 1 to 60 characters long. Any other text SHALL be refused with `422` Problem Details.

#### Scenario: Empty search
- **WHEN** a signed-in user searches with an empty text
- **THEN** the backend answers `422` with Problem Details

### Requirement: Animals page searches while typing
The animals page SHALL have a search field. While the user types, the page SHALL show the results for the current text, each in the interface language, and a cut together with its animal and butchery style. Choosing a result SHALL open its page.

#### Scenario: Results while typing
- **WHEN** a signed-in user types "petto" in the search field
- **THEN** "Punta di petto · Manzo · Italiano" is shown among the results

#### Scenario: Open a result
- **WHEN** a signed-in user chooses a cut among the results
- **THEN** that cut's page is shown

### Requirement: Search offers to add what it does not find
When no result is an exact match, the search SHALL offer to add the searched text as a custom animal, or as a custom cut of an animal and butchery style the user picks from a list of the butcher charts they can see.

#### Scenario: Add a searched animal
- **WHEN** a signed-in user searches "cinghiale", finds no exact match and chooses to add it as an animal
- **THEN** the custom animal "cinghiale" is added and its page is shown

#### Scenario: Add a searched cut
- **WHEN** a signed-in user searches "spider steak", chooses to add it as a cut and picks beef with the American style
- **THEN** the custom cut "spider steak" is added to the American beef butcher chart and its page is shown

#### Scenario: Exact match offers no adding
- **WHEN** a signed-in user searches "punta di petto"
- **THEN** the search offers no adding
