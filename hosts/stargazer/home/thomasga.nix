{
  imports = [
    ../../../users/thomasga/desktop.nix
    ../../../users/thomasga/dcs.nix
    ../../../users/thomasga/dcs-bench.nix
    # The HOTAS lives on this machine, so its cough button is imported here.
    ../../../users/thomasga/discord-cough-mute.nix
    # Kanto YU4s on a Fosi BL20A; the Framework laptop presets made them tinny.
    ../../../users/thomasga/easyeffects-kanto-yu4.nix
    ../../../users/thomasga/steamvr-openxr.nix
  ];

  custom.ssh.identityKeyName = "ssh-id-ed25519-stargazer";
  programs.firefox.configPath = ".mozilla/firefox";
  # Without this, Firefox skips the login prompt for links opened by other
  # apps, so the Sunshine launcher showed a bare 401 instead of asking.
  programs.firefox.policies.Preferences."network.auth.non-web-content-triggered-resources-http-auth-allow" = {
    Value = true;
    Status = "default";
  };
}
