{ pkgs, lib, ... }:
let
  # PS5's LAN address (PS5: Settings > Network > Connection Status).
  # Reserve it in the router's DHCP so it doesn't change.
  ps5Ip = "192.168.1.13";

  # DDC/CI bus of the monitor the PS5 is plugged into: LG ULTRAGEAR on DP-1.
  # Find it with `ddcutil detect` (the "I2C bus" of the LG). On amdgpu it's
  # the connector's DP AUX bus, not the one its `ddc` symlink points to.
  i2cDevice = "/dev/i2c-10";
in
{
  assertions = [
    {
      assertion = builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+" ps5Ip != null;
      message = "ps5-switch: set ps5Ip in system/modules/ps5-switch/ps5-switch.nix";
    }
  ];

  # /dev/i2c-* nodes owned by group i2c, so the service needn't run as root.
  hardware.i2c.enable = true;

  systemd.services.ps5-switch = {
    description = "Switch monitor input when the PS5 wakes or sleeps";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    environment = {
      PS5_IP = ps5Ip;
      PS5_INPUT = "HDMI2";
      BACK_INPUT = "DP1";
      # The LG ignores the standard input switch (see pkgs/ps5-switch).
      LG_INPUT_SWITCH = "true";
      RUST_LOG = "info";
    };

    serviceConfig = {
      ExecStart = lib.getExe pkgs.ps5-switch;
      Restart = "always";
      RestartSec = 5;

      DynamicUser = true;
      SupplementaryGroups = [ "i2c" ];

      # It drives the first monitor it can open, so expose only the PS5's
      # monitor; otherwise it could switch the other screen.
      PrivateDevices = true;
      BindPaths = [ i2cDevice ];
      DeviceAllow = [ "${i2cDevice} rw" ];

      ProtectSystem = "strict";
      ProtectHome = true;
      NoNewPrivileges = true;
      RestrictAddressFamilies = [ "AF_INET" "AF_UNIX" "AF_NETLINK" ];
    };
  };
}
