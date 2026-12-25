# Sunshine from upstream master until nixpkgs packages a release after
# v2026.914: that release's portal capture hangs with a saved grant
# (LizardByte/Sunshine#5750) and repeats frames on NVIDIA (#6228). Pinned by
# commit, since LizardByte deletes pre-release tags within a day.
#
# Upstream now fetches its dependencies with CPM at configure time; each is
# fetched here at the version package-lock.cmake pins and handed to CPM.
{
  lib,
  sunshine,
  fetchFromGitHub,
  fetchzip,
  fetchNpmDeps,
}: let
  version = "2026.1226.45032";
  rev = "76054f62452bf0a3b9f8c5ac1313248443637ad8";

  src = fetchFromGitHub {
    owner = "LizardByte";
    repo = "Sunshine";
    inherit rev;
    hash = "sha256-pkHfkU6MgSxGOmH+4GN+eujoerGmxNY1Vi6FxtKqju8=";
    fetchSubmodules = true;
  };

  gh = owner: repo: rev: hash: extra: fetchFromGitHub ({inherit owner repo rev hash;} // extra);

  # Keys are CPM package names, as package-lock.cmake declares them.
  cpm = {
    glad = gh "Dav1dde" "glad" "v2.0.8" "sha256-aWqqOtNbaWMIKN1KAnXfTbDOgcZ87XaXwVGVgePzLDE=" {};
    moonlight-common-c = gh "moonlight-stream" "moonlight-common-c" "b4ee1cea3d19e13c0b37c26585e6b1ee174effcb" "sha256-l4UMlfY523DhcuMDOHnYVYLRs2PxPrj7J2fiMveGvXk=" {fetchSubmodules = true;};
    simple_web_server = gh "LizardByte-infrastructure" "Simple-Web-Server" "546895a93a29062bb178367b46c7afb72da9881e" "sha256-sIuZUqpK8eiPs1wIlE8hJgtynEoYpLxMaWxQGviifME=" {};
    libdisplaydevice = gh "LizardByte" "libdisplaydevice" "v2026.1008.124543" "sha256-uiJ/IoVKcu7RR+p1IPOXBykpLMKoyZ+bMCLH0EHuGjw=" {};
    tray = gh "LizardByte" "tray" "v2026.1117.200659" "sha256-BOIzv/dKYoMqMJoWAPSy98Dmq27V8oudMeviHCTf+DQ=" {};
    libvirtualhid = gh "LizardByte" "libvirtualhid" "499147a1a9ae5bdc5264a088e3dd7fa3f1c0d6c2" "sha256-rRcu/vh9XSA3IXlDL3JzA6nQokPXNbm2tSQIdWYLPZo=" {};
    wlr_protocols = gh "LizardByte-infrastructure" "wlr-protocols" "1106a4a1c57562ddd438c547da4c0d6dc150d624" "sha256-xM+VjQ0ngYm3NLhAGKY6qrm2FFngUvpVe5Q0FudgD4g=" {};
    plasma_wayland_protocols = gh "KDE" "plasma-wayland-protocols" "v1.23.0" "sha256-2Eqt0+24NEZSk3lEtvpkN5RGZ86EKi7/o4qovXk1hTw=" {};
    wayland_protocols = gh "LizardByte-infrastructure" "wayland-protocols" "1.50" "sha256-LukbpVpSbwLQ6L6thqSULBn/z4Z6wf8I45/y8/+LU9E=" {};
  };

  # BUILD_DEPS_TAG in package-lock.cmake.
  ffmpeg = fetchzip {
    url = "https://github.com/LizardByte/build-deps/releases/download/v2026.1207.15500/Linux-x86_64-ffmpeg-encode.tar.gz";
    hash = "sha256-vKn6NQ5BS4I5ctvYzwRl+LDSkQm5lpBJQHgk4V891gs=";
  };
in
  # CUDA for NVENC: Sunshine requests explicit sync only for frames read into
  # CUDA, and without it falls back to the unsynced Vulkan encoder.
  (sunshine.override {cudaSupport = true;}).overrideAttrs (_: prev: {
    inherit version src;
    passthru = prev.passthru // {inherit ffmpeg cpm;};

    ui = prev.ui.overrideAttrs {
      inherit src version;
      npmDeps = fetchNpmDeps {
        inherit src;
        name = "sunshine-ui-${version}-npm-deps";
        hash = "sha256-qwe0urZ7fy0zV+PsbhmRJrwx78QEQJG4uCXFcLDRt/A=";
      };
    };

    cmakeFlags =
      builtins.filter (f: !(lib.hasPrefix "-DFFMPEG_PREPARED_BINARIES" f)) prev.cmakeFlags
      ++ [(lib.cmakeFeature "FFMPEG_PREPARED_BINARIES" "${ffmpeg}")]
      ++ lib.mapAttrsToList (name: path: lib.cmakeFeature "CPM_${name}_SOURCE" "${path}") cpm;

    env =
      prev.env
      // {
        BUILD_VERSION = version;
        COMMIT = rev;
      };
  })
