# SteamVR as the default OpenXR runtime, via the same direct links its "Set as
# default" button writes; SteamVR did not accept a home-manager-managed link.
# WiVRn swaps in its own links while its server runs and restores these.
{
  config,
  lib,
  ...
}: let
  dir = "${config.xdg.configHome}/openxr/1";
  steamvr = "${config.xdg.dataHome}/Steam/steamapps/common/SteamVR";
in {
  home.activation.steamvrOpenxrRuntime = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${dir}
    run ln -sfn ${steamvr}/steamxr_linux64.json ${dir}/active_runtime.json
    run ln -sfn ${steamvr}/steamxr_linux32.json ${dir}/active_runtime.i686.json
  '';
}
