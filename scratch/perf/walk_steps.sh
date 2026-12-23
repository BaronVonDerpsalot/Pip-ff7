#!/bin/sh
# The town's build steps over 12 ms on a walk through Wickwater, and the walk's long frames (THE-314).
godot --headless --path . res://scratch/stutter/walk_cost.tscn -- --bench --no-crash-log > "$1" 2>&1
grep -E "WALK|SCRIPT" "$1"; grep -E "slow step" "$1" | cut -c1-150
