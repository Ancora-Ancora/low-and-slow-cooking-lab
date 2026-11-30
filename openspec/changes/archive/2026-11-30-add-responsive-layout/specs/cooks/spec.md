## ADDED Requirements

### Requirement: Home lays out its controls beside the cooks on desktop
On screens 64rem wide or wider the home SHALL be laid out in two columns (see `app-shell`, *Pages can be laid out in two columns on desktop*): the order choice, the search field and the filter chips in a narrow side column, and the cooks in the main column as a grid of cards, as many per row as fit. While the home offers reordering, the cooks SHALL stay a single list, one card per row.

#### Scenario: Cards in a grid on desktop
- **WHEN** a signed-in user with six cooks opens the home in the last cooked order in a window 1280 CSS pixels wide
- **THEN** the order choice, search field and chips are in a column beside the cooks
- **AND** more than one card is shown on the same row

#### Scenario: Single list while reordering
- **WHEN** a signed-in user opens the home in the custom order with no search text and no filter in a window 1280 CSS pixels wide
- **THEN** the cooks are one card per row, with their move controls

#### Scenario: One column on the phone
- **WHEN** a signed-in user opens the home in a window 375 CSS pixels wide
- **THEN** the order choice, search field and chips are above the cooks, one card per row
