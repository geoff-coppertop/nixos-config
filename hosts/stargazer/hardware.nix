{
  boot = {
    loader = {
      # lanzaboote force-disables systemd-boot; this is the pre-Secure-Boot fallback.
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
        # The firmware default ("keep") rendered huge, stretched text here.
        consoleMode = "max";
      };
      efi.canTouchEfiVariables = true;
    };
    initrd = {
      availableKernelModules = ["nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod"];

      # Double systemd's 90s default: root's LVM device timed out once during a
      # USB enumeration storm.
      systemd.settings.Manager.DefaultTimeoutStartSec = "180s";
    };

    # The Compx 2.4G receiver (3554:fa09) repeatedly fails enumeration at boot;
    # `k` = USB_QUIRK_NO_LPM (kernel-parameters.txt), scoped to this device.
    kernelParams = ["usbcore.quirks=3554:fa09:k"];
  };

  hardware = {
    cpu.amd.updateMicrocode = true;
    enableRedistributableFirmware = true;
  };

  services.fwupd.enable = true;
}
