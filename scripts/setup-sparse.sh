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

# ---------------------------------------------------------------------------
# Tracked upstream folders.
#
# Each entry is:  "<submodule-path>|<non-cone sparse-checkout pattern>"
#
# To track a NEW folder later, add one line here (after adding the
# submodule — see README "Adding a new folder"). Pattern format is
#   /<path/inside/upstream/repo>/<folder>/**
# ---------------------------------------------------------------------------
TRACKED=(
  "vendor/mattpocock-skills|/skills/productivity/grilling/**"
  "vendor/cursor-plugins|/pstack/skills/unslop/**"
  # "vendor/<new-submodule>|/<path/to/folder>/**"
)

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
for entry in "${TRACKED[@]}"; do
  sub="${entry%%|*}"
  pattern="${entry#*|}"
  set_sparse "$sub" "$pattern"
done
echo "Done. Each submodule shows only its tracked folder(s)."
