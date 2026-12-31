{ mkSymlink, pkgs, ... }:
let
  # Only the skills we want from the caveman flake input.
  cavemanSkills = pkgs.linkFarm "caveman-skills" (
    map (name: { inherit name; path = "${pkgs.caveman-src}/skills/${name}"; })
      [ "caveman" "ultracave" "megacave" ]
  );
in
{
  programs.opencode = {
    enable = true;

    # The opencode package is already installed by the cli and dev modules.
    package = null;

    cli.theme = "opencode";

    settings = {
      autoupdate = false;
      share = "manual";
      skills = [ "${cavemanSkills}" ];
      plugins = [ "${pkgs.ponytail-src}/.opencode/plugins" ];
    };

    # Global AGENTS.md: caveman's always-on rules. With this file present,
    # opencode no longer reads ~/.claude/CLAUDE.md, so repeat its graphify note.
    context = ''
      ${builtins.readFile "${pkgs.caveman-src}/src/rules/caveman-activate.md"}

      # graphify
      When the user types `/graphify`, load the `graphify` skill before doing
      anything else.
    '';
  };

  xdg.configFile."opencode/skills" = mkSymlink "skills";
  xdg.configFile."opencode/agents" = mkSymlink "agents";
  xdg.configFile."opencode/commands" = mkSymlink "commands";

  # Skills live in ./skills (linked above). zotero-cli is still linked into
  # ~/.claude/skills by zotero-mcp.nix, which opencode also reads.
}
