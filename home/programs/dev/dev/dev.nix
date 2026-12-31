{ pkgs, ... }:
{
  home.packages = with pkgs; [
    gnumake
    devenv
    gcc
    clang-tools # clangd LSP + clang-format
    nodejs_24
    python3
    python3Packages.pip
    sbt
    rustc
    cargo
    rustfmt
    clippy
    beam-overlay.elixir."1.20.5"
    beam28Packages.expert
    openspec
    crit
    t3code
    herdr
    herdr-desktop
    herdr-core
    opencode
    opencode-desktop
    gh
  ];
}
