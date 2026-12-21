{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.custom.vr.enable {
  # Le Mans Ultimate in VR; prefix setup: hosts/stargazer/README.md.
  programs.steam.extraCompatPackages = [(pkgs.callPackage ../../pkgs/proton-ge-lmu.nix {})];
}
