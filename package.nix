#################################################################
# GhostSkills — aggregated upstream agent skills.
#
# Each skill is fetched directly from its upstream git repo with
# `fetchgit` (pinned by rev + hash), so no git submodules, no
# sparse-checkout, no dangling symlinks are needed to build.
#
# Layout of the output:
#   $out/share/skills/<name>/...   one folder per skill
#
# To add a skill: append a record to `skills` below (name, full
# git url, pinned rev, sha256 hash, folder path inside the repo;
# use "." for the whole repo). To update a skill: bump rev + hash —
# the first `nix build` prints the correct hash on mismatch.
#
# `mkSkill` is exposed via `passthru` so it can be reused elsewhere.
#################################################################

{ lib, stdenvNoCC, fetchgit }:

let
  # ------------------------------------------------------------------
  # Skill catalog.
  #   name : skill name -> directory name under $out/share/skills
  #   url  : full git URL (fetchgit)
  #   rev  : pinned commit / tag / branch
  #   hash : sha256 of the fetched source tree
  #   path : folder inside the repo ("." = repo root)
  # ------------------------------------------------------------------
  skills = [
    {
      name = "grilling";
      url  = "https://github.com/mattpocock/skills.git";
      rev  = "c00d7366b32ef2322bdf338c32962d7599c189d9";
      hash = "sha256-IGT0JCmz6BkzKH/Q0wk6eJq604C2dzI4tEoHjHcazJ4=";
      path = "skills/productivity/grilling";
    }
    {
      name = "unslop";
      url  = "https://github.com/cursor/plugins.git";
      rev  = "3f7f415a493a0d5d42c8a178469f0146e8e7f6a1";
      hash = "sha256-+RaJW4cvR+7SvZq0uh+faBudr1VOwdbv0gTsxJz2e3o=";
      path = "pstack/skills/unslop";
    }
    {
      name = "fable-domain";
      url  = "https://github.com/SumContext/fable-method.git";
      rev  = "9924067e82bd48cf3b0426378db93238bfb33e9b";
      hash = "sha256-YuDAoMnPXkN5WsDm8zDB6fy8WHs00QPJQRbAExSLjjk=";
      path = "skills/fable-domain";
    }
    {
      name = "fable-judge";
      url  = "https://github.com/SumContext/fable-method.git";
      rev  = "9924067e82bd48cf3b0426378db93238bfb33e9b";
      hash = "sha256-YuDAoMnPXkN5WsDm8zDB6fy8WHs00QPJQRbAExSLjjk=";
      path = "skills/fable-judge";
    }
    {
      name = "fable-loop";
      url  = "https://github.com/SumContext/fable-method.git";
      rev  = "9924067e82bd48cf3b0426378db93238bfb33e9b";
      hash = "sha256-YuDAoMnPXkN5WsDm8zDB6fy8WHs00QPJQRbAExSLjjk=";
      path = "skills/fable-loop";
    }
    {
      name = "fable-method";
      url  = "https://github.com/SumContext/fable-method.git";
      rev  = "9924067e82bd48cf3b0426378db93238bfb33e9b";
      hash = "sha256-YuDAoMnPXkN5WsDm8zDB6fy8WHs00QPJQRbAExSLjjk=";
      path = "skills/fable-method";
    }
  ];

  # ------------------------------------------------------------------
  # mkSkill :: { name, url, rev, hash, path ? "." } -> derivation
  # whose $out IS the skill folder (contents at the root of $out).
  # `path` defaults to "." (the whole repo).
  # ------------------------------------------------------------------
  mkSkill = { name, url, rev, hash, path ? "." }:
    stdenvNoCC.mkDerivation {
      pname = name;
      version = "1.0.0";

      src = fetchgit { inherit url rev hash; };

      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -rT "$src/${path}" "$out"
        runHook postInstall
      '';

      meta = {
        description = "${name} skill (from ${url})";
      };
    };

  # Build each skill, keeping its name alongside for the aggregate.
  skillRecords = map (s: { inherit (s) name; pkg = mkSkill s; }) skills;

in
stdenvNoCC.mkDerivation {
  pname = "SkillAggregator";
  version = "1.0.0";

  # No source of our own; we assemble from the fetched skill sources.
  # Referencing each pkg in installPhase pulls it in via string context.
  src = null;
  unpackPhase = "true";
  buildPhase = "true";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/skills"
  ${lib.concatMapStringsSep "\n" (r: ''
    cp -rT ${r.pkg} "$out/share/skills/${r.name}"
  '') skillRecords}
    runHook postInstall
  '';

  passthru = { inherit skills mkSkill; };

  meta = with lib; {
    description = "SkillAggregator - aggregated upstream agent skills";
    homepage = "https://examplesite.com/";
    license = licenses.bsd2;
    platforms = platforms.unix;
    maintainers = [ { GitHub = "GlassGhost"; } ];
  };
}
