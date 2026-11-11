# Dev container for the orchestrator: everything needed to run the mra-flow
# workflow and to start be + fe from any checkout or worktree.
# Versions are pinned to match the host toolchain (bd memory devcontainer-tooling).
FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

# The container user mirrors the host user (name and home), because git
# worktrees and ~/.claude hold absolute host paths.
ARG USERNAME=vscode
ARG USER_HOME=/home/vscode

ARG NODE_MAJOR=22
ARG PNPM_VERSION=10.34.9
ARG UV_VERSION=0.13.7
ARG BD_VERSION=1.3.2
ARG OPENSPEC_VERSION=1.16.0
ARG CLAUDE_CODE_VERSION=2.1.322
ARG PLAYWRIGHT_VERSION=1.65.0

ENV COREPACK_HOME=/usr/local/share/corepack \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    DISABLE_AUTOUPDATER=1

# System packages: python3 runs the Claude Code handoff hook; psql for poking
# at the dev database.
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 postgresql-client ca-certificates curl \
    && curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# uv (it installs Python 3.13 by itself, from the be's .python-version).
COPY --from=ghcr.io/astral-sh/uv:0.13.7 /uv /uvx /usr/local/bin/

# pnpm 10 through corepack: pnpm 12 does not run on Node 22 (bd memory corepack-pnpm-version).
RUN corepack enable \
    && corepack install -g "pnpm@${PNPM_VERSION}" \
    && chmod -R a+rwX "${COREPACK_HOME}"

# beads (bd).
RUN curl -fsSL "https://github.com/gastownhall/beads/releases/download/v${BD_VERSION}/beads_${BD_VERSION}_linux_amd64.tar.gz" \
    | tar -xz -C /usr/local/bin bd \
    && bd version

# OpenSpec CLI and Claude Code.
RUN npm install -g "@fission-ai/openspec@${OPENSPEC_VERSION}" "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
    && npm cache clean --force

# Playwright Chromium with its system libraries, baked in at build time because
# 'install-deps' needs root (bd memory playwright-wsl).
RUN npx -y "playwright@${PLAYWRIGHT_VERSION}" install --with-deps chromium \
    && chmod -R a+rX "${PLAYWRIGHT_BROWSERS_PATH}" \
    && rm -rf /var/lib/apt/lists/* /root/.npm

# Rename the base image's 'vscode' user to the host user. The UID is aligned
# with the host by the dev container tooling (updateRemoteUserUID).
RUN if [ "${USERNAME}" != "vscode" ]; then \
        groupmod -n "${USERNAME}" vscode \
        && usermod -l "${USERNAME}" -d "${USER_HOME}" -m vscode \
        && echo "${USERNAME} ALL=(root) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}" \
        && chmod 0440 "/etc/sudoers.d/${USERNAME}" \
        && rm -f /etc/sudoers.d/vscode; \
    fi \
    # Mount points owned by the user (bind mounts from the host land here).
    && mkdir -p "${USER_HOME}/.claude" "${USER_HOME}/.config/gh" \
        "${USER_HOME}/.local/share/uv" "${USER_HOME}/.local/share/pnpm" "${USER_HOME}/.cache" \
    && chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}"
