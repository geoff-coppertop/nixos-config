{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
  localFile = import ../lib/local-file.nix;
in {
  options.custom.eightBitDo.enable = mkEnableOption "8BitDo Ultimate Software V2 (controller firmware and settings) in Wine, with hidraw access to 8BitDo devices";

  config = mkIf config.custom.eightBitDo.enable {
    environment.systemPackages = [(import ../pkgs/8bitdo-ultimate-software.nix {inherit pkgs;})];

    # udev.packages, not extraRules: see docs/workstation.md § USB Debug Probes.
    services.udev.packages = [
      (pkgs.runCommand "8bitdo-udev-rules" {} ''
        mkdir -p $out/etc/udev/rules.d
        cp ${localFile {path = ./udev-rules/70-8bitdo.rules;}} $out/etc/udev/rules.d/70-8bitdo.rules
      '')
    ];
  };
}
