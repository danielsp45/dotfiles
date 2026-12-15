{ pkgs, mkSymlink, ... }:
let
  # Bound to Alt f in config.kdl, run as a background command so it starts in the
  # focused pane's directory. If the tab already has floating terminal panes, toggle
  # them; otherwise open the opencode + terminal pair in the current directory.
  zellij-workspace = pkgs.writeShellApplication {
    name = "zellij-workspace";
    runtimeInputs = [ pkgs.zellij pkgs.jq ];
    text = ''
      origin="''${ZELLIJ_ORIGIN_PANE_ID:-}"
      origin_id="''${origin#terminal_}"

      panes=$(zellij action list-panes --json)

      # Tab of the pane that was focused when the key was pressed.
      tab_id=$(jq -r --arg id "$origin_id" \
        'first(.[] | select(.is_plugin == false and (.id | tostring) == $id) | .tab_id) // empty' \
        <<<"$panes")

      existing=0
      if [ -n "$tab_id" ]; then
        existing=$(jq --argjson tab "$tab_id" \
          '[.[] | select(.tab_id == $tab and .is_floating and .is_plugin == false)] | length' \
          <<<"$panes")
      fi

      if [ "$existing" -gt 0 ]; then
        zellij action toggle-floating-panes
        exit 0
      fi

      zellij run --floating --cwd "$PWD" --name opencode \
        -x 5% -y 4% --width 90% --height 92% -- opencode
      zellij run --floating --close-on-exit --cwd "$PWD" --name terminal \
        -x 30% -y 30% --width 40% --height 40% -- zsh
    '';
  };
in
{
  home.packages = [ pkgs.zellij zellij-workspace ];
  xdg.configFile."zellij/config.kdl" = mkSymlink "config.kdl";
  xdg.configFile."zellij/layouts" = mkSymlink "layouts";
}
