{pkgs, ...}: let
  inherit (import ./monitor-layout.nix) dummy lg samsung;
  mode = m: "${toString m.width}x${toString m.height}@${m.rate}";

  # Sunshine runs `start` before a stream and `stop` when the client quits the
  # app (not on a mere disconnect). Streams go to the dummy plug only; the LG
  # and Samsung keep their saved layout throughout. gdctl changes are
  # temporary, so a logout also disables the dummy again.
  streamDisplay = pkgs.writeShellApplication {
    name = "stream-display";
    runtimeInputs = [pkgs.mutter];
    text = ''
      connected() {
        grep -qx connected /sys/class/drm/card*-"$1"/status 2>/dev/null
      }

      # The saved desk layout for whichever monitors the KVM left connected;
      # $1 is "--primary" to give the desk the primary monitor, or empty.
      desk=()
      last=""
      desk_layout() {
        if connected ${samsung.connector} && connected ${lg.connector}; then
          desk=(-L -M ${samsung.connector} --mode ${mode samsung} ''${1:+"$1"} --x ${toString samsung.x} --y ${toString samsung.y}
            -L -M ${lg.connector} --mode ${mode lg} --x ${toString lg.x} --y ${toString lg.y})
          last=${lg.connector}
        elif connected ${samsung.connector}; then
          desk=(-L -M ${samsung.connector} --mode ${mode samsung} ''${1:+"$1"})
          last=${samsung.connector}
        else
          desk=(-L -M ${lg.connector} --mode ${mode lg} ''${1:+"$1"})
          last=${lg.connector}
        fi
      }

      case "''${1:-}" in
        start)
          if ! connected ${dummy.kmsConnector}; then
            echo "stream-display: the HDMI dummy plug is not connected" >&2
            exit 1
          fi
          # The dummy's modes: 4K only at 30 Hz, 1440p at 60, 1080p up to 120.
          height=''${SUNSHINE_CLIENT_HEIGHT:-1080}
          fps=''${SUNSHINE_CLIENT_FPS:-60}
          if [ "$height" -ge 2160 ] && [ "$fps" -le 30 ]; then
            res=3840x2160@29.970
          elif [ "$height" -ge 1440 ]; then
            res=2560x1440@59.951
          elif [ "$fps" -gt 60 ]; then
            res=1920x1080@119.879
          else
            res=1920x1080@60.000
          fi
          desk_layout ""
          # Primary, so Big Picture and new windows open on the streamed display.
          gdctl set "''${desk[@]}" -L -M ${dummy.connector} --mode "$res" --primary --right-of "$last"
          # Sunshine lists KMS outputs as soon as this returns, and only lists
          # an output once it is scanning out a frame; until then it falls
          # back to the LG. Wait for the connector, then for a first frame.
          for _ in $(seq 50); do
            grep -qx enabled /sys/class/drm/card*-${dummy.kmsConnector}/enabled && break
            sleep 0.1
          done
          sleep 1
          ;;
        stop)
          desk_layout --primary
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
    output_name = dummy.kmsConnector;
    global_prep_cmd = builtins.toJSON [
      {
        do = "${streamDisplay}/bin/stream-display start";
        undo = "${streamDisplay}/bin/stream-display stop";
      }
    ];
  };
}
