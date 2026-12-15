# OpenSSL 1.0 from Valve's Steam Runtime: in the Steam FHS env (ALVR's launch
# option), vrmonitor's Qt 5.5 falls back to OpenSSL 3 and segfaults. Unpatched:
# only loaded inside that env, which supplies glibc and zlib.
{pkgs}:
pkgs.stdenvNoCC.mkDerivation {
  pname = "steamvr-openssl10";
  version = "1.0.1-4ubuntu5.45+steamrt1.2+srt1";

  src = pkgs.fetchurl {
    url = "https://repo.steampowered.com/steamrt/pool/main/o/openssl/libssl1.0.0_1.0.1-4ubuntu5.45+steamrt1.2+srt1_amd64.deb";
    hash = "sha256-1eXYyu5HGgxiNjYm3sK3KqrhXbdWqoCvGwFR/zHAuY8=";
  };

  nativeBuildInputs = [pkgs.dpkg];
  unpackPhase = "dpkg-deb -x $src .";
  dontFixup = true;
  installPhase = ''
    install -Dm755 -t $out/lib lib/x86_64-linux-gnu/libssl.so.1.0.0 lib/x86_64-linux-gnu/libcrypto.so.1.0.0
  '';
}
