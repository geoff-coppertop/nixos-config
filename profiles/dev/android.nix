{pkgs, ...}: {
  # adb. No udev rules needed: systemd 258+ grants the seat user access to ADB
  # devices (uaccess).
  environment.systemPackages = [pkgs.android-tools];
}
