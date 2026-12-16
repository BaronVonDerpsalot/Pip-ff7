# Map planning board

`board.html` is the source of the interactive Map planning board artifact (drag and drop cards, exit lines, region > district > scene zoom, Export panel). It is a single page and needs no build.

Starting layout: the 2026-12-14 plan export (`docs/story/map-plan.md`, a proposal, not canon). Saved edits live in the artifact's own database, so they do not come back from this file; use the board's Export > JSON for those.

To use it in either Claude account: publish `board.html` as an artifact (title "Map planning board") and declare the capabilities `db`, `assets`, `sample` and `downloads`, which the page uses.

## Create with Claude (added 2026-12-14)
Regions, districts and the whole-plan view have a "Create with Claude" block in the Details panel. It reads the card's name and notes (plus its parents and what is already inside) and adds proposed child cards with exits: districts for a region, a centre with typed tails and cut-throughs for a district, a new region with districts for the whole plan. Everything is added as an Idea card and Undo removes it. Where Claude chat is not available, "Copy prompt" gives the prompt and Export > Import accepts the JSON reply as a spec (`{"regions":[…]}`, `{"districts":[…]}` or `{"centre":…,"tails":[…],"joins":[…]}`); a spec adds cards to the level you are viewing and replaces nothing. Scene cards keep their own brainstorm chat and "Suggest next scenes".

## 3D blockout editor (THE-112)
A scene's Details panel has **Edit in 3D**. It opens a full-screen WebGL editor on the scene's blockout (the same boxes, cylinders and gables as the sketch; no libraries). Fly with W A S D, Q down, E up, right-drag to look, scroll to dolly, Shift for speed, F frames the selection. Click selects (Shift or Ctrl adds), double-click or G selects the parts that belong together, M/R/X pick Move, Rotate or Scale, Shift-drag lifts, Ctrl+Z/Y undo and redo, Ctrl+D duplicates, Delete removes. **Save as shot** makes the current view the scene's painting camera (a custom camera with its own near/far). The inset shows the depth image the painter gets from that camera; **Export depth** saves it as 1344x768 PNG (blur slider matches the paint script's depth blur). **Export JSON** writes `{specs:[...]}` for `tools/blockout/render.gd`; **Import** reads one back.

- Editing locks the scene's layout (`bo.lock`), so edits survive exit changes and every camera uses them. Boxes gain `oid` (stable id), `name`, `tags` and `locked`; `render.gd` ignores them.
- The **Pip stand-in** (`pip: {x, z, yaw, h}` on the spec) keeps Pip's size and spot per scene. It is never drawn into the depth image, the inset or the Godot render.
- Checked 2026-12-15: the editor's depth PNG and `render.gd`'s depth for the same spec and shot differ by 0.3 grey levels on average (correlation 0.998).
- Phase 1 draws the `jag` canopy option as a smooth cylinder (Godot renders the jagged one). `render.gd` draws only box, cyl, ellipse and gable; cones, domes, clumps, stairs, ramps, gates and any deformation reach the painter through **Export depth** or **Export OBJ**.
- Later phases (THE-113 to THE-118): extra shapes and per-object deformation (rough, taper, lean, twist, bulge), groups, copies, a prop shelf (saved props live in this browser's localStorage), an **Ask Claude** box with a Keep/Discard preview, scatter and ground tools, several shots per scene each with its own camera, depth range and Pip height, trigger zones, a drawn or guessed walk area, and a shot check with prompt hints and a last-painting overlay.
- Export JSON adds `walk` and `zones` (metres), per-shot `camera`, `pipElevation`, `pipH`, `walkPx` and `zonesPx` (1344x768 painting pixels), and `promptHints`. How the game uses them is THE-116 and THE-119.

