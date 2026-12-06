{ pkgs, ... }:
{
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };

  # Mullvad's daemon needs systemd-resolved for its DNS handling.
  services.resolved.enable = true;
}
