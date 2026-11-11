# api-contract Specification

## Purpose

Keeps the FE↔BE contract machine-checked: the backend publishes its API description as a committed file, and the frontend's types are generated from it, so a drift on either side is caught before it reaches a running app.

## Requirements

### Requirement: Backend publishes a committed API description
The backend repo SHALL contain a committed OpenAPI document identical to the one the running backend serves at `/api/openapi.json`, and its test suite SHALL fail when the two differ.

#### Scenario: Endpoint changed without updating the snapshot
- **WHEN** an endpoint's path, parameters or schemas change and the committed OpenAPI document is not regenerated
- **THEN** the backend's test suite fails

#### Scenario: Snapshot up to date
- **WHEN** the committed OpenAPI document equals the document served at `/api/openapi.json`
- **THEN** that check passes

### Requirement: Error schema is part of the API description
The backend's OpenAPI document SHALL describe the Problem Details error body, including the `errors` list of validation errors, as the error response of its operations.

#### Scenario: Error responses documented
- **WHEN** a person reads the operation for `GET /api/health` in the OpenAPI document
- **THEN** it documents at least one error response whose schema is the Problem Details body

### Requirement: Frontend types are generated from the API description
The frontend SHALL take its API types only from types generated from the backend's committed OpenAPI document, and SHALL provide a check that fails when its committed generated types differ from what that document produces.

#### Scenario: Generated types are stale
- **WHEN** the backend's committed OpenAPI document changes and the frontend's generated types are not regenerated
- **THEN** the frontend's contract check fails

#### Scenario: Generated types are current
- **WHEN** the frontend's generated types match the backend's committed OpenAPI document
- **THEN** the frontend's contract check passes
