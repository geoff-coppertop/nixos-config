{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
in {
  options.custom.vr.enable = mkEnableOption "VR support (ALVR wireless streaming)";

  config = mkIf config.custom.vr.enable {
    environment.systemPackages = [
      (import ../pkgs/alvr.nix {inherit pkgs;})
    ];

    # Libraries SteamVR's binaries link that the Steam FHS env lacks: Qt xcb
    # (libSM/libICE), vrserver/vrcompositor/drivers (SDL2), vrwebhelper's CEF (the rest).
    programs.steam.extraPackages = with pkgs; [libsm libice SDL2 at-spi2-core nss nspr libxcomposite];

    networking.firewall = {
      allowedTCPPorts = [9943 9944];
      allowedUDPPorts = [9943 9944]; # UDP 9943 = ALVR discovery broadcast
    };
  };
}
