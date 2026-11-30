---
status: accepted
---

# Meat catalog: data in the backend, drawings in the frontend

Binds: `be`, `fe`. Amended by ADR-0008 (users can add custom animals and cuts, visible only to them). Superseded in part by ADR-0010 (one nested butcher chart per animal, areas computed in the frontend).

The meat catalog (animals, butchery styles, butcher charts, cuts with their numbers, and their names and search synonyms in every language the app supports) is closed: users cannot add to it, and it changes only with a release. Its data lives in the backend: database tables filled by Alembic migrations and exposed through read-only `/api` endpoints. Cooks reference cuts by foreign key, so the backend rejects a cook on a cut that does not exist with a 422 Problem Details (ADR-0005).

The drawings live in the frontend: one animal sprite per animal and one SVG per butcher chart, bundled with the app. Each selectable area of a chart SVG is tagged with its cut number. The contract between the two is the butcher chart's key (animal and butchery style) plus the cut number, so a cut number is never reused for a different cut of the same chart. A frontend check fails when a chart SVG has an area whose number is not a cut of that chart in the catalog, or when a cut that should have an area has none.

## Considered Options

- Everything in the backend, drawings served as files: one owner, but the frontend loads and parses SVGs at run time for what is pure presentation.
- Everything in the frontend as static data: no catalog API, but the backend stores cut references it cannot validate.
