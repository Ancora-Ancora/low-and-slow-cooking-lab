# custom-cuts Specification

## Purpose

Lets a signed-in user add the animals and cuts the catalog lacks, as custom animals and custom cuts that only they see, and rename or delete them, without ever changing the catalog.

## Requirements

### Requirement: User adds a custom animal
The backend SHALL let a signed-in user add a custom animal with `POST /api/catalog/animals` and a name, answering `201` with the new animal. The animal SHALL get one butcher chart with no butchery style and no cuts.

#### Scenario: Add an animal
- **WHEN** a signed-in user adds the animal "Cinghiale"
- **THEN** the backend answers `201` with "Cinghiale" marked as custom
- **AND** it has one butcher chart with no butchery style and no cuts

### Requirement: User adds a custom cut
The backend SHALL let a signed-in user add a custom cut to any butcher chart they can see with `POST /api/catalog/charts/{chart}/cuts` and a name, answering `201` with the new cut. The cut SHALL have no area and SHALL take the cut number after the highest number the chart has ever had for that user.

#### Scenario: Add a cut to a catalog chart
- **WHEN** a signed-in user adds the cut "Spider steak" to the American beef butcher chart, whose last cut is number 31
- **THEN** the backend answers `201` with "Spider steak" as cut number 32, custom and without an area

#### Scenario: First cut of a custom animal
- **WHEN** a signed-in user adds the cut "Coscia" to the butcher chart of their custom animal "Cinghiale"
- **THEN** "Coscia" is cut number 1

#### Scenario: Chart of another user
- **WHEN** a signed-in user adds a cut to the butcher chart of another user's custom animal
- **THEN** the backend answers `404` with Problem Details

### Requirement: Cut numbers are never reused
A cut number that a user's custom cut has had in a butcher chart SHALL never be given to another of that user's custom cuts in that chart, also after the cut is deleted.

#### Scenario: Add after a delete
- **WHEN** a signed-in user deletes their custom cut number 32 of a chart and then adds a new cut to it
- **THEN** the new cut is number 33

### Requirement: Additions are visible only to their user
A custom animal, its butcher chart and a custom cut SHALL be visible only to the user who added them. For any other user the backend SHALL answer as if they did not exist.

#### Scenario: Another user reads a custom cut
- **WHEN** a signed-in user reads a custom cut that another user added
- **THEN** the backend answers `404` with Problem Details

#### Scenario: Another user lists the animals
- **WHEN** one user has added "Cinghiale" and another signed-in user lists the animals
- **THEN** "Cinghiale" is not in the list

### Requirement: Names are checked for duplicates
A name SHALL be a duplicate when, ignoring letter case and spacing, it equals a name or synonym, in any interface language, of an animal the user can see (for an animal) or of a cut of the same butcher chart (for a cut). Adding or renaming with a duplicate name SHALL be refused with `409` Problem Details naming the existing animal or cut.

#### Scenario: Cut with the English name of a catalog cut
- **WHEN** a signed-in user adds the cut "brisket " to the Italian beef butcher chart, which has "Punta di petto" with the English name "Brisket"
- **THEN** the backend answers `409` with Problem Details naming "Punta di petto"

#### Scenario: Animal with the English name of a catalog animal
- **WHEN** a signed-in user adds the animal "Beef"
- **THEN** the backend answers `409` with Problem Details naming the catalog animal beef

#### Scenario: Same name in another chart
- **WHEN** a signed-in user who has the custom cut "Spider steak" in the American beef butcher chart adds "Spider steak" to the Italian beef butcher chart
- **THEN** the backend answers `201`

### Requirement: Names have a valid length
The name of a custom animal or cut, without leading and trailing spaces, SHALL be 1 to 60 characters long, and SHALL be kept as the user wrote it, trimmed. Any other name SHALL be refused with `422` Problem Details.

#### Scenario: Blank name
- **WHEN** a signed-in user adds a cut named "   "
- **THEN** the backend answers `422` with Problem Details

#### Scenario: Name kept as written
- **WHEN** a signed-in user adds the animal "  Cinghiale "
- **THEN** the animal is named "Cinghiale" in every interface language

### Requirement: User renames an addition
The backend SHALL let a user rename their custom animal or custom cut with `PATCH` on it and a new name, answering `200`. A renamed cut SHALL keep its cut number. Renaming a catalog animal or cut SHALL be refused with `403` Problem Details.

#### Scenario: Fix a typo
- **WHEN** a signed-in user renames their custom cut number 32 "Spidr steak" to "Spider steak"
- **THEN** the backend answers `200` and the cut is "Spider steak", still number 32

### Requirement: User deletes an addition
The backend SHALL let a user delete their custom cut, or their custom animal together with its butcher chart and cuts, with `DELETE` on it, answering `204`. Deleting a catalog animal or cut SHALL be refused with `403` Problem Details. Deleting a custom cut used by a cook, or a custom animal any of whose cuts is used by a cook, SHALL be refused with `409` Problem Details giving the number of cooks that use it, and SHALL delete nothing.

#### Scenario: Delete a custom animal
- **WHEN** a signed-in user deletes their custom animal "Cinghiale", which has the cut "Coscia"
- **THEN** the backend answers `204`
- **AND** neither "Cinghiale" nor "Coscia" can be read any more

#### Scenario: Delete a catalog cut
- **WHEN** a signed-in user deletes a catalog cut
- **THEN** the backend answers `403` with Problem Details

#### Scenario: Delete a custom cut used by cooks
- **WHEN** a signed-in user deletes their custom cut "Spider steak", which two of their cooks use
- **THEN** the backend answers `409` with Problem Details giving 2 cooks
- **AND** "Spider steak" can still be read

#### Scenario: Delete a custom animal whose cut is used
- **WHEN** a signed-in user deletes their custom animal "Cinghiale", whose cut "Coscia" one cook uses
- **THEN** the backend answers `409` with Problem Details giving 1 cook
- **AND** "Cinghiale" and "Coscia" can still be read

### Requirement: Additions go with their user
When a user record is deleted, the backend SHALL delete that user's custom animals and custom cuts with it.

#### Scenario: User deleted
- **WHEN** the user record of a user who added "Cinghiale" is deleted
- **THEN** "Cinghiale" and its cuts no longer exist

### Requirement: Pages offer adding, renaming and deleting
The animals page SHALL offer "Add animal", an animal's page SHALL offer "Add cut" for the shown butcher chart, and a custom cut's page SHALL offer "Rename" and "Delete". Each add or rename SHALL ask for one name. When a name is a duplicate, the page SHALL say so and offer to open the existing animal or cut. When a delete is refused because cooks use the addition, the page SHALL say how many cooks use it.

#### Scenario: Add a cut from the chart page
- **WHEN** a signed-in user on the American beef page chooses "Add cut" and enters "Spider steak"
- **THEN** "Spider steak" appears last in the list of cuts with its number

#### Scenario: Duplicate offered as a link
- **WHEN** a signed-in user on the Italian beef page adds the cut "Brisket"
- **THEN** the page says the cut already exists and offers to open "Punta di petto"

#### Scenario: Delete from the cut page
- **WHEN** a signed-in user chooses "Delete" on the page of their custom cut "Spider steak" and confirms
- **THEN** the page of its animal is shown without "Spider steak"

#### Scenario: No rename on a catalog cut
- **WHEN** a signed-in user opens the page of a catalog cut
- **THEN** the page offers neither "Rename" nor "Delete"

#### Scenario: Delete refused on the cut page
- **WHEN** a signed-in user chooses "Delete" on the page of their custom cut "Spider steak", which two cooks use, and confirms
- **THEN** the page stays on "Spider steak" and says that 2 cooks use it
