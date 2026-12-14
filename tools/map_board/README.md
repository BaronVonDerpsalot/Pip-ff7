# Map planning board

`board.html` is the source of the interactive Map planning board artifact (drag and drop cards, exit lines, region > district > scene zoom, Export panel). It is a single page and needs no build.

Starting layout: the 2026-12-14 plan export (`docs/story/map-plan.md`, a proposal, not canon). Saved edits live in the artifact's own database, so they do not come back from this file; use the board's Export > JSON for those.

To use it in either Claude account: publish `board.html` as an artifact (title "Map planning board") and declare the capabilities `db`, `assets`, `sample` and `downloads`, which the page uses.

## Create with Claude (added 2026-12-14)
Regions, districts and the whole-plan view have a "Create with Claude" block in the Details panel. It reads the card's name and notes (plus its parents and what is already inside) and adds proposed child cards with exits: districts for a region, a centre with typed tails and cut-throughs for a district, a new region with districts for the whole plan. Everything is added as an Idea card and Undo removes it. Where Claude chat is not available, "Copy prompt" gives the prompt and Export > Import accepts the JSON reply as a spec (`{"regions":[…]}`, `{"districts":[…]}` or `{"centre":…,"tails":[…],"joins":[…]}`); a spec adds cards to the level you are viewing and replaces nothing. Scene cards keep their own brainstorm chat and "Suggest next scenes".
