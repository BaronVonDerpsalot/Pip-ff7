# Recipe: wiring the bulk paintings into walkable screens

For the RunPod painting run of 2026-12-09 (about 142 normal, 33 wide, 7 tall screens). Nothing is built yet: this is the plan and the conventions, written on Mike's PC before the work moved to a cloud thread. The per-screen steps are the existing ones (`screens-flow.md`, "Building a screen in Godot", and the `/occlusion` skill); this only adds how to do them in bulk.

## Inputs (project files, from the painting thread)
- Paintings: `screens-bulk/v1/<id>.png` (normal), `screens-bulk/wide/<id>.png`, `screens-bulk/tall/<id>.png`, new screens in `screens-bulk/new/`. Log with seeds and prompts: `log.jsonl` in each folder.
- Occlusion: `screens-bulk/occ/<id>_occ.zip`, holding `<id>_depth_dav2l_00001_.png` and `<id>_sam3_<thing>_mask_00001_.png`, already at the in-game size (1920x1080 for normal). `tools/depth/comfy_import.py` reads these names as they are. Only start on a screen whose zip exists.
- The painting thread has been asked to add walkable masks ("dirt path", "wooden boardwalk", "footbridge", plus "stepping stones" / "wooden deck" where they fit) and, if easy, batch zips in `screens-bulk/ready/`.

## Conventions chosen
- **Layout**: flat, as the tools expect. `scenes/screens/<id>.tscn`, `assets/screens/<id>/<id>_bg.jpg` (the PNG resized to the depth map's size, JPEG quality 90), depth and `auto/` shapes from the existing tools. Ids are the Story Room spec ids (`docs/story/data.json`, `specs`, `kind: screen`).
- **Scene pattern**: like `stream.tscn` without the `Loop`: `Screen` root (`scripts/screen.gd`, `depth_map`, depth numbers), `Background`, `World` (y-sorted) with `Pip`, `Overhead` with `Auto_*` sprites and `DepthOcc`, `WalkArea`, `Exits`, `Entries`, and a `ShaderLab` (`scripts/screen_fx.gd`) for time of day. Wide and tall paintings need nothing extra: `screen.gd` adds the following camera.
- **Daylight only**: every painting is daylight; a screen's `time` sets `ShaderLab.time_of_day` (morning, day, midday 0; afternoon about 0.15; dawn about 0.35; dusk 0.5; night 1.0).
- **Walk area**: `tools/depth/walk_guess.py <id> --write` from the walkable SAM masks. Hide-Pip shapes: `tools/depth/mask_shapes.py` for every other mask in the zip (`--banks` for bank masks). Then the probe sheet as in `/occlusion`.
- **Depth numbers**: `far_y` at the top of the walk area, `near_y` 1075; heights on the marsh's ground-plane line, `h = 50 + (y - 265) * 0.26`, `near_height` 260. Tall screens are orthographic (`tools/screens/tall_depth.py`), so Pip keeps one size: `far_height = near_height`.
- **Exits**: each link joins an edge of one screen to an edge of another (top, bottom, left, right, optionally a fraction along it for corners: "top:0.85"). "Top" means the far end of the walk area, not y = 0, since paths end at the horizon. The exit polygon is the walk area's last 45 to 60 px in that direction; its `Entries` marker (named after the edge, e.g. `bottom`) sits about 100 px further in, facing inward. Links go both ways.
- **Story order**: the main chain follows the `route` text of playable specs in `order`. Time and state variants (`state_of`, or the same place at another time) copy their base's exits but are not entered from the chain. Links read from the route text with some guessing should be marked as guesses for the Story Room to settle.
- **Proposals** (Mike hasn't signed off): a wide or new painting of an id that also has a normal one becomes `<id>_wide` (or its new id), with a "PROPOSAL" label on screen and exits leading one way into the canon chain. A held-back screen that only exists wide stays in the chain under its own id, labelled the same. Everything is reachable from a screen index scene (a list of every built screen, proposals marked), run with F6, so the slice's chain and main scene stay untouched.

## Opening marsh links (first pass, from the route text)
arrival top to sign bottom; sign top to lily pad bottom:0.25; lily pad top:0.85 to mist 01 bottom; mist 01 top to mist 02 bottom; mist 02 top to bog 01 bottom; bog 01 top to bog 02 bottom; bog 02 left to gulch right (dead end); bog 02 right to bog 03 left; bog 03 top to first tub bottom; first tub right to frog log 01 left; frog log 01 top to camp night bottom; camp top to hill path bottom (tall); hill top to reed bridge 01 bottom; reed bridge 01 top to reed bridge 02 bottom; reed bridge 02 left to low branches right. Guesses: low branches left to cornered stump bottom; reed bridge 02 top to dark stretch 01 bottom; dark 01 top to dark 02 bottom; dark 02 top to hub 1 approach bottom; the toad's house and the treetop post hang off as side branches, place unsettled.
Proposal: the wide crossroads `m1_deeper_bog_day_02` (`branching-specs.md`) enters left from bog 01 and leaves right to bog 03, bottom to the gulch, top to the first tub.

## Seen so far
- Four zips landed first (arrival, sign, camp dawn, camp night). Arrival's has only `dirt_path` and `reeds` masks.
- `m1_camp_night_01` has a person walking on the path (about 1490, 510): reroll. The Ghibli LoRA's fake signature sits bottom right on most paintings.
- Paintings in git as JPEG come to about 600 KB each, about 85 MB for the run. Worth a word with Mike before committing all of them (LFS is a high-stakes change, CLAUDE.md).
