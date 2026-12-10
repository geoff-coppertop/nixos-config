{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkIf mkMerge mkOption types;
  cfg = config.custom.power;

  suspendEnabled = cfg.suspend.when != "never";
  # "onBattery" suspends only off mains: an AC inhibitor holds logind's idle
  # action back, and a watchdog forces the suspend past app inhibitors.
  suspendOnBatteryOnly = cfg.suspend.when == "onBattery";

  # Exits 0 when running on AC, 1 when on battery. Only Mains-type supplies
  # count: the Framework's USB-C PD source ports (ucsi-source-psy-*, type
  # "USB") can read online=1 on battery while sourcing power to a peripheral,
  # so a bare /sys/class/power_supply/*/online glob false-positives.
  onAc = pkgs.writeShellScript "on-ac-power" ''
    for t in /sys/class/power_supply/*/type; do
      [ "$(${pkgs.coreutils}/bin/cat "$t" 2>/dev/null)" = Mains ] || continue
      read -r online < "''${t%type}online" 2>/dev/null || continue
      [ "$online" = 1 ] && exit 0
    done
    exit 1
  '';

  # Exits 0 when any active remote login (SSH) session exists. SSH counts as
  # activity for the suspend chain: someone is working on this machine even
  # when the local graphical session is idle.
  anyRemote = pkgs.writeShellScript "any-remote-session" ''
    for s in $(${pkgs.systemd}/bin/loginctl list-sessions --no-legend 2>/dev/null | ${pkgs.gawk}/bin/awk '{print $1}'); do
      [ "$(${pkgs.systemd}/bin/loginctl show-session "$s" -p Remote --value 2>/dev/null)" = yes ] || continue
      [ "$(${pkgs.systemd}/bin/loginctl show-session "$s" -p State --value 2>/dev/null)" != closing ] && exit 0
    done
    exit 1
  '';
in {
  options.custom.power = {
    blankAfter = mkOption {
      type = types.ints.positive;
      default = 300;
      description = "Seconds of inactivity before the screen blanks and locks (GNOME idle-delay). It is also when the session reports idle to logind, which the suspend chain counts from.";
    };

    lockAfter = mkOption {
      type = types.ints.unsigned;
      default = 0;
      description = "Seconds after the screen blanks before it locks (GNOME lock-delay); 0 locks as it blanks.";
    };

    suspend = {
      when = mkOption {
        type = types.enum ["never" "onBattery" "always"];
        default = "never";
        description = "When an idle machine suspends. `onBattery` also forces the suspend past application inhibitors; use `always` on a machine with no battery.";
      };

      after = mkOption {
        type = types.ints.positive;
        default = 30;
        description = "Seconds the session must stay idle after the screen blanks before the machine suspends.";
      };
    };

    battery.criticalAction = mkOption {
      type = types.nullOr (types.enum ["PowerOff" "Hibernate" "HybridSleep"]);
      default = null;
      description = "What UPower does at critical battery (2%). Null leaves UPower's policy alone, for machines with no battery.";
    };
  };

  config = mkMerge [
    # Everything downstream — logind's IdleAction, the battery watchdog, the
    # suspend->hibernate RTC chain — keys off the logind session IdleHint. The
    # only thing the active session must provide is setting IdleHint=yes after
    # blankAfter seconds of inactivity, whatever the DE.
    (mkIf suspendEnabled {
      services.logind.settings.Login = {
        IdleAction = "suspend";
        IdleActionSec = "${toString cfg.suspend.after}s";
      };

      systemd = {
        user.services.idle-hint = {
          # GNOME/Mutter sets IdleHint natively at its idle-delay but does not
          # implement ext-idle-notify-v1, so this unit skips itself there; any
          # compositor that does implement it is covered by swayidle instead.
          description = "Set logind IdleHint via ext-idle-notify on non-GNOME compositors";
          wantedBy = ["graphical-session.target"];
          partOf = ["graphical-session.target"];
          after = ["graphical-session.target"];
          unitConfig = {
            # On a compositor without ext-idle-notify-v1, swayidle exits nonzero
            # and Restart would loop every 10s forever, quietly. Cap it so the
            # unit lands in a visible 'failed' state instead.
            StartLimitIntervalSec = "5min";
            StartLimitBurst = 4;
          };
          serviceConfig = {
            Type = "simple";
            Restart = "on-failure";
            RestartSec = "10s";
            # ExecCondition exit 1 = skip cleanly, not a failure. The gdm user's
            # manager is excluded too: GDM's Mutter also lacks ext-idle-notify-v1,
            # and the greeter gets its IdleHint from greeter-idle-hint below.
            ExecCondition = pkgs.writeShellScript "idle-hint-not-gnome" ''
              [ "$(${pkgs.coreutils}/bin/id -un)" = gdm ] && exit 1
              case "''${XDG_CURRENT_DESKTOP:-}" in
                *GNOME*) exit 1 ;;
              esac
            '';
            ExecStart = "${pkgs.swayidle}/bin/swayidle -w idlehint ${toString cfg.blankAfter}";
          };
        };

        services = {
          # SSH counts as activity. Two mechanisms are needed because the chain
          # has two independent triggers: this inhibitor blocks logind's
          # IdleAction (which would otherwise fire once a keystroke-quiet SSH
          # session goes idle-by-tty-atime alongside the idle local session),
          # and the battery-idle-suspend watchdog checks for remote sessions
          # itself — it forces suspend with -i, so no inhibitor can stop it.
          remote-session-idle-inhibitor = {
            description = "Block logind idle action while remote (SSH) sessions are active";
            wantedBy = ["multi-user.target"];
            serviceConfig = {
              Type = "simple";
              Restart = "on-failure";
              RestartSec = "10s";
              ExecStart = pkgs.writeShellScript "remote-session-idle-inhibitor" ''
                while :; do
                  if ${anyRemote}; then
                    ${pkgs.systemd}/bin/systemd-inhibit \
                      --what=idle --who=remote-sessions --why=active-ssh-session --mode=block \
                      ${pkgs.bash}/bin/bash -c \
                        'while ${anyRemote}
                         do sleep 15
                         done'
                  fi
                  sleep 15
                done
              '';
            };
          };

          # A greeter-class session (GDM's login screen — or any display
          # manager's) never reports idle on its own here: the GDM dconf profile
          # sets idle-delay=0 to fix resume blanking (profiles/desktop/gnome.nix),
          # which disables the greeter compositor's idle tracking, so the session
          # pins IdleHint=no and blocks IdleAction forever. Nobody "uses" a login
          # screen: an active greeter session is idle by definition. This marks
          # it so within ~30s of the greeter becoming active, on AC and battery
          # alike. Repeated SetIdleHint(yes) calls are no-ops in logind.
          greeter-idle-hint = {
            description = "Mark an active greeter session idle so IdleAction can fire";
            serviceConfig = {
              Type = "oneshot";
              ExecStart = pkgs.writeShellScript "greeter-idle-hint" ''
                sid=$(${pkgs.systemd}/bin/loginctl show-seat seat0 -p ActiveSession --value 2>/dev/null)
                [ -n "$sid" ] || exit 0
                [ "$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p Class --value 2>/dev/null)" = greeter ] || exit 0
                [ "$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p IdleHint --value 2>/dev/null)" = yes ] && exit 0
                path=$(${pkgs.systemd}/bin/busctl call org.freedesktop.login1 /org/freedesktop/login1 \
                  org.freedesktop.login1.Manager GetSession s "$sid" | ${pkgs.gawk}/bin/awk '{gsub(/"/, ""); print $2}')
                [ -n "$path" ] || exit 0
                ${pkgs.systemd}/bin/busctl call org.freedesktop.login1 "$path" \
                  org.freedesktop.login1.Session SetIdleHint b true
                ${pkgs.util-linux}/bin/logger -t greeter-idle-hint "greeter session $sid active, IdleHint set, IdleAction suspend follows"
              '';
            };
          };
        };

        timers.greeter-idle-hint = {
          description = "Periodic greeter idle-hint check";
          wantedBy = ["timers.target"];
          timerConfig = {
            OnBootSec = "30s";
            OnUnitActiveSec = "30s";
            AccuracySec = "5s";
          };
        };
      };
    })

    (mkIf suspendOnBatteryOnly {
      # The battery-idle-suspend watchdog forces `systemctl suspend -i` past a
      # block-mode application inhibitor. That override is gated by the polkit
      # action suspend-ignore-inhibit, whose default requires interactive admin
      # auth even for root. A non-interactive system service has no polkit
      # agent, so without this rule the request is denied silently. Grant it
      # for root only; the interactive user is unaffected.
      security.polkit.extraConfig = ''
        polkit.addRule(function(action, subject) {
          if ((action.id == "org.freedesktop.login1.suspend-ignore-inhibit" ||
               action.id == "org.freedesktop.login1.hibernate-ignore-inhibit") &&
              subject.user == "root") {
            return polkit.Result.YES;
          }
        });
      '';

      systemd = {
        # Hold the logind idle inhibitor only while on AC power, allowing
        # logind's IdleAction to fire on battery. One long-lived loop rather
        # than exit-and-restart, which wrote Started/Deactivated journal lines
        # for hours. The DE's own power manager is disabled from sleeping the
        # system (see the gsd-power keys in users/thomasga/gnome.nix) so
        # nothing races with logind.
        user.services."logind-idle-inhibitor" = {
          description = "Block logind idle action while on AC power";
          wantedBy = ["graphical-session.target"];
          partOf = ["graphical-session.target"];
          serviceConfig = {
            Type = "simple";
            Restart = "on-failure";
            RestartSec = "10s";
            # The greeter must be allowed to idle-suspend even on AC (there are
            # no user processes to protect), so this never runs in the gdm
            # user's manager.
            ExecCondition = pkgs.writeShellScript "inhibitor-not-gdm" ''
              [ "$(${pkgs.coreutils}/bin/id -un)" != gdm ]
            '';
            ExecStart = pkgs.writeShellScript "logind-idle-inhibitor" ''
              while :; do
                if ${onAc}; then
                  ${pkgs.systemd}/bin/systemd-inhibit \
                    --what=idle --who=power-manager --why=on-ac-power --mode=block \
                    ${pkgs.bash}/bin/bash -c \
                      'until ! ${onAc}
                       do sleep 5
                       done'
                fi
                sleep 5
              done
            '';
          };
        };

        # Force suspend on battery after sustained idle, overriding application
        # inhibitors. An app holding a block-mode sleep inhibitor (e.g. a
        # browser "Playing video" inhibit) otherwise makes logind refuse the
        # idle suspend forever, draining the battery. Policy: on battery,
        # sustained idle wins.
        #
        # logind's own IdleAction handles the uninhibited case; this watchdog
        # reaches its threshold (suspend.after + 30s past the IdleHint) only
        # when that suspend was refused, then forces it (authorised for root by
        # the polkit rule above). Idle duration is measured by how long the
        # session's IdleHint has continuously been "yes", timed with a /run
        # state file and wall-clock `date +%s` — never by subtracting logind's
        # CLOCK_MONOTONIC IdleSinceHint from CLOCK_BOOTTIME /proc/uptime, which
        # would double-count every second spent suspended.
        services.battery-idle-suspend = {
          description = "Force suspend on battery after sustained idle, overriding inhibitors";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = pkgs.writeShellScript "battery-idle-suspend" ''
              state=/run/battery-idle-suspend-since
              log() {
                ${pkgs.util-linux}/bin/logger -t battery-idle-suspend "$1"
              }

              # Reset branches log only when a countdown was actually in
              # progress (state file exists): the timer fires every minute for
              # hours in steady state, and unconditional logging would drown the
              # journal.
              ${onAc} && {
                [ -f "$state" ] && log "countdown reset: back on AC"
                ${pkgs.coreutils}/bin/rm -f "$state"
                exit 0
              }

              session=$(${pkgs.systemd}/bin/loginctl show-seat seat0 -p ActiveSession --value 2>/dev/null)
              [ -n "$session" ] || {
                [ -f "$state" ] && log "countdown reset: no active session"
                ${pkgs.coreutils}/bin/rm -f "$state"
                exit 0
              }

              if [ "$(${pkgs.systemd}/bin/loginctl show-session "$session" -p IdleHint --value 2>/dev/null)" != yes ]; then
                [ -f "$state" ] && log "countdown reset: session active again"
                ${pkgs.coreutils}/bin/rm -f "$state"
                exit 0
              fi

              # SSH counts as activity: never force suspend out from under an
              # active remote session, even though the local session is idle.
              if ${anyRemote}; then
                [ -f "$state" ] && log "countdown reset: remote session active"
                ${pkgs.coreutils}/bin/rm -f "$state"
                exit 0
              fi

              now=$(${pkgs.coreutils}/bin/date +%s)
              [ -f "$state" ] || {
                echo "$now" > "$state"
                log "on battery, session idle, countdown started"
              }
              since=$(${pkgs.coreutils}/bin/cat "$state" 2>/dev/null || echo "$now")
              [ $((now - since)) -ge ${toString (cfg.suspend.after + 30)} ] || exit 0

              log "on battery, session idle $((now - since))s past hint, forcing suspend -i"
              ${pkgs.coreutils}/bin/rm -f "$state"
              ${pkgs.systemd}/bin/systemctl suspend -i
            '';
          };
        };

        timers.battery-idle-suspend = {
          description = "Periodic battery idle-suspend check";
          wantedBy = ["timers.target"];
          timerConfig = {
            OnBootSec = "2min";
            OnUnitActiveSec = "1min";
            AccuracySec = "10s";
          };
        };
      };
    })

    # Critical-battery action is owned by UPower, not the DE: the daemon performs
    # it itself (via logind), so it works identically under any compositor.
    (mkIf (cfg.battery.criticalAction != null) {
      services.upower = {
        enable = true;
        usePercentageForPolicy = true;
        percentageLow = 10;
        percentageCritical = 3;
        percentageAction = 2;
        criticalPowerAction = cfg.battery.criticalAction;
      };
    })
  ];
}
