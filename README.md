# GhostSkills — tracked upstream skill folders

This repo tracks specific folders from upstream GitHub repos as **git
submodules** with **non-cone sparse-checkout**, so each submodule shows
*only* the folder we care about (no `README.md`, `LICENSE`,
`package.json`, etc.), and we can pull updates from the original.

## Layout

```
GhostSkills/
├── .gitmodules                  # submodule repo + branch (branch = main)
├── originals.md                 # list of upstream sources
├── grilling -> vendor/mattpocock-skills/skills/productivity/grilling  (symlink)
├── unslop   -> vendor/cursor-plugins/pstack/skills/unslop            (symlink)
├── scripts/setup-sparse.sh      # re-applies sparse-checkout (data-driven)
└── vendor/
    ├── mattpocock-skills/       # submodule -> mattpocock/skills
    │   └── skills/productivity/grilling/
    └── cursor-plugins/          # submodule -> cursor/plugins
        └── pstack/skills/unslop/
```

Currently tracked:

| Submodule | Upstream repo | Folder tracked |
|---|---|---|
| `vendor/mattpocock-skills` | `mattpocock/skills` | `skills/productivity/grilling` |
| `vendor/cursor-plugins` | `cursor/plugins` | `pstack/skills/unslop` |

## Root symlinks

`grilling` and `unslop` at the repo root are **relative symlinks** into the
submodules, so tools can reach the skills at short, stable paths:

```
grilling -> vendor/mattpocock-skills/skills/productivity/grilling
unslop   -> vendor/cursor-plugins/pstack/skills/unslop
```

- They are committed to git (stored as symlink objects, mode `120000`).
- The targets are relative, so they work from any clone location.
- **Caveat:** they dangle until submodules are initialized:
  `git submodule update --init --recursive`.
- Edits made *through* a link land in the submodule worktree (i.e. they show
  up as submodule changes, not changes in this repo).

## Why non-cone sparse-checkout?

Cone mode (git's default) always keeps repo-root files and files in parent
directories along the path. Non-cone mode with a `**` pattern is a clean
whitelist, so each submodule contains **only** the target folder.

The pattern for each folder is recorded in `scripts/setup-sparse.sh`.

## Updating existing folders

Pull the latest upstream commit for every submodule, then commit the bumped
pointers:

```bash
git submodule update --remote --merge
git add vendor && git commit -m "Bump upstream skill submodules"
```

## Fresh clone / new machine

Sparse-checkout state lives inside each submodule's `.git`, so it is **not**
shared via `.gitmodules`. After cloning, restore it:

```bash
git clone <this-repo> && cd GhostSkills
git submodule update --init --recursive
./scripts/setup-sparse.sh
```

## Adding a new folder

Two steps: add the submodule, then register the folder in the script.

**1. Add the submodule** (pick a path under `vendor/`):

```bash
git submodule add --branch main https://github.com/<owner>/<repo>.git vendor/<name>
```

**2. Find the folder's path inside the upstream repo**, then add one line to
the `TRACKED` list in `scripts/setup-sparse.sh`:

```bash
"vendor/<name>|/<path/inside/upstream/repo>/<folder>/**"
```

**3. Apply + commit:**

```bash
./scripts/setup-sparse.sh
git add vendor .gitmodules scripts/setup-sparse.sh
git commit -m "Track <folder> from <owner>/<repo>"
```

**4. (Optional) add a root symlink** for the new folder, mirroring the
existing `grilling` / `unslop` links:

```bash
ln -s vendor/<name>/<path/inside/upstream/repo>/<folder> <name>
git add <name>
```

Example — to also track `teach` from `mattpocock/skills` (same submodule as
`grilling`), you would *not* add a new submodule; just add a line:

```bash
"vendor/mattpocock-skills|/skills/productivity/teach/**"
```

> Note: one submodule can track multiple folders — just add one `TRACKED`
> line per folder. Only add a **new submodule** when the folder comes from a
> **different** upstream repo.

## Notes / caveats

- Non-cone sparse-checkout is marked "experimental / not recommended" by git,
  but it's the only way to exclude root files and behaves fine here. We pass
  `--no-sparse-index` to avoid sparse-index edge cases.
- Submodule pointers are pinned commits; `--remote` moves them forward but
  does not auto-commit — commit the bumped pointers yourself.
