# Two paths to the Quest, by app:
# - WiVRn for OpenXR apps (DCS): frames reach it with their poses. Started on
#   demand (`systemctl --user start wivrn`), it is the OpenXR runtime while it
#   runs and restores SteamVR's links (steamvr-openxr.nix) when it stops.
# - ALVR for SteamVR-only games (F1 25, LMU, ACC, Beat Saber). Without Linux
#   direct mode (dropped upstream, alvr-org/ALVR#3440) it recovers poses from
#   SteamVR's compositor and late frames aren't reprojected, so DCS through it
#   judders on head turns (2026-12-15). Revisit if direct mode returns; whether
#   it brings reprojection is untested.
{lib, ...}: {
  imports = [
    ./alvr.nix
    ./steamvr-launch.nix
    ./wivrn.nix
  ];

  options.custom.vr.enable = lib.mkEnableOption "VR support (ALVR via SteamVR, and WiVRn as a standalone OpenXR runtime)";
}
