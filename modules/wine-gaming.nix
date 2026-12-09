{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
in {
  options.custom.wineGaming.enable = mkEnableOption "Wine/Proton tooling for standalone Windows games (DCS, VoiceAttack, SimHub)";

  # Tooling only; the DCS/VoiceAttack/VAICOM/SimHub installs are a runbook
  # (hosts/stargazer/README.md), not Nix-declarable.
  config = mkIf config.custom.wineGaming.enable {
    environment.systemPackages = let
      # lutris only pulls openldap in transitively; its test017-syncreplication-refresh
      # flakes on CI runners. Scoped to lutris's closure via pkgs.extend so
      # other openldap consumers keep their checks.
      lutrisPkgs = pkgs.extend (_final: prev: {
        openldap = prev.openldap.overrideAttrs (_: {doCheck = false;});
      });
    in
      (with pkgs; [
        umu-launcher
        protonup-qt
        winetricks
        protontricks
        wineWow64Packages.stable
        mangohud
        gamescope
      ])
      ++ [lutrisPkgs.lutris];
  };
}
