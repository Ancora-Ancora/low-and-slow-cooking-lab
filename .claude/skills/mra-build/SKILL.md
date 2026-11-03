---
name: mra-build
description: Use when an OpenSpec change in the low-and-slow orchestrator is tracked in beads and ready to implement in the fe/be repos - phase 4 of the mra-flow workflow. Replaces /opsx:apply.
disable-model-invocation: true
argument-hint: <change-id>
---

# mra-build — phase 4: implement with superpowers

Implement the change's beads tasks in the code repos with the superpowers suite. The orchestrator holds no code: all code goes to the worktrees below.

## Layout

| Repo | Worktree for this change | Branch |
|---|---|---|
| `low-and-slow-cooking-lab-be` | `.worktrees/<change-id>/be` | `change/<change-id>` |
| `low-and-slow-cooking-lab-fe` | `.worktrees/<change-id>/fe` | `change/<change-id>` |

Only create worktrees for repos that have tasks (`repo:be` / `repo:fe` labels).

## Steps

1. Preconditions: the epic for `openspec:<change-id>` exists and has open children. Otherwise stop and suggest `/mra-track <change-id>`.
2. **Worktrees.** Call the Skill tool with `superpowers:using-git-worktrees`, and apply it per repo with the layout above (`git -C <repo> worktree add ../.worktrees/<change-id>/<be|fe> -b change/<change-id>`). If a repo has no commits yet (`git -C <repo> rev-parse HEAD` fails), stop and ask the user to create an initial commit there first. Reuse existing worktrees.
3. **Plan.** Call the Skill tool with `superpowers:writing-plans`. Inputs: `proposal.md`, `specs/`, `design.md` (FE↔BE Contract first), `GLOSSARY.md`, relevant ADRs, and `bd children <epic>`. Overrides:
   - Save to `openspec/changes/<change-id>/plan.md`, not `docs/superpowers/plans/`.
   - The plan header's `**Spec:**` field lists `openspec/changes/<change-id>/proposal.md`, `specs/` and `design.md`: the OpenSpec change is the binding authority.
   - One `### Task N: [<bd-id>] <title>` per beads issue: never add, merge or drop tasks. Order them so every task comes after the tasks it depends on (`bd dep list <child-id> <child-id> ...` for all children).
   - Each task states its worktree path (`.worktrees/<change-id>/<be|fe>`) and its commit message: `<bd-id> <change-id>: <summary>`.
   - Execution method is already chosen: subagent-driven. Ask the user only to review the plan.
4. **Execute.** Call the Skill tool with `superpowers:subagent-driven-development` for `plan.md`, with `superpowers:test-driven-development` for every task. The SDD ledger (`.superpowers/sdd/…/progress.md`) is SDD's recovery map; beads stays the source of truth. As controller, around each plan task:
   - **before dispatch:** check the issue is in `bd ready --parent <epic>` (its dependencies are closed); stop and report if it is not. Then `bd update <bd-id> --claim`.
   - **in the implementer brief:** the worktree path and the exact commit message above. The implementer commits; the controller does not commit.
   - **when the ledger records `Task N: complete`:** `bd close <bd-id> --reason "<summary>; commit <sha>"`.
   - **on resume after compaction:** for each `Task N: complete` in the ledger whose issue is still open, close it; never re-dispatch a completed task.
5. **Final review, per repo.** Where SDD runs its final whole-branch review, run one per touched worktree (branch `change/<change-id>` against the code repo's default branch), each on the most capable model.
6. **Stop.** After the final reviews, do NOT call `superpowers:finishing-a-development-branch`, even though SDD says to: integration happens in `/mra-archive`, after verify. Leave the worktrees and branches in place.
7. A defect found mid-build that is outside the current task: `bd create "<bug>" -t bug --parent <epic> -l repo:<be|fe> --deps discovered-from:<current id>`, then continue.
8. When every task issue of the epic is closed, end with the next command: `/mra-verify <change-id>`.

## Rules

- Beads is the source of truth for task status; session todo lists are scratch only.
- Do not tick `tasks.md`, and do not run `/opsx:apply`.
- Do not merge, push, or open PRs here, and do not run `finishing-a-development-branch`; that is `/mra-archive`.
