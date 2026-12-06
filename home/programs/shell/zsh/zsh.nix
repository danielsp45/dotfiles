{ pkgs, ... }:
{
  # Linux-only (darwin keeps darwin/zshrc). home-manager generates ~/.zshrc,
  # installs oh-my-zsh and the third-party plugins from nixpkgs, so a fresh
  # machine needs no manual clone. starship and direnv hook themselves in via
  # their own modules' zsh integration.
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = ""; # starship draws the prompt
      plugins = [
        "git"
        "z"
        "docker-compose"
        "extract"
      ];
    };

    plugins = [
      {
        name = "fzf-tab";
        src = "${pkgs.zsh-fzf-tab}/share/fzf-tab";
      }
    ];

    initContent = ''
      zstyle ':completion:*' menu select

      export TERM=xterm-256color
      export COLORTERM=truecolor

      # Sourced from the repo (not the store) so edits apply without a rebuild.
      source "$HOME/.dotfiles/home/programs/shell/zsh/aliases.zsh"
      source "$HOME/.dotfiles/home/programs/shell/zsh/functions.zsh"

      export PATH="$HOME/.local/bin:$HOME/.local/share/config/bin:$PATH"

      [ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
    '';
  };
}
