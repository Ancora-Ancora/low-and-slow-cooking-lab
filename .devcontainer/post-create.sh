#!/usr/bin/env bash
# Runs once, after the dev container is created. Idempotent.
set -euo pipefail

cd "$(dirname "$0")/.."

# The orchestrator remote is HTTPS, so bd would infer 'contributor' and route
# issues elsewhere (bd memory beads-role-maintainer).
git config beads.role maintainer

# Restore any missing code repo clones declared in mra-flow.toml.
.mra-flow/bin/mra-repo clone

# Install the be and fe dependencies of the main checkouts. Worktrees get
# theirs the first time scripts/dev.sh runs in them.
while read -r key path _deps; do
  case "$key" in
    be) (cd "$path" && uv sync) ;;
    fe) (cd "$path" && pnpm install --frozen-lockfile) ;;
  esac
done < <(.mra-flow/bin/mra-repo list)

echo "Dev container ready. Start be + fe with: scripts/dev.sh [<change-id>]"
