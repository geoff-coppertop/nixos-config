# xrizer 0.6 with the F1 25 startup fix; the patch header says when to drop it.
{pkgs}:
pkgs.xrizer.overrideAttrs (old: {
  patches = (old.patches or []) ++ [./xrizer-frame-timings.patch];
})
