{
  config,
  lib,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
in {
  options.custom.gameStreaming.enable = mkEnableOption "Sunshine game-streaming host";

  config = mkIf config.custom.gameStreaming.enable {
    services.sunshine = {
      enable = true;
      capSysAdmin = true;
      openFirewall = true;
      autoStart = true;
      # Pinned rather than left to auto-probe: the probe sequence (wlr, kms,
      # portal, ...) is what triggers a GNOME RemoteDesktop portal prompt on
      # every login, even though kms is what it ends up using anyway.
      settings.capture = "kms";
    };
  };
}
