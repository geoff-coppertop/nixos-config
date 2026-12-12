{pkgs, ...}: {
  # `dcs-bench`: options.lua profiles plus scored VR runs of DCS on WiVRn.
  # Usage and how a run is scored: hosts/stargazer/README.md § DCS VR benchmarking.
  home.packages = [
    (pkgs.writers.writePython3Bin "dcs-bench" {flakeIgnore = ["E501"];}
      (builtins.readFile ./files/dcs-bench.py))
  ];
}
