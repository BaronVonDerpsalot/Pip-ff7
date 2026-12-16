# Paint test from blockouts (Wickwater, 10 scenes)

Scripts for painting many board scenes from their blockout, checking each painting automatically, and
sending the candidates to the map board's review queue. Run order:

1. `specgen.js` loads `tools/map_board/board.html` in Playwright and writes one blockout spec per scene
   (`NODE_PATH=$(npm root -g) node specgen.js board.json "<region>" out.json`).
2. `mkspecs.py` picks scenes, tags boxes with `oid`/`obj`, writes `_on` (road patterns on) and `_off`
   (`roadPattern: "none"`) specs. `render_all.sh` renders them with `tools/blockout/render.gd`
   (colour, depth, normal, id, and the new `index.png`/`index.json`).
3. Paint on a RunPod ComfyUI pod (`recipes/comfyui.md`, `recipes/runpod-killswitch.md`):
   depth-only ControlNet 0.7, or colour start image at denoise 0.9. Needs `POD_URL`; see `podlib.py`.
4. `sam_da.py` (Depth Anything V2 + SAM 3 text masks per object kind; `sam_extra.py` adds a second prompt),
   then `check.py` (accept or flag, carve accepted objects' base lines out of the walk area, write
   `screen.json`), then `build_queue.py` makes the queue docs (`queue/<id>`, see `tools/map_board/README.md`).

Findings, gotchas and thresholds are written up in `docs/recipes/painting-from-blockout.md`
("Paint test on ten Wickwater scenes").
