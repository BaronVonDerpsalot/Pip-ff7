#!/usr/bin/env bash
# The game critic's run (docs/recipes/game-critic.md). Plays legs of the game in a throwaway copy and saves stills and a log.
#   tools/critic/run.sh prep                     copy the repo to $WORK/game and import it (about 4 minutes the first time)
#   tools/critic/run.sh leg <leg> [args...]      one leg with pictures, into $WORK/out/<leg>
#   tools/critic/run.sh fast <leg> [args...]     the same with no pictures: timings only
# Needs GODOT (path to the 4.7 binary) and, for pictures on a machine with no screen, xvfb-run.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-/tmp/critic}
GODOT=${GODOT:-/tmp/gd/Godot_v4.7.2-stable_linux.x86_64}
GAME=$WORK/game
case "$1" in
prep)
	mkdir -p "$GAME"
	(cd "$REPO" && tar --exclude=.git --exclude=.godot -cf - .) | tar -xf - -C "$GAME"
	"$GODOT" --headless --import --path "$GAME" >"$WORK/import.log" 2>&1
	;;
leg|fast)
	mode=$1; leg=$2; shift 2
	mkdir -p "$GAME/tools/critic"
	cp "$REPO/tools/critic/critic.gd" "$GAME/tools/critic/"
	printf '[autoload]\nCritic="*res://tools/critic/critic.gd"\n' >"$GAME/override.cfg"
	name=$leg; for a in "$@"; do case $a in --from=*) name=$leg-${a#--from=};; esac; done
	out=$WORK/out/$name; [ "$mode" = fast ] && out=$out-fast
	rm -rf "$out"; mkdir -p "$out"
	export XDG_DATA_HOME=$out/user   # its own saves and options, so legs can run side by side
	args=(--path "$GAME" --fixed-fps 30 --audio-driver Dummy)
	[ -n "${RENDERER:-}" ] && args+=(--rendering-method "$RENDERER")
	if [ "$mode" = fast ]; then
		"$GODOT" --headless "${args[@]}" -- --nocap --leg="$leg" --out="$out" --noshots "$@" >"$out/godot.log" 2>&1 || true
	else
		LP_NUM_THREADS=${LP_NUM_THREADS:-2} xvfb-run -a "$GODOT" "${args[@]}" --resolution 960x540 -- --nocap --leg="$leg" --out="$out" "$@" >"$out/godot.log" 2>&1 || true
	fi
	grep -c "SCRIPT ERROR" "$out/godot.log" | sed "s/^/script errors: /" || true
	tail -1 "$out/log.tsv"
	;;
esac
