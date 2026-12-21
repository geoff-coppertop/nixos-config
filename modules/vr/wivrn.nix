{
  config,
  lib,
  pkgs,
  ...
}: let
  i686 = pkgs.pkgsi686Linux;
  # 32-bit OpenXR client for 32-bit games; android-tools: hosts/stargazer/README.md.
  wivrn32 = (i686.wivrn.override {clientLibOnly = true;}).overrideAttrs (old: {
    buildInputs = lib.remove i686.android-tools old.buildInputs;
  });
  # One OpenVR runtime dir: bin/linux64/ for 64-bit games, bin/ for 32-bit.
  xrizer = pkgs.symlinkJoin {
    name = "xrizer-multilib";
    paths = [pkgs.xrizer i686.xrizer];
  };
in
  lib.mkIf config.custom.vr.enable {
    services.wivrn = {
      enable = true;
      openFirewall = true;
      # WiVRn links every share/openxr/1/openxr_wivrn*.json as an active runtime.
      package = (pkgs.wivrn.override {ovrCompatSearchPaths = "${xrizer}/lib/xrizer";}).overrideAttrs (old: {
        postInstall =
          (old.postInstall or "")
          + ''
            ln -s ${wivrn32}/share/openxr/1/openxr_wivrn.i686.json $out/share/openxr/1/
          '';
      });
      steam = {
        package = config.programs.steam.package;
        importOXRRuntimes = true;
      };
    };
  }
