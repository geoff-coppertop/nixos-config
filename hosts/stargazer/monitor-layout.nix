# stargazer's desk layout, shared by monitors.nix (GDM's monitors.xml) and
# stream-display.nix (Sunshine's restore). The Samsung sits behind a KVM, so
# either monitor can be the only one connected.
{
  # HDMI dummy plug: a display only Sunshine streams, disabled otherwise.
  # mutter names it HDMI-1; KMS (Sunshine's capture) names it HDMI-A-1.
  dummy = {
    connector = "HDMI-1";
    kmsConnector = "HDMI-A-1";
    vendor = "XMD";
    product = "Mi TV";
    serial = "0x00000000";
  };

  lg = {
    connector = "DP-1";
    vendor = "GSM";
    product = "LG ULTRAGEAR";
    serial = "206NTNH7S023";
    width = 1440;
    height = 2560;
    rate = "119.998";
    x = 5120;
    y = 0;
  };
  samsung = {
    connector = "DP-2";
    vendor = "SAM";
    product = "Odyssey G91F";
    serial = "HNTYB01526";
    width = 5120;
    height = 1440;
    rate = "143.984";
    x = 0;
    y = 600;
  };
}
