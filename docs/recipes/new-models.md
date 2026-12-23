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
4. **Shrink** the texture to 1024 and name the files: walkers go to `assets/creatures/<id>/<id>_live.glb`, the rest to
   `assets/new_models/<id>.glb`.
5. **Look at them** before wiring: `tools/new_models/sheet.gd` makes a contact sheet.
6. **Wire them in** through `scripts/new_models.gd`: `NewModels.path(id)` is the file, or "" when that model is switched off,
   and every user of it falls back to what was there before. Debug menu > New models has a switch for each.
7. **Look at them where they stand**: `tools/new_models/look.tscn` (every new thing in a square; `--old` shows the old ones).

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
- **A new script with a `class_name` isn't known until an import** (2026-12-23): run `--import` before any scene that uses it.
- **The Windows build leaves out some creatures** (`export_presets.cfg`, `exclude_filter`): the mushrooms are on that list.
- **The night piano's keys are still made in code** (2026-12-23): the model is the case, and the keyboard sits in it at
  `GrandPiano.MODEL_KEYS`. A different case needs those numbers again.
- **`t-pose` can give a character four arms** (2026-12-23): when the picture shows big arms hanging down, Meshy adds a second
  pair straight out. Four of the twelve grim mushrooms did it. Look at the thumbnail before rigging, and make that one again
  without `pose_mode`: the rig takes hanging arms and the shared clips still fit.
- **Fetch a rigged character with `animation: walking`** (2026-12-23): the plain download has no clip in it, and the kit needs
  its AnimationPlayer. Then `slim_meshy_glb.py <in> <out> 1024 <id>`, which also renames the bones.
- **Grass and shadows round the feet become part of the model**: white them out of the concept first, by hand if need be.
- The twelve mushrooms (`shroom_*` and `minion_*`) and their heights are in `ClipStage.WHO` and `ClipStage.TALL`. A wide cap
  hides the face in `run` and `charge` from a high camera, so film those from low down.
