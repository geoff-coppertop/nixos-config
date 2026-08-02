_: let
  nas = import ../../lib/nas.nix;
  thomasga = import ../../users/thomasga/account.nix;
in {
  imports = [
    ./hardware.nix
    ./nvidia.nix
    ./disko.nix
    ./secrets.nix

    ../../profiles/common
    ../../profiles/desktop
    ../../profiles/dev

    ../../modules
  ];

  custom = {
    # "input": cough-button evdev reader; "dialout": SimHub's Arduino serial.
    users.thomasga = thomasga // {groups = ["wheel" "networkmanager" "plugdev" "input" "dialout"];};

    gaming.enable = true;
    vr.enable = true;
    wineGaming.enable = true;
    gameStreaming.enable = true;
    simagic.enable = true;

    # Mandatory per profiles/common/base.nix. Mirrors enterprise-d's nas block
    # exactly — repoPath is scoped by hostname (.../thomasga/stargazer), so
    # the two hosts' backups don't collide even though they share a NAS
    # target. credentialsFile and the restic password secret don't exist yet
    # (same as networkDrives below) — the backup unit logs and skips at
    # runtime until they're provisioned, same as wifi.enable below.
    backups = {
      enable = true;

      nas = {
        credentialsFile = "/run/agenix/thomasga/nas-smb-credentials";
        inherit (nas) host;
        share = nas.shares.personalBackups;
        mountPoint = "/mnt/nas-personal-backups";
      };

      users.thomasga.enable = true;
    };

    # Same Wi-Fi networks as enterprise-d (agt-home/iot/work). This desktop
    # connects primarily over Ethernet, which NetworkManager prefers
    # automatically (lower route metric) whenever the cable is present; Wi-Fi is
    # the fallback. Eval is fine now (the wifi/*.age files exist), but they are
    # encrypted for enterprise-d only — re-key them to include stargazer's host
    # key at provisioning or they will not decrypt at activation. See README.
    wifi.enable = true;

    btrfs.enable = true;
    fwupd.enable = true;
    secureBoot.enable = true;
    snapper.enable = true;
    tpmLuks.enable = true;

    # networkDrives and the SSH-identity/GitHub-token secrets stay off
    # until stargazer's host key is enrolled and its per-host .age files exist —
    # enabling them now would reference secrets that do not exist yet. See README.
  };

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      KbdInteractiveAuthentication = false;
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  networking.hostName = "stargazer";
  networking.hosts.${nas.ip} = [nas.host];

  system.stateVersion = "25.11";
}
