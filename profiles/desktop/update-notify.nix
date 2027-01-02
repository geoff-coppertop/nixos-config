{
  config,
  lib,
  pkgs,
  ...
}: let
  sshHosts = import ../../lib/ssh-hosts.nix;

  self = config.networking.hostName;

  targets =
    lib.mapAttrsToList (name: host: "${name} ${host.user}@${host.hostName}")
    (lib.filterAttrs (name: _: name != self) sshHosts);

  # Advisory "busy" hints, shown next to a pending host only; a failed check
  # adds nothing. ARM's own job list (arm /json?mode=joblist, port =
  # custom.autoRip.webPort, loopback-reachable on excelsior) is the only
  # source with a documented, read-only signal. Factorio runs without RCON and
  # DCS has no documented session signal, so neither is checked.
  busyScript = ''
    case "$1" in
      excelsior)
        if json=$(ssh -o BatchMode=yes -o ConnectTimeout=5 "$2" 'curl -fsS --max-time 5 "http://127.0.0.1:8080/json?mode=joblist"' 2>/dev/null) &&
          jq -e '.success == true and (.results | length) > 0' <<<"$json" >/dev/null 2>&1; then
          echo "ARM job in progress"
        fi
        ;;
    esac
  '';

  updateNotify = pkgs.writeShellApplication {
    name = "update-notify";
    runtimeInputs = with pkgs; [openssh libnotify coreutils jq];
    text = ''
      busy() {
        ${busyScript}
      }

      probe='readlink -f /run/current-system; readlink -f /nix/var/nix/profiles/system'

      targets=(${lib.escapeShellArgs targets})
      pending=()
      unreachable=()

      # "pending" = the staged system profile differs from the running system.
      compare() {
        local running staged
        { read -r running; read -r staged; } <<<"$1"
        [ "$running" != "$staged" ]
      }

      if out=$(readlink -f /run/current-system; readlink -f /nix/var/nix/profiles/system) && compare "$out"; then
        pending+=("${self}")
      fi

      for entry in "''${targets[@]}"; do
        read -r name target <<<"$entry"
        if out=$(ssh -o BatchMode=yes -o ConnectTimeout=5 "$target" "$probe" 2>/dev/null); then
          if compare "$out"; then
            note=$(busy "$name" "$target" || true)
            pending+=("$name''${note:+ ($note)}")
          fi
        else
          unreachable+=("$name")
        fi
      done

      body=""
      if [ "''${#pending[@]}" -gt 0 ]; then
        body="Update waiting (reboot or switch): ''${pending[*]}"
      fi
      if [ -n "$body" ] && [ "''${#unreachable[@]}" -gt 0 ]; then
        body+=$'\n'"Unreachable: ''${unreachable[*]}"
      fi

      if [ -n "$body" ]; then
        notify-send --app-name="update-notify" --icon=software-update-available "NixOS updates pending" "$body"
      fi
    '';
  };
in {
  systemd.user = {
    services.update-notify = {
      description = "Notify when any managed NixOS host has a staged update";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe updateNotify;
      };
    };

    timers.update-notify = {
      description = "Daily check for staged NixOS updates";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      timerConfig = {
        OnStartupSec = "3min";
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
