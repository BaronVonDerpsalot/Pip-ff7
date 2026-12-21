# Pip FF7 — Brief

Changes only when the user has said yes. Status is on the board, decisions are in `DECISIONS.md`, how-tos are in `recipes/`. None of that is repeated here.

## What this is
A short game for Christine starring Pip, the chibi creature she and the user created. It follows the birthday game (Part 1, which is canon). Pip walks through hand-painted screens, in the manner of FF7's backgrounds: a screen fits the view with a fixed camera, or is painted wider and scrolls as the camera follows Pip. Purely personal.

## World shape
Land > region > district > scene > shot (DECISIONS, 2026-12-16). Pip 2 is the land of Monarch's Wallow, in four regions: the festival village, the stilt village, the garden village and Lowmere. A region is a big town of about 4 to 7 districts (residential, commercial, royal, reprieve and so on), each a cluster of scenes round a central square; a scene is one painted place, and a shot is one painting of it. Lowmere is a small finale region of one or two districts. Each region has its own culture and one signature feature, and the tone darkens slowly from region to region. Regions are joined by a 3D overworld. Region 1 is a vibrant, mystical lantern town with a hint of Spirited Away; the Spirited Away feel runs through every region.

## Principles
1. A short, complete game beats an ambitious unfinished one.
2. One milestone at a time, plus at most one side track that never gates it. Everything else waits in a Later section or the Parking lot.
3. Playing something decides things. Documents don't.
4. Nothing is built "for later games" until the slice ships.
5. Christine only ever gets finished products. The user plays everything before that; nothing in progress goes to her.

## Delivery
By Christmas 2026: the Prologue (the opening marsh, with the slice's villager moment) plus all of Wickwater, region 1, as a Windows build Christine plays on a PC; a web build is an optional extra for later (DECISIONS, 2026-12-21). She gets the later regions in new builds as each is finished. Each part she gets is finished, per principle 5 (DECISIONS, 2026-12-18). Both are built 3D-first: Wickwater is live 3D squares, and painted scenes are kept only for cinematics, interiors and hero shots, with the 10 painted Wickwater scenes already on main as the fallback (DECISIONS, 2026-12-18).

## The slice
The slice is done when the user plays this from start to end, on the pad, on final art:
1. Pip arrives in Monarch's Wallow and walks through about three connected marsh screens.
2. Pip walks, runs, creeps and idles, turning to face any direction.
3. At least one screen has an animated loop.
4. One villager, hypnotised, blocks the way. Pip can talk to them.
5. Pip's fart wakes the villager and the way on opens.

Not in the slice: sword combat, a boss, Firefly, a story data pipeline.

## Look
Screens are hand-painted animated-film backgrounds in a modern Ghibli style (DECISIONS, 2026-12-08): crisp and high definition with no grain, clean outlines, vibrant colours and bright daylight, at full HD. Pip keeps his own look: watercolour fill, pencil linework, paper grain. A quiet painted world, with Pip the cleanest thing in it. Pip is the only chibi character; everyone else has grounded proportions. Lines on characters redraw every couple of frames.

## How it is made
| Part | Made with |
| --- | --- |
| Engine | Godot 4.7 |
| Pip | His Blender rig, exported and drawn live in the game as 3D with his look rebuilt in shaders: toon fill, outline, paper grain (`recipes/pip-blender.md`, "Live 3D Pip") |
| Screens | FLUX.1-dev with the Ghibli Art LoRA and a depth hold, on ComfyUI on RunPod (DECISIONS, 2026-12-08); all three slice screens are painted this way (`recipes/comfyui.md`, "Painting a screen on RunPod") |
| Screen animation | Shader motion on the still (`recipes/screens-shader-motion.md`); Flow video loops where shaders can't do it (`recipes/screens-flow.md`, "An animated screen") |
| Hiding Pip behind things | Depth map and automatic shapes (`recipes/screens-layering.md`, "Depth occlusion"), Affinity shapes where those fail |
| Other characters | Meshy rigged model, drawn live in the game as 3D with Pip's look, like him (`recipes/pip-blender.md`, "Other characters") |
| Story | Story Room holds canon. The slice's lines live in a file in this repo. |
| Input | Xbox controller first; keyboard fully supported |

## Open decisions
This is the only list of open decisions. When one closes, it moves to `DECISIONS.md` and leaves this list.
None open.
