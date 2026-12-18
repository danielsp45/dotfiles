{ pkgs, ... }:
{
  # xdg.portal = {
  #   enable = true;
  #   extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  #   config.hyprland = {
  #     default = [ "hyprland" "gtk" ];
  #     "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
  #     "org.freedesktop.impl.portal.ScreenShot" = [ "hyprland" ];
  #   };
  # };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.hyprland = {
      default = [ "hyprland" "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
      "org.freedesktop.impl.portal.ScreenShot" = [ "hyprland" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
    };
  };

  services.displayManager.ly.enable = true;
  services.displayManager.sddm.wayland.enable = true;

  programs.hyprland.enable = true;
  programs.xwayland.enable = true;

  # Unlock the GNOME keyring with the login password entered in ly.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.ly.enableGnomeKeyring = true;

  # 1Password provides the SSH agent; don't let GNOME's gcr agent claim it.
  services.gnome.gcr-ssh-agent.enable = false;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    CLUTTER_BACKEND = "wayland";
    SDL_VIDEODRIVER = "wayland";
    QT_QPA_PLATFORM = "wayland;xcb";
    GDK_BACKEND = "wayland,x11,*";
    XDG_SESSION_TYPE = "wayland";
    XDG_CURRENT_DESKTOP = "Hyprland";
    XDG_SESSION_DESKTOP = "Hyprland";
  };

  environment.systemPackages = with pkgs; [
    uwsm
    wl-clipboard
    pavucontrol
    playerctl
  ];
}
