# WiVRn (`systemctl --user start wivrn`) becomes the OpenXR runtime, and points
# OpenVR games at xrizer, once the Quest connects: connect before the game.
{lib, ...}: {
  imports = [
    ./lmu-proton.nix
    ./wivrn.nix
  ];

  options.custom.vr.enable = lib.mkEnableOption "VR support (WiVRn, with xrizer for OpenVR games)";
}
