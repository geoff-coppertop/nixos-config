# EasyEffects as a per-user systemd service over pipewire. The headset has an
# autoload rule (shared by every host); any other output falls back to the
# host's speaker preset, set as services.easyeffects.preset by
# easyeffects-framework.nix / easyeffects-kanto-yu4.nix.
{
  config,
  lib,
  pkgs,
  ...
}: let
  speakerPreset = config.services.easyeffects.preset;
  kwriteconfig = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file easyeffects/db/easyeffectsrc --group Window";
in {
  imports = [./easyeffects-hyperx-cloud-iii.nix];

  services.easyeffects.enable = true;

  # The fallback lives in EasyEffects' own mutable config file, so set the two
  # keys rather than letting home-manager own the whole file.
  home.activation.easyeffectsAutoloadFallback = lib.mkIf (lib.isString speakerPreset && speakerPreset != "") (
    lib.hm.dag.entryAfter ["writeBoundary"] ''
      run ${kwriteconfig} --key outputAutoloadingUsesFallback --type bool true
      run ${kwriteconfig} --key outputAutoloadingFallbackPreset ${lib.escapeShellArg speakerPreset}
    ''
  );
}
