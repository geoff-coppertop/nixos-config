{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.custom.vr.enable {
  services.wivrn = {
    enable = true;
    openFirewall = true;
    package = pkgs.wivrn.override {xrizer = import ../../pkgs/xrizer.nix {inherit pkgs;};};
    steam = {
      package = config.programs.steam.package;
      importOXRRuntimes = true;
    };
  };
}
