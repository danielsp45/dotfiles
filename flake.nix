{
  description = "Daniel's Nix configuration";

  nixConfig = {
    extra-substituters = [
      "https://cache.soopy.moe"
    ];
    extra-trusted-public-keys = [ "cache.soopy.moe-1:0RZVsQeR+GOh0VQI9rvnHz55nVXkFardDqfm4+afjPo=" ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # For the few packages we want newer than stable; use them as pkgs.unstable.<name>.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware";
    # Pinned to the last nixpkgs rev where zotero builds. Current unstable
    # dropped the Firefox ESR 140 that zotero needs, breaking the build
    # (NixOS/nixpkgs#568692). Drop this once the upstream fix lands.
    nixpkgs-zotero.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";
    # Pinned to the last nixpkgs rev with a working Discord (1.0.166). 1.0.171
    # only loads modules from build_info.json's localModulesRoot, which nixpkgs
    # doesn't set, so it fails with "Cannot find module 'discord_desktop_core'"
    # (NixOS/nixpkgs#587050). Drop this once the upstream fix lands.
    nixpkgs-discord.url = "github:NixOS/nixpkgs/885ba4d038f10c3d17d7a92e8c3cc185b99c9158";
    claudecode.url = "github:sadjow/claude-code-nix";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    elixir-overlay = {
      url = "github:zoedsoupe/beam-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    crit = {
      url = "github:tomasz-tomczyk/crit";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Not following our nixpkgs: it marks fastmcp-slim broken; upstream's pinned one builds.
    zotero-mcp.url = "github:54yyyu/zotero-mcp";
    # Agent skills only, no flake outputs. Update with `nix flake update caveman`.
    caveman = {
      url = "github:JuliusBrussee/caveman";
      flake = false;
    };
    # OpenCode plugin, no flake outputs. It runs code: check the diff when updating.
    ponytail = {
      url = "github:DietrichGebert/ponytail";
      flake = false;
    };
    rex.url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      nixpkgs-zotero,
      nixpkgs-discord,
      nixos-hardware,
      home-manager,
      nix-darwin,
      zen-browser,
      claudecode,
      elixir-overlay,
      crit,
      zotero-mcp,
      caveman,
      ponytail,
      rex,
      ...
    }:
    let
      lib = nixpkgs.lib;

      mkNixosConfig = import ./lib/mkNixosConfig.nix { inherit nixpkgs home-manager; };
      mkHomeConfig = import ./lib/mkHomeConfig.nix { inherit nixpkgs home-manager; };

      # pkgs.unstable.<name> gives a package from nixos-unstable.
      unstableOverlay = final: prev: {
        unstable = import nixpkgs-unstable {
          inherit (final.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        };

        inherit (final.unstable) 
          opencode
          opencode-desktop
          herdr
          herdr-desktop
          herdr-core
          obs-studio
          obs-studio-plugins
          _1password-cli
          _1password-gui
          neovim
          codex
          ;
      };

      zenBrowserOverlay = final: prev: {
        zen-browser = zen-browser.packages.${final.stdenv.hostPlatform.system}.default;
      };

      feynmanOverlay = final: prev: {
        feynman = final.callPackage ./pkgs/feynman { };
      };

      zoteroOverlay = final: prev: {
        zotero = (import nixpkgs-zotero {
          inherit (final.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        }).zotero;
      };

      zoteroMcpOverlay = final: prev: {
        zotero-mcp = zotero-mcp.packages.${final.stdenv.hostPlatform.system}.default;
        zotero-mcp-skill = "${zotero-mcp}/src/zotero_mcp/skills/zotero-cli";
      };

      cavemanOverlay = final: prev: {
        caveman-src = caveman;
      };

      ponytailOverlay = final: prev: {
        ponytail-src = ponytail;
      };

      discordOverlay = final: prev: {
        discord = (import nixpkgs-discord {
          inherit (final.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        }).discord;
      };

      elixirOverlay = elixir-overlay.overlays.default;

      critOverlay = final: prev: {
        crit = crit.packages.${final.stdenv.hostPlatform.system}.default;
      };

      trooperOverlays = [
        unstableOverlay
        zenBrowserOverlay
        claudecode.overlays.default
        feynmanOverlay
        elixirOverlay
        zoteroOverlay
        zoteroMcpOverlay
        cavemanOverlay
        ponytailOverlay
        discordOverlay
        critOverlay
        (final: prev: {
          openldap = prev.openldap.overrideAttrs (_: { doCheck = false; });
        })
      ];

      stormOverlays = [ unstableOverlay zenBrowserOverlay claudecode.overlays.default feynmanOverlay elixirOverlay zoteroOverlay zoteroMcpOverlay cavemanOverlay ponytailOverlay discordOverlay critOverlay ];

      serverOverlays = [ unstableOverlay cavemanOverlay ponytailOverlay ];

      devOverlays = [ unstableOverlay cavemanOverlay ponytailOverlay elixirOverlay critOverlay ];

      # Rex personal server: CLI + systemd --user rex.service.
      # Needs `loginctl enable-linger daniel` to keep running after logout.
      rexHMModules = [
        rex.homeManagerModules.default
        {
          programs.rex.enable = true;
          services.rex.enable = true;
        }
      ];

    in
    {
      nixosConfigurations = {
        trooper = mkNixosConfig "x86_64-linux" "trooper" {
          overlays = trooperOverlays;
          extraHMModules = rexHMModules;
        };

        storm = mkNixosConfig "x86_64-linux" "storm" {
          overlays = stormOverlays;
        };

        pandora = mkNixosConfig "x86_64-linux" "pandora" {
          overlays = serverOverlays;
        };

        hermes = mkNixosConfig "x86_64-linux" "hermes" {
          overlays = stormOverlays;
          extraModules = [ (import ./system/hosts/hermes/t2.nix { inherit nixos-hardware; }) ];
        };
      };

      homeConfigurations = {
        "daniel@trooper" = mkHomeConfig "x86_64-linux" "trooper" "daniel" {
          overlays = trooperOverlays;
          extraHMModules = rexHMModules;
        };
        "daniel@storm" = mkHomeConfig "x86_64-linux" "storm" "daniel" {
          overlays = stormOverlays;
        };
        "daniel@pandora" = mkHomeConfig "x86_64-linux" "pandora" "daniel" {
          overlays = serverOverlays;
        };
        "daniel@hermes" = mkHomeConfig "x86_64-linux" "hermes" "daniel" { overlays = stormOverlays; };
        "cloudinha" = mkHomeConfig "x86_64-linux" "cloudinha" "daniel" {
          overlays = devOverlays;
          homeUsername = "gsd";
        };
      };

      darwinConfigurations = {
        "daniels-air" = nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          modules = [
            ./nix-darwin/default.nix
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.daniel = import ./home-manager/darwin/daniels-air.nix;
            }
          ];
        };
      };
    };
}
