# The Strand's buildings: a front worth looking at

The plan for THE-449's "more varied buildings", written 2027-01-01 for a separate build thread (Sonnet 5.6, medium). It stands on its own.
**Don't start until the user has said yes to the rough picture**; his answer is a comment on THE-449. No Meshy, RunPod or LFS: it is all the plank kit, made by script.

## What is wrong now
Counted in the running game: 14 houses along 230 m, and 7 of them are sheds (four of the shack, three of the hut). All but the lookout are about one height, and the gaps between
are wider than the houses. Two causes:
1. **The kit's Strand set is The Divide's small houses repainted.** Only `lampshade` is its own shape.
2. **Any building with a name on the map becomes a hut** (`plank_houses.gd`, `_pick`). So the Duchess lives in a bait shed, on a plot drawn 20 x 13 m.

## What it becomes
The same single row (settled in `strand-story.md`: one row of houses, no second street), but a seaside front: tall, short, round and long by turns, with something to
recognise from the beach. Five new shapes, in the Strand's style (`plank-kit.md`, "A district's own style"):

| Shape | What it is | Size, wide x deep x tall | Triangles, rough / most |
|---|---|---|---|
| `villa` | The Duchess's: three floors dead in the middle, a balcony, a round tower each side with a lampshade for a hat | 12.4 x 6.5 x 10 m | 11,200 / 12,000 |
| `hat_shop` | Miss Tuffet's: a round shop wearing a straw boater, ribbon, feather and all | 4.6 x 5 x 5 m | 1,500 / 5,000 |
| `guesthouse` | Tall and thin, a bay window on every floor. Three of them: 3 floors with a gable, 3 with a round roof, 2 with a barn roof | 4.3 x 4.9 x 6 to 9 m | 7,200 / 8,000 |
| `net_loft` | One room wide and three high, a door on each floor and a hoist at the top. Fills the gaps | 2.6 x 3.2 x 8 m | 4,200 / 5,000 |
| `tearoom` | Long and low, nearly all window, one round roof, a veranda | 9.2 x 5.4 x 6 m | 8,300 / 9,000 |

Rough versions of all five are in `scratch/strand/shapes.py`. **Start from those functions**: the sizes and proportions are the ones in the picture. The picture itself is made by
`scratch/strand/buildings.gd` (command at its top; `--rough=<dir>` takes each view before and after).

## Steps
Pull first. The thread "Sell hats on the Strand" works on the same card, round Miss Tuffet (`strand_folk.gd`, `_hats`, and the pin `hats`): keep whatever it has merged.

**1. The models** (`tools/plank_kit/houses.py`, `build.py`)
- Move the five functions into `houses.py`, add them to `HOUSE_FNS`, and give `lampshade` the shared `drum` and `cone` **only if its model comes out the same**; otherwise leave it alone.
- Tidy what the rough ones skip:
  - Blender warns "Mesh fill is not valid" for the villa and the guesthouses. Find the doubled or empty faces (try the bay's roof and panels first) and get rid of the warning.
  - The hat's ribbon tails and feather are stuck on by eye; look at them from both sides.
  - The bay's panels are flat sheets with no dark box behind. Look from the side for gaps.
  - Look at every model from `--yaw=30`, `-35` and `160`.
- `STRAND_HOUSES` has one seed counter running through it, so **put new rows at the end**, or every old house is dealt different planks. It can't pass `floors` and `top` yet: let a row be
  a list of settings as well as a number (`"guesthouse": [dict(), dict(top="arch"), dict(top="barn", floors=2)]`). Keep the names `guesthouse`, `guesthouse_2`, `guesthouse_3`.
- `python3 tools/plank_kit/build.py strand`, import, `python3 tools/plank_kit/panes.py`, import again. Files of old houses should not change beyond noise: if one does, don't commit that one.
- The villa's double doors aren't recorded as a front door (`double_doors`). `_put` in `plank_houses.gd` works the grand house's out by hand: do the same for `villa`. Its porch is at
  `box[3]`, its doors at z = 2.05 in the model. Without this the Duchess stands at somebody else's door (`strand_folk.gd`, `_at_door`).
- The loft's upper doors count as fronts too. That is fine: `_at_door` and `door_near` both skip high ones.

**2. Saying which house stands where** (`plank_houses.gd`, `town_ground.gd`, `town_map_data.gd`)
- A `building` pin in a map may say `"model"`, `"skin"` and `"wear"`. Carry them from the pin to the plot in `town_ground.gd`, where `fixed` is set.
- `_house` uses the plot's model and skin if it has them, **before** `_pick` and `_colour` draw a random number, and `_age` uses its wear. A plot without them must behave exactly as now:
  The Divide's `placed` list has to be identical before and after. Print it both times and diff.
- If the map names a model the set hasn't got, fall back to `_pick`.
- A pin with an empty name is a plain house: `town_map_data.gd` must not list it as a place on the map.

**3. The map** (`tools/town_map/maps/strand.json`)
Change `house`, `hats` and `frogs`, and add the rest as `building` pins with an empty name, ids `b1` onwards. All `"fixed": true`, with `w` and `d` the model's own box so that it stands at size 1.
`a` is in degrees, and a house with `a` 0 looks at the sea. The dealt houses under a pin drop out by themselves.

| Pin | Model, skin | x, y | a |
|---|---|---|---|
| `house` | villa, rose, `wear` 0 (spotless) | 201, 89 | -8 |
| `hats` | hat_shop, sea | 122, 96.5 | 6 |
| `frogs` | guesthouse_3, sand | 61.5, 83 | 20 |
| b1 | guesthouse, blue | 133, 98 | 0 |
| b2 | net_loft, grey | 151.5, 99.5 | 0 |
| b3 | tearoom, sand | 160, 98.5 | 1 |
| b4, b5 | net_loft, sage and grey | 168.5, 99 and 172, 99 | -3 |
| b6 | guesthouse_2, sea | 178, 97.5 | -4 |
| b7 | guesthouse_3, blue | 183, 97 | -5 |
| b8 | guesthouse, sand | 213.5, 92 | -13 |
| b9 | net_loft, grey | 226.5, 88.5 | -17 |
| b10 | guesthouse_2, rose | 231, 87.5 | -19 |

- The dealt houses at the west end (x 50 to 113), the corner house (144), and the three at the east end stay as they are. That makes about 21 houses, and no shape stands beside its twin except the two lofts, on purpose.
- These places were set by eye for the picture, then tried through the bake (11 dealt houses become 8). b9 and b10 stand 2.5 m further west than in it, or they knock out the house beside them. Print what was placed: nothing may overlap, stand in a street, or close Doily Cut or Gate Cut (the map's `w3` and `w4`).
- Bake: `NODE_PATH=$(npm root -g) node tools/town_map/bake.js tools/town_map/maps/strand.json data/town_maps/strand.json`. Bake the untouched map first and diff it against the file in git, so that any
  difference that isn't yours shows. Then `python3 tools/town_map/lap.py data/town_maps/strand.json` must say PASS, and run `tools/town_map/world.py` (`one-map.md`).

**4. The people**
- The Duchess and Miss Tuffet stand by their doors by themselves. Look at each: nobody in a wall, under the balcony's posts or inside the hat's brim, which hangs 1.4 m out past the wall.
- Twill's stops, `LOOKING_ON` in `strand_quest.gd` and the benches are fixed places on the front: check none is now inside a house.
- Seven more doors can be knocked on. `lines/strand_doors.txt` has 13 first answers and the talk already goes round again, so **write no new lines**; say on the card how often one repeats.

## Check it
Run these side by side, and all again once after the last edit:
- `strand.tscn -- --check=low`, `mid`, `high`, `sea`, `land`, `quest` (`strand.md`, "Check it"), and The Divide's `--check=folk`.
- `scratch/strand/buildings.tscn` without `--rough`, all views, and `scratch/strand/scenes.tscn -- --only=views,talks` for the two at their doors. One set in Forward+ (`strand.md`, "Gotchas").
- Nearly every window gets a room behind it (`window-rooms.md`), and this adds about 150. Compare draw calls and triangles for the `mid` view before and after, and put both on the card.
  The busiest view has to stay near 2 million triangles.

## Done when
- From the beach, no two neighbours have the same outline, apart from the pair of lofts.
- The Duchess's house is the biggest thing on the front, and the hat shop can be told from the sand without reading a sign.
- The checks pass, The Divide's houses haven't moved, and a review item on spot 526 (`"stop": "strand"`) asks: "Walk the front from the pier to the cove. Which building would you get rid of?"
- `plank-kit.md` has the five shapes and the pin settings, `strand.md` the table of who lives where, and item 3 of THE-450 is struck off.
- A row in `docs/model-log.md`, naming it as the building half of Trial B.

## Left out on purpose
Going inside any of them, new lines, a second row, the Gala Pavilion, and anything in the cove or at the lookout (THE-450, item 4).
