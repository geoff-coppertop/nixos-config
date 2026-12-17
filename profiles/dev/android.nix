{pkgs, ...}: {
  # adb, e.g. to sideload the ALVR client onto the Quest. No udev rules needed:
  # systemd 258+ grants the seat user access to ADB devices (uaccess).
  environment.systemPackages = [pkgs.android-tools];
}
