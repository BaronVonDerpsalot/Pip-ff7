# Recipe: rooms behind the windows

Every glass window on Tidesend's plank houses shows a room with depth as Pip walks past: a flat pane, with no room behind it (THE-458,
2027-01-01). The user: "Windows will need different treatments or images per time of day." Tidesend only: Wickwater and Lantern Market keep theirs (`night-look.md`).

## How it works
- **The panes:** `scripts/towns/window_rooms.gd` lays one quad over each window's glass, all of a town's in one draw call. `plank_houses.gd` hangs them,
  with the places from each folder's `panes.json`, and boats' panes ride the tide.
- **The picture:** `window_rooms.gdshader` looks through the pane into a painted room, walking along the sight line until it meets the room's depth picture.
  On top go a card of things in mid-room, somebody, curtains, and the sky on the glass.
- **The hour:** each room is painted three times: day, dusk, lamp. `TownDusk.LOOKS`' `"hour"` says how much of each. At night about every window is lit.
- **Somebody:** one for 14 windows. They move only while no camera can see either window, and turn to look once Pip has been outside about a second.
- **Cheaper:** the Low tier drops the walk along the sight line (`steps` 0) and keeps the flat room. Off altogether: debug menu, effects, "rooms".

## Changing it
All in Blender and Godot, with no credits. `pip install bpy pillow numpy`.

| To | Do |
|---|---|
| change or add a room | a function in `tools/plank_kit/rooms.py`, then run it with the room's name. A new one also raises `ROOMS` in `window_rooms.gd` and the slices in the three `.import` files |
| try a room quickly | `--quick=1 --out=/tmp/x --sheet=/tmp/x.jpg` |
| change who stands there | `WHO` in `tools/window_people/people.gd`, then run its scene; `PEOPLE` in `window_rooms.gd` |
| move or add a window on a model | `python3 tools/plank_kit/panes.py` after the model is built. A new district's folder goes in its `FOLDERS` |
| look at it | `scratch/window_rooms/look.tscn` (a few houses; `--clip` walks past), `town.tscn` (The Divide, with the cost) |

`WIDE HIGH DEEP EYE SILL MID` in `rooms.py` and the constants at the top of the shader are the same numbers: change both.

## Gotchas
- 2027-01-01: Compatibility hands a shader colours as painted, Forward+ in linear light. Colours mixed by hand look milky on the PC unless they go through the shader's `seen()`.
- 2027-01-01: A lamp inside its own jar paints a black room: the glow mustn't stop light (`rooms.py`).
- 2027-01-01: The frames lean, so a pane is a skewed shape, not a turned rectangle. The pane follows the frame and the room stays level.
- 2027-01-01: The pictures are texture arrays. If one comes out as a single tall picture, its `.import` has lost `slices/vertical`.
- 2027-01-01: The Divide's `--check=mid` and `low` say "Pip runs them all without snagging" failed (-1 s) on main without the rooms too.
