{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
# Out-of-tree force-feedback driver for SIMAGIC wheelbases
# (github.com/JacKeTUs/simagic-ff), loaded via modules/simagic.nix.
# rev = "master": no tagged release upstream — see hosts/stargazer/README.md
# § Known Gotchas.
stdenv.mkDerivation {
  pname = "simagic-ff";
  version = "0-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "JacKeTUs";
    repo = "simagic-ff";
    rev = "master";
    hash = "sha256-TvYMBSdaCYC383EgiaRJNRO23aN8lGXhQJSXTVY4T2k=";
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;

  # Invoke kbuild directly: upstream's default target hardcodes
  # /lib/modules/$(uname -r)/build, which doesn't exist in the sandbox.
  # kernelModuleMakeFlags carries the kmodigest signing override — without it
  # modules_install yields no .ko.cer and nixpkgs' module aggregation fails
  # (nixpkgs#575192).
  buildPhase = ''
    runHook preBuild
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build M=$PWD \
      ${lib.escapeShellArgs kernelModuleMakeFlags} modules
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build M=$PWD \
      ${lib.escapeShellArgs kernelModuleMakeFlags} \
      INSTALL_MOD_PATH=$out INSTALL_MOD_DIR=extra \
      modules_install
    runHook postInstall
  '';

  meta = {
    description = "Force feedback driver for SIMAGIC steering wheelbases";
    homepage = "https://github.com/JacKeTUs/simagic-ff";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
