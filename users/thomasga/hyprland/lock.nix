{
  config,
  lib,
  ...
}: {
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    programs.hyprlock = {
      enable = true;
      settings = {
        general.hide_cursor = true;

        # Fingerprint in parallel with the password; the hyprlock PAM service
        # has fprintAuth off to match (profiles/desktop/hyprland.nix).
        auth.fingerprint.enabled = true;

        background = [{color = "rgba(0, 0, 0, 1.0)";}];

        input-field = [
          {
            size = "300, 50";
            position = "0, -80";
            halign = "center";
            valign = "center";
          }
        ];
      };
    };

    # Blank and lock at 4 min, as the GNOME session did: the same moment the
    # idle-hint unit in profiles/desktop/power.nix sets the logind IdleHint,
    # so keep the two timeouts in step.
    services.hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";
          before_sleep_cmd = "loginctl lock-session";
          after_sleep_cmd = "hyprctl dispatch dpms on";
        };

        listener = [
          {
            timeout = 240;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = 245;
            on-timeout = "hyprctl dispatch dpms off";
            on-resume = "hyprctl dispatch dpms on";
          }
        ];
      };
    };
  };
}
