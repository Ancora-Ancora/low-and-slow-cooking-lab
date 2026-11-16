# Tasks

## 1. fe: bounded health check

- [x] 1.1 [fe] Bound the health request at 5 seconds, test-first (design D1-D3):
  - in `src/features/health/api.ts`, export `HEALTH_TIMEOUT_MS = 5000` and pass `signal: AbortSignal.timeout(HEALTH_TIMEOUT_MS)` to `api.GET`;
  - comment the `catch` so it is clear that a timeout ends up as `unreachable`;
  - add to `src/test/fetch.ts` a `stubFetchHanging()` helper whose `fetch` never resolves and rejects with the signal's `reason` when the request's signal aborts.

  If fake timers cannot drive `AbortSignal.timeout` under jsdom, switch to the `AbortController` fallback from design Risks.

  Verify, with Vitest fake timers:
  - an `api.test.ts` test shows `checkHealth()` resolving to `{ kind: "unreachable" }` once the timers pass `HEALTH_TIMEOUT_MS`;
  - a `HealthStatus` test shows "Checking backend…" just before `HEALTH_TIMEOUT_MS` and "Backend is unreachable" after it;
  - the existing network-failure and 502/503/504 tests still pass;
  - `pnpm test`, `pnpm lint` and `pnpm build` pass.

  Covers: Status page shows an unreachable backend / Request times out
  Covers: Status page shows an unreachable backend / Network failure
  Covers: Status page shows an unreachable backend / Proxy reports backend unreachable
  Covers: Status page shows a pending check / Request in flight

## Workflow follow-up

- `/mra-verify add-health-request-timeout`, then `/mra-archive add-health-request-timeout`.
- At archive, close beads issue `low-and-slow-cooking-lab-w1a` as fixed by this change.
