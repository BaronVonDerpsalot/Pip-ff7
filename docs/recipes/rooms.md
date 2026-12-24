# Rooms: a door Pip can go in by

A door fades out and up again in a 3D room, bigger than the house it is in, with one thing in it worth going in for
(THE-303). A building with nothing worth seeing stays shut: a door with no room isn't built, on the map or in the town.

Code: `scripts/rooms/room_host.gd` (the cut, and `ROOMS`, the list of doors that open), `scripts/rooms/room_3d.gd` (walls,
furniture, Pip, camera, prompts), and one script a room beside them. Words: `lines/rooms.txt`. Furniture:
`assets/rooms/furniture.glb`. Sounds: `tools/rooms/make_sounds.py` makes them all from noise and sines.

The room has its own world in a SubViewport and the town is switched off meanwhile, so a room costs what the room costs.

## The building outside a door (2026-12-24)
Each door has its own themed building (`scripts/door_buildings.gd`, `assets/houses/doors/`), with a violet door on a hinge
that swings open as Pip goes in. A door with no entry keeps the plain violet frame, and the ring of houses skips a slot
where a building stands. To add one: a flat concept on white with an open, leafless doorway, Meshy `meshy-t2.5` + `meshy-n1`
(15 credits), `tools/the177/shrink_glb.py in out 1024 85`, then read the doorway off `scratch/doors/front.gd` (a gridded front
view) into the table. Set `solid` when the model's doorway is boarded or painted over. Look at it with
`res://scratch/doors/look.tscn -- --only=<door>` (about 80 s in the cloud with `--rendering-method gl_compatibility`).

## Lost things: something to find in every room (THE-313)
Each room hides one lost thing, and the Storeroom at Market Square (Lost Property) has a peg for each. The newt hints at where an
empty peg's thing is, pays five pebbles for each, and with every peg full the last box opens. The list is `THINGS` in
`scripts/rooms/lost_things.gd`; flags are `lost_<id>` (found) and `lost_<id>_home` (handed in). A thing that belongs to somebody can
turn up on them once it's home: the moth wears her glasses.
A new room adds its entry and shape there, calls `hide_lost(at)` in `_furnish`, and writes `lost_<id>`, `store_in_<id>` and
`store_hint_<id>`. The board makes room for it. Put it half out of sight, but where he can walk to within `reach`.

## Add a room
1. **Decide the one thing.** A scene, a toy or a memory, playable in under a minute. No thing, no room.
2. **The door.** A `"t": "door"` in the layout (`scene-builder-3d.md`); its `text` goes in `RoomHost.ROOMS` with the script.
3. **The script** extends `Room3D`. Set `size`, `ambient` and `ambient_strength` in `_init`; in `_furnish` call `shell(wall, wood,
   planks)`, then `furniture(piece, at, yaw)`, `model(path, tall, at)`, `creature(...)`, `window`, `picture`, `round_rug`, `lamp`. One lamp
   with a shadow, one or two without. Things to do go in `spots`. A book to read is one line: `book(at, yaw, prompt, conversation)`.
4. **A toy** sets `captive` and gets its presses in `_press`; `hint` says which buttons do what, `shot` moves the camera in. Give
   the controls back with `captive = false`, `shot = {}` and `put(...)` somewhere he can stand; after lying or sitting, `stand()`.
   Set `arrival` (a conversation) and `arrival_shot` in `_init`: it plays once, as he comes in. It says who lives here, what has gone
   wrong, what he can do about it, and which buttons if the prompt won't. A game with a knack to it lets the first go wait for him
   (`_practise` in `counting_house.gd`). Then a chat outside the door in `lines/road_chat.txt`, off once `room_met_<conversation>` is set.
5. **Farts.** `_farted` is called on every one. Something should notice.
6. **Look.** Add the room to `tools/rooms/room_probe.gd` and run it: `xvfb-run -a godot --path . --resolution 960x540
   res://tools/rooms/room_probe.tscn -- --only=<room> --shot=<dir>` (about 40 s a room in the cloud; run several at once). Without
   `--shot`, headless, it only checks. Then `only=rooms` in the tests.
7. A review item for each room, and its lost thing (above).
8. Somebody new who talks needs a face (`CAST` in `tools/portraits/faces.gd`) and a voice (`ALIASES` in `tools/voice/pack_voices.py` and
   `aliases` in `assets/voice/presets.json`).

Pieces in the furniture set: bedDouble, bookcaseOpen, bookcaseClosed, loungeSofa, loungeChair, desk, sideTable, chairCushion,
rugRectangle, lampRoundFloor, lampRoundTable, tableRound, pottedPlant, books, radio (`rugRound` came out as wood: use `round_rug`).

## More furniture: a whole tray for 10 credits
Meshy charges by the model, so lay many pieces out as one, retexture that once, and cut it up again. They also come out matching.
1. `python3 tools/rooms/furniture_tray.py lay <folder of Kenney glbs> tray.glb tray.json piece piece...` (Kenney Furniture Kit, CC0; 16 pieces
   is comfortable).
2. Meshy `texture_model` on `tray.glb` with a prompt such as "hand-painted anime film art, flat gouache colour,
   warm wood, red and cream cloth, no photo grain, no shine".
3. `python3 tools/rooms/furniture_tray.py split textured.glb tray.json assets/rooms/<name>.glb`.

## Modelled props (2026-12-24)
The bigger things are Meshy models in `assets/rooms/`, loaded with `model()` or `KitForms.model`. To add one:
`text_to_3d_preview` (`meshy-t2.5`, 3000 to 10000 faces), `text_to_3d_refine` with `meshy-7` (15 credits together),
then `python3 -I tools/normalise_prop.py in.glb assets/rooms <name> 1.0 1024`, which leaves its longest side 1 m.

## Gotchas
- 2026-12-24: `scratch/doors/walk_in.tscn -- --only=<door>` walks to a door, checks nothing stands in the building or takes the
  press, goes in, farts, pauses and comes out. Run it after moving a door, a bin, a lamp or a barrel.
- 2026-12-24: ring lamps, barrels and bins were laid before the door buildings had walls, and some ended up inside them.
  `_in_door_house` skips the scattered ones; a placed one has to be moved by hand.
- 2026-12-24: `data/districts/wickwater.json` is generated from the hand files in `tools/district3d/`. A door sign or bin changed only in
  the JSON is lost the next time it is generated.
- 2026-12-24: the pause menu and saving work in a room while `at_ease()` is true; the save is on the doorstep. A room that runs
  something without setting `busy` can be paused and saved in the middle of it.
- 2026-12-24: the ink line on a smooth model can poke through as black splotches. Pass `KitForms.model` a thinner line
  (0.006 on the boiler).
- 2026-12-24: the sweet shop and Counting House probes are timed, and can fail when several rooms run at once. Run a
  failure again on its own before believing it.
- 2026-12-24: the user liked the toys and couldn't tell what the newt, the squirrel or the goat wanted. Jokes that lean on something not yet
  said ("every peg wants filling", a squirrel with no nines) read as nonsense: say the trouble plainly first, then be funny about it.
- 2026-12-23: `KitForms.baked(root)` frees `root` itself. Freeing it again crashes Godot outright, with no script error.
- 2026-12-23: two flat faces in one plane (a ceiling flush with a wall) show as a flickering streak of colour. Set one back by 10 cm.
- 2026-12-23: a room can move bodily (the beached cabin tips its own `rotation.z`): set `camera.top_level = true` or the eye goes with it.
- 2026-12-23: a wide "somebody is behind this door" shot needs Pip a metre to the side, or his ears are all anyone sees.
- 2026-12-23: after bringing main in, import again before a probe: new `class_name`s aren't known until then, and the errors look like yours.
- 2026-12-23: without a Vulkan driver the probe falls back to OpenGL and the pictures come out too bright and washed out. In the cloud,
  `apt-get install mesa-vulkan-drivers` first, then they match the game.
- 2026-12-23: a new variable in `room_3d.gd` with a name a room already uses stops that room loading: run all the rooms after a change there.
- 2026-12-23: a `KitCreature` with an `action` stands like a statue unless `walking` is true, whatever it is doing (`creature()` sets it).
- 2026-12-23: a DialogueBox is put on the current scene, which is the switched-off town: `say` sets it going again. Open one any other
  way and it freezes.
- 2026-12-23: a rubbish bin beside a door used to take the press. The nearer of the two has it now (`_story_npc_near`).
- 2026-12-23: in a scratch script, `Input.action_press` straight after a timer is missed: wait for `process_frame` first.
- 2026-12-24: a game of timing can't be probed at the cloud's few frames a second. Stop the room (`set_process(false)`) and step its
  own function at 1/60 by hand, as the bouncy bed's probe does. Take the pictures of it moving with the room running.
