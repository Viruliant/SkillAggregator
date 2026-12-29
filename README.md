# GhostSkills — Nix-packaged upstream agent skills

A Nix flake that fetches specific skill folders directly from their
upstream git repositories (pinned by commit + hash) and assembles them
into a single package. No git submodules, no sparse-checkout, no
symlinks to manage.

## What it provides

`nix build .#default` produces a store path with every tracked skill
under `$out/share/skills/`:

```
$out/share/skills/
├── fable-domain/
├── fable-judge/
├── fable-loop/
├── fable-method/
├── grilling/
└── unslop/
```

Each `<name>/` is the upstream skill folder, fetched verbatim.

## Tracked skills

| Skill | Upstream repo | Folder tracked |
|---|---|---|
| `grilling` | `mattpocock/skills` | `skills/productivity/grilling` |
| `unslop` | `cursor/plugins` | `pstack/skills/unslop` |
| `fable-domain` | `SumContext/fable-method` | `skills/fable-domain` |
| `fable-judge` | `SumContext/fable-method` | `skills/fable-judge` |
| `fable-loop` | `SumContext/fable-method` | `skills/fable-loop` |
| `fable-method` | `SumContext/fable-method` | `skills/fable-method` |

The pinned commit (`rev`) and `hash` for each live in the `skills`
catalog in `package.nix`.

## Usage

Build the aggregate package:

```bash
nix build .#default
# -> /nix/store/...-SkillAggregator-1.0.0/share/skills/<name>/
```

Dev shell with the package available:

```bash
nix develop
```

Point a tool at the skills dir, e.g. add `$out/share` to
`XDG_DATA_DIRS`, or symlink individual skills:

```bash
ln -s /nix/store/...-SkillAggregator-1.0.0/share/skills/grilling \
      ~/.config/<tool>/skills/grilling
```

## Linking skills for opencode

`link_and_setup_opencode_json.sh` wires the built skills into
[opencode](https://opencode.ai). Run it from the repo root after
`nix build .#default`:

```bash
./link_and_setup_opencode_json.sh                 # both steps below
./link_and_setup_opencode_json.sh link            # only symlink skills
./link_and_setup_opencode_json.sh link --force    # overwrite existing links, no prompt
./link_and_setup_opencode_json.sh install         # only register with opencode
```

- **`link`** symlinks every folder in `./result/share/skills/` into
  `./.agents/skills/<name>` (relative symlinks). It lists and asks before
  overwriting existing links; pass `-f` / `--force` to overwrite them
  without asking. Re-running with unchanged links is a quiet no-op.
- **`install`** uses `jq` to inspect `~/.config/opencode/opencode.jsonc`:
  if the `skills` array does not already contain this repo's absolute
  `.agents/skills` path, it prints a diff of the proposed change and
  prompts before adding it (backing the file up to `*.bak` first).

Notes:
- opencode already auto-loads `.agents/skills/` when working inside this
  repo, so `install` mainly makes the skills available in *other* projects
  via the global config.
- The registered path is absolute (derived from the script's own location),
  so if you move or rename the repo, re-run `install`.
- `./result` and `./.agents/skills` are gitignored.

## How it works

`package.nix` defines three pieces:

- **`skills` catalog** — one record per skill:

  ```nix
  { name, url, rev, hash, path }
  ```

  - `name` — directory name under `$out/share/skills`
  - `url` — full git URL (fetched with `fetchgit`)
  - `rev` — pinned commit / tag
  - `hash` — `sha256` of the fetched source tree
  - `path` — folder inside the repo (`"."` = whole repo)

- **`mkSkill`** — `{ name, url, rev, hash, path ? "." }` → a derivation
  whose `$out` *is* the skill folder. Exposed via `passthru` so it can
  be reused elsewhere.

- **The aggregate** (`packages.default`) copies each skill into
  `$out/share/skills/<name>`.

Skills from the same repo at the same `rev` + `hash` share a single
fetch — Nix dedupes them — so listing one repo's skills several times
costs no extra network or storage (e.g. the four `fable-*` skills all
come from one `SumContext/fable-method` fetch).

## Adding a skill

Append a record to `skills` in `package.nix`:

```nix
{
  name = "my-skill";
  url  = "https://github.com/owner/repo.git";
  rev  = "<commit>";
  hash = "sha256-...";      # first build prints the correct hash
  path = "path/to/skill";   # or "." for the repo root
}
```

Then `nix build`. If the hash is wrong, the build error prints the
correct `sha256-...` — paste it in and rebuild.

## Updating skills

Bump `rev` (and `hash`) in the catalog. To find the new hash, build;
the mismatch error prints it. Commit the updated `package.nix`.

Skills are fetched directly with `fetchgit`, not declared as flake
inputs, so `flake.lock` does not change when you bump a skill.

## Notes

- No git submodules: every skill is fetched straight from upstream.
- Each skill is pinned to an exact commit + hash, so builds are
  reproducible.
- `flake.nix` exposes `packages.default` and `devShells.default`.