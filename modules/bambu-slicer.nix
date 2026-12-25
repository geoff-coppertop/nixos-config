# See docs/workstation.md § Bambu Lab Printer Discovery (SSDP).
{
  config,
  lib,
  ...
}: let
  inherit (lib) any attrValues literalMD mkIf mkOption types;

  userHasSlicer = any (hm: any (p: p.bambuSlicer or false) hm.home.packages) (attrValues (config.home-manager.users or {}));
in {
  options.custom.bambuSlicer.enable = mkOption {
    type = types.bool;
    default = userHasSlicer;
    defaultText = literalMD "`true` if any home-manager user's `home.packages` has a slicer built by `lib/trust-printer-ca.nix`";
    description = "Whether to open inbound UDP 2021 for Bambu Lab printer discovery (SSDP) in OrcaSlicer/Bambu Studio.";
  };

  config = mkIf config.custom.bambuSlicer.enable {
    networking.firewall.allowedUDPPorts = [2021];
  };
}
