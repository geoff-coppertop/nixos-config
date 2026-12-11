{
  # Laptop-only: pins the internal eDP-1 panel, wrong on a desktop with
  # external monitors. Imported by enterprise-d's home entry only.
  home.file.".config/monitors.xml" = {
    force = true;
    text = ''
      <monitors version="2">
        <configuration>
          <logicalmonitor>
            <x>0</x>
            <y>0</y>
            <scale>2</scale>
            <primary>yes</primary>
            <monitor>
              <monitorspec>
                <connector>eDP-1</connector>
                <vendor>BOE</vendor>
                <product>NE135A1M-NY1</product>
                <serial>0x00000000</serial>
              </monitorspec>
              <mode>
                <width>2880</width>
                <height>1920</height>
                <rate>60.001</rate>
              </mode>
            </monitor>
          </logicalmonitor>
        </configuration>
      </monitors>
    '';
  };
}
