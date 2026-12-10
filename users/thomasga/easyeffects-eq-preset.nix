# Builds an EasyEffects output preset (a single IIR equalizer) from published
# parametric-EQ filters: each filter is [type frequencyHz q gainDb], with type
# one of EasyEffects' band types ("Bell", "Lo-shelf", "Hi-shelf").
{pkgs}: {
  name,
  preamp,
  filters,
}: let
  bands = builtins.listToAttrs (pkgs.lib.imap0 (i: f: {
      name = "band${toString i}";
      value = {
        type = builtins.elemAt f 0;
        frequency = builtins.elemAt f 1;
        q = builtins.elemAt f 2;
        gain = builtins.elemAt f 3;
        mode = "RLC (BT)";
        slope = "x1";
        mute = false;
        solo = false;
      };
    })
    filters);
in
  pkgs.writeText "${name}.json" (builtins.toJSON {
    output = {
      blocklist = [];
      plugins_order = ["equalizer"];
      equalizer = {
        balance = 0.0;
        bypass = false;
        input-gain = preamp; # the source's recommended preamp, to avoid clipping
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
  })
