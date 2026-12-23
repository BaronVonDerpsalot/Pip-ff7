# Recipe: small wildlife in the 3D places (THE-316)

Birds that go up when Pip runs at them, a flock across the sky, butterflies, dragonflies, fish and their rings by day;
fireflies from dusk. Scenery only: no words or gags (their wings, plops and croaks are `place-sounds.md`), nothing blocks the way and nothing is saved.

- Code: `scripts/wildlife/small_wildlife.gd` (what they do), `wildlife_meshes.gd` (their shapes, built from triangles, no
  files), and three shaders beside them. Counts and distances are the constants at the top.
- Where: the four marsh screens (`in_marsh`), the landing and the road to Wickwater (`in_valley`), and the town
  (`in_wickwater`). Each is one line in that place's `_ready`. A new place answers the questions under "What the place
  answers" (where Pip is, what is dry, where birds may land, where the water is).
- Everything lives within `REACH` of Pip and moves on with him.
- `TONES` says which lights have wildlife; one not listed (the murk) has none. `EVENING` are the firefly ones.
- In town it hides in rooms, minigames, staged scenes and the murk fight.
- Cost: one draw call a kind, so 1 to 6 more in all; no lights, no shadows. Off on Low (`quality-presets.md`).

## Checking a change
`tools/wildlife_probe/probe.tscn` (how to run it is at the top of `probe.gd`): each place in turn, with `out=<dir>` for
pictures, close-ups and draw calls with and without. For Forward+ in the cloud use `stage.tscn` beside it: a bare stage in 10
seconds, where a whole marsh screen took over 9 minutes and hadn't finished.

## Gotchas
- 2026-12-23: a MultiMesh with custom data but no `use_colors` draws a mesh's own vertex colours black in Compatibility.
- 2026-12-23: a street's paving is drawn a few centimetres over `_ground_y`, so small feet sink in it (`lift`).
