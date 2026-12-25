#!/usr/bin/env bash
# Makes the Windows .exe and the Android .apk of the test.  build.sh <out folder> <keystore>
# Needs GODOT with its windows_* and android_* templates, ANDROID_HOME and a JDK (docs/recipes/delivery.md, "Android build"),
# and setup.sh and native/build.sh run first. The keystore's user is androiddebugkey, password android.
set -euo pipefail
out="$(realpath -m "$1")"; key="$(realpath "$2")"
cd "$(dirname "$0")"
mkdir -p "$out"
settings="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.7.tres"
mkdir -p "$(dirname "$settings")"
[ -f "$settings" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
sed -i '/^export\/android\/\(android\|java\)_sdk_path = /d' "$settings"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" \
	"${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}" >> "$settings"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$key" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release Windows "$out/pip-splat-room.exe"
"$GODOT" --headless --path . --export-release Android "$out/pip-splat-room.apk"
ls -l "$out"
