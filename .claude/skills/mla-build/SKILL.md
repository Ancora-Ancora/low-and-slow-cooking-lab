---
name: mla-build
description: Use when an OpenSpec change in the low-and-slow orchestrator is tracked in beads and ready to implement in the fe/be repos - phase 4 of the mla-flow workflow. Replaces /opsx:apply.
disable-model-invocation: true
argument-hint: <change-id>
---

# mla-build — phase 4: implement with superpowers

Implement the change's beads tasks in the code repos with the superpowers suite. The orchestrator holds no code: all code goes to the worktrees below.

## Layout

| Repo | Worktree for this change | Branch |
|---|---|---|
| `low-and-slow-cooking-lab-be` | `.worktrees/<change-id>/be` | `change/<change-id>` |
| `low-and-slow-cooking-lab-fe` | `.worktrees/<change-id>/fe` | `change/<change-id>` |

Only create worktrees for repos that have tasks (`repo:be` / `repo:fe` labels).

## Steps

1. Preconditions: the epic for `openspec:<change-id>` exists and has open children. Otherwise stop and suggest `/mla-track <change-id>`.
2. **Worktrees.** Call the Skill tool with `superpowers:using-git-worktrees`, and apply it per repo with the layout above (`git -C <repo> worktree add ../.worktrees/<change-id>/<be|fe> -b change/<change-id>`). If a repo has no commits yet (`git -C <repo> rev-parse HEAD` fails), stop and ask the user to create an initial commit there first. Reuse existing worktrees.
3. **Plan.** Call the Skill tool with `superpowers:writing-plans`. Inputs: `proposal.md`, `specs/`, `design.md` (FE↔BE Contract first), `GLOSSARY.md`, relevant ADRs, and `bd children <epic>`. Overrides:
   - Save to `openspec/changes/<change-id>/plan.md`, not `docs/superpowers/plans/`.
   - One plan task per beads issue, in `bd ready` order; each plan task names its beads id and its worktree path.
   - Execution method is already chosen: subagent-driven. Ask the user only to review the plan.
4. **Execute.** Call the Skill tool with `superpowers:subagent-driven-development`, with `superpowers:test-driven-development` for every task. Around each task:
   - before: `bd update <id> --claim`
   - after its reviews pass: commit in that worktree with a message citing `<id>` and `<change-id>`, then `bd close <id> --reason "<what was done, commit sha>"`
   - pick the next task from `bd ready --parent <epic>`; never start a task whose dependencies are open.
5. A defect found mid-build that is outside the current task: `bd create "<bug>" -t bug --parent <epic> -l repo:<be|fe> --deps discovered-from:<current id>`, then continue.
6. When `bd ready --parent <epic>` is empty and all tasks are closed, end with the next command: `/mla-verify <change-id>`.

## Rules

- Beads is the source of truth for task status; session todo lists are scratch only.
- Do not tick `tasks.md`, and do not run `/opsx:apply`.
- Do not merge, push, or open PRs here; that is `/mla-archive`.
