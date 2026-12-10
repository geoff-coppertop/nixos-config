{lib, ...}: {
  imports = [
    ./alvr.nix
    ./wivrn.nix
  ];

  options.custom.vr.enable = lib.mkEnableOption "VR support (ALVR via SteamVR, and WiVRn as a standalone OpenXR runtime)";
}
