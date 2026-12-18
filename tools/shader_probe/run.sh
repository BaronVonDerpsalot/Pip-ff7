#!/bin/bash
# usage: run.sh <workcopy> <cat> <name> [shader-file-or-empty] [extra args]   -> /tmp/shots/<cat>_<name>.png + log
W=$1; CAT=$2; NAME=$3; SH=$4; shift 4
mkdir -p /tmp/shots
ARGS="--cat=$CAT --out=/tmp/shots/${CAT}_${NAME}.png"
[ -n "$SH" ] && ARGS="$ARGS --shader=res://tools/shader_probe/cand/$SH"
xvfb-run -a -s "-screen 0 1280x720x24" timeout 170 /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 960x540 --path $W res://tools/shader_probe/probe.tscn -- $ARGS "$@" > /tmp/shots/${CAT}_${NAME}.log 2>&1
echo "$CAT/$NAME: $(grep -c 'ERROR' /tmp/shots/${CAT}_${NAME}.log) errors; $(grep -E 'PROBE_' /tmp/shots/${CAT}_${NAME}.log | tr '\n' ' ')"
