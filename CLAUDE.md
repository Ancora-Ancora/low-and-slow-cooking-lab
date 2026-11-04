# Project Instructions for AI Agents

This file provides instructions and context for AI coding agents working on this project.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:46cd31e7 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/core-concepts/sync-concepts.md for details and anti-patterns.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   bd dolt push
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.
<!-- END BEADS INTEGRATION -->


## Architecture Overview

This repo is an **orchestrator**. It holds no application code.

| Path | Holds | Git |
|---|---|---|
| `openspec/` | specs, changes, the `mra-flow` schema | this repo |
| `docs/adr/`, `GLOSSARY.md` | architecture decisions and domain language, shared by fe and be | this repo |
| `.beads/` | the beads issue database for both code repos | this repo |
| `.claude/skills/mra-*` | the workflow skills | this repo |
| `low-and-slow-cooking-lab-be/` | backend code | separate repo, git-ignored here |
| `low-and-slow-cooking-lab-fe/` | frontend code | separate repo, git-ignored here |
| `.worktrees/<change-id>/{be,fe}` | per-change worktrees of the code repos, branch `change/<change-id>` | git-ignored here |

Build, test and stack conventions live in each code repo's own `CLAUDE.md`.

## Workflow

Every feature goes through the `mra-flow` workflow (diagram: `docs/mra-flow.md`; keep it in sync when an `mra-*` skill changes). Start each phase with its command:

| Phase | Command | Output |
|---|---|---|
| (optional) explore | `/mra-explore [idea]` | understanding only, nothing written |
| 1. grill | `/mra-grill <topic>` | `GLOSSARY.md` terms, ADRs in `docs/adr/` |
| 2. propose | `/mra-propose <change-id>` | OpenSpec change: proposal, specs, design, tasks |
| 3. track | `/mra-track <change-id>` | beads epic + one issue per task |
| 4. build | `/mra-build <change-id>` | code in the worktrees, one commit per issue |
| 5. verify | `/mra-verify <change-id>` | pass/fail report, findings filed as beads bugs |
| 6. fix | `/mra-fix <change-id> [bug]` | bugs fixed test-first; then back to verify |
| 7. archive | `/mra-archive <change-id>` | branches integrated, change archived, epic closed |
| any time | `/mra-update <change-id>` | revised artifacts, beads reconciled |
| rare | `/mra-sync <change-id>` | delta specs merged into main specs before archive |
| rare | `/mra-hotfix <bd-id \| bug>` | bug in an archived feature fixed test-first, verified and integrated |
| end of session | `/mattpocock-skills:handoff [next focus]` | `handoff/ho-<datetime>.md` (`read: false`), auto-loaded once by the next session (see *Handoff* below) |

Rules:

- Never implement through `/opsx:apply` or the `openspec-apply-change` skill: implementation is `/mra-build`.
- An `mra-*` command whose argument is a question instead of what its argument hint asks for gets an answer in the context of the current phase; the phase is not restarted.
- Write code only in `.worktrees/<change-id>/{be,fe}` (or `.worktrees/hotfix-<bd-id>/{be,fe}` for `/mra-hotfix`), never in this repo and never on the code repos' main branch.
- Every file, code comment, beads issue and commit message is written in English. Converse with the user in their language.
- The other `/opsx:*` and `/mattpocock-skills:*` commands stay available for one-off use; the `mra-*` commands are the default path.

### Handoff

These rules override the `handoff` skill's own instructions on where and how to save:

- Save to `handoff/ho-<YYYYMMDD-HHMMSS>.md` in this repo (create `handoff/` if missing), not to `$TMPDIR` or `/tmp`. Get the name from `date +%Y%m%d-%H%M%S`.
- The file MUST start with this frontmatter, exactly: `---`, `read: false`, `created: <date -Iseconds>`, `---`.
- Write it in English. In **State**, for an in-flight change, give the change id, its phase, the epic id with its `bd epic status` summary, and each worktree's branch and uncommitted changes. Make **Next steps** start with the exact next command (e.g. `/mra-verify <change-id>`).
- `handoff/` is git-ignored: never commit it. Never edit an older handoff, and never set `read: true` yourself.
- The SessionStart hook `.claude/hooks/load-handoff.py` (on startup, `/clear` and compaction) injects the newest handoff only if it is `read: false`, then marks it `read: true`. Older handoffs are never loaded.

### How this overrides the beads defaults

The beads context injected by `bd prime` is subordinate to this section:

- **Task tracking:** beads is the source of truth for task status across sessions. Session todo lists (used by superpowers skills such as `subagent-driven-development`) are allowed as in-session scratch; their state is mirrored into beads (`--claim`, `bd close`) as each task progresses.
- **When issues are created:** only in `/mra-track`, `/mra-build`, `/mra-verify`, `/mra-fix`, `/mra-hotfix` and `/mra-update`. Exploring, grilling and proposing create no issues.
- **Creating issues:** sequentially, from the skill doing the work; no parallel subagents for issue creation.
- **Commit authority:** invoking `/mra-build` or `/mra-fix` authorizes commits on the `change/<change-id>` branches inside `.worktrees/`. Invoking `/mra-hotfix` authorizes commits on its `hotfix/<bd-id>` branches. Push, merge and PRs happen only in `/mra-archive` and at the end of `/mra-hotfix`, with the user choosing the option per repo. Commits in this orchestrator repo always need the user's confirmation.
- **Memory:** project knowledge (facts about this codebase, its tools and pitfalls) goes to `bd remember "<insight>" --key <slug>`, so it lives with the repo. The user's personal preferences stay in Claude Code's own memory. Do not create `MEMORY.md` files in the repo.

## Agent skills

### Issue tracker

Issues live in beads (`bd`), in this orchestrator repo's database, and cover both `-fe` and `-be`. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default canonical labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), applied as beads labels. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` + `docs/adr/` at the orchestrator root, shared by fe and be. See `docs/agents/domain.md`.
