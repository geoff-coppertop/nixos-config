{
  # mutter's system-wide fallback (XDG_CONFIG_DIRS, i.e. /etc/xdg) for accounts
  # with no monitors.xml of their own — GDM's greeter has none, so it rendered
  # the portrait-mounted LG (DP-1) landscape. Mirrors thomasga's own file,
  # which still wins in-session.
  environment.etc."xdg/monitors.xml".text = ''
    <monitors version="2">
      <configuration>
        <layoutmode>logical</layoutmode>
        <logicalmonitor>
          <x>0</x>
          <y>0</y>
          <scale>1</scale>
          <primary>yes</primary>
          <transform>
            <rotation>right</rotation>
            <flipped>no</flipped>
          </transform>
          <monitor>
            <monitorspec>
              <connector>DP-1</connector>
              <vendor>GSM</vendor>
              <product>LG ULTRAGEAR</product>
              <serial>206NTNH7S023</serial>
            </monitorspec>
            <mode>
              <width>2560</width>
              <height>1440</height>
              <rate>119.998</rate>
            </mode>
          </monitor>
        </logicalmonitor>
      </configuration>
      <configuration>
        <layoutmode>logical</layoutmode>
        <logicalmonitor>
          <x>5120</x>
          <y>0</y>
          <scale>1</scale>
          <transform>
            <rotation>right</rotation>
            <flipped>no</flipped>
          </transform>
          <monitor>
            <monitorspec>
              <connector>DP-1</connector>
              <vendor>GSM</vendor>
              <product>LG ULTRAGEAR</product>
              <serial>206NTNH7S023</serial>
            </monitorspec>
            <mode>
              <width>2560</width>
              <height>1440</height>
              <rate>119.998</rate>
            </mode>
          </monitor>
        </logicalmonitor>
        <logicalmonitor>
          <x>0</x>
          <y>600</y>
          <scale>1</scale>
          <primary>yes</primary>
          <monitor>
            <monitorspec>
              <connector>DP-2</connector>
              <vendor>SAM</vendor>
              <product>Odyssey G91F</product>
              <serial>HNTYB01526</serial>
            </monitorspec>
            <mode>
              <width>5120</width>
              <height>1440</height>
              <rate>143.984</rate>
            </mode>
          </monitor>
        </logicalmonitor>
      </configuration>
    </monitors>
  '';
}
