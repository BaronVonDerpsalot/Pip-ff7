#!/usr/bin/env bash
# Fetches what the test needs but the repo doesn't keep: the sample room, Pip's model from the game, and the game's buttons.
#   setup.sh             then open this folder as its own Godot project
# Needs python3 with numpy, scipy and pillow. native/build.sh makes bin/ first.
set -euo pipefail
cd "$(dirname "$0")"
game=../..
mkdir -p pip room kart
if [ ! -s room/bumpy.bin ]; then
	curl -fsSL -o room/apartment.sog https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/splats/apartment.sog
	python3 prep.py room/apartment.sog
	python3 course.py room/apartment.sog
	rm room/apartment.sog
fi
for f in "pip_live.glb" "pip_live_pip texture.png" "pip_live_pip_base_belly.png"; do cp "$game/assets/pip/live3d/$f" pip/; done
cp "$game/icon.svg" pip/
cp "$game"/scripts/{pip_loops.gd,pip_toon.gdshader,pip_hull.gdshader} pip/
cp "$game"/scripts/kart/kart_{body,course,model,pip}.gd kart/   # the game's own driving, untouched
cp "$game"/assets/audio/pip/fart_{1,2,3,4,5}.ogg pip/
sed -i 's#res://assets/pip/live3d/#res://pip/#' pip/pip_loops.gd
{
	cat <<'P'
config_version=5

[application]

config/name="Pip splat room test"
run/main_scene="res://race.tscn"
config/features=PackedStringArray("4.7", "Forward Plus")
config/icon="res://pip/icon.svg"

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/mode=3
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=4

P
	sed -n '/^\[input\]/,/^\[/p' "$game/project.godot" | sed '$d'
	printf '[rendering]\n\nrenderer/rendering_method.mobile="gl_compatibility"\ntextures/vram_compression/import_etc2_astc=true\n'
} > project.godot
cp export_presets.template.cfg export_presets.cfg
