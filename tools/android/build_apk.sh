#!/usr/bin/env bash
# A debug APK to try the game on an Android phone or TV stick: the Prologue and Wickwater, as the Windows build holds.
# It works on a copy of the repo, so project.godot and export_presets.cfg here (and Christine's build) don't change.
# How-to: docs/recipes/delivery.md, "Android test build".
#   tools/android/build_apk.sh <keystore> [out.apk]
# Needs: GODOT (with the android_* export templates), ANDROID_HOME (platform-tools and build-tools), a JDK.
# The keystore is a debug one (user androiddebugkey, password android). Keep using the same file, or the phone
# refuses to install a new build over the old one.
set -euo pipefail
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
"$GODOT" --headless --path . --script tools/android/set_etc2.gd
python3 tools/android/add_preset.py

# Godot reads the SDK and JDK from the editor's own settings.
settings="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.7.tres"
mkdir -p "$(dirname "$settings")"
[ -f "$settings" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
jdk="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}"
sed -i '/^export\/android\/\(android\|java\)_sdk_path = /d' "$settings"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$jdk" >> "$settings"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android

"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-debug "Android" "$out"
test -s "$out"
ls -la "$out"
