# database-migrations Specification

## Purpose

Makes the backend's database schema reproducible: any database, empty or current, can be brought to the schema the code expects with one command, and the code's data model never silently drifts from it.

## Requirements

### Requirement: One command brings a database to the current schema
The backend SHALL provide a single migration command that brings an empty database, or a database at any earlier revision, to the schema the current code expects. Running it on a database already at the latest revision SHALL change nothing.

#### Scenario: Empty database
- **WHEN** the migration command runs against an empty database
- **THEN** it succeeds and the database is at the latest revision

#### Scenario: Database already up to date
- **WHEN** the migration command runs against a database already at the latest revision
- **THEN** it succeeds and leaves the schema unchanged

### Requirement: Migrations can be reverted
Every migration SHALL be reversible, so that a database at the latest revision can be brought back down to an empty schema and up again.

#### Scenario: Full downgrade and upgrade
- **WHEN** a database at the latest revision is downgraded to the base revision and then upgraded again
- **THEN** both steps succeed and the database ends at the latest revision

### Requirement: Data model and migrations stay in step
The backend's test suite SHALL fail when the data model in the code differs from the schema produced by the migrations.

#### Scenario: Model changed without a migration
- **WHEN** the data model in the code is changed and no migration describes that change
- **THEN** the backend's test suite fails and names the difference

### Requirement: Liveness does not depend on the database
The health endpoint SHALL keep answering `200` with `{"status":"ok"}` when the database is unreachable.

#### Scenario: Database down
- **WHEN** the database is unreachable and a client sends `GET /api/health`
- **THEN** the response status is `200` and the body is `{"status":"ok"}`
