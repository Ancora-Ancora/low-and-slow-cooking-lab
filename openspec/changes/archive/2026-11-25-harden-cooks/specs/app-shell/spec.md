# Spec Delta

## ADDED Requirements

### Requirement: Account menu closes like a menu
An open account menu SHALL close when the user presses Escape, moving the focus back to the control that opens it; when the user clicks or taps outside it; and when the focus moves out of it.

#### Scenario: Escape closes the menu
- **WHEN** a signed-in user opens the account menu and presses Escape
- **THEN** the menu is closed
- **AND** the focus is on the control that opens the account menu

#### Scenario: Click outside closes the menu
- **WHEN** a signed-in user opens the account menu and clicks the page outside it
- **THEN** the menu is closed

#### Scenario: Focus leaving closes the menu
- **WHEN** a signed-in user opens the account menu and moves the focus with Tab past its last control
- **THEN** the menu is closed
