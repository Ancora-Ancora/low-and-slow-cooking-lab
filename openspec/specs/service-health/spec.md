# service-health Specification

## Purpose

Lets a person or a client check whether the backend is alive, both through the API and on a status page in the frontend.

## Requirements

### Requirement: Health endpoint reports liveness
The backend SHALL answer `GET /api/health` with status `200` and the JSON body `{"status":"ok"}` whenever the backend process is running. The response SHALL NOT depend on any other system.

#### Scenario: Backend is running
- **WHEN** a client sends `GET /api/health` to a running backend
- **THEN** the response status is `200`
- **AND** the response body is the JSON object `{"status":"ok"}`

### Requirement: Status page shows a healthy backend
The frontend SHALL show a status page that calls the health endpoint on load and reports the backend as up when the response is `200` with `status` equal to `"ok"`.

#### Scenario: Backend answers ok
- **WHEN** the status page loads and `GET /api/health` returns `200` with `{"status":"ok"}`
- **THEN** the page shows that the backend is up

### Requirement: Status page shows an unhealthy backend
The frontend SHALL report a readable error on the status page when the health endpoint answers with a non-2xx status other than `502`, `503` or `504`, or a `200` body whose `status` is not `"ok"`.

#### Scenario: Backend answers with an error status
- **WHEN** the status page loads and `GET /api/health` returns a non-2xx status other than `502`, `503` or `504`
- **THEN** the page shows an error that includes the status code

#### Scenario: Backend answers with an unexpected body
- **WHEN** the status page loads and `GET /api/health` returns `200` with a body whose `status` is not `"ok"`
- **THEN** the page shows an error saying the response was unexpected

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
