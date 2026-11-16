# Health Request Timeout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The status page's health check gives up after 5 seconds without a response and shows the backend as unreachable.

**Architecture:** `checkHealth()` passes an abort signal that fires after `HEALTH_TIMEOUT_MS` to `api.GET`. `openapi-fetch` puts it on the `Request`, `fetch` rejects with a `TimeoutError`, and the existing catch-all maps it to `{ kind: "unreachable" }`. The shared client and `useHealth` do not change.

**Tech Stack:** React 19, TanStack Query, openapi-fetch 0.17, Vitest 5 (jsdom), Testing Library.

**Spec:** `openspec/changes/add-health-request-timeout/proposal.md`, `openspec/changes/add-health-request-timeout/specs/service-health/spec.md` and `openspec/changes/add-health-request-timeout/design.md` (binding).

## Global Constraints

- Timeout: exactly 5 seconds, as one exported constant `HEALTH_TIMEOUT_MS = 5000` in `src/features/health/api.ts`. Tests import it and never repeat `5000`.
- No timeout in `src/shared/api/client.ts` and no change to `useHealth` (design D1).
- Page strings stay exactly "Checking backend…" and "Backend is unreachable".
- **Signal construction, decided at plan time (design Risks fallback):** a probe in this worktree showed that Vitest fake timers do *not* fire `AbortSignal.timeout()` under jsdom. The same probe showed that an `AbortController` aborted by `setTimeout` with `new DOMException("…", "TimeoutError")` *does* fire under fake timers, and makes `api.GET` reject with `name === "TimeoutError"`. Use the `AbortController` form. Do not use `AbortSignal.timeout`.
- Work only in `/home/pc/source/repos/low-and-slow-cooking-lab/.worktrees/add-health-request-timeout/fe` (branch `change/add-health-request-timeout`).

## Review Focus

1. A timeout timer left running after a fast response: clear the timer once `api.GET` settles, so a later abort cannot fire on a finished request. Test: after an `up` response, `vi.getTimerCount()` is `0`.
2. A response just before the deadline (at 4999 ms) must still win and give `up`. The "Request in flight" test at `HEALTH_TIMEOUT_MS - 1` together with the timer-cleanup test covers this.
3. Fake timers that leak into other tests: every test that calls `vi.useFakeTimers()` restores real timers (an `afterEach(() => vi.useRealTimers())` in the describe block).
4. A `SyntaxError` on a bad `200` body must still give "Unexpected response", not `unreachable`. The existing test stays and must pass.
5. The page must not change state before 5 s. The `HealthStatus` test checks "Checking backend…" at `HEALTH_TIMEOUT_MS - 1`.

---

### Task 1: [low-and-slow-cooking-lab-w1n.1] Bound the health request at 5 seconds, test-first

**Worktree:** `.worktrees/add-health-request-timeout/fe` (absolute: `/home/pc/source/repos/low-and-slow-cooking-lab/.worktrees/add-health-request-timeout/fe`)

**Commit message:** `low-and-slow-cooking-lab-w1n.1 add-health-request-timeout: bound the health request at 5 seconds`

**Files:**
- Modify: `src/test/fetch.ts`: add `stubFetchHanging`
- Modify: `src/features/health/api.ts`: `HEALTH_TIMEOUT_MS`, the signal, timer cleanup, a catch comment
- Test: `src/features/health/api.test.ts`
- Test: `src/features/health/components/HealthStatus.test.tsx`

**Interfaces:**
- Produces: `export const HEALTH_TIMEOUT_MS = 5000` (api.ts); `export function stubFetchHanging(): Mock`, a `fetch` stub whose promise never resolves and rejects with `request.signal.reason` when the `Request`'s signal aborts (src/test/fetch.ts). `checkHealth(): Promise<HealthResult>` keeps its signature.

- [ ] **Step 1: Add `stubFetchHanging()` to `src/test/fetch.ts`.** It takes the `Request` argument, rejects on its signal's `abort` event with `signal.reason`, never resolves, and is installed with `vi.stubGlobal("fetch", …)`. It returns the mock.

- [ ] **Step 2: Write the failing tests in `api.test.ts`** (fake timers; `afterEach(() => vi.useRealTimers())`):

```ts
it("returns unreachable when no response arrives within HEALTH_TIMEOUT_MS", async () => {
  vi.useFakeTimers();
  stubFetchHanging();
  const result = checkHealth();
  await vi.advanceTimersByTimeAsync(HEALTH_TIMEOUT_MS);
  await expect(result).resolves.toEqual({ kind: "unreachable" });
});

it("leaves no timer running after a response", async () => {
  vi.useFakeTimers();
  stubFetch(new Response('{"status":"ok"}', { status: 200 }));
  await expect(checkHealth()).resolves.toEqual({ kind: "up" });
  expect(vi.getTimerCount()).toBe(0);
});
```

- [ ] **Step 3: Write the failing test in `HealthStatus.test.tsx`.** Use fake timers and `stubFetchHanging()`, then `renderStatus()`. Step time forward with `await act(() => vi.advanceTimersByTimeAsync(...))`, not with `findBy*`: Testing Library's `waitFor` does not drive Vitest fake timers.
  - Advance to `HEALTH_TIMEOUT_MS - 1` and expect `screen.getByRole("status")` to have the text `/^Checking backend…$/`.
  - Advance 1 more ms and expect the text `/^Backend is unreachable$/`.

- [ ] **Step 4: Run them and see them fail.** Run `pnpm test src/features/health`. Expected: the new timeout tests FAIL because the request never ends, and the timer-count test fails or the `HEALTH_TIMEOUT_MS` import fails. The existing tests PASS.

- [ ] **Step 5: Implement in `src/features/health/api.ts`.**
  - Add `export const HEALTH_TIMEOUT_MS = 5000`.
  - In `checkHealth()`, create an `AbortController` and a `setTimeout` that calls `controller.abort(new DOMException("Health check timed out", "TimeoutError"))` after `HEALTH_TIMEOUT_MS`.
  - Pass `signal: controller.signal` to `api.GET` together with the existing `Accept` header: `getHealth` takes the signal.
  - `clearTimeout` in a `finally` around the `await`.
  - Add a comment in the `catch` saying that a network failure and the timeout abort (`TimeoutError`) both end up here as `unreachable`.

- [ ] **Step 6: Run the tests and see them pass.** Run `pnpm test`. Expected: every test passes, the 38 earlier ones plus the new ones.

- [ ] **Step 7: Run the quality gates.** Run `pnpm lint`, `pnpm format:check` and `pnpm build`. Expected: all exit 0.

- [ ] **Step 8: Commit.**

```bash
git add src/test/fetch.ts src/features/health/api.ts src/features/health/api.test.ts src/features/health/components/HealthStatus.test.tsx
git commit -m "low-and-slow-cooking-lab-w1n.1 add-health-request-timeout: bound the health request at 5 seconds"
```

Covers: Status page shows an unreachable backend / Request times out, Network failure, Proxy reports backend unreachable (existing tests); Status page shows a pending check / Request in flight.
