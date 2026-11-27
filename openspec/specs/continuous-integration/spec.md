# continuous-integration Specification

## Purpose

Proves automatically that every change to the code repos passes their checks before it reaches `develop`, and keeps proving that `develop` itself stays green, including the contract between the frontend and the backend.

## Requirements

### Requirement: Checks run on pull requests and on develop
Each code repo SHALL run its CI checks automatically on every pull request targeting `develop`, on every push to `develop`, and on demand. A branch with no pull request SHALL NOT trigger them.

#### Scenario: Pull request opened
- **WHEN** a pull request targeting `develop` is opened or receives a new commit
- **THEN** the repo's CI checks run on it and report their result on the pull request

#### Scenario: Merge into develop
- **WHEN** a commit lands on `develop`
- **THEN** the repo's CI checks run on `develop`

#### Scenario: Branch without a pull request
- **WHEN** a commit is pushed to a branch that has no pull request
- **THEN** no CI run starts

### Requirement: A newer push supersedes a running check
When a pull request receives a new commit while its CI run is still in progress, the older run SHALL be cancelled and only the newest commit's run SHALL report a result.

#### Scenario: Two pushes in a row
- **WHEN** a second commit is pushed to a pull request while the run for the first is in progress
- **THEN** the first run is cancelled and the second run reports the result

### Requirement: Backend checks
The backend's CI SHALL fail unless dependencies install exactly from its lockfile, its linter and format check pass, and its whole test suite passes against a PostgreSQL database of the major version used in development, including the tests that need the database.

#### Scenario: Lint error
- **WHEN** a pull request introduces a lint or format violation in the backend
- **THEN** the backend CI fails

#### Scenario: Failing database test
- **WHEN** a pull request breaks a backend test that needs the database
- **THEN** the backend CI fails, rather than skipping that test

#### Scenario: Stale API snapshot
- **WHEN** a pull request changes the API without regenerating the committed OpenAPI document
- **THEN** the backend CI fails

#### Scenario: Lockfile out of date
- **WHEN** the backend's dependency declaration differs from its lockfile
- **THEN** the backend CI fails

### Requirement: Frontend checks
The frontend's CI SHALL fail unless dependencies install exactly from its lockfile, and its format check, linter, tests and production build all pass.

#### Scenario: Type error
- **WHEN** a pull request introduces a type error in the frontend
- **THEN** the frontend CI fails at the production build

#### Scenario: Failing frontend test
- **WHEN** a pull request breaks a frontend test
- **THEN** the frontend CI fails

### Requirement: Frontend checks its generated files against the backend's develop
The frontend's CI SHALL check that its generated API types and catalog areas match what the backend's committed OpenAPI document and catalog export on `develop` produce, and SHALL fail when they differ or when the backend's files cannot be read.

#### Scenario: Backend contract changed, frontend not regenerated
- **WHEN** the backend's `develop` has a new OpenAPI document and the frontend's generated types were not regenerated from it
- **THEN** the frontend CI fails

#### Scenario: Frontend in step with the backend
- **WHEN** the frontend's generated files match the backend's `develop`
- **THEN** that check passes

#### Scenario: Backend unreadable
- **WHEN** the frontend's CI cannot read the backend repository
- **THEN** the frontend CI fails instead of skipping the check

### Requirement: Frontend develop is checked every night
The frontend's CI SHALL also run once a day on `develop`, so a frontend that fell behind a backend change merged without a frontend change is reported within a day.

#### Scenario: Backend changed alone
- **WHEN** a backend change to the OpenAPI document reaches `develop` and no frontend change follows
- **THEN** the next nightly frontend run fails

### Requirement: No merge on a failing check
A pull request of a code repo SHALL be merged only after all its CI checks have passed on its latest commit. When a change spans the backend and the frontend, the backend pull request SHALL be merged first, and the frontend pull request's checks SHALL pass after that merge, before it is merged.

#### Scenario: Checks still failing
- **WHEN** a pull request's latest CI run failed or is still running
- **THEN** the workflow does not hand over a merge command for it

#### Scenario: Change spanning both repos
- **WHEN** a change has a backend and a frontend pull request
- **THEN** the backend pull request is merged first, the frontend pull request's checks run against the merged backend, and the frontend pull request is merged only once they pass

### Requirement: CI time is bounded
Every CI job SHALL stop with a failure when it runs longer than its time limit, so a hung job does not consume the account's CI minutes.

#### Scenario: Hung job
- **WHEN** a CI job is still running after its time limit
- **THEN** it is stopped and reported as failed
