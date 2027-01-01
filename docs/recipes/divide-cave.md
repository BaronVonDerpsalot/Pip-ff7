# Recipe: The Short Way Through (THE-437)

The cave's mission in The Divide. Wilf, an old mole, stands in the middle of the cave with his ear to the rock. He and his wife Enid dug from both
ends to meet in the middle, and missed. Pip digs after her tapping three times (her flask, his sandwich, her). Then they wait at the lookout's bench,
where he tells them the view. The user picked the story on 2026-12-31. The wording is a draft for him to change.

| What | Where |
|---|---|
| Every word | `lines/cave.txt` (`cave_…`) |
| Wilf, Enid, the tapping, the talks, how far it has got | `scripts/towns/divide_cave.gd` (`DivideCave`, `folk.cave`) |
| The digging's rules and its three maps, drawn in letters | `scripts/towns/dig_rules.gd` (`DigRules.DIGS`), with a bot |
| What the digging looks and sounds like | `scripts/towns/dig_game.gd` (`DigGame`), earth in `dig_earth.gdshader` |
| The hard hats | `miner` and `miner_red` in `scripts/kit_outfit.gd` |
| The talk on the bench and its angles | `the_divide.gd`: `_sit`, `BENCH_SHOTS["cave_view"]` |
| The quest | `divide_dig` in `lines/quests.txt`; `town-land.md` for the cave itself |

- What is kept is only which talks have been heard: `cave_flask`, `cave_sandwich`, `cave_found`, `cave_view`. Set those to jump to any point.
- The digging: a rock drops once there is nothing under it and Pip isn't. A blob comes down the tunnels, or as a pair of eyes through the earth if there
  is no way round. A fart fills up to three cells of tunnel behind him and a blob that breathes it pops. Being caught sends him to where he came in, with his
  tunnels kept, so nobody can lose. Easy mode slows the blobs. "Skip this game" finds the thing too.
- The tapping moves on when he reaches it, until the last spot (`1`, `2`, `3` in the maps). Near by, rings show where it is; further off, an arc beside
  him points the way, so it can be played without sound.
- It is drawn in a small world of its own (a `SubViewport` with `own_world_3d`), and the town isn't drawn meanwhile (`disable_3d`).

## Check it
`godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=cave`: every dig by the bot, each rule, and the whole story.
The bot alone, in seconds: `godot --headless --path . -s scratch/cave/bot.gd`. Pictures: `scratch/cave/dig.tscn` (the digs) and `scratch/cave/scenes.tscn`
(the talks: `wilf meet view`).

## Gotchas
- (2026-12-31) `ground.stand(at, -INF)` gives the top of the cliff over the cave. Pass 0.0 as `from` for the cave's floor.
- (2026-12-31) A one-shot `CPUParticles3D` placed after `add_child` bursts at its parent's origin. Set its position first.
- (2026-12-31) People are only shown, and so only found by `folk.near`, within sight of the camera: a check that moves Pip calls `_follow(1.0, true)` first.
- (2026-12-31) A hand-written unshaded shader looks flatter on the PC (Forward+) than on cloud stills, because its colours are mixed in linear light there. `dig_earth.gdshader` mixes in sRGB and converts last (`OUTPUT_IS_SRGB`).
- 2027-01-01: the moles' idle clip looks all round, so two meant to be looking at each other need it held at a moment where the head faces front (`_gaze`).
