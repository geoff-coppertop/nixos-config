{
  config,
  lib,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
in {
  options.custom.simagic.enable = mkEnableOption "SIMAGIC wheelbase force feedback (out-of-tree simagic-ff kernel module)";

  # Only the FFB kernel module is declarative; see hosts/stargazer/README.md
  # for the rest of the SIMAGIC stack.
  config = mkIf config.custom.simagic.enable {
    boot.extraModulePackages = [
      (config.boot.kernelPackages.callPackage ../pkgs/simagic-ff.nix {})
    ];
  };
}
