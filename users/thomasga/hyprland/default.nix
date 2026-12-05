{osConfig ? null, ...}: let
  # Same DE lookup as users/thomasga/gnome.nix: osConfig is the system config
  # when home-manager runs as a NixOS module, null for standalone
  # homeConfigurations (which stay on GNOME).
  de =
    if osConfig == null
    then "gnome"
    else osConfig.custom.desktop.environment or "gnome";
in {
  # The files below gate on this option, so the DE lookup lives in one place.
  imports = [
    ./bar.nix
    ./compositor.nix
    ./launcher.nix
    ./lock.nix
    ./notifications.nix
    ./polkit.nix
    ./wallpaper.nix
  ];

  wayland.windowManager.hyprland.enable = de == "hyprland";
}
