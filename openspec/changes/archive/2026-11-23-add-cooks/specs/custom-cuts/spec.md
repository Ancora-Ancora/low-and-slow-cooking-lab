# Spec Delta

## MODIFIED Requirements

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
