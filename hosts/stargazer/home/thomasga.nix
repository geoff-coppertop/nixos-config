{
  imports = [
    ../../../users/thomasga/desktop.nix
    ../../../users/thomasga/dcs.nix
    # The HOTAS lives on this machine, so its cough button is imported here.
    ../../../users/thomasga/discord-cough-mute.nix
    # Kanto YU4s on a Fosi BL20A; the Framework laptop presets made them tinny.
    ../../../users/thomasga/easyeffects-kanto-yu4.nix
  ];

  custom.ssh.identityKeyName = "ssh-id-ed25519-stargazer";
  programs.firefox.configPath = ".mozilla/firefox";
}
