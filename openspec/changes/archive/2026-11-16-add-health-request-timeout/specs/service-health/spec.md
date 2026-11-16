# Spec Delta

## MODIFIED Requirements

### Requirement: Status page shows an unreachable backend
The frontend SHALL report that the backend is unreachable when the health request fails before any response arrives, when no response arrives within 5 seconds of sending it, or when the proxy in front of the backend answers `502`, `503` or `504`.

#### Scenario: Network failure
- **WHEN** the status page loads and the request to `/api/health` fails with a network error
- **THEN** the page shows that the backend is unreachable

#### Scenario: Proxy reports backend unreachable
- **WHEN** the status page loads and `GET /api/health` returns `502`, `503` or `504`
- **THEN** the page shows that the backend is unreachable

#### Scenario: Request times out
- **WHEN** the status page has sent `GET /api/health` and no response has arrived 5 seconds later
- **THEN** the page shows that the backend is unreachable

### Requirement: Status page shows a pending check
The frontend SHALL show that the check is in progress while the health request has not yet completed and has not yet timed out.

#### Scenario: Request in flight
- **WHEN** the status page has sent `GET /api/health` and no response has arrived yet, and fewer than 5 seconds have passed
- **THEN** the page shows that the check is in progress
