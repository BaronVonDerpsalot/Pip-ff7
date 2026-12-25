#!/usr/bin/env bash
# Exports the Web and Windows builds and zips them, the same way as tools/build/build.bat on the PC.
# Used by the GitHub Actions workflow and by cloud threads. How-to: docs/recipes/delivery.md, "One-click builds".
#   GODOT=/path/to/godot tools/build/build.sh [out_dir]      (out_dir defaults to ../builds, next to the repo)
# Ends by playing the Windows build (tools/build/check_build.py, about 3 minutes); CHECK=0 skips that,
# and ZIP=0 the zips.
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT="${1:-../builds}"
mkdir -p "$OUT/web/site" "$OUT/windows" "$OUT/windows-gift"
OUT="$(cd "$OUT" && pwd)"

# Leave out whatever release.json keeps closed (docs/recipes/release.md).
python3 tools/build/set_regions.py
# Which gift build this is, for Christine's updates (docs/recipes/updates.md).
python3 tools/build/update.py stamp

# Two imports: the first on a fresh checkout logs "Failed loading resource" for files made during it.
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --import

"$GODOT" --headless --path . --export-release "Web" "$OUT/web/site/index.html"
"$GODOT" --headless --path . --export-release "Windows Desktop" "$OUT/windows/Pip FF7.exe"
"$GODOT" --headless --path . --export-release "Windows Gift" "$OUT/windows-gift/Pip FF7.exe"
test -s "$OUT/web/site/index.pck" && test -s "$OUT/windows/Pip FF7.exe" && test -s "$OUT/windows-gift/Pip FF7.exe"
# Updates are made against the exact build she has, so keep it (only in the usual place, next to the repo).
if [ "$OUT" = "$(cd .. && pwd)/builds" ]; then
	python3 tools/build/update.py keep "$OUT/windows-gift/Pip FF7.exe"
	python3 tools/build/private_film.py
fi

if [ "${ZIP:-1}" != 0 ]; then
	rm -f "$OUT/web/pip-ff7-web.zip" "$OUT/windows/pip-ff7-windows.zip"
	(cd "$OUT/web/site" && zip -qr ../pip-ff7-web.zip .)
	(cd "$OUT/windows" && zip -q pip-ff7-windows.zip "Pip FF7.exe")
	ls -la "$OUT/web/pip-ff7-web.zip" "$OUT/windows/pip-ff7-windows.zip"
fi

if [ "${CHECK:-1}" != 0 ]; then
	python3 tools/build/check_build.py "$OUT/windows/Pip FF7.exe"
fi
