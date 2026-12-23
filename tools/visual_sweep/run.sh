#!/usr/bin/env bash
# Runs the visual sweep's measuring probe in the critic's throwaway copy (tools/critic/run.sh prep first).
#   tools/visual_sweep/run.sh <name> [probe args...]     output: $WORK/out/sweep-<name>.log
set -euo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-/tmp/critic}
GODOT=${GODOT:-/tmp/gd/Godot_v4.7.2-stable_linux.x86_64}
name=$1; shift
mkdir -p "$WORK/game/tools/visual_sweep" "$WORK/out"
cp "$REPO"/tools/visual_sweep/probe.* "$WORK/game/tools/visual_sweep/"
rm -f "$WORK/game/override.cfg"
export XDG_DATA_HOME=$WORK/out/sweep-user-$name
run=("$GODOT" --headless)
case " $* " in *" --views="*) export LP_NUM_THREADS=${LP_NUM_THREADS:-2}; run=(xvfb-run -a "$GODOT" --rendering-method "${RENDERER:-forward_plus}" --audio-driver Dummy --resolution 960x540);; esac
timeout ${LIMIT:-900} "${run[@]}" --fixed-fps 30 --path "$WORK/game" res://tools/visual_sweep/probe.tscn -- --nocap "$@" >"$WORK/out/sweep-$name.log" 2>&1 || true
grep -E "^PROBE|SCRIPT ERROR" "$WORK/out/sweep-$name.log" | head -5
