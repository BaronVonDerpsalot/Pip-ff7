# Story Room page

`index.html` is the Story Room artifact's whole page (the series story bible; link and notes in `docs/story-room/`). It is kept here so either account can publish its own copy. The live artifact stays the original; this file is refreshed from it whenever the app changes, from the `app/index.html` inside a handover pack (Room → Export → Hand over).

The story itself is not in this file: it lives in the artifact's database, and moves between accounts as handover packs and return files (`docs/story-room/handover.md`).

Tests: `bash tools/story_room/tests/run-all.sh` runs every `tests/*.test.mjs` in headless Chromium and prints one line per file (how to make Playwright resolvable is at the top of the script). `routes.test.mjs` opens every page as owner and guest and fails on any script error; give it a handover's `data.json` as a third argument to sweep a real story.
