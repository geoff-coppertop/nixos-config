{pkgs, ...}: {
  # spinorama.org's automatic EQ for the Kanto YU Passive 4 (Erin's Audio Corner
  # measurement, Harman-score optimised; CC BY-NC-SA 4.0):
  # https://www.spinorama.org/speakers/Kanto%20YU4/ErinsAudioCorner/index_eac_eq.html
  # Transcribed by hand: the page's raw iir-autoeq.txt link 404s, so nothing to pin.
  xdg.dataFile."easyeffects/output/kanto_yu4.json".source = import ./easyeffects-eq-preset.nix {inherit pkgs;} {
    name = "kanto_yu4";
    preamp = -2.4;
    filters = [
      ["Bell" 69.0 1.19 2.95]
      ["Bell" 121.0 1.6 (-3.77)]
      ["Bell" 149.0 1.71 (-0.23)]
      ["Bell" 235.0 2.79 0.42]
      ["Bell" 424.0 0.55 2.66]
      ["Bell" 1202.0 2.04 (-5.21)]
      ["Bell" 1642.0 3.0 2.99]
    ];
  };

  # Speakers are the fallback output preset; see easyeffects.nix.
  services.easyeffects.preset = "kanto_yu4";
}
