# Recipe: scene blockout (board sketch, Godot depth and edge images)

Draws a rough 3D blockout of a scene from its card on the Map planning board, so the painting run has a clean depth and edge guide that matches the map. If a dead end gains an exit on the board, the blockout gains an opening. Prototype from the Market square district (2026-12-12); nothing here is built ahead for later games.

## The pieces
- `tools/blockout/layout.js`: one file that turns a scene (kind, exits with compass angles, props text) into a **spec** (ground, paths, buildings, props, a fixed camera), and draws the spec as a sketch or depth view on a canvas. A copy is embedded in the board (Details panel, "Blockout sketch"; card thumbnails for scenes with no image yet; Export, "Scene specs" tab). Node: `node tools/blockout/layout.js scene.json > spec.json`.
- `tools/blockout/render.gd`: reads a spec (or the `{"specs": [...]}` export) and builds the same scene in Godot from boxes, cylinders and prisms, then renders `color.png`, `depth.png` (nearer is whiter, like the game's depth maps), `normal.png` and `id.png`. `--kenney` swaps stalls, trees and the fountain for the Kenney pieces in `assets/fancy_world`.
- `tools/blockout/edges.py`: makes `edges.png` (white lines on black) from id, normal and depth.
- `tools/blockout/market_square.input.json` and `.spec.json`: the sample, six exits.

## Run it (cloud or PC, no pod, no cost)
```
godot --headless --import --path .            # once per fresh clone
xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
  -s res://tools/blockout/render.gd -- tools/blockout/market_square.spec.json <out_dir> --size 1920x1080 [--kenney]
python3 tools/blockout/edges.py <out_dir>/sc_market_square
```
Needs a window, so xvfb and not `--headless`. About 3 s for one scene. Godot 4.7.2 from the godot-builds release (see `godot.md`).

## How the spec works
- World: x east, y up, z south (toward the camera); compass 0 = north = the top of the board. Exit angles come from the neighbour card's position on the board, or from the card side (`ea`/`eb`) when the link has one; an exit with no direction gets the emptiest free angle; exits closer than 24 degrees are pushed apart.
- Kind (auto, or chosen on the card): plaza (central, 3+ exits), junction (3+), lane (2), yard (0 to 1), clearing (no buildings). Props are a text box on the card (`fountain, stall x6, tree x3`); empty means the kind's default.
- Buildings ring the ground with a gap at every exit; the camera side (south) gets low fences so the view stays open.
- Layout is seeded from the scene id, so a scene keeps its look until its exits or props change.
- The JS sketch and the Godot render come from the same spec and the same camera maths. Checked 2026-12-12: board depth and Godot depth of the Market square differ by 0.4 grey levels on average.

## Gotchas
- Godot writes shader output as is: do not apply gamma to a depth shader's ALBEDO (the first try used `pow(v, 2.2)` and came out too dark).
- Two flat layers within about 0.03 m z-fight in the render (paving over paths showed as fan shapes in the edge image). Keep stacked flats at least 0.03 m apart.
- `CylinderMesh` is round only; ellipses are a cylinder scaled on z.
- Lanes running east to west are cramped in the fixed camera; a wide lane needs its own camera distance.
- A flat plaza reads as one smooth gradient in depth: paths and paving do not show in depth at all. They only show in `edges.png`. So any painting guide wants depth **and** edges.

## Board sketch or Godot render?
Godot for the guide, the board sketch for the planning. Board sketch: instant, redraws as you drag links, but the depth is faked per face (close, not exact) and edges are only strokes. Godot: true per-pixel depth, normals and ids for exact edges, can use the Kenney models and later real heights and the walk area for occlusion, and takes 3 s. Both come from one spec, so there is no second source of truth.

## Painting test (not run; needs the user's yes)
Held to `depth.png` (plus `edges.png`) through the existing `tools/screens/flux_repaint.py`: FLUX + Ghibli LoRA + Union Pro 2.0.
- Needs: a pod under the watchdog (`runpod-killswitch.md`), the user typing the ComfyUI password, a prompt entry for the Market square in `docs/story/screen-prompts.md`, and a small change to `flux_repaint.py` to take a second guide (edges) for variant B.
- Variants: A depth only (strength 0.7); B depth 0.55 plus edges 0.4; C the same as B from the `--kenney` render. Two seeds each, so 6 paintings.
- Cost: 4090 about $0.89 an hour. First image about 4 minutes (model load), the rest about 40 s: roughly 8 to 10 minutes of GPU, so about $0.15 to $0.25 of compute, and a full session with set-up and review about 30 to 45 minutes, so $0.50 to $0.70. Cap: $1.00. Stop with `killswitch.py stop` at the end.
- Judge: do the six exits read as six openings, does the plaza keep its shape, are the stalls and fountain where the blockout put them. Pictures go back as a contact sheet.
