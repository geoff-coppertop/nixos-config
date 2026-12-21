{
  lib,
  mkProtonBinDerivation,
  fetchzip,
}:
mkProtonBinDerivation (finalAttrs: {
  pname = "proton-ge-lmu-bin";
  version = "GE-Proton10-34-LMU-hid_fixes-vr-bcrypt";
  steamDisplayName = finalAttrs.version;

  variants."x86_64-linux" = {
    toolName = finalAttrs.version;
    src = fetchzip {
      url = "https://github.com/JacKeTUs/proton-ge-custom/releases/download/${finalAttrs.version}/${finalAttrs.version}.tar.gz";
      hash = "sha256-asc31bZll1C0FplvHpMhWvE2aoXy6B/CBan5S4Cr9kM=";
    };
  };

  meta = {
    description = "GE-Proton with JacKeTUs' Le Mans Ultimate VR fixes";
    homepage = "https://github.com/JacKeTUs/proton-ge-custom";
    license = lib.licenses.bsd3;
  };
})
