{pkgs, ...}: let
  nas = import ../../lib/nas.nix;
  thomasga = import ../../users/thomasga/account.nix;
  circle-plymouth = import ./circle-plymouth.nix {inherit pkgs;};
in {
  imports = [
    ./hardware.nix
    ./nvidia.nix
    ./disko.nix
    ./secrets.nix
    ./monitors.nix
    ./stream-display.nix
    ./wake-on-lan.nix

    ../../profiles/common
    ../../profiles/desktop
    ../../profiles/dev

    ../../modules
  ];

  custom = {
    # input: cough-button evdev reader; dialout: SimHub's Arduino; uinput:
    # Sunshine's virtual input (else it falls back to a GNOME portal prompt
    # on every login).
    users.thomasga = thomasga // {groups = ["wheel" "networkmanager" "plugdev" "input" "dialout" "uinput"];};

    gaming.enable = true;
    vr.enable = true;
    wineGaming.enable = true;
    eightBitDo.enable = true;
    gameStreaming.enable = true;
    # A desktop: blank at 15 min, lock 1 min after that (so waking from the
    # blank doesn't ask for a password), suspend 20 min after the blank.
    power = {
      blankAfter = 900;
      lockAfter = 60;
      suspend = {
        when = "always";
        after = 1200;
      };
    };
    simagic.enable = true;

    # Mandatory per profiles/common/base.nix.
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

    networkDrives = {
      enable = true;
      nas.host = nas.host;
      users.thomasga = {
        enable = true;
        share = nas.shares.personal;
      };
    };

    # Ethernet is primary (NetworkManager prefers it); Wi-Fi is the fallback.
    wifi.enable = true;

    btrfs.enable = true;
    fwupd.enable = true;
    secureBoot.enable = true;
    snapper.enable = true;
    tpmLuks.enable = true;
  };

  boot = {
    plymouth = {
      enable = true;
      theme = "circle";
      themePackages = [circle-plymouth];
    };
    # Keep boot log lines from printing over the splash.
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "splash"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
  };

  # The games disk's `initrdUnlock = false` (disko.nix) adds no unlock at all,
  # so this crypttab entry opens it in stage 2. `nofail` (and on its mount)
  # keeps an un-entered unlock from blocking boot.
  environment.etc.crypttab.text = ''
    games /dev/disk/by-partlabel/disk-games-games none luks,nofail,timeout=10
  '';

  # disko's btrfs subvolume type has no owner/mode option, so /games mounts
  # root:root 0755 by default; `z` fixes mode/owner on the existing path
  # (idempotent, doesn't create it) rather than requiring a manual chown.
  systemd.tmpfiles.rules = ["z /games 2775 root users - -"];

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
