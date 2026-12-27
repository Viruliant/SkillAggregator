#!/usr/bin/env bash
#
# Re-apply sparse-checkout for the tracked upstream folders.
#
# Git submodules record the repo + branch in .gitmodules, but the
# sparse-checkout state lives only in each submodule's local git config.
# After a fresh clone you must run:
#
#   git submodule update --init --recursive
#   ./scripts/setup-sparse.sh
#
# to restore the "only these folders" view.
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

set_sparse() {
  local sub="$1" path="$2"
  if [ ! -d "$sub/.git" ] && [ ! -f "$sub/.git" ]; then
    echo "ERROR: submodule '$sub' is not initialized. Run: git submodule update --init --recursive" >&2
    exit 1
  fi
  git -C "$sub" sparse-checkout init --cone
  git -C "$sub" sparse-checkout set "$path"
  echo "  ok: $sub -> $path"
}

echo "Applying sparse-checkout ..."
set_sparse vendor/mattpocock-skills skills/productivity/grilling
set_sparse vendor/cursor-plugins    pstack/skills/unslop
echo "Done."
