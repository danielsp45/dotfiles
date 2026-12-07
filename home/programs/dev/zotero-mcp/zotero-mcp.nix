{ pkgs, lib, ... }:
let
  # Zotero Agent chat panel. Keep in step with the zotero-mcp flake input's version.
  zoteroAgentXpi = pkgs.fetchurl {
    url = "https://github.com/54yyyu/zotero-mcp/releases/download/v0.17.5/zotero-agent.xpi";
    hash = "sha256-TrrRRcxFYEjyRmn1+mSo+Qbg4A5U9kdB03EhX6Y8QYw=";
  };
  pluginId = "chat@zotero-mcp";

  # Written to the Zotero profile's user.js, which Zotero applies on every start.
  userJs = pkgs.writeText "zotero-user.js" ''
    // Managed by home-manager (zotero-mcp.nix); edits here are overwritten.
    // Let zotero-cli and the Zotero Agent panel reach the local API.
    user_pref("extensions.zotero.httpServer.localAPI.enabled", true);
    // Plugins dropped into the profile's extensions/ folder start enabled.
    user_pref("extensions.autoDisableScopes", 0);
  '';
in
{
  # zotero-cli, zotero-mcp, zotero-mcp-server, from the zotero-mcp flake input (see zoteroMcpOverlay).
  # Node.js: the Zotero Agent panel installs its ACP bridge with npm.
  home.packages = [
    pkgs.zotero-mcp
    pkgs.nodejs
  ];

  home.file.".claude/skills/zotero-cli".source = pkgs.zotero-mcp-skill;

  # Not declarative, still done by hand once per machine:
  #   - `zotero-mcp authorize-local`, then "Always Allow" in Zotero (local API writes)
  #   - sign in to Claude Code (`claude`)
  #   - choose Claude Code in the Zotero Agent panel
  home.activation.zoteroAgentPlugin = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    zoteroDir="$HOME/.zotero/zotero"
    profilePath=""
    if [ -f "$zoteroDir/profiles.ini" ]; then
      # Path of the profile marked Default=1 (Zotero gives it a random name).
      profilePath=$(${pkgs.gawk}/bin/awk -F= '
        /^\[/ { if (def && path != "") { print path; exit } path=""; def=0 }
        $1 == "Path" { path=$2 }
        $1 == "Default" && $2 == "1" { def=1 }
        END { if (def && path != "") print path }
      ' "$zoteroDir/profiles.ini" | head -n1)
    fi

    if [ -z "$profilePath" ]; then
      echo "zotero-mcp: no Zotero profile yet; start Zotero once and switch again to install the Zotero Agent plugin."
    else
      case "$profilePath" in
        /*) profile="$profilePath" ;;
        *) profile="$zoteroDir/$profilePath" ;;
      esac

      run install -m 644 ${userJs} "$profile/user.js"

      # Copied, not linked: the plugin updates itself in place. Only overwrite when
      # the pinned xpi changes, so a newer self-update is not rolled back each switch.
      xpi="$profile/extensions/${pluginId}.xpi"
      stamp="$profile/extensions/.${pluginId}.nix-source"
      if [ ! -f "$xpi" ] || [ "$(cat "$stamp" 2>/dev/null)" != "${zoteroAgentXpi}" ]; then
        run mkdir -p "$profile/extensions"
        run install -m 644 ${zoteroAgentXpi} "$xpi"
        if [ -z "''${DRY_RUN:-}" ]; then
          echo "${zoteroAgentXpi}" > "$stamp"
        fi
        echo "zotero-mcp: installed Zotero Agent plugin; restart Zotero to load it."
      fi
    fi
  '';
}
