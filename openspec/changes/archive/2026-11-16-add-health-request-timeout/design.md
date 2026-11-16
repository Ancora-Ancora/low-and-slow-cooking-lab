# Design

## Context

`checkHealth()` (`fe/src/features/health/api.ts`) calls `api.GET("/api/health")` through the shared `openapi-fetch` client (ADR-0005). The client hands a `Request` to `globalThis.fetch`. `useHealth` wraps `checkHealth()` in a TanStack Query `useQuery`. `checkHealth()` never throws: any rejection other than a `SyntaxError` (a `200` body that is not valid JSON) already becomes `{ kind: "unreachable" }`. Neither the request nor the query has a timeout today. See proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- Bound the health request at 5 seconds and report a timeout as unreachable.

**Non-Goals:**
- A default timeout for every API call in `shared/api/client.ts`.
- Retrying the check, or re-polling it while the page is open.
- Any change to the strings shown on the page.

## Decisions

**D1. The timeout lives in `checkHealth()`, as an abort signal on the request.** `checkHealth()` passes `signal: AbortSignal.timeout(HEALTH_TIMEOUT_MS)`, with `HEALTH_TIMEOUT_MS = 5000`, to `api.GET`. `openapi-fetch` puts the signal on the `Request`, so `fetch` rejects with a `TimeoutError` `DOMException` when the timer expires. The existing catch-all already maps that rejection to `{ kind: "unreachable" }`, so no new branch is strictly needed. The `catch` still gets a comment naming the timeout, so the mapping does not read as accidental.
- *Alternative: a default timeout in the shared client.* Rejected for now. Every future call (`/api/me`, the sign-in calls in `add-user-accounts`) would inherit a policy nobody has decided, and a long-running call could be cut short.
- *Alternative: a timeout in `useHealth` through the query's `signal` and a `Promise.race`.* Rejected. The race would leave the request running, and the bound would live in the hook instead of next to the request that it bounds.

**D2. 5 seconds, as one named constant.** `/api/health` touches no other system (see the `service-health` spec), so a healthy backend answers in milliseconds even in local development. 5 seconds leaves room for a slow network without making a hung backend look like a pending check. The value appears once, in `api.ts`, and the tests import it rather than repeat it.

**D3. Tests drive the timeout with fake timers.** The `fetch` stub never resolves, but it rejects with the signal's `reason` when the request's signal aborts, which is what real `fetch` does. Tests advance Vitest's fake timers past `HEALTH_TIMEOUT_MS` and assert `{ kind: "unreachable" }`. Just before that point, a `HealthStatus` test asserts that the page still shows "Checking backend…".

## Contract

N/A - no dependent repos touched. `GET /api/health` and `openapi.json` are unchanged.

## Risks / Trade-offs

- [Vitest fake timers might not drive `AbortSignal.timeout` under jsdom, if its timer does not go through the patched `setTimeout`] → If the test shows that, build the signal from an `AbortController` and a `setTimeout` that aborts with a `TimeoutError` `DOMException`. The observable behaviour is the same.
- [A backend that answers just after 5 seconds is shown as unreachable] → This is accepted: the page is a liveness check, and a reload checks again.
