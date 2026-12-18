{ mkSymlink, ... }:
{
  programs.opencode = {
    enable = true;

    # The opencode package is already installed by the cli and dev modules.
    package = null;

    settings = {
      theme = "opencode";
      autoupdate = false;
      share = "manual";
    };
  };

  xdg.configFile."opencode/skills" = mkSymlink "skills";
  xdg.configFile."opencode/agents" = mkSymlink "agents";
  xdg.configFile."opencode/commands" = mkSymlink "commands";

  # Skills live in ./skills (linked above). zotero-cli is still linked into
  # ~/.claude/skills by zotero-mcp.nix, which opencode also reads.
}
