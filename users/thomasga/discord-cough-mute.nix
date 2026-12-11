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

  # Started by the path unit below once `--learn` has written a binding, so an
  # unconfigured session doesn't restart-loop on "no button configured".
  systemd.user.services.discord-cough-mute = {
    Unit = {
      Description = "Mute Discord's mic while the HOTAS cough button is held";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
      ConditionPathExists = "%h/.config/discord-cough-mute/config";
    };
    Service = {
      ExecStart = "${coughMute}/bin/discord-cough-mute";
      # pactl (PipeWire's pulse client) for per-app stream muting.
      Environment = ["PATH=${lib.makeBinPath [pkgs.pulseaudio]}"];
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  systemd.user.paths.discord-cough-mute = {
    Unit.Description = "Start the HOTAS cough button watcher once a button is configured";
    Path.PathExists = "%h/.config/discord-cough-mute/config";
    Install.WantedBy = ["graphical-session.target"];
  };
}
