# Spec Delta

## MODIFIED Requirements

### Requirement: Root address shows the home to a signed-in user
The frontend SHALL show the home page at the root address `/` to a signed-in user. The home SHALL list the user's cooks (see the `cooks` capability), offer a floating "New cook" button and a "Browse cuts" action that opens `/animals`.

#### Scenario: Signed-in user opens the root address
- **WHEN** a signed-in user opens `/`
- **THEN** the home page is shown with the user's cooks

#### Scenario: Browse cuts from the home
- **WHEN** a signed-in user on the home page chooses "Browse cuts"
- **THEN** the animals page is shown at `/animals`

### Requirement: Frame has an account menu
For a signed-in user the frame SHALL show an account menu with the user's display name, the language selector, the units selector and "Sign out". Signing out SHALL end the session and leave the person on the welcome page.

#### Scenario: Sign out from the menu
- **WHEN** a signed-in user chooses "Sign out" in the account menu
- **THEN** the session is ended
- **AND** the welcome page is shown

#### Scenario: No account menu when signed out
- **WHEN** a person who is not signed in is on the welcome page
- **THEN** the frame shows no account menu

#### Scenario: Units selector in the menu
- **WHEN** a signed-in user opens the account menu
- **THEN** it shows the units selector with the user's current choice
