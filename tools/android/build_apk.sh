#!/usr/bin/env bash
# An APK for an Android phone or TV stick: the Prologue and Wickwater, as the Windows build holds.
# It works on a copy of the repo, so project.godot and export_presets.cfg here (and Christine's build) don't change.
# How-to: docs/recipes/delivery.md, "Android build".
#   tools/android/build_apk.sh <keystore> [out.apk]                    a debug test copy
#   tools/android/build_apk.sh --gift <keystore> [out.apk] [save dir]  Christine's copy: release, debug tools off,
#                                                                      and the saves in <save dir> come with it
#   tools/android/build_apk.sh --kart <keystore> [out.apk]             a debug copy that opens on the kart test drive,
#                                                                      with its own name, so it sits beside the others
#   tools/android/build_apk.sh --only <scene> <id> <name> <keystore> [out.apk] [extra files ...]
#                                                                      a small copy that holds one scene and what it needs
#                                                                      (slim.py), as an app of its own: com.pipster.<id>
#   --portrait, before --only, holds the phone upright (the app's scene must lay itself out for it)
#   tools/android/build_apk.sh --pocket <name> <keystore> <out.apk>    Pip on the phone (docs/recipes/pip-phone.md), an app of its own
#   tools/android/build_apk.sh --patch <base> <out.pck>                what changed since her copy (update.py --android)
# Her copy also leaves <stamp>.pck, .json and .commit in PIP_ANDROID_BASE (../builds/android-base): updates are made
# against them, so keep them. docs/recipes/updates.md.
# Needs: GODOT (with the android_* export templates), ANDROID_HOME (platform-tools and build-tools), a JDK.
# Private music goes in only if local_music/ is here.
# The keystore is user androiddebugkey, password android. Keep using the same file, or the phone refuses to install
# a new build over the old one, and removing the old one loses her saves.
set -euo pipefail
if [ "${1:-}" = --pocket ]; then   # Pip on the phone: his scene, everything he can wear, the tilt and the microphone
	exec env PIP_POCKET=1 PIP_ARM64_ONLY="${PIP_ARM64_ONLY-1}" "$0" --portrait --only res://scenes/phone/pocket_pip.tscn pippocket "$2" "$3" "$4" \
		'lines/*.cfg' lines/quests.txt lines/story.txt 'assets/fonts/alegreyasans/*' 'assets/houses/posy/*' 'assets/audio/pip/*' assets/pip/fart.wav 'assets/pip/live3d/*' 'assets/pip/hat/*' \
		assets/houses/tidesend/plank_kit_base.png 'data/battle/scaling.json' assets/ui/ui_theme.tres \
		'assets/new_models/'{stone_frog,rock_mossy,glow_reed,sym_cattail,sym_mushroom,ice_cream_cone,sundae}'*'
fi
gift="" kart="" only="" base="" keystore="" saves="" portrait=""
if [ "${1:-}" = --portrait ]; then portrait=1; shift; fi   # held upright: a 1080x1920 screen that grows with the phone's
case "${1:-}" in
--gift)
	gift=gift
	shift
	saves="${3:+$(realpath "$3")}"
	keystore="$(realpath "$1")"
	;;
--patch)
	gift=gift
	base="$(realpath -m "$2")"
	out="$(realpath -m "$3")"
	[ -f "$base.pck" ] || { echo "no kept build $base.pck"; exit 1; }
	[ ! -d "$base.saves" ] || saves="$base.saves"
	;;
--only)
	only="$2" app="$3" title="$4"
	keystore="$(realpath "$5")"
	out="$(realpath -m "${6:-../builds/android/$3.apk}")"
	shift "$(($# < 6 ? $# : 6))"
	extra=("$@")
	;;
--kart)
	kart=kart
	shift
	keystore="$(realpath "$1")"
	;;
*) keystore="$(realpath "$1")" ;;
esac
cd "$(dirname "$0")/../.."
[ -n "$base$only" ] || out="$(realpath -m "${2:-../builds/android/pip-ff7-test.apk}")"
export PIP_ANDROID_BASE="$(realpath -m "${PIP_ANDROID_BASE:-../builds/android-base}")"
commit="$(git rev-parse HEAD)"
GODOT="${GODOT:-godot}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$(dirname "$out")"

# The whole folder but .git, import cache and the textures the import writes beside models included.
if [ -n "$only" ]; then
	python3 tools/android/slim.py "$only" "${extra[@]}" > "$work/files"
	tar -cf - -T "$work/files" project.godot export_presets.cfg release.json tools/android tools/build | tar -xf - -C "$work"
	rm "$work/files"
else
	tar --exclude=./.git -cf - . | tar -xf - -C "$work"
fi
cd "$work"
python3 tools/build/set_regions.py
rm -f update_base.json
if [ -n "$base" ]; then
	cp "$base.json" update_base.json  # her own stamp, so it isn't part of the patch
elif [ -n "$gift" ]; then
	python3 tools/build/update.py stamp --android
fi
if [ -n "$saves" ]; then
	mkdir seed_save
	cp "$saves"/*.cfg seed_save/
	# Named .bytes so the import leaves the slot pictures as they are.
	for png in "$saves"/*.png; do [ -e "$png" ] && cp "$png" "seed_save/$(basename "$png").bytes"; done
	cp tools/android/seed_save.gd scripts/
fi
"$GODOT" --headless --path . --script tools/android/set_etc2.gd
if [ -n "$only" ]; then
	python3 tools/android/add_preset.py only "$app" "$title"
	sed -i "s#^run/main_scene=.*#run/main_scene=\"$only\"#" project.godot
	if [ -n "$portrait" ]; then
		sed -i 's#^window/size/viewport_width=.*#window/size/viewport_width=1080#; s#^window/size/viewport_height=.*#window/size/viewport_height=1920#
			s#^window/stretch/mode=.*#&\nwindow/stretch/aspect="expand"\nwindow/handheld/orientation=1#' project.godot
		if [ -n "${PIP_POCKET:-}" ]; then
			sed -i 's#^permissions/internet=true#&\npermissions/vibrate=true\npermissions/record_audio=true\npermissions/change_wifi_multicast_state=true\npermissions/access_wifi_state=true\npermissions/access_network_state=true#' export_presets.cfg
			printf '\n[audio]\n\ndriver/enable_input=true\n\n[input_devices]\n\nsensors/enable_accelerometer=true\nsensors/enable_gravity=true\n' >> project.godot
		else
			sed -i 's#^permissions/internet=true#permissions/vibrate=true#' export_presets.cfg
		fi
	fi
else
	python3 tools/android/add_preset.py $gift $kart
fi
[ -z "$kart" ] || sed -i 's#^run/main_scene=.*#run/main_scene="res://scenes/kart/kart_test.tscn"#' project.godot   # the throwaway copy's

if [ -n "$base" ]; then
	"$GODOT" --headless --path . --import
	"$GODOT" --headless --path . --import
	"$GODOT" --headless --path . --export-patch "Android" "$out" --patches "$base.pck"
	test -s "$out"
	exit 0
fi

# Godot reads the SDK and JDK from the editor's own settings.
settings="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.7.tres"
mkdir -p "$(dirname "$settings")"
[ -f "$settings" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
jdk="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}"
sed -i '/^export\/android\/\(android\|java\)_sdk_path = /d' "$settings"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$jdk" >> "$settings"
for kind in DEBUG RELEASE; do
	export "GODOT_ANDROID_KEYSTORE_${kind}_PATH=$keystore" "GODOT_ANDROID_KEYSTORE_${kind}_USER=androiddebugkey" \
		"GODOT_ANDROID_KEYSTORE_${kind}_PASSWORD=android"
done

"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --import
export=--export-debug
[ -z "$gift" ] || export=--export-release
"$GODOT" --headless --path . "$export" "Android" "$out"
[ -z "$only" ] || "$GODOT" --headless --path . --export-pack "Android" "${out%.apk}.pck"   # to run it on a PC and see nothing is missing
test -s "$out"
ls -la "$out"

# Keep what her updates are made against: the same files as a pack, her stamp and the saves that went in.
if [ -n "$gift" ]; then
	"$GODOT" --headless --path . --export-pack "Android" "$work/base.pck"
	stamp="$(python3 -c 'import json; print(json.load(open("update_base.json"))["base"])')"
	mkdir -p "$PIP_ANDROID_BASE"
	cp "$work/base.pck" "$PIP_ANDROID_BASE/$stamp.pck"
	cp update_base.json "$PIP_ANDROID_BASE/$stamp.json"
	echo "$commit" > "$PIP_ANDROID_BASE/$stamp.commit"
	if [ -n "$saves" ]; then
		cp -r "$saves" "$PIP_ANDROID_BASE/$stamp.saves"
	fi
	echo "kept $stamp in $PIP_ANDROID_BASE. When she has this APK: python3 tools/build/update.py given $stamp --android"
fi
