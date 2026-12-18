#!/bin/bash
# Re-copies the repo's scripts and scenes into /tmp/pipcopy (already imported once) and renders a sheet.
# usage: run.sh out.png species per_row first_seed strange_share [w h]
set -e
cd /home/user/pip-ff7
rm -rf /tmp/pipcopy/scripts /tmp/pipcopy/scenes && cp -r scripts scenes /tmp/pipcopy/ && cp scratch/variants/shoot.gd /tmp/pipcopy/
cd /tmp/pipcopy
timeout 300 /tmp/gd/Godot_v4.7.2-stable_linux.x86_64 --headless --import >/tmp/imp.log 2>&1 || true
xvfb-run -a -s "-screen 0 3200x2600x24" timeout 400 /tmp/gd/Godot_v4.7.2-stable_linux.x86_64 --rendering-method gl_compatibility --rendering-driver opengl3 -s shoot.gd -- "$@" > /tmp/shoot.log 2>&1 || true
grep -n "SCRIPT ERROR\|Parse Error" /tmp/shoot.log /tmp/imp.log | head || true
