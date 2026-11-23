# Screen Wake Lock API: support, PWA behaviour, lifecycle, detection

Date: 2026-11-19. Question: can a React/Vite PWA (display `standalone`, used on phones) keep the screen awake on a "cook" page with `navigator.wakeLock.request("screen")`, and show the toggle only when supported?

Abbreviations: BCD = @mdn/browser-compat-data (raw JSON on GitHub). Spec = https://www.w3.org/TR/screen-wake-lock/ (self-declared "extremely unstable"; the editor's draft at https://w3c.github.io/screen-wake-lock/ gave the same request() rules where compared).

## 1. Supported versions

**Answer:** Chrome/Edge and Chrome Android 84+, Safari macOS 16.4+, Firefox 126+, Safari iOS 16.4+ in the browser, but iOS Home Screen web apps only from iOS 18.4 (see section 2).

| Browser | First version | Source |
|---|---|---|
| Chrome desktop | 84 | [Navigator.json](https://raw.githubusercontent.com/mdn/browser-compat-data/main/api/Navigator.json), [WakeLock.json](https://raw.githubusercontent.com/mdn/browser-compat-data/main/api/WakeLock.json) |
| Chrome Android | 84 (BCD value `mirror` = same as desktop Chrome) | same files |
| Safari macOS | 16.4 | same files; [WebKit blog, Safari 16.4](https://webkit.org/blog/13966/webkit-features-in-safari-16-4/) lists the Screen Wake Lock API |
| Safari iOS (in Safari) | 16.4, flagged `partial_implementation` until 18.4 ("Does not work in standalone Home Screen Web Apps") | same files |
| Firefox desktop | 126 (Firefox Android `mirror`) | same files |

- MDN labels the API "Baseline 2025 (Newly available)": https://developer.mozilla.org/en-US/docs/Web/API/Screen_Wake_Lock_API
- Chrome's own page confirms Chrome 84 and Safari 16.4: https://developer.chrome.com/docs/capabilities/web-apis/wake-lock
- `WakeLockSentinel.released` is Chrome 87+ (Chrome 84 lacks it): [WakeLockSentinel.json](https://raw.githubusercontent.com/mdn/browser-compat-data/main/api/WakeLockSentinel.json)

## 2. Installed PWA, standalone, iOS Home Screen web apps

**Answer:** Android Chrome: no documented problem, but no source covers it explicitly (see Open points). iOS: does not work in Home Screen web apps on iOS 16.4 to 18.3; fixed in iOS 18.4 (released 2025-03-31).

| Claim | Source |
|---|---|
| BCD marks iOS 16.4 to 18.4 as partial: "Does not work in standalone Home Screen Web Apps. See bug 254545" | [Navigator.json](https://raw.githubusercontent.com/mdn/browser-compat-data/main/api/Navigator.json) |
| WebKit bug 254545 "New Wake Lock API does not work in Home Screen Web Apps": status RESOLVED FIXED, fixed in iOS/iPadOS 18.4 | https://bugs.webkit.org/show_bug.cgi?id=254545 (comments #65 to #68) |
| Cause (comment #10): the `idleTimerDisabled` approach does not work for Home Screen web apps | same bug |
| WebKit-side fix landed 2023-04-26 (commit 263419@main) but only added an API for Safari to adopt (comment #14), so iOS 16.5, 16.6, 17.0.1, 17.2, 17.3, 18.2, 18.3.1 were still broken in user reports | same bug (comments #13 to #58) |
| Safari 18.4 release notes: "The Screen Wake Lock API now also works in Home Screen Web Apps on iOS and iPadOS 18.4"; Resolved Issues: "Fixed Screen Wake Lock API for Home Screen Web Apps" | https://webkit.org/blog/16574/webkit-features-in-safari-18-4/ |
| iOS 26.1: a reported regression was retracted by the reporter (their detection library) | https://bugs.webkit.org/show_bug.cgi?id=254545 (comments #69, #70) |

Practical: on iOS < 18.4 in a standalone PWA `'wakeLock' in navigator` is true but the lock is not effective (the page sees the object, the device still sleeps). The bug thread does not say whether `request()` rejects or resolves in that case (open point). A workaround mentioned by users (hidden looping video) is reported as stopping to work on iPad (comment #50); not recommended.

## 3. Lock lifecycle

**Answer:** The browser releases the lock when the document becomes hidden (tab switch, app switch, screen lock) and may release it on low battery or power-saving. The spec says nothing about re-acquiring; MDN and Chrome recommend re-requesting on `visibilitychange`. On Safari, a re-request needs transient user activation.

| Topic | Finding | Source |
|---|---|---|
| Visibility | When visibility becomes "hidden" the UA releases every screen lock of the document (section 11.3); a `release` event fires on the sentinel | https://www.w3.org/TR/screen-wake-lock/#handling-document-loss-of-visibility |
| Other auto-release | abnormal operation, low battery while discharging, power-conservation mode, OS presence dimming (section 11.1); also loss of full activity (11.2) | https://www.w3.org/TR/screen-wake-lock/#auto-releasing-wake-locks |
| Released sentinel is dead | `released` never goes back to false; request a new sentinel | https://www.w3.org/TR/screen-wake-lock/#the-released-attribute |
| Re-acquire | Spec defines no re-acquisition. MDN example re-requests in `visibilitychange` when `visibilityState === "visible"`; Chrome docs say the same | https://developer.mozilla.org/en-US/docs/Web/API/Screen_Wake_Lock_API, https://developer.chrome.com/docs/capabilities/web-apis/wake-lock |
| Hidden document | `request()` rejects while visibility is "hidden" (NotAllowedError per spec) | https://www.w3.org/TR/screen-wake-lock/#the-request-method |
| User gesture, spec | None required: no implementation needs an explicit permission grant (section 4) | https://www.w3.org/TR/screen-wake-lock/#permissions-and-user-prompts |
| User gesture, WebKit | WebKit's `request()` treats permission state "prompt" as granted only with transient activation, else rejects `NotAllowedError: Permission was denied`; once granted that way it is remembered for that `WakeLock` object | https://raw.githubusercontent.com/WebKit/WebKit/main/Source/WebCore/Modules/screen-wake-lock/WakeLock.cpp |
| Same issue, user view | Bug 255363: on iOS, re-request in `visibilitychange` failed with NotAllowedError after going home and back; Dumez: WebKit "require[s] transient activation"; closed FIXED 2023-04-25 (commit 263382@main) with the fix not described in the bug | https://bugs.webkit.org/show_bug.cgi?id=255363 |
| Low battery | Spec: low battery makes the lock non-applicable and acquisition silently aborts, not a rejection (sections 8.1, 11). MDN/Chrome docs say `request()` may be rejected for low battery or power save | https://www.w3.org/TR/screen-wake-lock/#managing-wake-locks vs. MDN/Chrome links above (sources differ) |

Practical: keep one sentinel ref; on `release` event and on `visibilitychange` to visible, request again inside try/catch; request first from a click handler (the toggle) so Safari's activation rule is met. Safari's behaviour for re-request after returning without a gesture is not settled by sources (open point).

## 4. Secure context, permissions, iframes

**Answer:** HTTPS required; `http://localhost` and `127.0.0.1` count as secure. No permission prompt in the spec model. The `screen-wake-lock` Permissions-Policy defaults to `'self'`, so top-level and same-origin frames work, cross-origin iframes need `allow="screen-wake-lock"`.

- `[SecureContext]` on `Navigator.wakeLock`, `WakeLock`, `WakeLockSentinel` (WebIDL): https://www.w3.org/TR/screen-wake-lock/ ; MDN: "available only in secure contexts (HTTPS)": https://developer.mozilla.org/en-US/docs/Web/API/Screen_Wake_Lock_API
- localhost: potentially trustworthy (`localhost`, `127.0.0.0/8`, `::1`), `http://localhost` listed as secure: https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Secure_Contexts . A LAN IP over http (phone testing against the dev machine) is NOT secure; use https or a tunnel (inference from the same page).
- Policy name `screen-wake-lock`, default allowlist `'self'` (spec section 3 `#policy-control`): https://www.w3.org/TR/screen-wake-lock/#policy-control ; MDN shows `Permissions-Policy: screen-wake-lock=(self b.example.com)` plus `<iframe allow="screen-wake-lock">`.
- No prompt: spec section 4 (above). A UA may still deny for implementation-specific reasons (platform setting, user preference); the Permissions API name `screen-wake-lock` can report granted/denied/prompt (MDN link above).
- A disabled policy rejects with NotAllowedError (spec section 8.1); WebKit message: "'screen-wake-lock' is not allowed by Feature-Policy" (WakeLock.cpp link above).

## 5. Feature detection and TypeScript

**Answer:** `'wakeLock' in navigator` is necessary but not sufficient to show a working toggle: it is true on iOS 16.4 to 18.3 standalone, and `request()` can reject. Show the toggle on `'wakeLock' in navigator`, handle failure with try/catch and revert the toggle state. Types are in TypeScript's `lib.dom.d.ts` since the 5.1 series (installed here: 6.0.3, which has them).

Rejection cases of `request()` (spec section 8.1, https://www.w3.org/TR/screen-wake-lock/#the-request-method):

| Case | Error |
|---|---|
| Document not fully active | NotAllowedError (spec); WebKit: InvalidStateError / AbortError |
| Policy disallows `screen-wake-lock` | NotAllowedError |
| UA denies (platform setting, user preference) | NotAllowedError |
| Visibility "hidden" | NotAllowedError (spec); WebKit: InvalidStateError "Document is hidden" |
| Permission denied (Safari: no transient activation) | NotAllowedError |
| Low battery / power saving | spec: no rejection; MDN/Chrome: may reject |

(WebKit codes from WakeLock.cpp link in section 3. Do not branch on the error name; treat any rejection as "not held".)

- MDN's own example detects with `if ("wakeLock" in navigator)` and wraps `request()` in try/catch: https://developer.mozilla.org/en-US/docs/Web/API/Screen_Wake_Lock_API
- TypeScript: checked the TypeScript repo tags, `src/lib/dom.generated.d.ts` lacks `interface WakeLockSentinel` and `wakeLock` in v4.4.2 through v5.1.2 and contains them from v5.1.3 on (v5.1.6, v5.2.2 ... v6.0.2 confirmed), e.g. https://raw.githubusercontent.com/microsoft/TypeScript/v5.1.6/src/lib/dom.generated.d.ts (`readonly wakeLock: WakeLock;`, `type WakeLockType = "screen";`). Local check: `node_modules/typescript/lib/lib.dom.d.ts` (6.0.3) declares `Navigator.wakeLock`, `WakeLock.request(type?: WakeLockType)`, `WakeLockSentinel` with `released`, `type`, `onrelease`, `release()`. In lib.dom, `navigator.wakeLock` is typed non-optional, so write the check as `'wakeLock' in navigator`.

## Open points

- Chrome Android in an installed standalone PWA: no primary source states it explicitly; BCD has no PWA note and the Chrome docs page is silent. Needs a device test.
- Whether `request()` rejects or resolves-without-effect on iOS < 18.4 standalone: not stated in bug 254545 or BCD. Treat as "fails silently"; gate with a version check only if that matters (iOS version is not reliably readable in a PWA).
- Exact iOS fix version: sources agree on 18.4 (BCD, Safari 18.4 notes, bug comments); no conflict found. Whether any 18.x betas before 18.4 had it is not covered.
- Safari re-request after returning from background without a user gesture: WakeLock.cpp suggests it works if the same `WakeLock` object was previously authorised by transient activation (`m_wasPreviouslyAuthorizedDueToTransientActivation`); bug 255363's fix is not described. Needs a device test on iOS 18.4+.
- Low-battery behaviour differs between spec (silent no-lock) and MDN/Chrome docs (rejection). Handle both.
- The TR spec is marked "extremely unstable"; the editor's draft was compared only for request() and visibility rules.
- Tool limits: the Chrome Status feature lookup returned an unrelated entry (a Generic Sensor feature), so Chrome versions rely on BCD and developer.chrome.com, not chromestatus.
