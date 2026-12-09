#!/usr/bin/env bash
# dcs-bootstrap.sh — create a DCS World (standalone Eagle Dynamics build) Proton
# prefix on stargazer and launch the ED updater. Run on the machine after
# install; DCS is an interactive proprietary download, so you still log in,
# accept the EULA, and pick modules yourself.
#
# Prereqs (custom.wineGaming.enable): umu-launcher, protonup-qt, and
# DCS_Updater.exe from https://www.digitalcombatsimulator.com/.
set -euo pipefail

PREFIX="${DCS_PREFIX:-$HOME/Games/dcs/prefix}"
UPDATER="${1:-$HOME/Downloads/DCS_Updater.exe}"
PROTONPATH="${PROTONPATH:-GE-Proton}"

if [ ! -f "$UPDATER" ]; then
  echo "DCS_Updater.exe not found at: $UPDATER" >&2
  echo "Download it from Eagle Dynamics and pass its path, e.g.:" >&2
  echo "  tools/dcs-bootstrap.sh ~/Downloads/DCS_Updater.exe" >&2
  exit 1
fi

mkdir -p "$PREFIX"

echo "DCS prefix : $PREFIX"
echo "Runner     : $PROTONPATH"
echo "Updater    : $UPDATER"
echo

# VoiceAttack stays in its own Steam prefix — VAICOM/SimHaptic reach DCS over
# UDP localhost. WINEDLLOVERRIDES=wbemprox=n avoids a Proton load hang
# (wiki.hoggitworld.com/view/DCS_on_linux); harmless when the hang doesn't occur.
WINEPREFIX="$PREFIX" GAMEID="umu-dcs" PROTONPATH="$PROTONPATH" \
  WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-wbemprox=n}" \
  umu-run "$UPDATER"

# d3dcompiler_47 fixes a shader-compile failure on first game launch, run
# through umu so winetricks uses the prefix's own Proton wine.
echo
echo "Installing d3dcompiler_47 into the prefix (fixes a shader-compile crash)..."
WINEPREFIX="$PREFIX" GAMEID="umu-dcs" PROTONPATH="$PROTONPATH" \
  umu-run winetricks --unattended d3dcompiler_47

echo
echo "Updater launched. Log into Eagle Dynamics, accept the EULA, choose modules."
echo "Next: VR via ALVR->SteamVR->OpenXR; VAICOM/SimHaptic/SimHub per README."
