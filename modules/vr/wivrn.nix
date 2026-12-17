{
  config,
  lib,
  ...
}:
lib.mkIf config.custom.vr.enable {
  services.wivrn = {
    enable = true;
    openFirewall = true;
    steam = {
      package = config.programs.steam.package;
      importOXRRuntimes = true;
    };
  };
}
