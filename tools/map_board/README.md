# Map planning board

`board.html` is the source of the interactive Map planning board artifact (drag and drop cards, exit lines, region > district > scene zoom, Export panel). It is a single page and needs no build.

Starting layout: the 2026-12-14 plan export (`docs/story/map-plan.md`, a proposal, not canon). Saved edits live in the artifact's own database, so they do not come back from this file; use the board's Export > JSON for those.

To use it in either Claude account: publish `board.html` as an artifact (title "Map planning board") and declare the capabilities `db`, `assets`, `sample` and `downloads`, which the page uses.
