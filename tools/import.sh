#!/usr/bin/env bash
# Imports the project with $GODOT. If .godot/ was brought here from an earlier import, only new or changed files are done.
#   tools/import.sh             import
#   tools/import.sh --pack      and get .godot/ ready to be kept for the next one (GitHub's workflows, clean checkouts only)
# Importing some models also writes files beside them (their pictures, .import files). Those that aren't in git travel in
# .godot/beside.tar: without them Godot thinks the model is done and then can't open it. How-to: docs/recipes/ci.md.
set -euo pipefail
cd "$(dirname "$0")/.."
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
if [ -f .godot/beside.tar ]; then
	tar -xf .godot/beside.tar --skip-old-files
fi
# Twice: the first on a fresh checkout logs "Failed loading resource" for files made during it.
for i in 1 2; do
	"$GODOT" --headless --path . --import > "$log" 2>&1 || { tail -50 "$log"; exit 1; }
done
if [ "${1:-}" = --pack ]; then
	git ls-files -z --others --exclude-standard | tar --null -T - -cf .godot/beside.tar
fi
