#!/bin/bash
# Render every specs/*.json (color, depth, normal, id, index) at 1344x768 into renders/<name>/<sceneId>/. Needs godot 4.7.2, an imported repo copy (see blockout.md "Run it").
# usage: render_all.sh <repo_copy> <godot_binary>   (run from the work dir that holds specs/)
REPO=${1:-../repo}; GODOT=${2:-godot}; W=$(pwd)
cd "$REPO" || exit 1
for f in "$W"/specs/*.json; do
  n=$(basename "$f" .json); mkdir -p "$W/renders/$n"
  xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --path . -s res://tools/blockout/render.gd -- "$f" "$W/renders/$n" --size 1344x768 > "$W/renders/$n.log" 2>&1
  echo "$n"
done
