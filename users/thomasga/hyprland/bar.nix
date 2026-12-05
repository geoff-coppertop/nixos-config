{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    programs.waybar = {
      enable = true;
      systemd.enable = true;

      # Plain-text labels: icons and styling are not done yet.
      settings.mainBar = {
        layer = "top";
        position = "top";

        modules-left = ["hyprland/workspaces" "hyprland/window"];
        modules-center = ["clock"];
        modules-right = [
          "custom/notification"
          "pulseaudio"
          "network"
          "bluetooth"
          "backlight"
          "power-profiles-daemon"
          "battery"
          "tray"
        ];

        clock.format = "{:%a %d %b %H:%M}";

        pulseaudio = {
          format = "vol {volume}%";
          format-muted = "vol muted";
          on-click = "${lib.getExe pkgs.pavucontrol}";
        };

        network = {
          format-wifi = "wifi {essid}";
          format-ethernet = "eth";
          format-disconnected = "offline";
          on-click = "${pkgs.networkmanagerapplet}/bin/nm-connection-editor";
        };

        bluetooth = {
          format = "bt {status}";
          on-click = "${pkgs.blueman}/bin/blueman-manager";
        };

        backlight.format = "bri {percent}%";

        power-profiles-daemon.format = "{profile}";

        battery.format = "bat {capacity}%";

        # swaync's documented Waybar hook: click toggles the panel, right
        # click toggles Do Not Disturb.
        "custom/notification" = {
          exec = "swaync-client -swb";
          return-type = "json";
          format = "{icon}";
          format-icons = {
            notification = "notif*";
            none = "notif";
            dnd-notification = "dnd*";
            dnd-none = "dnd";
          };
          on-click = "swaync-client -t -sw";
          on-click-right = "swaync-client -d -sw";
          escape = true;
        };
      };
    };

    # System tray entry for Bluetooth; the manager window is the click target above.
    services.blueman-applet.enable = true;
  };
}
