# Spec Delta

## ADDED Requirements

### Requirement: Retry page when the backend is unreachable
When the frontend opens while the device is online but the backend cannot be reached, the frontend SHALL show the retry page instead of an error page, saying in the active language that the service cannot be reached right now and offering to retry. A retry that reaches the backend SHALL show the page that was opened.

#### Scenario: Backend down behind the proxy
- **WHEN** a signed-in user opens the app while the device is online and the proxy answers `502` for the backend
- **THEN** the page says the service is unreachable and offers to retry
- **AND** no error page is shown

#### Scenario: Retry after the backend is back
- **WHEN** the retry page for an unreachable backend is shown, the backend comes back and the user chooses retry
- **THEN** the page that was opened is shown

#### Scenario: Device offline keeps the offline text
- **WHEN** the app is opened while the device has no network
- **THEN** the page says the app needs a connection and offers to retry
