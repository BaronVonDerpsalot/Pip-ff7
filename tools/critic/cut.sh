#!/usr/bin/env bash
# Stills of one 3D cutscene and a contact sheet, about two minutes on the cloud's four cores (docs/recipes/cinematics-3d.md).
#   tools/critic/cut.sh <cutscene> <chapter> <light> <flags> [--npc=... --at=x,z --square=... --wake=...]
# GAME is the imported copy to run (default /tmp/critic/game), EVERY the seconds between stills. Output: /tmp/critic/cut/<cutscene>/sheet.png
set -uo pipefail
name=$1; chapter=$2; light=$3; flags=$4; shift 4
GAME=${GAME:-/tmp/critic/game}
GODOT=${GODOT:-/tmp/gd/Godot_v4.7.2-stable_linux.x86_64}
out=/tmp/critic/cut/$name
rm -rf "$out"; mkdir -p "$out"
export XDG_DATA_HOME=$out/user
LP_NUM_THREADS=${LP_NUM_THREADS:-2} timeout 900 xvfb-run -a "$GODOT" --path "$GAME" --rendering-driver opengl3 --rendering-method gl_compatibility \
	--audio-driver Dummy --fixed-fps 10 --resolution 960x540 res://scenes/wickwater_3d.tscn -- --shot="$out" --cutscene="$name" \
	--chapter="$chapter" --light="$light" --play --every="${EVERY:-1.5}" --flags="$flags" "$@" >"$out/log" 2>&1
grep -hE "SCRIPT ERR|Parse Err" "$out/log" | head -3
count=$(ls "$out"/*.jpg 2>/dev/null | wc -l)
[ "$count" = 0 ] || ffmpeg -loglevel error -y -framerate 1 -pattern_type glob -i "$out/*.jpg" -vf "scale=320:-1,tile=5x$(((count + 4) / 5))" -frames:v 1 "$out/sheet.png"
echo "$name: $count stills"
