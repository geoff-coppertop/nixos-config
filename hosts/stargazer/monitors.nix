let
  inherit (import ./monitor-layout.nix) dummy lg samsung;

  spec = m: ''
    <monitorspec>
      <connector>${m.connector}</connector>
      <vendor>${m.vendor}</vendor>
      <product>${m.product}</product>
      <serial>${m.serial}</serial>
    </monitorspec>
  '';

  logical = m: {
    x,
    y,
    primary,
  }: ''
    <logicalmonitor>
      <x>${toString x}</x>
      <y>${toString y}</y>
      <scale>1</scale>
      ${
      if primary
      then "<primary>yes</primary>"
      else ""
    }
      <monitor>
        ${spec m}
        <mode>
          <width>${toString m.width}</width>
          <height>${toString m.height}</height>
          <rate>${m.rate}</rate>
        </mode>
      </monitor>
    </logicalmonitor>
  '';

  # Each layout twice: as is, and with the dummy plug connected but disabled,
  # so windows never land on it. mutter keys layouts by the set of connected
  # monitors, and thomasga's own file has no layouts that include the dummy.
  configurations = monitors: ''
    <configuration>
      <layoutmode>logical</layoutmode>
      ${monitors}
    </configuration>
    <configuration>
      <layoutmode>logical</layoutmode>
      ${monitors}
      <disabled>
        ${spec dummy}
      </disabled>
    </configuration>
  '';
in {
  # The LG (DP-1) is mounted portrait. Declaring that as its panel orientation
  # makes the kernel console and Plymouth draw it upright, and mutter composes
  # monitors.xml rotation on top of it, so DP-1 below is "normal", not "right".
  boot.kernelParams = ["video=DP-1:panel_orientation=right_side_up"];

  # mutter's /etc/xdg fallback for accounts with no monitors.xml of their own
  # (GDM's greeter) and for monitor sets thomasga's own file lacks.
  environment.etc."xdg/monitors.xml".text = ''
    <monitors version="2">
      ${configurations (logical lg {
      x = 0;
      y = 0;
      primary = true;
    })}
      ${configurations (logical samsung {
      x = 0;
      y = 0;
      primary = true;
    })}
      ${configurations (logical lg {
        inherit (lg) x y;
        primary = false;
      }
      + logical samsung {
        inherit (samsung) x y;
        primary = true;
      })}
    </monitors>
  '';
}
