#!/bin/bash
# Installs the dev environment in Claude Code cloud sessions, so ruff, mypy and
# pytest run without a manual install. Same command as CI: uv sync --extra dev.
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

if ! command -v uv >/dev/null; then
  python3 -m pip install --quiet uv
fi

# Reinstall only when this script, pyproject.toml or uv.lock has changed. The
# hash file lives in .venv (gitignored), so it disappears with the packages in
# a fresh container.
hashes=.venv/.session-start.sha256
if ! sha256sum --check --status "$hashes" 2>/dev/null; then
  rm -f "$hashes"
  # --locked: fail on a uv.lock that disagrees with pyproject.toml.
  uv sync --extra dev --locked
  sha256sum .claude/hooks/session-start.sh pyproject.toml uv.lock > "$hashes" || rm -f "$hashes"
fi

# Put the venv first on PATH so plain pytest, ruff and mypy work, not only uv run.
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$PWD/.venv/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi
