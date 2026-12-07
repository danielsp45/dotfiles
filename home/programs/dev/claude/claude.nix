{ config, pkgs, mkSymlink, ... }:
{
  programs.claude-code = {
    enable = true;
    settings = {
      theme = "dark";
      tui = "fullscreen";
      extraKnownMarketplaces.caveman = {
        source = {
          source = "github";
          repo = "JuliusBrussee/caveman";
        };
      };
      enabledPlugins = {
        "caveman@caveman" = true;
        "clangd-lsp@claude-plugins-official" = true;
      };
    };
  };
  home.file.".claude/commands" = mkSymlink "commands";

  home.file.".claude/skills/docus" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Projects/docus/.claude/skills/docs";
    enable = true;
  };
}
