# play.sh <out> <what>...   plays the makeover's talks with a picture a line (scenes.gd); gives up at once on a script that doesn't parse
cd "$(dirname "$0")/../.."
o=$1; shift
timeout 110 xvfb-run -a ${GODOT:-/home/user/godot/godot} --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/divide_makeover/scenes.tscn -- --out=$o "$@" > /tmp/mk_$1.log 2>&1 &
p=$!
for i in $(seq 105); do sleep 1; kill -0 $p 2>/dev/null || break; grep -q "Parse Error" /tmp/mk_$1.log && { pkill -P $p; kill $p; break; }; done
