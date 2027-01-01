# Recipe: gear with numbers (THE-384)

Three kinds: something to bonk with (raises Bonk), clothes (raise Toughness) and odd things (keep statuses off). **Owning is
enough**: the best he has counts by itself, and he can be seen in any of his things, changed anywhere on the Gear page (the user,
2027-01-01). Everything of one kind from one stall gives the same, so a step up comes with a new district, and the price is for the look.
The first shops are two stalls in The Divide, beside the way to Spawnbury Bridge: Biff's Bonks and Tuck's Outfits. Plan: `../plans/side-quests.md`.

| What | Where |
|---|---|
| Every gear number | `data/battle/scaling.json`, `"gear"`: the game and the simulator both read it |
| Names, prices, what each shop stocks | `lines/menu.cfg`: `[item.<id>]`, `[shop.biff]`, `[shop.tuck]` |
| Which number counts, and what is in his hand | `scripts/gear.gd` (`Gear.best`, `Gear.held`) |
| What he is seen in | `scripts/pip_wear.gd`: flags `wears_head`, `wears_neck`, `wears_hand`; the hand shows only while `armed` (a fight, the Gear page) or tried on |
| The stalls and their keepers | `scripts/towns/gear_stall.gd`, spots in `DivideFolk.STALLS`; their words `lines/gear.txt` |
| Changing looks | the pause menu's Gear page, there once he owns any |
| Miss Tuffet's hats on the Strand (clothes, a step up from Tuck's) | the same stall and screen with no model of its own: `StrandFolk._hats`, `[shop.tuffet]`, words in `lines/strand.txt` (`tuffet_*`) |
| The models | `tools/plank_kit/posy.py`, `python3 tools/plank_kit/build.py posy` |

- With something in his hand, Bonk is called by the thing's verb (`swing` in `lines/menu.cfg`: Slash, Bong, Slap, Whack) and swings it. A second blow,
  "Big" plus the verb (`Combat.SWING`), catches the target in full and everybody else at 0.45, with 0.85 to hit where Bonk has 0.94.
  `tools/battle_sim.py` uses it whenever two or more foes are up; its numbers are still first guesses. Plain "Bonk", the headbutt, is for empty hands.
- The thing in his hand is put away before the victory dance (`_put_it_down`): the dance puts his hands to his head. Check: `scratch/gear/swing.tscn`.
- Toughness takes a share: a blow is `damage x 20 / (20 + toughness)`. Bonk is added as it is.
- The foes assume no gear, so never shopping is the fight as built. To retune, change `"gear"` and run both
  `python3 tools/battle_sim.py --only road_ --gear none` and `--gear all`, then the real fight:
  `scratch/battle/balance.tscn -- --groups=... --gear=wooden_sword,coal_scuttle,nose_peg`.
- On the Strand road at level 1 (2026-12-30, autopilot, 12 runs each) the best gear took the health lost from 27% to 14 to
  20% on the two middle fights and from 50% to 44% on the optional one. All were won either way.
- A new thing: its numbers (the same as the rest of its stall's), its item and `stock` line, a model, its place on a stall (`GearStall.KEEPERS`), a line `== <keeper>_<id>`.
- One thing isn't sold: the stop sign, from the crate in the hollow on the Strand road (`strand_road.gd`, `CHEST_GEAR`; `road-fights.md`).
- Check: `godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=shop`. Pictures: `scratch/gear/scenes.tscn`.

## Gotchas
- (2027-01-01) A keeper stands to the stall's side and the list covers the left of the screen: `GearStall.EYE` moves the camera so they stay in view.
- (2027-01-01) A town's map, quest slip and key prompts stand down while any shelf is up (`ShopView.GROUP`, `ShopView.TOWN_WORDS`).
- (2027-01-01) A big hat has to clear his head, which is 4.8 tall at the top, not just the brim at 4.2: the first chair sank into it. Look with `scratch/posy/look.tscn`.
- (2027-01-01) Check the hats: `xvfb-run -a godot --path . --fixed-fps 60 res://scratch/strand/hats.tscn -- <dir>`.
- (2026-12-30) Things held are modelled in the rest pose, arms out. The direction that comes out as up and forward in
  `pip_idle` is `LONG_WAY` in `posy.py`; `scratch/gear/pose.gd` works it out.
