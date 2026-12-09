{pkgs, ...}: let
  # spinorama.org's automatic EQ for the Kanto YU Passive 4 (Erin's Audio Corner
  # measurement, Harman-score optimised; CC BY-NC-SA 4.0):
  # https://www.spinorama.org/speakers/Kanto%20YU4/ErinsAudioCorner/index_eac_eq.html
  # Transcribed by hand: the page's raw iir-autoeq.txt link 404s, so nothing to pin.
  # [frequency Hz, Q, gain dB], all peaking filters.
  filters = [
    [69.0 1.19 2.95]
    [121.0 1.6 (-3.77)]
    [149.0 1.71 (-0.23)]
    [235.0 2.79 0.42]
    [424.0 0.55 2.66]
    [1202.0 2.04 (-5.21)]
    [1642.0 3.0 2.99]
  ];

  bands = builtins.listToAttrs (pkgs.lib.imap0 (i: f: {
      name = "band${toString i}";
      value = {
        frequency = builtins.elemAt f 0;
        q = builtins.elemAt f 1;
        gain = builtins.elemAt f 2;
        type = "Bell";
        mode = "RLC (BT)";
        slope = "x1";
        mute = false;
        solo = false;
      };
    })
    filters);

  preset = {
    output = {
      blocklist = [];
      plugins_order = ["equalizer"];
      equalizer = {
        balance = 0.0;
        bypass = false;
        input-gain = -2.4; # spinorama's recommended preamp, to avoid clipping
        output-gain = 0.0;
        mode = "IIR";
        num-bands = builtins.length filters;
        pitch-left = 0.0;
        pitch-right = 0.0;
        split-channels = false;
        left = bands;
        right = bands;
      };
    };
  };
in {
  xdg.dataFile."easyeffects/output/kanto_yu4.json".source =
    pkgs.writeText "kanto_yu4.json" (builtins.toJSON preset);
  services.easyeffects.preset = "kanto_yu4";
}
