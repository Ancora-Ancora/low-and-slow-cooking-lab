# request-correlation Specification

## Purpose

Lets a person tie a single HTTP request to everything the backend logged while handling it, through a request identifier echoed on every response.

## Requirements

### Requirement: Every response carries a request identifier
The backend SHALL include an `X-Request-ID` header on every response, successful or not. When the request carries a valid `X-Request-ID` (1 to 128 characters, only letters, digits, `-`, `_` and `.`), the response SHALL echo it; otherwise the backend SHALL generate a new unique identifier.

#### Scenario: Client sends a valid request identifier
- **WHEN** a client sends a request with `X-Request-ID: abc-123`
- **THEN** the response has `X-Request-ID: abc-123`

#### Scenario: Client sends no request identifier
- **WHEN** a client sends a request without `X-Request-ID`
- **THEN** the response has an `X-Request-ID` header with a non-empty value
- **AND** two such requests get different values

#### Scenario: Client sends an invalid request identifier
- **WHEN** a client sends a request whose `X-Request-ID` is longer than 128 characters or contains other characters
- **THEN** the response has a newly generated `X-Request-ID`, not the one sent

#### Scenario: Error response
- **WHEN** a request ends in a `4xx` or `5xx` response
- **THEN** the response still has an `X-Request-ID` header

### Requirement: Log records carry the request identifier
Every log record the backend writes while handling a request SHALL include that request's identifier, the same value returned in `X-Request-ID`.

#### Scenario: Failure is logged with the identifier
- **WHEN** handling a request with `X-Request-ID: abc-123` fails unexpectedly
- **THEN** the backend logs the failure in a record that includes `abc-123`

### Requirement: Log format is selectable
The backend SHALL write its logs as human-readable lines by default and as one JSON object per line when configured for JSON output. In JSON output each object SHALL include the timestamp, level, logger name, message and request identifier.

#### Scenario: JSON log output
- **WHEN** the backend is configured for JSON log output and handles a request
- **THEN** each log line it writes for that request is a JSON object with timestamp, level, logger, message and request identifier
