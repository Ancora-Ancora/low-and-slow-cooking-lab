# Proposal

## Why

If the backend accepts the connection but never answers, the status page shows "Checking backend…" until the browser gives up on its own, which can take minutes. The `service-health` spec puts no limit on this wait. A person checking the status page should get a verdict within a few seconds. This fixes beads issue `low-and-slow-cooking-lab-w1a`, found in the scaffold-health-check final review. The request still goes through the same-origin `/api` prefix (ADR-0003) and the typed `openapi-fetch` client (ADR-0005). Neither of them changes.

## What Changes

- The status page's health check gives up after 5 seconds without a response and then shows the backend as unreachable, the same as a network failure.
- The page still shows the check as in progress while it waits, but only until the timeout expires.
- The timeout applies only to the health check. Other API calls keep no timeout of their own: whether to add a timeout for every request in the shared API client is a separate decision, left for later.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-health`: "Status page shows an unreachable backend" gains the case of a health request that gets no response within 5 seconds, and "Status page shows a pending check" is limited to that same window.

## Impact

- **Repos:** `fe` only. `be` does not change, and neither does the fe↔be contract (`GET /api/health` and the OpenAPI document stay the same).
- **fe:** `checkHealth()` in `src/features/health/api.ts` and its tests, plus the `HealthStatus` component tests. No new dependencies.
- **Overlap:** task 2.2 of `add-user-accounts` (not built yet) moves the health page's strings into translation files, so it touches the same feature folder. Building this change first keeps the two from conflicting.
