# Spec Delta

## MODIFIED Requirements

### Requirement: Current user is readable
The backend SHALL answer `GET /api/me`, for a signed-in user, with `200` and the user's display name, interface language and display units. The language is `it`, `en`, or `null` when the user has never chosen one. The units are `metric` or `us`, and `metric` when the user has never chosen.

#### Scenario: Read the current user
- **WHEN** a signed-in user who chose Italian sends `GET /api/me`
- **THEN** the response status is `200`
- **AND** the body has the user's display name and `language` equal to `it`

#### Scenario: Units of a new user
- **WHEN** a user who has never chosen display units sends `GET /api/me`
- **THEN** the body has `units` equal to `metric`

## ADDED Requirements

### Requirement: User can set the display units
The backend SHALL let a signed-in user set their display units with `PATCH /api/me` to `metric` or `us`, keeping them on the user record, and SHALL answer `422` Problem Details for any other value. A `PATCH /api/me` SHALL change only the values it carries, and one carrying none SHALL be refused with `422`.

#### Scenario: Choose US units
- **WHEN** a signed-in user who chose Italian sends `PATCH /api/me` with `units` equal to `us`
- **THEN** the response status is `200` with `units` equal to `us` and `language` still `it`
- **AND** a later `GET /api/me` returns `units` equal to `us`

#### Scenario: Unsupported units
- **WHEN** a signed-in user sends `PATCH /api/me` with `units` equal to `imperial`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `units`

#### Scenario: Empty update
- **WHEN** a signed-in user sends `PATCH /api/me` with an empty body
- **THEN** the response status is `422`
