{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "support-fins";
  version = "unstable-a47cf47";

  src = fetchFromGitHub {
    owner = "gittrahan";
    repo = "support-fins";
    rev = "a47cf47b5b0dc42a50ea3e42771c16636ca6b168";
    hash = "sha256-vDmL9jW/gLpu5euiKHS6YxUmbDyoJc0fWZFZrPVhfEw=";
  };

  # Buildless static SPA (three.js vendored): the shipped app is web/ as-is.
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    cp -r web $out
    runHook postInstall
  '';

  meta = {
    description = "Browser-based breakaway support-fin generator for 3D prints";
    homepage = "https://github.com/gittrahan/support-fins";
    license = lib.licenses.mit;
  };
}
