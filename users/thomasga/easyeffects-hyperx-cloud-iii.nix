{pkgs, ...}: let
  # The headset reports itself as a Cloud III S Wireless, which AutoEq has no
  # measurement for; this is AutoEq's EQ for the Cloud III Wireless (Rtings,
  # B&K 5128 rig), the closest measured model, transcribed from:
  # https://github.com/jaakkopasanen/AutoEq/blob/7ae0f56d53074872b028649617a22bbb4232feb7/results/Rtings/Bruel%20%26%20Kjaer%205128%20over-ear/HyperX%20Cloud%20III%20Wireless/HyperX%20Cloud%20III%20Wireless%20ParametricEQ.txt
  preset = "hyperx_cloud_iii_wireless";

  # EasyEffects keys autoload rules by PipeWire node name (which embeds this
  # dongle's serial) and the active route's description.
  node = "alsa_output.usb-HP__Inc_HyperX_Cloud_III_S_Wireless_C1V53005D3-00.analog-stereo";
  route = "Analog Output";
in {
  xdg.dataFile = {
    "easyeffects/output/${preset}.json".source = import ./easyeffects-eq-preset.nix {inherit pkgs;} {
      name = preset;
      preamp = -6.0;
      filters = [
        ["Lo-shelf" 105.0 0.70 2.0]
        ["Bell" 1280.0 0.23 (-3.7)]
        ["Bell" 2989.0 1.35 7.8]
        ["Bell" 274.0 0.93 3.3]
        ["Bell" 80.0 2.39 (-4.0)]
        ["Hi-shelf" 10000.0 0.70 6.0]
        ["Bell" 6436.0 5.93 (-3.6)]
        ["Bell" 35.0 3.30 0.7]
        ["Bell" 102.0 3.15 (-0.1)]
        ["Bell" 680.0 5.05 0.4]
      ];
    };

    "easyeffects/autoload/output/${node}:${route}.json".text = builtins.toJSON {
      device = node;
      device-description = "HyperX Cloud III S Wireless Analog Stereo";
      device-profile = route;
      preset-name = preset;
    };
  };
}
