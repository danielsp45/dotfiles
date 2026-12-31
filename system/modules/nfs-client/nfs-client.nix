{ pkgs, ... }:
let
  nfs = import ../../lib/nfs.nix;
in
{
  fileSystems.${nfs.mountPath} = {
    device = "${nfs.serverAddress}:${nfs.exportPath}";
    fsType = "nfs4";
    options = [ "nfsvers=4.1" "rw" "_netdev" "noauto" "x-systemd.mount-timeout=10s" ];
  };

  # Mount only when the NAS is reachable, so apps never block on it while offline.
  systemd.services.nas-mount = {
    description = "Mount the NAS if it is reachable";
    path = [ pkgs.netcat ];
    serviceConfig.Type = "oneshot";
    script = ''
      if nc -z -w 2 ${nfs.serverAddress} 2049; then
        systemctl start mnt-nas.mount
      fi
    '';
  };

  systemd.timers.nas-mount = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "30s";
      OnUnitInactiveSec = "1min";
    };
  };
}
