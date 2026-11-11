# app-shell Specification

## Purpose

Defines the frontend's client-side navigation frame: which address shows which page, and what a person sees at an unknown address or when a page fails to render.

## Requirements

### Requirement: Every page shares the app frame
Every page of the frontend SHALL render inside a shared frame that shows the heading "Low & Slow Cooking Lab".

#### Scenario: Any page
- **WHEN** a person opens any page of the frontend
- **THEN** the heading "Low & Slow Cooking Lab" is shown

### Requirement: Root address shows the status page
The frontend SHALL show the backend status page at the root address `/`.

#### Scenario: Open the root address
- **WHEN** a person opens `/`
- **THEN** the backend status page is shown

### Requirement: Unknown addresses show a not-found page
The frontend SHALL show a not-found page, with a link back to `/`, at any address that matches no page.

#### Scenario: Unknown address
- **WHEN** a person opens `/no-such-page`
- **THEN** a page saying the page was not found is shown
- **AND** it has a link to `/`

### Requirement: Page failures show an error page
When a page fails while rendering, the frontend SHALL replace it with an error page inside the app frame instead of a blank screen. When the failure is an API error, the error page SHALL show its HTTP status and, if present, its title.

#### Scenario: Page throws while rendering
- **WHEN** a page throws an error while rendering
- **THEN** an error page is shown inside the app frame

#### Scenario: Page fails with an API error
- **WHEN** a page fails with an API error carrying status `404` and title `Not Found`
- **THEN** the error page shows `404` and `Not Found`
