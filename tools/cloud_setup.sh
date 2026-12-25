#!/usr/bin/env bash
# Gets a cloud container (or any Linux machine) ready to run the game: Godot at ../godot/godot, and the project imported,
# starting from the import GitHub keeps for main, so it takes under a minute in place of five. Safe to run again.
# How-to: docs/recipes/ci.md, "Run them yourself".
#   tools/cloud_setup.sh                 Godot and the import
#   tools/cloud_setup.sh --templates     also the export templates, for tools/build/build.sh
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
kept="https://github.com/BaronVonDerpsalot/Pip-ff7/releases/download/import-cache/import-$version.tar.gz"
export GODOT="${GODOT:-$(cd .. && pwd)/godot/godot}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

checked() {  # downloads one file of the Godot release and checks it
	[ -s "$tmp/sums.txt" ] || curl -fsSL -o "$tmp/sums.txt" "$base/SHA512-SUMS.txt"
	curl -fsSL -o "$tmp/$1" "$base/$1"
	(cd "$tmp" && awk -v f="$1" '$2 == f' sums.txt | sha512sum -c - > /dev/null)
}

if [ ! -x "$GODOT" ]; then
	name="Godot_v$version-stable_linux.x86_64"
	checked "$name.zip"
	unzip -q "$tmp/$name.zip" -d "$tmp"
	mkdir -p "$(dirname "$GODOT")"
	mv "$tmp/$name" "$GODOT"
	chmod +x "$GODOT"
fi

if [ "${1:-}" = --templates ]; then
	dest=~/.local/share/godot/export_templates/$version.stable
	if [ ! -s "$dest/linux_release.x86_64" ]; then
		tpz="Godot_v$version-stable_export_templates.tpz"
		checked "$tpz"
		mkdir -p "$dest"
		unzip -joq "$tmp/$tpz" 'templates/web_nothreads_*' 'templates/windows_*_x86_64*' templates/linux_release.x86_64 \
			templates/version.txt templates/icudt_godot.dat -d "$dest"
	fi
fi

if [ ! -d .godot/imported ]; then
	mkdir "$tmp/kept"
	if curl -fsSL "$kept" | tar xz -C "$tmp/kept"; then
		rm -rf .godot
		mv "$tmp/kept/.godot" .godot
	else
		echo "No kept import to start from: doing all of it, about five minutes."
	fi
fi
git ls-files --others --exclude-standard | sort > "$tmp/before"
for i in 1 2; do
	"$GODOT" --headless --path . --import > "$tmp/import.log" 2>&1 || { tail -30 "$tmp/import.log"; exit 1; }
done
# The import leaves a few hundred files beside old art that has no .import file in git. Keep them out of this clone's status.
git ls-files --others --exclude-standard | sort | comm -13 "$tmp/before" - | sed 's|^|/|' >> "$(git rev-parse --git-path info/exclude)"
echo "Ready. Godot is $GODOT"
