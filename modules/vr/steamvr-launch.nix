# SteamVR launch option: `/run/current-system/sw/bin/steamvr-alvr %command%`;
# in Valve's container, ALVR's capture layer can't reach its driver.
{
  config,
  lib,
  pkgs,
  ...
}: let
  openssl10 = import ../../pkgs/steamvr-openssl10.nix {inherit pkgs;};
in
  lib.mkIf config.custom.vr.enable {
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "steamvr-alvr" ''
        export LD_LIBRARY_PATH="${openssl10}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        exec "$HOME/.local/share/Steam/steamapps/common/SteamVR/bin/vrmonitor.sh" "$@"
      '')
    ];
  }
