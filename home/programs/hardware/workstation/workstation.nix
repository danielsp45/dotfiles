{ pkgs, ... }:
{
  home.packages = with pkgs; [
    tlaplus
    tlaplusToolbox
    jdk21
    cmake
    duckdb
    cifs-utils
    borgmatic
    borgbackup
    droidcam
    mission-center
    screen
  ];
}
