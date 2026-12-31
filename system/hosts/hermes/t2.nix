# T2 Mac support: nixos-hardware's apple-t2 module plus a T2 kernel built from
# nixpkgs' linux_6_18 with nixos-hardware's t2linux patch list.
#
# Takes the flake's nixos-hardware input, so flake.nix imports it as
# `import ./system/hosts/hermes/t2.nix { inherit nixos-hardware; }`.
{ nixos-hardware }:
{ pkgs, lib, ... }:
let
  stableJson = builtins.fromJSON
    (builtins.readFile "${nixos-hardware}/apple/t2/pkgs/linux-t2/stable.json");

  # nixos-hardware pins its own (older) kernel; when nixpkgs is ahead, some
  # patches are already backported and fail to apply, so skip them. Drop
  # entries once stable.json no longer lists them.
  skippedT2Patches = [
    # Backported upstream in 6.18.66.
    "5002-drm-appletbdrm-Add-suspend-and-resume-support.patch"
    "7002-drm-amdgpu-reset-VI-ASIC-on-MacBookPro15-1.patch"
    # MacBookPro15,1-only i915 quirk (device 0x3e9b); hermes is a 16,2 and the
    # hunk no longer applies on 6.18.71.
    "2008-i915-4-lane-quirk-for-mbp15-1.patch"
  ];

  t2Patches = map
    (p: {
      inherit (p) name;
      patch = pkgs.fetchurl {
        inherit (p) name hash;
        url = stableJson.base_url + p.name;
      };
    })
    (builtins.filter (p: !(builtins.elem p.name skippedT2Patches)) stableJson.patches);

  linuxT2 = pkgs.linux_6_18.override {
    pname = "linux-t2";
    structuredExtraConfig = with lib.kernel; {
      T2BCE_CORE = module;
      T2BCE_VHCI = module;
      T2BCE_AUDIO = module;
      T2BCE_AVE = module;
      SENSORS_APPLESMC = module;
      # required for t2bce_ave
      I2C = yes;
      MEDIA_SUPPORT = yes;
      MEDIA_CAMERA_SUPPORT = yes;
      MEDIA_ANALOG_TV_SUPPORT = yes;
      MEDIA_DIGITAL_TV_SUPPORT = yes;
      MEDIA_RADIO_SUPPORT = yes;
      MEDIA_SDR_SUPPORT = yes;
      MEDIA_PLATFORM_SUPPORT = yes;
      MEDIA_TEST_SUPPORT = yes;
      APPLE_GMUX = module;
      APFS_FS = module;
      BRCMFMAC = module;
      BT_BCM = module;
      BT_HCIBCM4377 = module;
      BT_HCIUART_BCM = yes;
      BT_HCIUART = module;
      HID_APPLETB_BL = module;
      HID_APPLETB_KBD = module;
      HID_APPLE = module;
      HID_MAGICMOUSE = module;
      DRM_APPLETBDRM = module;
      HID_SENSOR_ALS = module;
      SND_PCM = module;
      STAGING = yes;
    };
    kernelPatches = t2Patches;
  };
in
{
  imports = [ nixos-hardware.nixosModules.apple-t2 ];

  hardware.apple-t2.kernelChannel = "stable";
  boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor linuxT2);
}
