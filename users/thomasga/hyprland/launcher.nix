{
  config,
  lib,
  ...
}: {
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    programs.vicinae = {
      enable = true;
      systemd.enable = true;
    };
  };
}
