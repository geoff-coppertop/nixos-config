{lib, ...}: {
  imports = [
    ./alvr.nix
    ./steamvr-launch.nix
    ./wivrn.nix
  ];

  options.custom.vr.enable = lib.mkEnableOption "VR support (ALVR via SteamVR, and WiVRn as a standalone OpenXR runtime)";
}
