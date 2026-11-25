# installable-app Specification

## Purpose
Lets a person add the frontend to their phone's home screen and open it like an app, and tells them plainly when the network is missing instead of showing a browser error.

## Requirements

### Requirement: App can be installed
The frontend SHALL publish a web app manifest with the app's name, a short name, theme and background colours, a standalone display mode, the start address `/`, and icons of 192 and 512 pixels including a maskable one, and SHALL register a service worker, so that supporting browsers offer to install it.

#### Scenario: Manifest is published
- **WHEN** a browser loads any page of the frontend
- **THEN** the page links a web app manifest with `display` equal to `standalone`, `start_url` equal to `/`, and icons of 192 and 512 pixels, one of them maskable

### Requirement: Offline page replaces browser errors
When a page of the frontend is opened while the network is unavailable, the frontend SHALL show its own offline page, in the active language, that says the app needs a connection and offers to retry.

#### Scenario: Open the app offline
- **WHEN** an installed app is opened while the device has no network
- **THEN** the offline page is shown instead of the browser's error page

### Requirement: No API data is kept offline
The frontend SHALL NOT keep `/api` responses for offline use: every `/api` request SHALL go to the network.

#### Scenario: API call while offline
- **WHEN** a page calls an `/api` endpoint while the device has no network
- **THEN** the call fails as a network failure instead of answering with a stored response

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
