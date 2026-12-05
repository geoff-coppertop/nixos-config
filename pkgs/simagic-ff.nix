{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
# Out-of-tree force-feedback driver for SIMAGIC wheelbases
# (github.com/JacKeTUs/simagic-ff), built against the host kernel and loaded
# via boot.extraModulePackages in modules/simagic.nix. FFB requires wheelbase
# firmware post-v159 / Simpro v2 (flashed once from Windows or a USB-passthrough
# VM — see hosts/stargazer/README.md).
#
# rev = "master": no tagged release exists upstream. Re-pinned from CI's
# build-job hash-mismatch each time upstream moves — see
# hosts/stargazer/README.md § Known Gotchas.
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

  # The upstream Makefile's default target hardcodes
  # `/lib/modules/$(shell uname -r)/build`, which doesn't exist in the Nix
  # sandbox (its uname doesn't match the linux-${kernel.modDirVersion}-dev
  # package being built against — CI: "No such file or directory"). Bypass
  # that wrapper and invoke kbuild's own external-module target directly,
  # which every out-of-tree module's Makefile calls internally regardless of
  # how its own default target locates the kernel tree.
  # kernelModuleMakeFlags (from boot.kernelPackages) carries the cmd_sign
  # override that routes module signing through kmodigest instead of the
  # kernel's own sign-file — without it, modules_install produces a .ko but
  # no .ko.cer, and nixpkgs' module aggregation step fails per module
  # (nixpkgs#575192; same fix upstream applies it via nixpkgs#576293 for
  # openrazer, there through `makeFlags` since that package uses stdenv's
  # own install phase rather than a hand-written one).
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
