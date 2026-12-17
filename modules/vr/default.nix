# WiVRn streams every VR app to the Quest. Started on demand
# (`systemctl --user start wivrn`), it is the OpenXR runtime while it runs and
# points OpenVR games at xrizer, so start it before the game.
{lib, ...}: {
  imports = [
    ./wivrn.nix
  ];

  options.custom.vr.enable = lib.mkEnableOption "VR support (WiVRn, with xrizer for OpenVR games)";
}
