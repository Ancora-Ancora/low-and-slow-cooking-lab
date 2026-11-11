# low-&-slow-cooking-lab
App to store cooking low&amp;slow parameters

## Local development infrastructure

`docker-compose.yaml` starts PostgreSQL and pgAdmin only; the backend and the frontend run as local processes (see `docs/solution-design.md`). Requires Docker with the Compose plugin.

```bash
docker compose up -d          # start postgres on 127.0.0.1:5432 and pgadmin on :5050
docker compose down           # stop it (data stays in the postgres-data volume)
docker compose down -v        # stop it and delete the data
```

| Database | Purpose | URL |
|---|---|---|
| `low-and-slow-cooking-lab-dev` | development | `postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-dev` |
| `low-and-slow-cooking-lab-test` | backend test suite | `postgresql+psycopg://low_and_slow:low_and_slow@localhost:5432/low-and-slow-cooking-lab-test` |

pgAdmin runs at http://localhost:5050 in desktop mode (no login), with the dev server already registered and its password stored (`infra/pgadmin/`): expand **Servers → low-and-slow-cooking-lab (dev)**. `docker compose down -v` also resets its settings.

The database names contain hyphens: quote them in SQL (`\c "low-and-slow-cooking-lab-dev"`, `DROP DATABASE "..."`); URLs and `psql -d` take them as they are. User and password are `low_and_slow`. The credentials are for local development only. `infra/postgres/init/` runs only when the volume is first created: after changing it, recreate the volume with `docker compose down -v`.

## Running be and fe

```bash
scripts/dev.sh               # postgres + be (:8000) + fe (:5173) from the main checkouts
scripts/dev.sh <change-id>   # the same, from .worktrees/<change-id>/{be,fe}
```

Open http://localhost:5173. The script installs dependencies, runs migrations when the be has them, and stops be and fe on Ctrl-C. `BE_PORT` and `FE_PORT` move the ports, to run two checkouts side by side.

## Dev container

`.devcontainer/` gives a ready environment for the whole workflow: bd, OpenSpec CLI, Claude Code, gh, uv (Python 3.13), Node 22 with pnpm 10, Playwright Chromium, and the Docker CLI talking to the host daemon (`docker-compose.yaml` starts on container start). Open the folder in VS Code and choose "Reopen in Container", or run `devcontainer up --workspace-folder .`, then `scripts/dev.sh`.

It is built for a Linux or WSL host running Docker Engine:

- The container user, home and workspace path mirror the host (worktrees and `~/.claude` hold absolute paths), and it uses host networking, so `localhost` ports are the same inside and outside.
- From the host it bind-mounts `~/.claude` (config, plugins, login), `~/.config/gh` (push credentials), `~/.local/share/uv` and `~/.local/share/pnpm`, so the be `.venv` and the fe `node_modules` keep working on both sides.
