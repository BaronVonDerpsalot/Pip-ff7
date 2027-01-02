# Recipe: new 3D models, from a picture to the town

How the 47 models of 2026-12-23 were made and put in (THE-293), and how to do the next batch. Skeletons, clips and props on
hands are in `pip-blender.md`; costs and the pod's kill switch in `runpod-killswitch.md`.

## The steps
1. **Paint a concept of each** on a pod: `tools/new_models/concepts.py` holds the prompts (flat colour, one subject, plain
   white background, empty hands, arms a little away from the body). One picture each is usually enough; about 17 minutes of
   pod for 47. Look at them in contact sheets and pick as they come, so the next step can start on the first batch.
2. **Whiten the background** by flood fill from the corners, not with rembg: rembg cuts holes in pale tummies and drum skins.
3. **Meshy**: `image_to_3d` with `meshy-t2.5` and texture `meshy-n1` (15 credits), then `rig_model` for anyone who walks (5).
   About ten jobs queue at once; a refused one goes again later with the same `request_id`.
4. **Make it game-ready in one command**: `python3 tools/art3d/ready.py <prop|house|landmark|walker> raw.glb <where it goes>`
   (next section). Walkers go to `assets/creatures/<id>/<id>_live.glb` with `--name <id>`, the rest to `assets/new_models/<id>.glb`.
   Then pack the pictures for the graphics card: `--import` once, `python3 tools/art/model_textures.py`, and `--import` again
   (why: `loading.md`, "Model pictures").
5. **Look at them** before wiring: `tools/new_models/sheet.gd` makes a contact sheet.
6. **Wire them in** through `scripts/new_models.gd`: `NewModels.path(id)` is the file, or "" when that model is switched off,
   and every user of it falls back to what was there before. Debug menu > New models has a switch for each.
7. **Look at them where they stand**: `tools/new_models/look.tscn` (every new thing in a square; `--old` shows the old ones).

## Slimming and budgets (2026-12-25)
`tools/art3d/ready.py` does what took up to three scripts: drops the maps the toon fill ignores, shrinks the picture, gives
Meshy's bones the kit's names, and cuts triangles as far as the shape allows. It takes seconds and costs nothing.
- **Low poly is the standard for every new mesh** (the user, DECISIONS 2026-12-25).
- **Budgets, in triangles:** prop 4,000, house 8,000, landmark 12,000, walker 8,000. A quad is two triangles, so the user's
  "3-4k polys" from Meshy's quad mode is 6-8k here. `--check` lists every model in `assets/` that is over.
- **It only keeps a cut you shouldn't see:** 99% of the surface within 0.35% of the model's size, and next to none of it
  moving further. If it says OVER, the shape can't go lower that way. `--budget=N` aims lower under the same rule;
  `--target=N` goes to N regardless, for a picture to judge. `--keep-picture` for a model already in the game.
- **Look at it:** `tools/art3d/side_by_side.tscn` (command in the script) draws files next to each other with the game's fill and
  ink, no import needed. Rigged characters with a scaled skeleton (the frog) come out black there: use `tools/new_models/sheet.gd`.
- **A cut character must be measured moving**, not only standing: `mangle_check` (`character-rigs.md`) before and after. At 6,000
  the frog, the slim frog and the mouse child held; the hedgehog, the frog granny and the cel squirrel stretched more, so leave those.
- **Then set how its picture is stored:** import, run `python3 tools/art/model_textures.py`, import again (`loading.md`, "Model pictures").
- **What to slim first:** `tools/art3d/tally.tscn` (headless) adds up triangles by model file where Pip stands. Size alone
  misleads: a 12,500-triangle frog standing 48 times costs more than any house. The ink line doubles every model, and that
  copy has no simpler version for the distance.
- **Meshy paints what it never saw pure magenta** (2026-12-25): the bathhouse stood in the town with a pink patch by its door for
  three days. `ready.py` paints it over with the nearest real colour, and `--check` prints PINK for any model that has it.
- Leaf and petal cards can't be cut this way: `Flower_4_Group` (1,690 triangles, about 600 placed) loses its petals.

## Which tool makes it
| For | Use | Credits |
|---|---|---|
| Houses, props, landmarks | concept, `image_to_3d` with `meshy-t2.5` + `meshy-n1`, then `ready.py` | 15 |
| Something `ready.py` can't get under budget (thin awnings, many loose parts) | the same with `meshy-smart-topology-latest` (T3 preview), quads | 20 |
| The same with the picture made inside Meshy, no pod | `text_to_3d_preview` (`latest`, a triangle count) then `text_to_3d_refine` with `meshy-n1`, then `ready.py` | 20 + 10 |
| Characters | `meshy-t2.5` + `meshy-n1`, then `rig_model` | 15 + 5 |
| Wells, carts, plain boxes | TRELLIS.2 on a pod; it tore the curved roofs (`house-models.md`) | pod time |

**Look at a T3 model from all sides before using it** (2026-12-25): the bakery (`town3d/shop`, 30,000 triangles, 23,125 after
`ready.py`) came back from T3 at 6,930 with pieces of wall and roof missing, so it wasn't used. The bathhouse was fine. The front
and Meshy's thumbnail hardly show it: photograph it with `side_by_side.tscn` at `--yaw=-35` and `--yaw=145`.

Why not T3 for everything: the T3 bathhouse is 5,696 triangles, and the t2.5 one we already had goes to 8,870 for
free with nothing visible lost, and to 5,699 (`--target`) with only small trim missing. Prices from Meshy's own balance call, 2026-12-25; look again before a batch.

- **Win: seven out of seven from words alone** (2027-01-01, the Strand, 210 credits): the connector has no tool that makes a picture by itself, but a `latest`
  preview paints one of its own first, and `meshy-n1` takes its colours from that. The wording is the concepts' (`concepts.py`): Ghibli style, flat colours, chunky shapes,
  sparse red-brown ink lines, one object, no ground, plain white background. Look at the grey preview before paying for the colour.

- **Win: what made Bix friendly is his wording** (2027-01-01, `assets/houses/strand_things/bix.glb`, 30 credits, 4,467 triangles, a 512 px picture). `text_to_3d_preview`
  (`latest`), then `text_to_3d_refine` (`meshy-n1`), then `ready.py`. The words: "Studio Ghibli style hand-painted character, flat cel-shaded cartoon colours, simple chunky
  shapes, sparse dark red-brown ink lines. One small friendly hermit crab with no shell on, warm coral orange, big round hopeful eyes on two short thick stalks, a small shy
  smile, [...] cheerful and slightly embarrassed, chunky toy-like proportions. One character only, no shell, no ground, no props, plain white background, clean readable
  silhouette." So name a bright colour, the eyes, the smile and the mood.
- **No Meshy setting makes a model lighter than `ready.py` does for free** (2027-01-01, read from the connector, not tried): `remesh_model` cuts triangles for 5 credits (not on T3),
  `resize_model` changes the height in metres and not the weight, and textures start at 2K. The old animals are about 12,000 triangles with one 1024 px picture each.
  `scratch/animal_audit/` lists every creature's triangles and pictures (`stats.py`, `textures.py`) and photographs them side by side (`sheet.tscn`).

- **Win: the same wording works on somebody who walks, eleven out of eleven** (2027-01-01, `assets/creatures/<animal>_bright`, THE-472, 36 credits each with the rig, 30 without): badger, goat,
  rabbit, snail, newt, mole, beetle, donkey, bat, owl and granny frog. Add "standing upright on two short legs like a storybook animal person, arms held out a little away from the
  body, empty hands", no `pose_mode`, and "no hat" for anyone who wears one from `KitOutfit`. Then `ready.py walker --px 512 --budget=5000`: 30,000 triangles come down to 5,000 to
  7,500 (the mole needed `--target=7500`), and 512 px looked the same as 1024 at talking size. A folder ending in `_bright` gets the thin ink line (`KitCreature.BRIGHT_LINE`).
  The old region keeps its own animals, so never swap the old folders.
- **Look at every rig in the shared clips** (2027-01-01): two of the ten came back wrong. The beetle's arm was tied to his wing case, and the granny frog stood on one leg because one knee sat far
  forward. `rebind.py` mends both (`arm`, `knee`). Long skirts squash in `sit`.
- **Swapping an old animal for its bright one** (2027-01-02, Tidesend, THE-472): change `creature` where the character is set, and drop any `bright`, `hue` or `rich` that was there to
  lift a dark picture. Keep the old folder's first word (`frog_granny_bright`, not `granny_frog_bright`), as a stranger's name in the talk box is the first part of the id. Redo the
  portrait (`tools/portraits/divide_folk.tscn -- <name>`): heads are bigger, so the framing numbers change. A beret floats on upright ears; a straw hat or none is fine.
- **Partners of the other sex** (2027-01-02, THE-472, 35 credits each with the rig): `badger_gent`, `rabbit_gent`, `frog_grandpa`, and `goat`, `snail`, `newt`, `mole`, `beetle`, `donkey` and
  `owl` with `_lady`, all ending in `_bright`. Same words with the clothes, eyelashes or eyebrows swapped; knee-length dresses move better than long ones. None needed `rebind.py`.
  **Download the rig with `animation: walking`**: the plain character has no clip in it, so it stands still in the game and nothing says why.
- **More kinds in a crowd, no more people** (2027-01-02): strangers are `looks[n % size]`, so adding to `LOOKS_HERE` or `TownCrowd.LOOKS` changes who they are and not how many (39 in The Divide
  before and after). Anyone `_bright` but the slim frogs is passed over for the mime's jersey, which would hide their clothes, so the crowd by the Archduke comes from `JERSEYS`
  (ten mimes). `scratch/animal_audit/strangers.tscn` counts and photographs them, `strand_strangers.tscn` the Strand's, `kids.tscn` The Divide's children.
- **Wings, a skirt and crossed legs in one rig** (2027-01-02, the two bats, from the user's own pictures with `image_to_3d`, `a-pose`, 35 credits each): the rigger ties wings to the arms, so
  they flap with every wave. `rebind.py` ties them to `Spine` (`parts`), coat tails to `Hips`, and sorts out two legs standing one behind the other, where the skin and the ankle and toe
  joints of both are mixed up (`legs`). Run it once on a fresh copy, never twice on one file.
- **Win: children and frogs from words, ten out of ten** (2027-01-02, 35 credits each): `frog_child`, `badger_child`, `rabbit_child`, `mole_child`, and `frog`, `frog_slim` and `toad` with `_gent` and
  `_lady`, all `_bright`. For a child: "very big round head, tiny body, toddler proportions" and children's clothes; a shrunk adult wears the wrong ones. `bat_bright` is the fifth child. Knitted
  or furry ones stay near 9,000 triangles in `ready.py`, so give them `--target=5000`.
- **A hat on a head with eyes on top** (2027-01-02): `KitOutfit._skull_top` puts it above a frog's eyes and under a rabbit's ears. `scratch/animal_audit/dressed.tscn` shows any outfit on any bodies.
- **Two more from words, both right first time** (2027-01-02, THE-478, 35 credits each with the rig): `hesper_bright`, a middle-aged bat in a shawl, and `keel_bright`, an otter in dungarees. The bat's wings
  hung at her back and needed no `rebind.py` this time: the words were "wings folded flat down her back, arms separate and free".
- **The old frog bodies are still worn** by everybody in Wickwater.

## Shared clips
There are 81 in `assets/creatures/_clips/`, in five files: the first two, `everyday_clips`, `mean_clips` and `fight_clips`. Any
biped plays any of them (`KitCreature.action`, `SharedClips.act`). The files open one by one, the first time something in
them is asked for. Debug menu > Animations plays any clip on a mushroom beside Pip or on the villagers near him;
`tools/new_models/clips.tscn` makes a contact sheet of a file on one creature.

- `animate_model` takes ten `action_ids` a call (3 credits each) and returns one file with an animation for each. Pack them with
  `tools/meshy_clips.py name=file.glb#Meshy_Name`; `name/2=` halves the keys of a slow clip.
- The three new files came from the otter's rig, not the foreman's: any rig with the kit's bones will do, one rig to a file.
- A walk bought as a clip travels across the floor. List it in `KitCreature.WALKS` and it stays over its spot.
- A clip is shared between everyone of one model, so never change its loop mode or keys on one body.

## Gotchas
- **Win: a clay figure in a shader makes a clean reference picture, for free** (2026-12-28, Tad): `scratch/tad_look/clay.js` builds a
  character out of soft shapes and photographs it from any side in seconds. Meshy (`meshy-t2.5` + `meshy-n1`, no `pose_mode`, wings
  held out, turned 20 degrees) copied it on the first try: 15 credits, plus 1 for `check_rigging` and 5 for `rig_model`. Settle the
  look first with flat drawings (`draw.py` beside it). Look at the back: Meshy put a stray purple patch there (`repaint.py`).
- **Win: ask `rig_model` for `include_fingers`** (2026-12-31, the new Tad, same 5 credits): he came back with finger, toe, tail, scarf and
  helmet-strap bones, and every shared clip still fits. Without it a hand is one stiff bone. So a held prop needs no second model:
  `scratch/tad_look/tad_grip.gd` shuts the hands round it, `tools.py` made the spanner and mug, and `grips.tscn` photographs them.
  The finger bones' names don't match the fingers (on Tad, `Middle` is the top one), so find the thumb's side from the bones.
- **Swapping a rigged character for a new model** (2026-12-31, Tad): what goes by the old one's measurements is his seat height (`Tad.HIPS`), the tail
  bone, the sling's places, `ToeBase` (straight below the foot on this rig, so "toes forward" stood his feet on end), the faces painted by place
  (`scratch/tad_look/faces.py`) and his picture in the talk window (`tools/portraits/divide_folk.tscn -- tad`). `scratch/tad_look/home.tscn` shows every pose.
- **Win: loose clothes can come off** (2026-12-31, Tad's scarf): Meshy models them as separate pieces with the jacket whole underneath, so
  `scratch/tad_look/scarf.py` gives one a mesh of its own, to hide or show.
- **Win: a Flow picture with flat colour and ink lines, arms out, built first time** (2026-12-31, Tad, `meshy-t2.5` + `meshy-n1`, no `pose_mode`).
  A finely drawn face needs a thin line in the game: Pip's own thickness covered his eyes, about a third of it was right.
- `ready.py` needs `pip install meshoptimizer trimesh rtree scipy` in a fresh cloud container.
- **The Windows build leaves out some creatures** (`export_presets.cfg`, `exclude_filter`): the mushrooms are on that list.
- **The night piano's keys are still made in code** (2026-12-23): the model is the case, and the keyboard sits in it at
  `GrandPiano.MODEL_KEYS`. A different case needs those numbers again.
- **`t-pose` can give a character four arms** (2026-12-23): when the picture shows big arms hanging down, Meshy adds a second
  pair straight out. Four of the twelve grim mushrooms did it. Look at the thumbnail before rigging, and make that one again
  without `pose_mode`: the rig takes hanging arms and the shared clips still fit.
- **Fetch a rigged character with `animation: walking`** (2026-12-23): the plain download has no clip in it, and the kit needs
  its AnimationPlayer. Then `ready.py walker`, which also renames the bones.
- **Grass and shadows round the feet become part of the model**: white them out of the concept first, by hand if need be.
- The twelve mushrooms (`shroom_*` and `minion_*`) and their heights are in `ClipStage.WHO` and `ClipStage.TALL`. A wide cap
  hides the face in `run` and `charge` from a high camera, so film those from low down.
- 2027-01-01: a person for a town can be made from words alone, with no picture first: text preview on `latest` (20), texture on `meshy-n1` (10), rig (5), 35 credits each. The cat, peacock and tortoise all came right first time, clothes included (THE-468).
