# Rooms: a door Pip can go in by

A door fades out and up again in a 3D room, bigger than the house it is in, with one thing in it worth going in for
(THE-303). A building with nothing worth seeing stays shut: a door with no room isn't built, on the map or in the town.

Code: `scripts/rooms/room_host.gd` (the cut, and `ROOMS`, the list of doors that open), `scripts/rooms/room_3d.gd` (walls,
furniture, Pip, camera, prompts), and one script a room beside them. Words: `lines/rooms.txt`. Furniture:
`assets/rooms/furniture.glb`. Sounds: `tools/rooms/make_sounds.py` makes them all from noise and sines.

The room has its own world in a SubViewport and the town is switched off meanwhile, so a room costs what the room costs.

## Add a room
1. **Decide the one thing.** A scene, a toy or a memory, playable in under a minute. No thing, no room.
2. **The door.** A `"t": "door"` in the layout (`scene-builder-3d.md`); its `text` goes in `RoomHost.ROOMS` with the script.
3. **The script** extends `Room3D`. Set `size`, `ambient` and `ambient_strength` in `_init`; in `_furnish` call `shell(wall, wood,
   planks)`, then `furniture(piece, at, yaw)`, `model(path, tall, at)`, `creature(...)`, `window`, `picture`, `round_rug`, `lamp`. One lamp
   with a shadow, one or two without. Things to do go in `spots`.
4. **A toy** sets `captive` and gets its presses in `_press`; `hint` says which buttons do what, `shot` moves the camera in. Give
   the controls back with `captive = false`, `shot = {}` and `put(...)` somewhere he can stand; after lying or sitting, `stand()`.
5. **Farts.** `_farted` is called on every one. Something should notice.
6. **Look.** Add the room to `tools/rooms/room_probe.gd` and run it: `xvfb-run -a godot --path . --resolution 960x540
   res://tools/rooms/room_probe.tscn -- --only=<room> --shot=<dir>` (about 40 s a room in the cloud; run several at once). Without
   `--shot`, headless, it only checks. Then `only=rooms` in the tests.
7. A review item for each room.

Pieces in the furniture set: bedDouble, bookcaseOpen, bookcaseClosed, loungeSofa, loungeChair, desk, sideTable, chairCushion,
rugRectangle, lampRoundFloor, lampRoundTable, tableRound, pottedPlant, books, radio (`rugRound` came out as wood: use `round_rug`).

## More furniture: a whole tray for 10 credits
Meshy charges by the model, so lay many pieces out as one, retexture that once, and cut it up again. They also come out matching.
1. `python3 tools/rooms/furniture_tray.py lay <folder of Kenney glbs> tray.glb tray.json piece piece...` (Kenney Furniture Kit, CC0; 16 pieces
   is comfortable).
2. Meshy `texture_model` on `tray.glb` with a prompt such as "hand-painted anime film art, flat gouache colour,
   warm wood, red and cream cloth, no photo grain, no shine".
3. `python3 tools/rooms/furniture_tray.py split textured.glb tray.json assets/rooms/<name>.glb`.

## Gotchas
- 2026-12-23: a `KitCreature` with an `action` stands like a statue unless `walking` is true, whatever it is doing (`creature()` sets it).
- 2026-12-23: a DialogueBox is put on the current scene, which is the switched-off town: `say` sets it going again. Open one any other
  way and it freezes.
- 2026-12-23: a rubbish bin beside a door used to take the press. The nearer of the two has it now (`_story_npc_near`).
- 2026-12-23: in a scratch script, `Input.action_press` straight after a timer is missed: wait for `process_frame` first.
