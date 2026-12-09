{
  lib,
  pkgs,
  ...
}: let
  # Passively watches a HOTAS button via evdev (no device grab) and mutes only
  # Discord's PipeWire capture stream while held, so VoiceAttack still hears
  # the mic. The binding is runtime state set by `discord-cough-mute --learn`.
  coughMute =
    pkgs.writers.writePython3Bin "discord-cough-mute"
    {
      libraries = [pkgs.python3Packages.evdev];
      flakeIgnore = ["E501"];
    }
    (builtins.readFile ./files/discord-cough-mute.py);
in {
  # The --learn CLI lives on PATH; the service runs the watcher.
  home.packages = [coughMute];

  systemd.user.services.discord-cough-mute = {
    Unit = {
      Description = "Mute Discord's mic while the HOTAS cough button is held";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${coughMute}/bin/discord-cough-mute";
      # pactl (PipeWire's pulse client) for per-app stream muting.
      Environment = ["PATH=${lib.makeBinPath [pkgs.pulseaudio]}"];
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
