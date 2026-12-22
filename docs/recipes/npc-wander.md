# NPCs that wander in the 3D districts

Villagers and crowd creatures in Lantern Market and Wickwater stroll near their spot, pause, turn and idle. Code: `scripts/npc_wander.gd` (class `NpcWander`), wired in `scripts/district_3d.gd` (`npc_wander`, `_npc_free`).

## How it behaves
- Each wanderer is IDLE for 1.5 to 5.5 s, then walks to a spot inside a small radius of its home (crowd: 2.4 m, story people: 0.9 m), then idles again. Their walk clip plays only while they move.
- A step is taken only if `_npc_free` says the spot is open ground, clear of every blocker but their own (with 0.4 m to spare) and of Pip. Their own blocker moves with them, so Pip can't walk through them.
- Only NPCs within 26 m of Pip update. Anyone within 3.6 m of Pip (4.8 m for story people) stops and faces him, and while a conversation, cutscene or interior is open everyone within 10 m freezes and faces him.
- Story people also never pick a spot within 1.4 m of their talking spot (`stand`). Stallholders do not wander. `npc_position(id)` returns the live position.

- A villager bound to a routine (`npc_routines.gd`, `npc-routines.md`) is skipped: the npc dict gets `routine` and only the routine moves it. Everyone else strolls.

## Controls
- Debug menu row "NPCs wander" (`npc_wander.enabled`). Off is also the cheapest setting; the low-spec presets thread should hook this switch (not landed on main when this was written).
- A hand-file placement can set `"wander": <metres>` (0 stays put). Default: a creature with a `bark` or `story` wanders. Creatures without a "walk" clip slide with a small hop.

## Check
`godot --headless --path . scenes/lantern_market_3d.tscn -- --wander` (also `wickwater_3d.tscn`): two simulated minutes in every square, checks nobody leaves their radius or enters a blocker, story people keep their talking spot clear, a held conversation freezes everyone, and prints the tick cost. One tick cost 160 to 260 µs in headless software mode in the busiest square (about 1 to 2 % of a 60 fps frame).

## Gotchas
- (2026-12-19) A new `class_name` needs a second `--import` before headless runs see it, else the debug menu fails to compile and everything after it errors.
- (2026-12-22) Villagers' models hold only a walk. `scripts/shared_clips.gd` fits the kit's shared clips (idle, chat, talk, three dances) onto any biped with Meshy's bones, once per model; the rest (goose, ox, snail) stand with a softened walk. Ask for `SharedClips.stand`, `walk`, `freeze` or `dance`, never `anim.play()` or `pause()` on a villager: play carries on with whatever clip was last on.
- (2026-12-22) Never add a `_rng` call inside `_creature` or anything else that places things: it moves everyone placed after it. Use a hash of the position.
- (2026-12-22) New dances: Meshy's animation library, 3 credits each on an already rigged task, packed with `tools/meshy_clips.py`. Mixamo wasn't needed.
