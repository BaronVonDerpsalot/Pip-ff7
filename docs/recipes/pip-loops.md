# Recipe: Pip's walk, face and living portrait

His loops and his faces are made by the game from code (THE-297), over `pip_live.glb`, which is never touched. To change
how he moves or what a mood looks like, change numbers, not Blender.

## The parts
- `scripts/pip_loops.gd` (`PipLoops`): `GAITS` holds the numbers for walk, trot, run and creep, with what each one means above
  them. `CLIMB`, `BRACE` and `HILLS` turn the trot, run and sprint
  into hill loops (below). `learn(anim)` gives a Pip these loops under the old names. `gait(speed, running)` picks the loop and its pace: give it
  metres a second divided by his scale. Playing a moving clip any other way makes him glide.
- `scripts/pip_face.gd` (`PipFace`): `MOODS`, wandering eyes, blinks and a mouth that moves. `PipFace.wake(model)` does everything
  for a Pip in a 3D scene: loops, face, fidgets. Call it on every new instance of `pip_live.glb`.
- `scripts/pip_portrait.gd` (`PipPortrait`): his picture in the dialogue box, alive. `Pip [sad]:` in a lines file picks the mood.
- Out loud but not in the box (bubbles): `PipFace.say_aloud(seconds, mood, wave)`. A look that passes: `flash(mood, seconds)`.
- Something else moves his body (a minigame, a scene)? `face.fidgets = false`, or `PipFace.keep_still()` each frame.

- `scripts/pip_leaf.gd` (`PipLeaf`): Pip never sleeps, he rests his eyes and blows on a leaf (DECISIONS, 2026-12-23). `give` one
  to a Pip with a `PipRestPose` and a `PipFace`, and set `on`. `PipLive3D` does it for `Rest.SLEEP` (fights, and the painted
  marsh and its 3D copy); `TitleWorld` for the title.
- `scripts/pip_rester.gd` (`PipRester`): left alone he sits (8 s), lies back (16 s) and rests his eyes (22 s). For a Pip in a 3D
  scene of his own: the marsh arrival and the walk to Wickwater (`PrologueOverworld`). The town's Pip has it
  too (`District3D._rest_tick`), after `patience` 5 s more, and the camera comes in to half its distance while he lies there.
- On a stool: `Room3D.perch(<height of its top>)` after `put`, and `stand()` to get down (`PipRestPose.perch`, `seat`, `swing`).
  Put him about 12 cm forward of the stool's middle, so his legs hang over the edge.
- A 3D cutscene shuts his eyes with `rest on` and opens them with `rest off` (`Cinema3D`). Standing, his chin comes up to blow.
  In words: he rests his eyes, he never sleeps, nods off, dreams or wakes. Others may say he slept; he'd deny it.

## Hills and the sprint (Tidesend's districts and the wilds)
- `pip_sprint` is a run with a `leap`: both feet off the ground between steps. Going faster means a longer `stride` and fewer `steps`,
  not quicker legs (the user, 2027-01-01: "in a sprint, the leaps become bigger").
- A hill loop is the flat one mixed towards `CLIMB` (up) or `BRACE` (down), with his feet laid along a slope of `grade`. `HILLS` says
  where each starts. From steepness 0.75 up, and 0.48 down, every pace comes to one loop, `pip_climb` or `pip_brace`.
- `GreyTown._footing` measures the steepness of the way he is going, eased; `PipLoops.hill` picks the loop. How much a hill slows
  him is `CLIMB_PACE` there, which the user called "perfect, speed wise": leave it.
- Change loops with `PipLoops.play`, which keeps his step, and read a loop's numbers with `PipLoops.numbers(clip)`: `GAITS` has no hills.
- `TownWalker` used to ease his model up slopes as if they were steps, which left him wading uphill to the ankles. A slope's own rise now shows at once.
- `scratch/pip_hills/walk.tscn` runs him up and down the hill of review item 340 and prints the loops and his feet's height; `-- --film=<dir>`
  also takes pictures (slow: 5 minutes). `prints.tscn` beside it counts his footprints against his steps.

## Look before you play it
- `tools/pip_loops/sheet.tscn`: a contact sheet of any clip (`old` shows the ones in the .glb), or of his `faces`.
- `tools/pip_loops/feet.tscn -- go`: how high each foot is through the loop. A planted foot reads 0.13 to 0.15, as when standing.

## Gotchas
- **A clip at one fixed pace makes him glide** (2026-12-23): the old walk covered a third of the ground he moved over, a sixth at
  a run, and the user called it "a bit geisha". Compare stride with speed before judging the pose.
- **`get_bone_global_pose` goes on giving the old pose out of the tree** (2026-12-23): `force_update_all_bone_transforms` didn't
  help. `PipLoops._at` multiplies the bone poses up the chain itself.
- **`Quaternion.get_axis()` of a tiny turn isn't unit length** (2026-12-23): building a Quaternion from it logs "must be
  normalized" every frame. Normalise it, and skip turns under 0.01.
- **Look for the class name before you make one** (2026-12-23): two scripts with one `class_name` import with no error if the new
  one comes first, and only fail when the older one's scene opens.
- **Brows need big numbers to look cross** (2026-12-23): they rest tilted the worried way, so `brow_turn` 22 only levels them; 38
  frowns.
- **Pip's dance is made in code** (2026-12-24): `PipLoops.dance(anim, beat, bpm)` plays `pip_dance`, eight beats baked over his own
  skeleton at load like the other loops, so his rig file is untouched. `stop_dance` ends it. See it with
  `tools/pip_loops/sheet.tscn -- clips=pip_dance views=front n=16`.
- **Sprint, camera follow and seeing through walls** (THE-391): `Sprint` (`sprint` turns it on and off, no stamina: the user, 2026-12-31),
  `CamFollow` and `PipXray` in `scripts/feel/`. They are for The Divide and what comes after (`grey_town.gd`): earlier places are left as they play (the user,
  28 Dec 2026).
  In a cave the camera comes in at once: `cast_motion` ignores a wall it starts against, and easing left it outside for
  a moment. Check with `tools/camera_probe/probe.tscn`.
