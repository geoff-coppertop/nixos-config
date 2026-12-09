{
  config,
  lib,
  pkgs,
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
      # The service is always running, so the app-grid launcher opens its web
      # UI (settings, Moonlight pairing) instead of starting a second sunshine.
      package = pkgs.symlinkJoin {
        name = "sunshine-${pkgs.sunshine.version}";
        paths = [pkgs.sunshine];
        postBuild = ''
          f=share/applications/dev.lizardbyte.app.Sunshine.desktop
          rm "$out/$f"
          sed -e 's|^Exec=.*|Exec=xdg-open https://localhost:47990|' -e '/^Actions=/d' \
            -e '/^\[Desktop Action/,$d' "${pkgs.sunshine}/$f" > "$out/$f"
        '';
        meta.mainProgram = "sunshine";
      };
    };
  };
}
