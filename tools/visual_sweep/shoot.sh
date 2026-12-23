#!/usr/bin/env bash
# Stills of one scene with the visual sweep's camera, in the critic's throwaway copy (tools/critic/run.sh prep first).
# REAL=1 runs at the clock's own speed: scenes that follow their music stand still without it.
#   tools/visual_sweep/shoot.sh res://scenes/title_screen.tscn --at=2,5 --do=3:talk     pictures in $WORK/out/shoot/
set -euo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-/tmp/critic}
GODOT=${GODOT:-/tmp/gd/Godot_v4.7.2-stable_linux.x86_64}
scene=$1; shift
name=$(basename "$scene" .tscn)
for a in "$@"; do case $a in --name=*) name=${a#--name=};; esac; done
out=$WORK/out/shoot
mkdir -p "$WORK/game/tools/visual_sweep" "$out"
cp "$REPO"/tools/visual_sweep/shoot.* "$WORK/game/tools/visual_sweep/"
rm -f "$WORK/game/override.cfg"
export XDG_DATA_HOME=$out/user-$name LP_NUM_THREADS=${LP_NUM_THREADS:-1}
timeout ${LIMIT:-280} xvfb-run -a "$GODOT" --rendering-method "${RENDERER:-gl_compatibility}" --audio-driver Dummy --resolution 960x540 \
	$([ -n "${REAL:-}" ] || echo --fixed-fps 30) --path "$WORK/game" res://tools/visual_sweep/shoot.tscn -- --nocap --scene="$scene" --out="$out" "$@" >"$out/$name.log" 2>&1 || echo "$name: stopped ($?)"
grep -hE "^(SHOOT|TEXT|PINK)|SCRIPT ERROR|Failed loading|^ERROR.*(res://|not found)" -A1 "$out/$name.log" | grep -v '^--' | cut -c1-260 | sort | uniq -c | sort -rn | head -12
