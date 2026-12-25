{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
  sunshine = pkgs.callPackage ../pkgs/sunshine.nix {};
in {
  options.custom.gameStreaming.enable = mkEnableOption "Sunshine game-streaming host";

  config = mkIf config.custom.gameStreaming.enable {
    services.sunshine = {
      enable = true;
      openFirewall = true;
      autoStart = true;
      # The GNOME portal streams monitors as composed (rotation included). It
      # asks once; Sunshine keeps the grant in ~/.config/sunshine/portal_token.
      settings.capture = "portal";
      # The service is always running, so the app-grid launcher opens its web
      # UI (settings, Moonlight pairing) instead of starting a second sunshine.
      package = pkgs.symlinkJoin {
        name = "sunshine-${sunshine.version}";
        paths = [sunshine];
        postBuild = ''
          f=share/applications/dev.lizardbyte.app.Sunshine.desktop
          rm "$out/$f"
          sed -e 's|^Exec=.*|Exec=xdg-open https://localhost:47990|' -e '/^Actions=/d' \
            -e '/^\[Desktop Action/,$d' "${sunshine}/$f" > "$out/$f"
        '';
        meta.mainProgram = "sunshine";
      };
    };
  };
}
