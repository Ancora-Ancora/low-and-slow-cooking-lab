#!/usr/bin/env bash
# Start postgres, the be and the fe of one checkout, so a feature can be tried
# in the browser while it is being built. Works in the dev container and on the host.
#
#   scripts/dev.sh               main checkouts (paths from mra-flow.toml)
#   scripts/dev.sh <change-id>   .worktrees/<change-id>/{be,fe}
#
# Ports: BE_PORT (default 8000) and FE_PORT (default 5173); set both to run two
# checkouts side by side. Ctrl-C stops be and fe; postgres keeps running
# (stop it with 'docker compose down').
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

BE_PORT="${BE_PORT:-8000}"
FE_PORT="${FE_PORT:-5173}"

repo_path() { # <key> -> main checkout path of that code repo
  .mra-flow/bin/mra-repo list | awk -v k="$1" '$1 == k { print $2 }'
}

if [[ $# -gt 1 || "${1:-}" == -h || "${1:-}" == --help ]]; then
  sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
elif [[ $# -eq 1 ]]; then
  be_dir="$root/.worktrees/$1/be"
  fe_dir="$root/.worktrees/$1/fe"
else
  be_dir="$root/$(repo_path be)"
  fe_dir="$root/$(repo_path fe)"
fi
for d in "$be_dir" "$fe_dir"; do
  [[ -d "$d" ]] || { echo "dev.sh: missing checkout $d" >&2; exit 1; }
done

echo "==> postgres"
docker compose up -d --wait

echo "==> be: $be_dir"
(
  cd "$be_dir"
  uv sync
  if [[ -f .env.example && ! -f .env ]]; then
    cp .env.example .env
    echo "be: created .env from .env.example"
  fi
  if [[ -f alembic.ini ]]; then
    uv run alembic upgrade head
  fi
)

echo "==> fe: $fe_dir"
(cd "$fe_dir" && pnpm install --frozen-lockfile)

prefix() { # <label>: prefix every output line, unbuffered
  sed -u "s/^/[$1] /"
}

# On exit, stop the whole process group: uvicorn's reloader, vite and the
# output filters.
cleanup() {
  trap - INT TERM EXIT
  kill 0 2>/dev/null || true
}
trap cleanup INT TERM EXIT

(cd "$be_dir" && exec uv run uvicorn low_and_slow_be.main:app --reload \
  --host 127.0.0.1 --port "$BE_PORT") 2>&1 | prefix be &

(cd "$fe_dir" && API_PROXY_TARGET="http://localhost:$BE_PORT" exec pnpm dev \
  --port "$FE_PORT" --strictPort) 2>&1 | prefix fe &

echo "==> app:  http://localhost:$FE_PORT"
echo "==> api:  http://localhost:$BE_PORT/api/health (docs: /api/docs)"

# Stop everything as soon as either process exits.
wait -n
