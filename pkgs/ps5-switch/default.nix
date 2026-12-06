{
  lib,
  rustPlatform,
  pkg-config,
  udev,
  src,
}:

# Switches the monitor to the PS5's input when it wakes up, and back when it
# sleeps. Source: chicoferreira/homelab stacks/ps5-switch (private repo,
# pulled in as the `ps5-switch-src` flake input).
rustPlatform.buildRustPackage {
  pname = "ps5-switch";
  version = "0.1.0";
  inherit src;

  # LG monitors ignore the standard input switch; adds LG_INPUT_SWITCH mode.
  patches = [ ./lg-input-switch.patch ];

  cargoLock.lockFile = "${src}/Cargo.lock";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ udev ];

  meta = {
    description = "Switch monitor input over DDC/CI when the PS5 wakes or sleeps";
    mainProgram = "ps5-switch";
    platforms = lib.platforms.linux;
  };
}
