#!/bin/bash
# Runs every Story Room test against tools/story_room/index.html and prints one line per file.
# bash tools/story_room/tests/run-all.sh [shots folder]   (from the repo root)
# Needs Node 22 and the playwright package. ESM imports don't read NODE_PATH, so if playwright is
# only installed globally, link it next to the repo once: ln -s "$(npm root -g)" ../node_modules
# In a claude.ai cloud session Chromium is at /opt/pw-browsers; elsewhere Playwright uses its own.
cd "$(dirname "$0")/../../.." || exit 1
PAGE="$PWD/tools/story_room/index.html"; OUT="${1:-/tmp/story-room-shots}"
[ -d /opt/pw-browsers ] && export PLAYWRIGHT_BROWSERS_PATH="${PLAYWRIGHT_BROWSERS_PATH:-/opt/pw-browsers}"
fail=0
for t in tools/story_room/tests/*.test.mjs; do
  name=$(basename "$t" .test.mjs)
  log="$OUT/$name.log"; mkdir -p "$OUT/$name"
  if node "$t" "$PAGE" "$OUT/$name" >"$log" 2>&1 && tail -1 "$log" | grep -qiE 'all clean|all good'; then
    echo "pass  $name ($(grep -c '^ok' "$log") checks)"
  else
    echo "FAIL  $name (see $log)"; fail=1
  fi
done
exit $fail
