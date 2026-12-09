# EasyEffects as a per-user systemd service over pipewire. Which output preset
# loads is per-host speakers: easyeffects-framework.nix / easyeffects-kanto-yu4.nix.
_: {
  services.easyeffects.enable = true;
}
