# api-errors Specification

## Purpose

Gives every error the backend returns one machine-readable shape (Problem Details, RFC 9457), so that clients handle all failures the same way and the frontend can expose them to its code as one typed error.

## Requirements

### Requirement: Error responses use Problem Details
Every backend response with a `4xx` or `5xx` status SHALL have the content type `application/problem+json` and a JSON body with the members `type`, `title` and `status`, where `status` equals the HTTP status code. A `detail` member SHALL be present when a human-readable explanation is available.

#### Scenario: Unknown API route
- **WHEN** a client sends `GET /api/does-not-exist`
- **THEN** the response status is `404`
- **AND** the content type is `application/problem+json`
- **AND** the body has `type`, `title` and `status` equal to `404`

#### Scenario: Method not allowed
- **WHEN** a client sends `POST /api/health`
- **THEN** the response status is `405`
- **AND** the body is Problem Details with `status` equal to `405`

### Requirement: Validation errors list the invalid fields
When a request fails validation, the backend SHALL answer `422` with Problem Details that include an `errors` member: a list in which each entry names the location of the invalid input (`loc`), a message (`msg`) and an error type (`type`).

#### Scenario: Invalid request input
- **WHEN** a client sends a request whose body, query or path parameter fails validation
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list
- **AND** each entry has `loc`, `msg` and `type`

### Requirement: Domain errors map to their HTTP status
When the backend rejects a request because a resource does not exist or the request conflicts with the current state, it SHALL answer `404` or `409` respectively, with Problem Details whose `detail` explains the cause.

#### Scenario: Resource not found
- **WHEN** a request refers to a resource that does not exist
- **THEN** the response status is `404`
- **AND** the body is Problem Details with a `detail` naming what was not found

#### Scenario: Conflicting request
- **WHEN** a request conflicts with the current state of a resource
- **THEN** the response status is `409`
- **AND** the body is Problem Details with a `detail` explaining the conflict

### Requirement: Unexpected failures reveal no internals
When an unexpected error occurs while handling a request, the backend SHALL answer `500` with Problem Details that contain no exception message, stack trace or other internal detail.

#### Scenario: Unhandled exception
- **WHEN** handling a request raises an unexpected exception
- **THEN** the response status is `500`
- **AND** the body is Problem Details with `status` equal to `500`
- **AND** the body contains neither the exception message nor a stack trace

### Requirement: Backend never answers with gateway statuses
The backend SHALL NOT answer with status `502`, `503` or `504`, including for unexpected failures; those statuses remain reserved for the proxy in front of it.

#### Scenario: Unexpected failure status
- **WHEN** handling a request fails unexpectedly
- **THEN** the response status is `500`, not `502`, `503` or `504`

### Requirement: Frontend exposes API failures as one typed error
The frontend SHALL turn every failed API response into one typed error carrying the HTTP status and, when the body is Problem Details, its `title`, `detail` and `errors`. A failed response whose body is not Problem Details SHALL still yield that error, with the status and no Problem Details fields.

#### Scenario: Problem Details response
- **WHEN** an API call receives a `4xx` or `5xx` response with a Problem Details body
- **THEN** the frontend code receives an API error with the status, `title`, `detail` and `errors` from the body

#### Scenario: Error response without Problem Details
- **WHEN** an API call receives a `4xx` or `5xx` response whose body is not Problem Details
- **THEN** the frontend code receives an API error with the status and no Problem Details fields
