{
  lib,
  pkgs,
  ...
}: {
  # CUPS printing — desktop baseline, independent of which DE is selected.
  services.printing.enable = true;

  # CUPS 2.4.20 gives every DNS-SD temporary queue the device URI "://"
  # (OpenPrinting/cups#1751). Fixed in 2.4.21; drop this override then.
  services.printing.package = pkgs.cups.overrideAttrs (old:
    lib.optionalAttrs (lib.versionOlder old.version "2.4.21") {
      patches =
        (old.patches or [])
        ++ [
          (pkgs.fetchpatch {
            url = "https://github.com/OpenPrinting/cups/commit/67dcee9f60a2a1410993510ab00c7203af5c5804.patch";
            includes = ["scheduler/ipp.c"];
            hash = "sha256-QPJbghN7RB4emb3EOt+jK3qv21gVcbog4LtvAVbL46I=";
          })
          (pkgs.fetchpatch {
            url = "https://github.com/OpenPrinting/cups/commit/e11ff1a9e8c6ec71edbaac5d5e5590d11aff64ef.patch";
            hash = "sha256-MJKUZsQDYI+6PRRc+Nsods2UH41fRx5FYIL6GVVB8ic=";
          })
        ];
    });
}
