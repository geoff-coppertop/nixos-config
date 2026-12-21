let
  localFile = import ../../lib/local-file.nix;
in {
  # Patches gnomeExtensions.tiling-shell 18.0 via a global overlay, so the desktop profile and the home-manager helper (useGlobalPkgs) see one package.
  # Monitor names after a redraw: upstream PR #651 (drop when released). Per-monitor layout lists from monitors.json: upstream issue #357.
  nixpkgs.overlays = [
    (_final: prev: {
      gnomeExtensions =
        prev.gnomeExtensions
        // {
          tiling-shell = prev.gnomeExtensions.tiling-shell.overrideAttrs (old: {
            patches = (old.patches or []) ++ [(localFile {path = ./patches/tiling-shell-per-monitor.diff;})];
          });
        };
    })
  ];
}
