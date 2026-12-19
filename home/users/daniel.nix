{
  lib,
  hostname,
  ...
}:
let
  enableFor = hosts: lib.elem hostname hosts;
in
{
  # Core tools — all hosts
  dotfiles.programs.nvim.enable = true;
  dotfiles.programs.git.enable = true;
  dotfiles.programs.tmux.enable = true;
  dotfiles.programs.fastfetch.enable = true;
  dotfiles.programs.cli.enable = true;
  dotfiles.programs.direnv.enable = true;
  dotfiles.programs.starship.enable = true;
  dotfiles.programs.fonts.enable = true;

  # Dev tools — workstations and remote machines, not bare servers
  dotfiles.programs.dev.enable = enableFor [
    "trooper"
    "storm"
    "ubuntu-vagrant"
    "hermes"
    "cloudinha"
  ];

  # Shell — all Linux hosts
  dotfiles.programs.zsh.enable = enableFor [
    "trooper"
    "storm"
    "pandora"
    "hermes"
    "cloudinha"
  ];

  # Terminals
  dotfiles.programs.alacritty.enable = enableFor [ "trooper" "storm" "hermes" ];

  # btop config — all hosts (package provided by cli module)
  dotfiles.programs.btop.enable = true;

  # Desktop environment — graphical hosts only
  dotfiles.programs.ghostty.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.hyprland.enable = enableFor [ "trooper" "storm" "hermes" ];
  # dotfiles.programs.waybar.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.dunst.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.swayosd.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.walker.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.quickshell.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.rofi.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.gtk.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.scripts.enable = enableFor [ "trooper" "storm" "hermes" ];

  # Desktop packages and apps
  dotfiles.programs.desktop.enable = enableFor [
    "trooper"
    "storm"
    "pandora"
    "hermes"
  ];
  dotfiles.programs.apps.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.herdr.enable = enableFor [ "trooper" "storm" "hermes" "cloudinha" ];
  dotfiles.programs.zotero-mcp.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.feynman.enable = enableFor [ "trooper" "storm" "hermes" ];
  dotfiles.programs.claude.enable = enableFor [ "trooper" "storm" "pandora" "hermes" "cloudinha" ];
  dotfiles.programs.opencode.enable = enableFor [ "trooper" "storm" "pandora" "hermes" "cloudinha" ];
  dotfiles.programs.zellij.enable = enableFor [ "trooper" "storm" "pandora" "hermes" "cloudinha" ];

  # macOS (darwin not yet migrated)
  dotfiles.programs.aerospace.enable = false;

  # Trooper-only
  dotfiles.programs.gaming.enable = enableFor [ "trooper" "hermes" ];
  dotfiles.programs.amd.enable = enableFor [ "trooper" ];
  dotfiles.programs.workstation.enable = enableFor [ "trooper" ];

  # Storm/hermes — laptops
  dotfiles.programs.laptop.enable = enableFor [ "storm" "hermes" ];
  # Storm-only — physical Keychron K2 Pro, not present on hermes
  dotfiles.programs.keychron.enable = enableFor [ "storm" ];

  # Server-only
  dotfiles.programs.server.enable = enableFor [ "pandora" ];
}
