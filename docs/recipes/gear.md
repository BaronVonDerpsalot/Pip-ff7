# Recipe: gear with numbers (THE-384)

Three slots: something to bonk with (raises Bonk), clothes (raise Toughness) and one odd thing (keeps a status off). The first
shops are two stalls in The Divide, beside the way to Spawnbury Bridge: Biff's Bonks and Tuck's Outfits. Plan: `../plans/side-quests.md`.

| What | Where |
|---|---|
| Every gear number | `data/battle/scaling.json`, `"gear"`: the game and the simulator both read it |
| Names, prices, what each shop stocks | `lines/menu.cfg`: `[item.<id>]`, `[shop.biff]`, `[shop.tuck]` |
| What Pip is using, what the numbers do to a fight | `scripts/gear.gd` (`Gear`), flags `gear_bonk`, `gear_clothes`, `gear_odd` |
| What he is seen in, and the thing in his hand | `scripts/pip_wear.gd`: `wears_head`, `wears_neck`; the hand only while `armed` (a fight) or tried on |
| The stalls and their keepers | `scripts/towns/gear_stall.gd`, spots in `DivideFolk.STALLS`; their words `lines/gear.txt` |
| Changing gear, and using one hat while showing another | the pause menu's Gear page, there once he owns any |
| The models | `tools/plank_kit/posy.py`, `python3 tools/plank_kit/build.py posy` |

- With something in his hand there is a second blow, Swing (`Combat.SWING`): the target in full and everybody else at 0.45, but 0.85 to hit where Bonk has 0.94. Its word in the menu
  is the item's `swing` in `lines/menu.cfg` (Slash, Bong, Slap). It isn't in the simulator yet.
- The thing in his hand is put away before the victory dance (`_put_it_down`): the dance puts his hands to his head. Check: `scratch/gear/swing.tscn`.
- Toughness takes a share: a blow is `damage x 20 / (20 + toughness)`. Bonk is added as it is.
- The foes assume no gear, so never shopping is the fight as built. To retune, change `"gear"` and run both
  `python3 tools/battle_sim.py --only road_ --gear none` and `--gear all`, then the real fight:
  `scratch/battle/balance.tscn -- --groups=... --gear=wooden_sword,coal_scuttle,nose_peg`.
- On the Strand road at level 1 (2026-12-30, autopilot, 12 runs each) the best gear took the health lost from 27% to 14 to
  20% on the two middle fights and from 50% to 44% on the optional one. All were won either way.
- A new thing: its numbers, its item and `stock` line, a model, its place on a stall (`GearStall.KEEPERS`), a line `== <keeper>_<id>`.
- One thing isn't sold: the stop sign, from the crate in the hollow on the Strand road (`strand_road.gd`, `CHEST_GEAR`; `road-fights.md`).
- Check: `godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=shop`. Pictures: `scratch/gear/scenes.tscn`.

## Gotchas
- (2026-12-30) Things held are modelled in the rest pose, arms out. The direction that comes out as up and forward in
  `pip_idle` is `LONG_WAY` in `posy.py`; `scratch/gear/pose.gd` works it out.
