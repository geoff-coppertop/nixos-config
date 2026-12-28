{
  config,
  pkgs,
  ...
}: let
  steam = "${config.programs.steam.package}/bin/steam";
  bigPicture = pkgs.writeShellApplication {
    name = "stream-big-picture";
    runtimeInputs = [pkgs.coreutils pkgs.procps pkgs.systemd];
    text = ''
      case "''${1:-}" in
        # Its own unit, or restarting Sunshine kills Steam.
        open) systemd-run --user --collect --quiet ${steam} steam://open/bigpicture ;;
        # Only a running Steam: otherwise this starts Steam and waits on it.
        close) if pgrep -u "$(id -u)" -x steam >/dev/null; then ${steam} steam://close/bigpicture; fi ;;
        *)
          echo "usage: stream-big-picture open|close" >&2
          exit 2
          ;;
      esac
    '';
  };
in {
  services.sunshine.applications.apps = [
    {
      name = "Desktop";
      image-path = "desktop.png";
    }
    {
      name = "Steam Big Picture";
      image-path = "steam.png";
      detached = ["${bigPicture}/bin/stream-big-picture open"];
      prep-cmd = [
        {
          do = "";
          undo = "${bigPicture}/bin/stream-big-picture close";
        }
      ];
    }
  ];
}
