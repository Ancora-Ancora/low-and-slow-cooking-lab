# Spec Delta

## MODIFIED Requirements

### Requirement: User can set the interface language
The backend SHALL let a signed-in user set their interface language with `PATCH /api/me` to `it` or `en`, keeping it on the user record, and SHALL answer `422` Problem Details for any other value, `null` included.

#### Scenario: Choose English
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `en`
- **THEN** the response status is `200` with `language` equal to `en`
- **AND** a later `GET /api/me` returns `language` equal to `en`

#### Scenario: Unsupported language
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `fr`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `language`

#### Scenario: Null language
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `null` and `units` equal to `us`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `language`
- **AND** the user's units are unchanged

### Requirement: User can set the display units
The backend SHALL let a signed-in user set their display units with `PATCH /api/me` to `metric` or `us`, keeping them on the user record, and SHALL answer `422` Problem Details for any other value, `null` included. A `PATCH /api/me` SHALL change only the values it carries, and one carrying none SHALL be refused with `422`.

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

#### Scenario: Null units
- **WHEN** a signed-in user sends `PATCH /api/me` with `units` equal to `null`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `units`
