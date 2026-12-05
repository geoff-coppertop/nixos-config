{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf (config.custom.desktop.environment == "hyprland") {
    services.greetd = {
      enable = true;
      useTextGreeter = true;
      # The greetd PAM service substacks `login`, so fingerprint login comes
      # from login.fprintAuth in modules/framework.nix, not from a greetd entry.
      settings.default_session.command = lib.concatStringsSep " " [
        (lib.getExe pkgs.tuigreet)
        "--time"
        "--battery"
        "--remember"
        "--remember-user-session"
        "--user-menu"
        "--sessions"
        "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
      ];
    };
  };
}
