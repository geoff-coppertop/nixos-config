{pkgs, ...}: {
  home.packages = [
    # The configurator runs flasher.pyz via a bare `python`, and nixpkgs
    # creates the hicolor icon dir without installing an icon into it.
    (pkgs.expresslrs-configurator.overrideAttrs (old: {
      postFixup =
        (old.postFixup or "")
        + ''
          wrapProgram $out/bin/expresslrs-configurator --prefix PATH : ${pkgs.python3}/bin
          cp $out/share/expresslrs-configurator/resources/assets/icons/512x512.png \
            $out/share/icons/hicolor/512x512/apps/expresslrs-configurator.png
        '';
    }))
  ];
}
