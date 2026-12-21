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
  # Dispatch agents to other machines and collect their results (see hc-task.sh).
  hcTask = pkgs.writeShellApplication {
    name = "hc-task";
    runtimeInputs = with pkgs; [ herdr-core git openssh jq coreutils gawk gnused gnugrep util-linux ];
    # Single-quoted remote commands are meant to expand on the remote side.
    excludeShellChecks = [ "SC2016" "SC2029" ];
    text = builtins.readFile ./hc-task.sh;
  };
in
{
  home.packages = with pkgs; [
    herdr
    herdr-desktop
    herdr-core
    hcTask
  ];

  xdg.configFile = {
    # hc machines that take new tasks from hc-task dispatch (and /dispatch).
    "hc-task/machines".text = ''
      cloud105
      cloud112
      cloud117
    '';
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
