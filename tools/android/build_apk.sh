#!/usr/bin/env bash
# An APK for an Android phone or TV stick: the Prologue and Wickwater, as the Windows build holds.
# It works on a copy of the repo, so project.godot and export_presets.cfg here (and Christine's build) don't change.
# How-to: docs/recipes/delivery.md, "Android build".
#   tools/android/build_apk.sh <keystore> [out.apk]                    a debug test copy
#   tools/android/build_apk.sh --gift <keystore> [out.apk] [save dir]  Christine's copy: release, debug tools off,
#                                                                      and the saves in <save dir> come with it
#   tools/android/build_apk.sh --kart <keystore> [out.apk]             a debug copy that opens on the kart test drive,
#                                                                      with its own name, so it sits beside the others
# Needs: GODOT (with the android_* export templates), ANDROID_HOME (platform-tools and build-tools), a JDK.
# Private music goes in only if local_music/ is here.
# The keystore is user androiddebugkey, password android. Keep using the same file, or the phone refuses to install
# a new build over the old one, and removing the old one loses her saves.
set -euo pipefail
gift=""
if [ "${1:-}" = --gift ]; then
	gift=gift
	shift
fi
kart=""
if [ "${1:-}" = --kart ]; then
	kart=kart
	shift
fi
saves="${3:+$(realpath "$3")}"
cd "$(dirname "$0")/../.."
keystore="$(realpath "$1")"
out="$(realpath -m "${2:-../builds/android/pip-ff7-test.apk}")"
GODOT="${GODOT:-godot}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$(dirname "$out")"

# The whole folder but .git, import cache and the textures the import writes beside models included.
tar --exclude=./.git -cf - . | tar -xf - -C "$work"
cd "$work"
python3 tools/build/set_regions.py
rm -f update_base.json
if [ -n "$saves" ]; then
	mkdir seed_save
	cp "$saves"/*.cfg seed_save/
	# Named .bytes so the import leaves the slot pictures as they are.
	for png in "$saves"/*.png; do [ -e "$png" ] && cp "$png" "seed_save/$(basename "$png").bytes"; done
	cp tools/android/seed_save.gd scripts/
fi
"$GODOT" --headless --path . --script tools/android/set_etc2.gd
python3 tools/android/add_preset.py $gift $kart
[ -z "$kart" ] || sed -i 's#^run/main_scene=.*#run/main_scene="res://scenes/kart/kart_test.tscn"#' project.godot   # the throwaway copy's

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
test -s "$out"
ls -la "$out"
