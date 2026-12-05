{
  config,
  lib,
  ...
}: {
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    services.hyprpaper = {
      enable = true;
      settings = {
        splash = false;
        # Linked and converted by users/thomasga/desktop-common.nix.
        wallpaper = [
          {
            monitor = "";
            path = "${config.home.homeDirectory}/Pictures/Wallpapers/space-shuttle.png";
          }
        ];
      };
    };
  };
}
