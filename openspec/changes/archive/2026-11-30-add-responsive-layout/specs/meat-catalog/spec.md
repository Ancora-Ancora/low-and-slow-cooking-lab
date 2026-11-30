## ADDED Requirements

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
