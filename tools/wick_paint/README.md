# Paint a whole region near-automatically (THE-161)

One seed per scene, an automatic check, rerolls only for rejects. Recipe and numbers: `docs/recipes/painting-from-blockout.md`, "One seed and an automatic check (2026-12-18)".

```
NODE_PATH=$(npm root -g) node ../segment/bench/spec2board.js ../map_board/specs/wickwater.json "Wickwater" W/wick_specs.json
python3 mk_all.py W/wick_specs.json W/ext                          # extended blockouts, all scenes in one specs.json + meta.json
xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path <imported repo copy> \
  -s res://tools/blockout/render.gd -- W/ext/specs.json W/r --size 1344x768   # 75 scenes in 40 s
POD_URL=https://<pod>-8188.proxy.runpod.net python3 paint_all.py paint W/ext/meta.json W/r W/p 101 --max-min 34
POD_URL=... python3 paint_all.py analyse W/p --max-min 12           # depth + SAM 3 road/path, queued in bulk (~2.4 s a call)
python3 check.py W/r W/p W/check.json                               # PASS / REJECT per painting
POD_URL=... python3 paint_all.py paint W/ext/meta.json W/r W/p 202 --only <rejects>   # then analyse and check again
python3 walk.py W/wick_specs.json W/r <slug,...> W/walk --paint W/p --seed 101        # free-walking area + numbers
python3 tag.py W/ext/specs.json W/ext/meta.json W/tag <slug,...>    # objects for the occlusion check (paint_test/sam_da.py, check.py)
python3 sheet.py out.jpg 7 300 path:label ...                      # contact sheet
```
Indoor scenes (`env: int`) are skipped by `paint`: their board blockouts are outdoor rings of houses, so they need their own blockouts first.

After painting and the check, strip signatures, sign lettering and people (needs the pod for SAM, then CPU): `tools/strip/` and `docs/recipes/strip-painting.md`. Do it before the occlusion step.
