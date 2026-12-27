#!/usr/bin/env bash
#
# Re-apply sparse-checkout so each upstream submodule shows ONLY the
# tracked folder (no root files, no parent-directory files).
#
# We use NON-CONE mode with a `**` pattern, because cone mode always
# keeps repo-root files (README, LICENSE, package.json, ...) and files
# in parent directories along the path. Non-cone gives a clean view.
#
# After a fresh clone run:
#
#   git submodule update --init --recursive
#   ./scripts/setup-sparse.sh
#
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

# submodule path  ->  sparse-checkout pattern (non-cone)
set_sparse() {
  local sub="$1" pattern="$2"
  if [ ! -e "$sub/.git" ]; then
    echo "ERROR: submodule '$sub' is not initialized." >&2
    echo "       Run: git submodule update --init --recursive" >&2
    exit 1
  fi
  git -C "$sub" sparse-checkout set --no-cone --no-sparse-index "$pattern"
  echo "  ok: $sub -> $pattern"
}

echo "Applying non-cone sparse-checkout ..."
set_sparse vendor/mattpocock-skills '/skills/productivity/grilling/**'
set_sparse vendor/cursor-plugins    '/pstack/skills/unslop/**'
echo "Done. Each submodule now shows only its tracked folder."
