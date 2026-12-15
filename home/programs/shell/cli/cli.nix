{ pkgs, lib, hostname, ... }:
{
  home.packages = with pkgs; [
    ripgrep
    bat
    tree
    eza
    fend
    fzf
    onefetch
    unzip
    zip
    wget
    bear
    pkg-config
    gum
    nmap
    mosh
    pandoc
    opencode
    opencode-desktop
  ]
  # texlive-full is ~15G; the cloudinhas have small root disks holding /nix.
  ++ lib.optional (hostname != "cloudinha") texlive.combined.scheme-full;
}
