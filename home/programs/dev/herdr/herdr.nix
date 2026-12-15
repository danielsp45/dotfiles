{ config, pkgs, mkSymlink, ... }:
let
  herdrNvim = pkgs.callPackage ./herdr-nvim.nix { };
  installRecord = pkgs.writeText "herdr-nvim-install.json" (builtins.toJSON {
    schema = 1;
    home = "${config.xdg.configHome}/herdr-app";
    app_bin = "${pkgs.herdr-desktop}/bin/herdr-app";
    runtime = "${herdrNvim}";
    by = "herdr-nvim ${herdrNvim.version}";
  });
  # The native launcher locates the record relative to its resolved executable.
  nvimMod = pkgs.runCommand "herdr-nvim-desktop-mod" { } ''
    mkdir -p "$out/bin" "$out/gen/nix"
    mod=${herdrNvim}/share/herdr-app/mods/herdr-nvim
    cp -R "$mod/." "$out/gen/nix/"
    cp "$mod/mod.json" "$out/mod.json"
    cp ${installRecord} "$out/gen/nix/install.json"
    cp ${herdrNvim}/bin/herdr-nvim-launch "$out/bin/herdr-nvim"
    cat > "$out/main.js" <<'EOF'
    export * from "./gen/nix/main.js";
    export { default } from "./gen/nix/main.js";
    EOF
  '';
in
{
  home.packages = with pkgs; [
    herdr
    herdr-desktop
    herdr-core
  ];

  xdg.configFile = {
    "herdr-app/settings.json" = mkSymlink "config/settings.json";
    "herdr-app/keys.json" = mkSymlink "config/keys.json";
    "herdr-app/layouts/nvim.json".source = ./config/layouts/nvim.json;
    # Keep the live mod directory writable for the preview cache.
    "herdr-app/mods/herdr-nvim" = {
      source = nvimMod;
      recursive = true;
    };
    "herdr-app/mods/herdr-nvim-header" = {
      source = "${herdrNvim}/share/herdr-app/mods/herdr-nvim-header";
      recursive = true;
    };
  };
}
