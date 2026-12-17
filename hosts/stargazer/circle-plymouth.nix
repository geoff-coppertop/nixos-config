{pkgs}:
# "circle" Plymouth theme from pack_1 of adi1090x/plymouth-themes. Upstream
# ships no NixOS packaging, so this does its "copy the theme folder" install
# into $out, as hosts/enterprise-d/framework-penguin-plymouth.nix does.
pkgs.stdenv.mkDerivation {
  pname = "circle-plymouth";
  version = "unstable-2023-08-22";

  src = pkgs.fetchFromGitHub {
    owner = "adi1090x";
    repo = "plymouth-themes";
    rev = "5d8817458d764bff4ff9daae94cf1bbaabf16ede";
    hash = "sha256-e3lRgIBzDkKcWEp5yyRCzQJM6yyTjYC5XmNUZZroDuw=";
  };

  dontBuild = true;

  installPhase = let
    frames = builtins.genList (i: "progress-${toString i}.png") 101;
  in ''
    runHook preInstall

    themeDir=$out/share/plymouth/themes/circle
    mkdir -p "$themeDir"

    cd pack_1/circle
    cp circle.plymouth circle.script "$themeDir/"
    cp ${pkgs.lib.concatStringsSep " " frames} "$themeDir/"

    # Upstream hardcodes /usr/share/plymouth/themes/circle, which doesn't exist on NixOS.
    substituteInPlace "$themeDir/circle.plymouth" \
      --replace-fail "/usr/share/plymouth/themes/circle" "$themeDir"

    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Plymouth boot theme: a sci-fi circular progress spinner";
    homepage = "https://github.com/adi1090x/plymouth-themes";
    license = licenses.gpl3Only;
    platforms = platforms.linux;
  };
}
