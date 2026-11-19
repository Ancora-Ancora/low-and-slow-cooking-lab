# Spec Delta

## MODIFIED Requirements

### Requirement: Root address shows the home to a signed-in user
The frontend SHALL show the home page at the root address `/` to a signed-in user. Until cooks exist, the home SHALL greet the user by their display name, say that there are no cooks yet, and offer a "Browse cuts" action that opens `/animals`.

#### Scenario: Signed-in user opens the root address
- **WHEN** a signed-in user named "Matteo" opens `/`
- **THEN** the home page is shown with a greeting that includes "Matteo"

#### Scenario: Browse cuts from the home
- **WHEN** a signed-in user on the home page chooses "Browse cuts"
- **THEN** the animals page is shown at `/animals`
