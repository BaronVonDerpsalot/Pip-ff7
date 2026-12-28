#!/usr/bin/env bash
# Records Pip's walk round Wickwater in three parts side by side (about a minute and a half, in real time because it is sound) and prints how loud each bus is and how much is said.
#   GODOT=../godot/godot tools/sound_mix/measure.sh <out folder>        docs/recipes/sound-mix.md
set -u
out=$(mkdir -p "$1" && cd "$1" && pwd)
cd "$(dirname "$0")/../.."
part() {
	local n=$1; shift
	mkdir -p "$out/$n/home"
	HOME="$out/$n/home" timeout 150 "${GODOT:-godot}" --headless --path . res://tools/sound_mix/walk.tscn -- --out="$out/$n" --seed="$n" --secs=20 "$@" > "$out/$n/log.txt" 2>&1
	grep -h "^MIX\|SCRIPT ERROR" "$out/$n/log.txt" | head -5
	for wav in "$out/$n"/*.wav; do
		[ -e "$wav" ] || continue
		echo "$n $(basename "$wav" .wav) $(ffmpeg -nostats -i "$wav" -af ebur128=peak=true -f null - 2>&1 | grep -E '^ +(I|LRA|Peak):' | tr -s ' ' | tr '\n' ' ')"
	done
	python3 tools/sound_mix/margin.py "$out/$n"
}
part 1 --squares=A,B --call --talk &
part 2 --squares=BG.c,CH.c,SB.c &
part 3 --squares=RR.c,OC.c,RR.g1 &
wait
