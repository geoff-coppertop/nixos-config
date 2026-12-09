#!/usr/bin/env bash
# vr-log.sh — log GPU/encoder load and WiVRn's journal during a VR session, so
# runs can be compared after changing one setting at a time. Stop with Ctrl-C.
#
# Output: $OUT (default ~/vr-logs/<timestamp>)/{gpu.log,wivrn.log}
set -euo pipefail

OUT="${OUT:-$HOME/vr-logs/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUT"

# p=power/temp, u=utilisation (sm, mem, enc, dec), c=clocks, m=memory. Watch
# `enc` for the encoder and the clocks for the P2 stick WiVRn's README warns of.
nvidia-smi dmon -s pucm -o T >"$OUT/gpu.log" &
gpu_pid=$!
journalctl --user -u wivrn -f -o short-iso >"$OUT/wivrn.log" &
journal_pid=$!

trap 'kill "$gpu_pid" "$journal_pid" 2>/dev/null || true' EXIT INT TERM
echo "Logging to $OUT — Ctrl-C to stop."
wait
