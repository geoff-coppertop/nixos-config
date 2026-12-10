{
  config,
  lib,
  ...
}:
lib.mkIf config.custom.vr.enable {
  # Started on demand (`systemctl --user start wivrn`); it sets itself as the
  # active OpenXR runtime while running, so it doesn't contend with SteamVR.
  services.wivrn = {
    enable = true;
    openFirewall = true;
    steam = {
      package = config.programs.steam.package;
      importOXRRuntimes = true;
    };
  };
}
