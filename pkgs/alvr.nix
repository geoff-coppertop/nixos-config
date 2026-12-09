# ALVR from upstream `main`, not the v20.14.1 release nixpkgs ships: 20.14.1's
# driver starts its whole server when Steam's watchdog probe loads it, so Steam
# hosts a second ALVR that takes port 8082 and later segfaults Steam
# (https://github.com/alvr-org/ALVR/issues/3205, fixed by 45f07415, unreleased).
# Pinned to the last commit before upstream required Rust 1.100. The headset
# needs the matching v21.0.0-dev17 nightly client APK; the store client is 20.x.
{pkgs}: let
  src = pkgs.fetchFromGitHub {
    owner = "alvr-org";
    repo = "ALVR";
    rev = "66ffca3685ebbd614c261a75bd834230e0160cb4";
    fetchSubmodules = true;
    hash = "sha256-VlC2tvK1IHiB26BF7EYZ8YnpUsxsuIj+ybkT1eKyLQo=";
  };

  # main builds against FFmpeg n8.1 plus its own patch set (xtask/dependencies.rs),
  # not the 6.0 nixpkgs' ALVR package uses. Listed by name: globbing the
  # fetched `src` is import-from-derivation, which `nix flake check --no-build`
  # can't do. Every file in alvr/xtask/patches at the pinned rev.
  ffmpegPatchNames = [
    "0001-lavu-hwcontext_vulkan-Fix-importing-RGBx-frames-to-C.patch"
    "0002-vaapi_encode-Force-enable-global-header.patch"
    "0003-vaapi_encode_h265-Set-vui_parameters_present_flag.patch"
    "0004-vaapi_encode-Allow-to-dynamically-change-bitrate-and.patch"
    "0005-vaapi_encode-Add-filler_data-option.patch"
    "0006-Add-AV_VAAPI_DRIVER_QUIRK_HEVC_ENCODER_ALIGN_64_16-f.patch"
  ];
  ffmpeg-alvr = pkgs.ffmpeg_8.overrideAttrs (old: {
    patches = old.patches ++ map (name: "${src}/alvr/xtask/patches/${name}") ffmpegPatchNames;
    doCheck = false;
  });
in
  (pkgs.alvr.override {inherit ffmpeg-alvr;}).overrideAttrs (finalAttrs: _: {
    inherit src;
    version = "21.0.0-dev17-unstable-2026-11-22";

    cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
      inherit (finalAttrs) src;
      name = "alvr-${finalAttrs.version}";
      hash = "sha256-OxBXfYkGzyYwLFVQzUd+iHvjonQS2gwI141JxoJiMSI=";
    };

    # nixpkgs' patches no longer apply (one is already upstream). Short-circuit the
    # build script's vendored-deps lookups to nixpkgs paths instead.
    patches = [];
    postPatch = ''
      substituteInPlace alvr/server_openvr/build.rs \
        --replace-fail 'fn get_vulkan_headers_path() -> PathBuf {' \
          'fn get_vulkan_headers_path() -> PathBuf { return PathBuf::from("${pkgs.vulkan-headers}/include");' \
        --replace-fail 'fn get_ffmpeg_path() -> PathBuf {' \
          'fn get_ffmpeg_path() -> PathBuf { return PathBuf::from("${pkgs.lib.getDev ffmpeg-alvr}");' \
        --replace-fail 'fn get_linux_x264_path() -> PathBuf {' \
          'fn get_linux_x264_path() -> PathBuf { return PathBuf::from("${pkgs.lib.getDev pkgs.x264}");'
    '';
  })
