{pkgs, ...}: let
  inherit (import ./monitor-layout.nix) lg samsung;
  mode = m: "${toString m.width}x${toString m.height}@${m.rate}";

  # Sunshine runs `start` before a stream and `stop` when the client quits the
  # app (not on a mere disconnect). A stream shows the Samsung, or the LG when
  # the KVM has the Samsung, switched to a 16:9 mode near the client's: the
  # LG turns landscape for it. gdctl changes are temporary, so a logout also
  # restores the desk.
  streamDisplay = pkgs.writeShellApplication {
    name = "stream-display";
    runtimeInputs = [pkgs.mutter];
    text = ''
      connected() {
        grep -qx connected /sys/class/drm/card*-"$1"/status 2>/dev/null
      }

      # The saved desk layout for whichever monitors the KVM left connected.
      desk=()
      desk_layout() {
        if connected ${samsung.connector} && connected ${lg.connector}; then
          desk=(-L -M ${samsung.connector} --mode ${mode samsung} --primary --x ${toString samsung.x} --y ${toString samsung.y}
            -L -M ${lg.connector} --mode ${mode lg} --x ${toString lg.x} --y ${toString lg.y})
        elif connected ${samsung.connector}; then
          desk=(-L -M ${samsung.connector} --mode ${mode samsung} --primary)
        else
          desk=(-L -M ${lg.connector} --mode ${mode lg} --primary)
        fi
      }

      case "''${1:-}" in
        start)
          # Both monitors offer 1080p and 1440p (the LG as portrait modes),
          # at 60 or 120 Hz; neither does 4K.
          height=''${SUNSHINE_CLIENT_HEIGHT:-1080}
          fps=''${SUNSHINE_CLIENT_FPS:-60}
          if [ "$height" -ge 1440 ]; then
            w=2560 h=1440 hz60=59.951 hz120=119.998
          else
            w=1920 h=1080 hz60=60.000 hz120=119.879
          fi
          hz=$hz60
          if [ "$fps" -gt 60 ]; then hz=$hz120; fi
          if connected ${samsung.connector}; then
            stream=(-L -M ${samsung.connector} --mode "''${w}x''${h}@$hz" --primary)
            connected ${lg.connector} && stream+=(-L -M ${lg.connector} --mode ${mode lg} --right-of ${samsung.connector})
          else
            stream=(-L -M ${lg.connector} --mode "''${h}x''${w}@$hz" --transform 90 --primary)
          fi
          gdctl set "''${stream[@]}"
          ;;
        stop)
          desk_layout
          gdctl set "''${desk[@]}"
          ;;
        *)
          echo "usage: stream-display start|stop" >&2
          exit 1
          ;;
      esac
    '';
  };
in {
  environment.systemPackages = [streamDisplay];

  services.sunshine.settings = {
    # Without the Samsung, Sunshine falls back to the first monitor: the LG.
    output_name = samsung.connector;
    global_prep_cmd = builtins.toJSON [
      {
        do = "${streamDisplay}/bin/stream-display start";
        undo = "${streamDisplay}/bin/stream-display stop";
      }
    ];
  };
}
