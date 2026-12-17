#!/usr/bin/env bash
# dcs-bootstrap.sh — install, update or repair DCS World (standalone Eagle
# Dynamics build) in its own Proton prefix on stargazer. DCS is an interactive
# proprietary download, so you still log in, accept the EULA and pick modules.
#
#   tools/dcs-bootstrap.sh install ~/Downloads/DCS_World_web.exe   # first install
#   tools/dcs-bootstrap.sh update     # check for updates; ED then starts DCS
#   tools/dcs-bootstrap.sh repair     # ED's own repair (run cleanup first)
#   tools/dcs-bootstrap.sh cleanup    # ED's own cleanup: deletes non-official files
#
# repair and cleanup are ED's documented updater arguments
# (digitalcombatsimulator.com/en/support/faq/repair/).
# Prereqs (custom.wineGaming.enable): umu-launcher, protonup-qt.
set -euo pipefail

PREFIX="${DCS_PREFIX:-/games/dcs/prefix}"
PROTONPATH="${PROTONPATH:-GE-Proton}"
UPDATER="$PREFIX/drive_c/Program Files/Eagle Dynamics/DCS World/bin/DCS_updater.exe"

usage() {
  sed -n '6,9s/^#  //p' "$0" >&2
  exit 1
}

case "${1:-}" in
  install)
    EXE="${2:-}"
    [ -f "$EXE" ] || { echo "Installer not found: '$EXE'. Download DCS_World_web.exe from Eagle Dynamics." >&2; exit 1; }
    ARGS=()
    ;;
  update | repair | cleanup)
    EXE="$UPDATER"
    [ -f "$EXE" ] || { echo "DCS is not installed in $PREFIX; run '$0 install' first." >&2; exit 1; }
    # With no argument the updater checks for updates, then launches DCS.
    if [ "$1" = update ]; then ARGS=(); else ARGS=("$1"); fi
    ;;
  *) usage ;;
esac

mkdir -p "$PREFIX"
echo "DCS prefix : $PREFIX"
echo "Runner     : $PROTONPATH"
echo "Running    : $EXE ${ARGS[*]}"
echo

# umu's Steam runtime container can't see directories outside its mounts (e.g.
# /etc/nixos/...), so start from $HOME rather than the caller's directory.
# WINEDLLOVERRIDES=wbemprox=n avoids a Proton load hang
# (wiki.hoggitworld.com/view/DCS_on_linux).
run() {
  env -C "$HOME" WINEPREFIX="$PREFIX" GAMEID="umu-dcs" PROTONPATH="$PROTONPATH" \
    WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-wbemprox=n}" umu-run "$@"
}

run "$EXE" "${ARGS[@]}"

# d3dcompiler_47 fixes a shader-compile crash on first launch. winetricks
# errors out if it is already installed, so only install it once.
if ! grep -qx d3dcompiler_47 "$PREFIX/winetricks.log" 2>/dev/null; then
  echo
  echo "Installing d3dcompiler_47 into the prefix..."
  run winetricks --unattended d3dcompiler_47
fi

echo
echo "Done."
