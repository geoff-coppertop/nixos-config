#!/usr/bin/env bash
# dcs-bootstrap.sh — create a DCS World (standalone Eagle Dynamics build) Proton
# prefix on stargazer and run an Eagle Dynamics installer/updater in it. Run on
# the machine after install. DCS is an interactive proprietary download, so you
# still log in, accept the EULA, and pick modules yourself.
#
# First install: pass DCS_World_web.exe from https://www.digitalcombatsimulator.com/.
# Later updates or repairs: pass the DCS_updater.exe it installs under
# "$PREFIX/drive_c/Program Files/Eagle Dynamics/DCS World/bin/".
# Prereqs (custom.wineGaming.enable): umu-launcher, protonup-qt.
set -euo pipefail

PREFIX="${DCS_PREFIX:-/games/dcs/prefix}"
EXE="${1:-$HOME/Downloads/DCS_World_web.exe}"
PROTONPATH="${PROTONPATH:-GE-Proton}"

if [ ! -f "$EXE" ]; then
  echo "Installer not found at: $EXE" >&2
  echo "Download DCS_World_web.exe from Eagle Dynamics and pass its path, e.g.:" >&2
  echo "  tools/dcs-bootstrap.sh ~/Downloads/DCS_World_web.exe" >&2
  exit 1
fi

mkdir -p "$PREFIX"

echo "DCS prefix : $PREFIX"
echo "Runner     : $PROTONPATH"
echo "Running    : $EXE"
echo

# umu's Steam runtime container can't see directories outside its mounts (e.g.
# /etc/nixos/...), so start from $HOME rather than the caller's directory.
# VoiceAttack stays in its own Steam prefix — VAICOM/SimHaptic reach DCS over
# UDP localhost. WINEDLLOVERRIDES=wbemprox=n avoids a Proton load hang
# (wiki.hoggitworld.com/view/DCS_on_linux); harmless when the hang doesn't occur.
env -C "$HOME" WINEPREFIX="$PREFIX" GAMEID="umu-dcs" PROTONPATH="$PROTONPATH" \
  WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-wbemprox=n}" \
  umu-run "$EXE"

# d3dcompiler_47 fixes a shader-compile failure on first game launch, run
# through umu so winetricks uses the prefix's own Proton wine.
echo
echo "Installing d3dcompiler_47 into the prefix (fixes a shader-compile crash)..."
env -C "$HOME" WINEPREFIX="$PREFIX" GAMEID="umu-dcs" PROTONPATH="$PROTONPATH" \
  umu-run winetricks --unattended d3dcompiler_47

echo
echo "Done. Log into Eagle Dynamics, accept the EULA, choose modules; then launch DCS World from the app grid."
echo "Next: VR via ALVR or WiVRn; VAICOM/SimHaptic/SimHub per README."
