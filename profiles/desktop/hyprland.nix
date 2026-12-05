{
  config,
  lib,
  ...
}: {
  config = lib.mkIf (config.custom.desktop.environment == "hyprland") {
    programs.hyprland = {
      enable = true;
      withUWSM = true;
    };

    # GNOME's module switched these on; a bare compositor leaves them off.
    hardware.bluetooth.enable = true;

    services = {
      blueman.enable = true;
      udisks2.enable = true;
      # Also enables pam_gnome_keyring on the `login` PAM service, which greetd
      # substacks (profiles/desktop/greetd.nix).
      gnome.gnome-keyring.enable = true;
    };

    # hyprlock authenticates with fprintd itself, in parallel with the
    # password (users/thomasga/hyprland/lock.nix), so its PAM service must not
    # also prompt for a fingerprint: fprintAuth defaults to on wherever
    # fprintd is enabled (modules/framework.nix).
    security.pam.services.hyprlock.fprintAuth = false;
  };
}
