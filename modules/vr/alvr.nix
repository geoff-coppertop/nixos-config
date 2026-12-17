{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.custom.vr.enable {
  environment.systemPackages = [
    (import ../../pkgs/alvr.nix {inherit pkgs;})
  ];

  programs.steam.extraPackages = with pkgs; [libsm libice SDL2 at-spi2-core nss nspr libxcomposite];

  networking.firewall = {
    allowedTCPPorts = [9943 9944];
    allowedUDPPorts = [9943 9944]; # UDP 9943 = ALVR discovery broadcast
  };
}
