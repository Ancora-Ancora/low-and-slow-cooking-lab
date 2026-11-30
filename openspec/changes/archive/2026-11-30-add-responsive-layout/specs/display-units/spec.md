## RENAMED Requirements

- FROM: `### Requirement: Account menu sets the display units`
- TO: `### Requirement: Main menu sets the display units`

## MODIFIED Requirements

### Requirement: Main menu sets the display units
The main menu SHALL offer a units selector with "Metric (°C, kg)" and "US (°F, lb)", showing the user's current choice. Choosing one SHALL save it on the user and apply it at once to every page.

#### Scenario: Switch to US units
- **WHEN** a signed-in user chooses "US (°F, lb)" in the main menu
- **THEN** the cook pages show temperatures in °F and weights in lb
- **AND** the choice is still in effect after signing in on another device
