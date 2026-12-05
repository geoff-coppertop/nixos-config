{
  config,
  lib,
  ...
}: {
  # GNOME supplied the agent that shows graphical authorization prompts;
  # a bare compositor does not. Fingerprint comes from the polkit-1 PAM service.
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    services.hyprpolkitagent.enable = true;
  };
}
