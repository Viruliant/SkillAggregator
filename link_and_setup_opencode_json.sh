#!/usr/bin/env bash
#
# link_and_setup_opencode_json.sh — manage SkillAggregator/GhostSkills skills for opencode.
#
# Subcommands:
#   link      symlink every built skill folder into ./.agents/skills/
#   install   register ./.agents/skills in ~/.config/opencode/opencode.jsonc
#             (prints a diff and prompts before changing the file)
#   (none)    run both: link, then install
#
# Options:
#   -f, --force   overwrite existing links without asking (link step)
#   -h, --help    show usage
#
# Run `nix build .#default` first so ./result exists (needed for `link`).
#
set -euo pipefail

# Path to THIS script's directory (the repo root).
owd="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
prog="$(basename "${BASH_SOURCE[0]}")"
cd "$owd"

src="$owd/result/share/skills"        # built skills (from nix build)
skills_dir="$owd/.agents/skills"      # where we symlink them
config="$HOME/.config/opencode/opencode.jsonc"

# true if $1 exists (file, dir, or symlink - including a dangling symlink)
exists() { [ -e "$1" ] || [ -L "$1" ]; }

# true if $1 is a symlink whose target is exactly $2
is_correct_link() { [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; }

do_link() {
  if [ ! -d "$src" ]; then
    echo "ERROR: '$src' not found - run 'nix build .#default' first." >&2
    exit 1
  fi
  mkdir -p "$skills_dir"

  # relative target prefix from .agents/skills back to the repo root
  up=""
  IFS='/' read -r -a _parts <<< ".agents/skills"
  for _ in "${_parts[@]}"; do up+="../"; done

  shopt -s nullglob

  # Pass 1: classify each skill. An existing entry only needs overwriting
  # if it is NOT already the correct symlink (so re-runs stay quiet).
  local -a names=() stale=()
  local name dest target
  for skill in "$src"/*/; do
    name="$(basename "$skill")"
    names+=("$name")
    dest="$skills_dir/$name"
    target="${up}result/share/skills/${name}"
    if exists "$dest" && ! is_correct_link "$dest" "$target"; then
      stale+=("$name")
    fi
  done

  if [ "${#names[@]}" -eq 0 ]; then
    echo "ERROR: no skill folders found in $src" >&2
    exit 1
  fi

  # Decide whether to overwrite existing entries.
  local overwrite=false reply s
  if [ "${#stale[@]}" -gt 0 ]; then
    if [ "$force" = true ]; then
      echo "Force: overwriting ${#stale[@]} existing entr(ies) without asking:"
      for s in "${stale[@]}"; do echo "  $s"; done
      overwrite=true
    else
      echo "These existing entries in $skills_dir would be overwritten:"
      for s in "${stale[@]}"; do echo "  $s"; done
      if ! read -r -p "Overwrite them? [y/N] " reply; then reply=""; fi
      case "$reply" in
        [yY]|[yY][eE][sS]) overwrite=true ;;
        *) echo "Not overwriting - existing entries will be left as-is." ;;
      esac
    fi
  fi

  # Pass 2: apply.
  local n=0 skipped=0
  for name in "${names[@]}"; do
    dest="$skills_dir/$name"
    target="${up}result/share/skills/${name}"
    if is_correct_link "$dest" "$target"; then
      n=$((n + 1))                     # already correct; nothing to do
      continue
    fi
    if exists "$dest" && [ "$overwrite" != true ]; then
      echo "  skipped (exists): $name"
      skipped=$((skipped + 1))
      continue
    fi
    ln -sfn "$target" "$dest"
    echo "  $name -> $target"
    n=$((n + 1))
  done

  echo "Linked $n skill(s) into $skills_dir"
  if [ "$skipped" -gt 0 ]; then
    echo "Skipped $skipped existing skill link(s) (overwrite declined)."
  fi
}

do_install() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "ERROR: jq is required but not installed." >&2
    exit 1
  fi
  if [ ! -f "$config" ]; then
    echo "ERROR: config not found: $config" >&2
    exit 1
  fi
  if ! jq empty "$config" >/dev/null 2>&1; then
    echo "ERROR: $config is not valid JSON that jq can parse." >&2
    echo "       (JSONC with comments is not supported by jq.)" >&2
    exit 1
  fi
  if [ ! -d "$skills_dir" ]; then
    echo "warning: $skills_dir does not exist yet - run '$prog link' first." >&2
  fi

  local path="$skills_dir"
  local has_section present
  has_section="$(jq 'has("skills")' "$config")"
  present="$(jq --arg p "$path" '(.skills | if type == "array" then . else [] end) | index($p) != null' "$config")"

  if [ "$present" = "true" ]; then
    echo "opencode already lists '$path' in its skills array - nothing to do."
    return 0
  fi

  local modified
  modified="$(jq --arg p "$path" '.skills = ((.skills | if type == "array" then . else [] end) + [$p])' "$config")"

  if [ "$has_section" = "true" ]; then
    echo "Adding '$path' to the existing skills array in $config:"
  else
    echo "The skills section does not exist yet in $config; it would be created as:"
  fi
  echo
  diff -u --label "$config" --label "$config (proposed)" "$config" <(printf '%s\n' "$modified") || true
  echo

  local reply
  if ! read -r -p "Add '$path' to skills in $config? [y/N] " reply; then
    reply=""
  fi
  case "$reply" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "Skipping (config unchanged)."; return 0 ;;
  esac

  cp "$config" "$config.bak"
  printf '%s\n' "$modified" > "$config"
  if ! jq empty "$config" >/dev/null 2>&1; then
    cp "$config.bak" "$config"
    echo "ERROR: wrote invalid JSON; restored backup." >&2
    exit 1
  fi
  echo "Updated $config (backup: $config.bak)"
}

# ---- argument parsing -------------------------------------------------------
force=false
subcmd=""
for arg in "$@"; do
  case "$arg" in
    -f|--force) force=true ;;
    -h|--help|help)
      cat <<EOF
Usage: $prog [-f|--force] [link|install]

  link      symlink built skills (./result/share/skills/*) into ./.agents/skills/
            (asks before overwriting existing links)
  install   register ./.agents/skills in ~/.config/opencode/opencode.jsonc
            (prints a diff and prompts before editing)
  (no arg)  run both

  -f, --force   overwrite existing links without asking (link step)
  -h, --help    show this help
EOF
      exit 0
      ;;
    link|install|both) subcmd="$arg" ;;
    *)
      echo "ERROR: unknown argument '$arg' (use: link, install, -f/--force, -h/--help)" >&2
      exit 1
      ;;
  esac
done
if [ -z "$subcmd" ]; then subcmd="both"; fi

case "$subcmd" in
  link)    do_link ;;
  install) do_install ;;
  both)    do_link; echo; do_install ;;
esac