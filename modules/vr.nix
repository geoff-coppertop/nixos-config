{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
in {
  options.custom.vr.enable = mkEnableOption "VR support (ALVR via SteamVR, and WiVRn as a standalone OpenXR runtime)";

  config = mkIf config.custom.vr.enable {
    environment.systemPackages = [
      (import ../pkgs/alvr.nix {inherit pkgs;})
    ];

    # Libraries SteamVR's binaries link that the Steam FHS env lacks: Qt xcb
    # (libSM/libICE), vrserver/vrcompositor/drivers (SDL2), vrwebhelper's CEF (the rest).
    programs.steam.extraPackages = with pkgs; [libsm libice SDL2 at-spi2-core nss nspr libxcomposite];

    # Started on demand (`systemctl --user start wivrn`); it sets itself as the
    # active OpenXR runtime while running, so it doesn't contend with SteamVR.
    services.wivrn = {
      enable = true;
      openFirewall = true;
      highPriority = true; # cap_sys_nice wrapper, needed for async reprojection
      steam = {
        package = config.programs.steam.package;
        importOXRRuntimes = true;
      };
    };

    networking.firewall = {
      allowedTCPPorts = [9943 9944];
      allowedUDPPorts = [9943 9944]; # UDP 9943 = ALVR discovery broadcast
    };
  };
}
