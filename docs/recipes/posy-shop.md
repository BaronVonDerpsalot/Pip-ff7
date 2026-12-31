# Recipe: Posy's cart, shops, and what Pip wears (THE-382)

Posy Pockett (hedgehog) and her travelling shop. In The Divide it is sunk in mud beside Tad's garage and she shouts for help
from the roof (`in-trouble.md`). A fart beside it blows it out, she gives Pip one cheap thing, and from then on he can look along her shelf.
Why and what comes later: `docs/plans/side-quests.md`.

| What | Where |
|---|---|
| The cart in a town: mud, talks, the launch, the shelf's camera | `scripts/towns/posy_cart.gd` (`PosyCart`) |
| Her words, and what is said about each thing on the shelf | `lines/posy.txt` |
| What a shop sells and for how much, names, what things do | `lines/menu.cfg`: `[shop.<who>]`, and an item each |
| Buying, being paid | `scripts/shop.gd` (`Shop.buy`, `Shop.pay`) |
| The screen | `scripts/shop_view.gd` (`ShopView`): knows nothing about Posy |
| Clothes on Pip, in every scene and save | `scripts/pip_wear.gd` (`PipWear`): one for the head, one for the neck |
| The models | `tools/plank_kit/posy.py`, built free with `python3 tools/plank_kit/build.py posy` |

## Add something to sell
1. An item in `lines/menu.cfg` with `price`, and `use = "wear"`, `wear = "head"` or `"neck"` and `model` if he wears it. Add its id to the shop's `stock`.
2. A model in `posy.py`. Clothes are drawn in `pip_live.glb`'s own units, where he is 4.8 tall and a hat's brim sits at 4.2.
3. Its place on the shelf in `SHELF`, and what is said about it as `== posy_<id>` (one to three lines; the strip holds three).
   `== posy_sold_<id>` if she says something of its own when it goes.
4. The two commands below.

## What is kept
Only which talks have been heard (`posy_out`, `posy_picked`) in the town's save, and `wears_head` and `wears_neck` in `GameState`.
If he leaves without his free thing, she still owes it to him. What he tries on (`PipWear.trying`) is never saved.
Tamsin's hat shares his head: it hides while he wears something of Posy's.

## Who pays in The Divide
Enid 20, once, at the lookout, and Pip keeps the pebbles he digs up under the cave (`divide-cave.md`).
The Archduke 60 and the Duchess 61, once each, after the quest; Nettle 20 for his first full save at the washing and 5 after that
(`PAYS` and `paid()` in `divide_folk.gd`). All first guesses.

## Check it
- `godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=shop`: both orders, the free thing, too dear, trying on, saving, who pays.
- Pictures: `scratch/posy/scenes.tscn -- --out=<dir>` for the quest and shelf, with `--shop` for the shelf alone (`--fixed-fps 60`);
  `scratch/posy/look.tscn -- <dir>` for the clothes, front and side.

## Gotchas
- **A question on a talk of one line never showed** (2026-12-28): `ask()` adds the choices after the box is up. It now shows that line again. The probe
  passed all the same, because `quick` skips the box: anything about the box itself needs a check with `quick` off, or a picture.
- **A flat feather is invisible from the front** (2026-12-28): clothes are seen face on in the shop, so turn thin things that way.
