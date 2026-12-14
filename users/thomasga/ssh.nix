{
  lib,
  pkgs,
  ...
}: let
  sshHosts = import ../../lib/ssh-hosts.nix;

  importedSettings =
    lib.mapAttrs (_: host: {
      HostName = host.hostName;
      User = host.user;
    })
    sshHosts;

  # If the host doesn't answer on port 22, send a magic packet and wait for
  # it. Always exits 0 so ssh goes on to connect (and report) either way.
  wakeHost = pkgs.writeShellApplication {
    name = "ssh-wake-host";
    runtimeInputs = with pkgs; [bash coreutils wakeonlan];
    text = ''
      mac=$1 host=$2
      up() { timeout 1 bash -c "exec 3<>/dev/tcp/$host/22" 2>/dev/null; }
      up && exit 0
      echo "Waking $host..." >&2
      wakeonlan "$mac" >/dev/null
      for _ in $(seq 30); do
        up && exit 0
        sleep 1
      done
      echo "$host did not wake" >&2
    '';
  };

  wakeSettings = lib.mapAttrs' (name: host:
    lib.nameValuePair "wake-${name}" {
      header = "Match originalhost ${lib.concatStringsSep "," (lib.unique ([name host.hostName] ++ host.aliases))} exec \"${lib.getExe wakeHost} ${host.wakeOnLanMac} ${host.hostName}\"";
    })
  (lib.filterAttrs (_: host: host ? wakeOnLanMac) sshHosts);
in {
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings =
      {
        "*" = {
          AddKeysToAgent = "yes";
          HashKnownHosts = false;
        };
      }
      // importedSettings
      // wakeSettings;
  };
}
