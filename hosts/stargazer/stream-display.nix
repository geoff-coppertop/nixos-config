{pkgs, ...}: let
  inherit (import ./monitor-layout.nix) lg samsung;
  mode = m: "${toString m.width}x${toString m.height}@${m.rate}";
  intellihide = "/org/gnome/shell/extensions/dash-to-dock/intellihide";

  # Sunshine runs `start` before a stream and `stop` when the client quits the
  # app (not on a mere disconnect). A stream shows the Samsung, switched to
  # the client's 16:9 mode as primary, with the LG unchanged beside it (or
  # the LG turned landscape when the KVM has the Samsung); for
  # any app but a desktop, `watch` keeps Big Picture full-screen on it, since
  # a running Steam opens Big Picture on a monitor of its choosing. gdctl
  # changes are temporary, so a logout also restores the desk.
  streamDisplay = pkgs.writeShellApplication {
    name = "stream-display";
    runtimeInputs = [pkgs.mutter pkgs.wmctrl pkgs.coreutils pkgs.gnugrep pkgs.util-linux pkgs.systemd pkgs.dconf pkgs.glib];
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

      # GNOME's portal grant covers the monitors present when it was given,
      # and restores no streams when one is missing. File every saved grant
      # under the monitors GNOME's permission store says it covers, and put
      # the one matching the connected monitors where Sunshine reads it; an
      # empty file (not a missing one, which keeps Sunshine's old token) makes
      # the portal ask, and the next call files the new grant.
      tokens=$HOME/.config/sunshine
      # Sunshine reads portal_token.<lowercased XDG_SESSION_DESKTOP>.
      desktop=''${XDG_SESSION_DESKTOP:-unknown}
      active=$tokens/portal_token.''${desktop,,}
      covers() {
        local data
        data=$(gdbus call --session -d org.freedesktop.impl.portal.PermissionStore \
          -o /org/freedesktop/impl/portal/PermissionStore \
          -m org.freedesktop.impl.portal.PermissionStore.Lookup remote-desktop "$1" 2>/dev/null) || return 0
        {
          if grep -qF '${lg.product}' <<<"$data"; then echo ${lg.connector}; fi
          if grep -qF '${samsung.product}' <<<"$data"; then echo ${samsung.connector}; fi
        } | sort | paste -sd+
      }
      token_select() {
        local need f t key
        need=$(for f in ${lg.connector} ${samsung.connector}; do if connected "$f"; then echo "$f"; fi; done | sort | paste -sd+)
        mkdir -p "$tokens"
        # Sunshine before 2026.1226 used an unsuffixed name.
        if [ ! -e "$active" ] && [ -s "$tokens/portal_token" ]; then mv "$tokens/portal_token" "$active"; fi
        rm -f "$tokens/portal_grant.set"
        # The active token is the newest, so it is filed last.
        for f in "$tokens"/portal_grant.* "$active"; do
          [ -s "$f" ] || continue
          t=$(cat "$f")
          key=$(covers "$t")
          if [ -n "$key" ]; then echo "$t" >"$tokens/portal_grant.$key.new"; fi
          if [ "$f" != "$active" ]; then rm -f "$f"; fi
        done
        for f in "$tokens"/portal_grant.*.new; do
          if [ -e "$f" ]; then mv "$f" "''${f%.new}"; fi
        done
        if [ -s "$tokens/portal_grant.$need" ]; then
          cp "$tokens/portal_grant.$need" "$active"
        else
          : >"$active"
        fi
      }

      pidfile=''${XDG_RUNTIME_DIR:-/tmp}/stream-display-watch.pid

      case "''${1:-}" in
        token)
          token_select
          ;;
        start)
          token_select
          # The client's own resolution, as Sunshine on Windows does, at the
          # refresh rate nearest its frame rate; 1080p or 1440p when the
          # monitor lacks that resolution. The LG lists its modes as portrait.
          w=''${SUNSHINE_CLIENT_WIDTH:-1920} h=''${SUNSHINE_CLIENT_HEIGHT:-1080} fps=''${SUNSHINE_CLIENT_FPS:-60}
          if connected ${samsung.connector}; then con=${samsung.connector} res=''${w}x''${h}; else con=${lg.connector} res=''${h}x''${w}; fi
          modes=$(gdctl show --modes | awk -v c="Monitor $con " 'index($0, c) { f = 1; next } /Monitor |Logical monitors/ { f = 0 } f' | grep -oE '[0-9]+x[0-9]+@[0-9.]+' | sort -u)
          if ! grep -q "^$res@" <<<"$modes"; then
            if [ "$h" -ge 1440 ]; then w=2560 h=1440; else w=1920 h=1080; fi
            if [ "$con" = ${samsung.connector} ]; then res=''${w}x''${h}; else res=''${h}x''${w}; fi
          fi
          m=$(grep "^$res@" <<<"$modes" | awk -F@ -v fps="$fps" '{ d = $2 - fps; if (d < 0) d = -d; if (best == "" || d < bd) { best = $0; bd = d } } END { print best }')
          if [ "$con" = ${samsung.connector} ]; then
            stream=(-L -M ${samsung.connector} --mode "$m" --primary)
            if connected ${lg.connector}; then stream+=(-L -M ${lg.connector} --mode ${mode lg} --right-of ${samsung.connector}); fi
          else
            # Without the Samsung, the LG turns landscape for the stream.
            stream=(-L -M ${lg.connector} --mode "$m" --transform 90 --primary)
          fi
          # Hide the dock behind full-screen windows. After a monitor change
          # a rebuilt dock stays shown until hovered; leaving intellihide hides it.
          dconf write ${intellihide} true
          gdctl set "''${stream[@]}"
          case "''${SUNSHINE_APP_NAME:-}" in
            *Desktop*) ;;
            *) setsid -f "$0" watch >/dev/null 2>&1 </dev/null ;;
          esac
          ;;
        watch)
          echo $$ >"$pidfile"
          # wmctrl reports stale positions after a mode change, so move each
          # new Big Picture window once, unconditionally, as soon as it appears.
          declare -A seen=()
          while sleep 0.2; do
            for id in $(wmctrl -l | awk '/ Steam Big Picture Mode$/ { print $1 }'); do
              [ -n "''${seen[$id]:-}" ] && continue
              seen[$id]=1
              wmctrl -i -r "$id" -b remove,fullscreen
              sleep 0.3
              wmctrl -i -r "$id" -e 0,100,100,1280,720
              sleep 0.3
              wmctrl -i -r "$id" -b add,fullscreen
            done
          done
          ;;
        stop)
          if [ -s "$pidfile" ]; then kill "$(cat "$pidfile")" 2>/dev/null || true; rm -f "$pidfile"; fi
          desk_layout
          gdctl set "''${desk[@]}"
          # Let dash-to-dock rebuild the dock first.
          sleep 2
          dconf write ${intellihide} false
          ;;
        *)
          echo "usage: stream-display start|stop|token" >&2
          exit 1
          ;;
      esac
    '';
  };
in {
  environment.systemPackages = [streamDisplay];

  # The startup encoder probe also opens portal sessions.
  systemd.user.services.sunshine.serviceConfig.ExecStartPre = "${streamDisplay}/bin/stream-display token";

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
