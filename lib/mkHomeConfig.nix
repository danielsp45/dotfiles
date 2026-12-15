{ nixpkgs, home-manager }:
system: hostname: username: cfg:
let
  lib = nixpkgs.lib;
  # The account on the target machine. Defaults to `username`, which also picks
  # home/users/<username>.nix. Override when the remote login differs (e.g. gsd).
  homeUsername = cfg.homeUsername or username;
  homeModules = import ./homeModules.nix { inherit lib; };
in
home-manager.lib.homeManagerConfiguration {
  pkgs = nixpkgs.legacyPackages.${system};
  extraSpecialArgs = { inherit hostname username; } // (cfg.extraSpecialArgs or { });
  modules = [
    {
      nixpkgs.overlays = cfg.overlays or [ ];
      nixpkgs.config.allowUnfree = true;
      home.username = homeUsername;
      home.homeDirectory = "/home/${homeUsername}";
    }
    ../home
    ../home/lib
    ../home/users/${username}.nix
  ] ++ homeModules ++ (cfg.extraHMModules or [ ]);
}
