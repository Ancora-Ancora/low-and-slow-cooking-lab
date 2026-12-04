---
status: accepted
---

# A cook is identified by its parameters; the backend decides between a new cook and a new cooking session

Binds: `be`, `fe`.

A cook is identified by its cut, its cooking method (ignoring letter case and spacing) and the exact stored values of its cooking temperature, core temperature and cooking time. The user never chooses between "new cook" and "new cooking session": there is one way to record a cooking, and the backend files it as a session of the cook with the same identity, or as a new cook of that cut. The frontend shows the outcome live while the user types, computed from the cut's cooks, but the backend's answer on save is the one that counts. The three parameters are required for every cook created or edited; a cook migrated without some of them stays valid, and a missing value counts as a value of its own when comparing cooks.

Editing a cook's identity so that it equals another cook of the same cut merges the two, only when the user asks for it explicitly; the backend refuses the edit otherwise. A cook's number within its cut is given at creation, never changes and is never reused, so "cook 2 of the ribs" stays a reliable reference. Existing cooks are migrated, not reset: each becomes a cook with one cooking session, and cooks equal in all five identity fields merge into one.

The cut page shows a cut's cooks side by side, each opening onto its sessions, and every session has its own page; there is no page for a cook (prototype `docs/prototypes/cut-cooks-sessions.md`, fe branch `prototype/cut-cooks-sessions` at `149b76f`).

## Considered Options

- Three levels of pages (cut, cook, session): the cleanest structure, but a cook's page hides the other cooks of the cut, and comparing them is why the user keeps several.
- A tolerance when matching (e.g. ±0.5 °C, ±5 min): forgiving for typos, but ambiguous when two cooks are both near, and it makes close values impossible to tell apart; the live outcome shows the differing value instead, so the user corrects it before saving.
- The user picks "cooked again" or "new cook" explicitly: simple to build, but changing one degree in "cooked again" would either be silently ignored or silently create a cook.
- Forbidding an edit that makes two cooks equal: safe, but leaves a typo uncorrectable without losing sessions.
