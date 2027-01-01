# Recipe: the plank kit (houses, boats and props made by script)

Tidesend's plank houses, boats and dock props, written as Blender scripts instead of bought from Meshy (THE-350, from
2026-12-27). No credits and no pod; a house takes seconds. The user's verdicts on the look are on THE-350.

## Making some
`pip install bpy pillow` (Python 3.13; works in the cloud), then:
- `python3 tools/plank_kit/build.py all --out=/tmp/k` (every model), or `street` for what the test street shows
- `python3 tools/plank_kit/build.py shop --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --on=land --name=shop_teal`

Houses: `shack two_storey corner shop row lookout grand privy hut boathouse winch_house houseboat`.
Big shared blocks: `tenement` (three floors of five doors, a spiral stair at the end; the one in the town has five floors), `longhouse` (eight doors under a barn roof, the
spiral out in front), `warren` (four floors, the stair winding round the outside).
Props: `skiff ferry barrel crate lamp_post signpost crab_pot jetty`.
Round the houses (`waterside.py`): `cypress moss_oak bell_tower gate_leaf gate_post gate_wheel weir stake rail_post jar_lamp net_rack wash_mast bench flower_boat`.

| Setting | Does |
|---|---|
| `--crook` | how crooked, in one number: 0 nearly straight, 1 as designed, 2 about to fall over |
| `--seed` | deals other planks, sheets and patches |
| `--skin` | a house's colours: `grey teal mustard coral brown cream red` (`parts.SKINS`) |
| `--on` | `water` (stilts) or `land` (short stumps, with grass round them). Stilts only in the water (DECISIONS, 2026-12-16) |

Files: `atlas.py` paints the one picture everything shares; `kit.py` has the plank, sheet, tube, flat shape and leaves; `parts.py`
the house parts; `houses.py` one function a house; `models.py` the boats and props.

**A new house** is a function in `houses.py`: `stilts` and `deck`, then one `wing()` for each box, with a roof line (`gable`, `flat`
for a floor with another on top, `barn`, `arch`, or your own points; a lean-to is two points) and a `fill` that hangs the doors
and windows on it, then `lean()` over the lot. Add its name to `HOUSE_FNS`.

## The painted look
The user, on the first version: "not particularly Ghibli...y". What brought it nearer the painted concepts:
- **Calm surfaces.** One wall colour and one roof a house, with a stray board in sixteen. The patchwork was the loudest thing wrong.
- **Little grain.** The game's fill shows the picture with no smoothing, so fine lines turn to scratches. Broad washes and few nicks.
- **Warm brown lines**, never black, and painted light: damp green at the foot of each wall board, purple shade under the eaves (`_up` rows).
- **Something growing:** flower boxes, a vine, moss on the tin, grass at the feet.

## A district's own style
Every district uses these houses in a style of its own (the user, 2027-01-01, DECISIONS). The Strand is the first: `build.py strand` writes `assets/houses/strand/`,
and a town asks for it with `PlankHouses.new(ground, "res://assets/houses/strand/", ...)`. The next district adds four things, none of them paid for:
1. **Its paint:** a row in `atlas.PALETTES`. It recolours the same strips, so the shader, the wear and every model fit as they are.
2. **Its skins:** a table like `parts.STRAND`. One must be called `grey`, which the boardwalks and the ferry wear.
3. **How it builds:** `k.style`, asked where a part is drawn. The Strand has striped fronts with plain sides, a cut fringe round every roof, cloth awnings,
   no hanging moss, and stands at `crook` 0.55 against 1.
4. **One shape nobody else has:** the Strand's is `lampshade`, a round house.

Boats, props and stilt houses come from the plain kit in the style's paint. See them side by side with `scratch/strand/style.tscn`.

## The Strand's front (THE-449, 2027-01-01)
`villa` (the Duchess's), `hat_shop`, `guesthouse` (three: gable, round and barn roof), `net_loft` and `tearoom`. They are `asked` in the style's kit.json
(`STRAND_ASKED` in `build.py`): a plot never gets one by chance, only a map pin that names it. In `build.py` a row of `STRAND_HOUSES` is a number of deals, or a
list of settings, one a model. The seeds run on down the table, so put new rows at the end.

## Looking at them
- One by one: `tools/art3d/side_by_side.tscn` (`new-models.md`). Look from `--yaw=30`, `-35` and `160`: backs show what fronts hide.
- Together: `tools/plank_kit/street.tscn` (command in the script), `--view=street` or `boats`.

## In a town
`scripts/towns/plank_houses.gd` stands them in any town drawn on the map tool (`town-map.md`); The Divide is the first. Nobody
places a house by hand: redraw the map, bake it, and it fills itself.
- **The files:** `python3 tools/plank_kit/build.py game` writes `assets/houses/tidesend/` (the models, the one picture, and `kit.json`, whose `rows` say where each strip of the picture lies).
  Then import, `python3 tools/art/model_textures.py`, import again. If a window moved, `python3 tools/plank_kit/panes.py` as well (`window-rooms.md`), or its room hangs beside the frame.
- **Front doors:** `kit.json`'s `fronts` says where each model's doors are, so Pip can knock (`town-folk.md`). `game` writes them; `build.py doors` writes only those.
- **Colours are chosen in the game.** A face names a slot (wall, trim, roof), and `plank_houses.gdshader` looks up which strip of the
  picture that is for the skin. A new skin in `parts.SKINS` costs no new model.
- **A plot gets** the model that fills it best at 0.93 to 1.3 of its size, not one a neighbour has, with its front to the nearest street and
  its floor level with the ground at the door. `FEW` caps the showy ones. The plot is then cut down to what stands there, and
  that plain box is what Pip bumps into. Never give the models themselves collision.
- **A pin can say which house stands there** (`"model"`, `"skin"`, `"wear"` on a `building` pin in the map). With no model it is dealt as usual. An empty
  `name` makes it a plain house: no sign and no place on the map. To keep a dealt house exactly as it is when pins near it change the deal, pin it with its own
  `x y w d a` from the baked `houses` (no `fixed`, so it still faces the street).
- **Blocks** (`GAME_BLOCKS`) go in before the houses, up to `BLOCKS` a town and `APART` metres from each other, wherever 11 to 15 m of flat
  street front is free. The plots one covers become part of it. He can climb them all. `homes` ({model: Rect2 of the map}) keeps one to its own part of town, for a block the story gives an address.
- **Climbable** is `k.climb = True` in a house's function. Decks, walls, rails, stairs and spirals then make plain unseen faces as well
  (`floors` and `rails` in the .glb), which bend with the house. Draw a `skirt` round the ground deck so he can step up, and lay a
  `k.walk(...)` trail over every floor: `--check=rest` sends Pip along it, up and down.
- **Stairs need room:** he is 0.66 m wide. A flight takes 1.15 m, a spiral 1.2 m from mast to rail, a walkway 1.35 m, and 2.1 m a floor.
- **Join every rail.** Where a spiral meets a walkway use `landing()`: the user slipped through the corner at the top and fell to the street.
  `--check=rest` now also pushes him off every place on a block, sixteen ways, and names each spot he drops from.
- **`rails` sit on their own layer** (`TownWalker.RAILS`): solid to him, seen through by the camera.
- **Boats** moor themselves 3.6 to 7 m off the bank, clear of the paths, and ride the tide. Lamps stand round the squares.
- **Three meshes a model:** `fill` and `ink` within 45 m, and `far`, only each board's big outer face, beyond that and for every shadow.
  With the ground left out of the shadows, that took the harbour views from 1.1 to 1.6 million triangles a frame to about 0.3 million.
- **The tenement comes in any size:** `build.py tenement --floors=5 --doors=10`. `build.py tenements` writes the eight sizes of the tenement test
  (F1, Fights and minigames), in a folder of their own so no town picks them. It fills a field row by row, shows frame rate, triangles, draw
  calls and video memory, and "Find the limit" adds rows until the picture gets slow. `-- --check` climbs every size.
- **The busy town test** (F1, Fights and minigames, "The Divide, busy"): the real map with eight shared blocks, 180 villagers and grass, to
  measure a town people live in. `TownCrowd` (bodies only, stepped less often far off), `TownGrass` (Wickwater's tufts, grown a cell at a time round
  Pip) and `StressPanel` (the numbers and "Find the limit") can be used in any town built on `grey_town.gd`. A villager is 6,000 to 12,600 triangles
  before the ink, near a whole house, so people cost more than buildings.
- **What a phone takes** (the user's Poco M8, 2026-12-27, Compatibility, a full field of 125 blocks seen over the roofs): 1.39 million triangles
  a frame at a locked 60, and 5.8 million (`far` switched off) at a steady 40. Video memory 109 MB with all eight sizes loaded. That was with
  nobody about.
- **And with people** (same phone and day, the busy town seen across the Landing, normal grass; the count is the whole town's, more than are in view):

  | Villagers | Triangles | Frames a second |
  |---|---|---|
  | 220 | 2.04 million | 56 |
  | 400 | 4.84 million | 31 |
  | 540 | 6.48 million (1,084 draw calls, 240 MB) | 25 |

  So keep the busiest view of a town near 2 million triangles. The 180 villagers between the first two rows cost about 14 ms, some 0.08 ms each, and
  triangle for triangle people cost more than houses. These villagers have no routines, quests or talk, which come on top.
- **The light has to add up to one** (sun 0.62, ambient 0.44, linear). At 0.9 with the filmic curve the paint washed out to white.

## Tad's plane and home (THE-362)
`tools/plank_kit/tad.py`, made by `build.py tad` into `assets/houses/tad/`: the biplane, her propeller, and the inside of the upturned boat with
its doors, furniture, chair, lamp, Pip's bed (blanket and dust sheet apart) and Firefly's shelf. They wear the town's picture, so there is nothing else to import.
- **`TadPlane`** (`scripts/kart/tad_plane.gd`) flies towards +z. `revs` turns the propeller (`IDLE`, `FULL`), `roll` and `pitch` lean her, `tip_wings()` is
  the flypast's hello, and `parked` sits her on her tail. Hang whoever is flying on `body`: Pip at `FRONT`, Tad at `BACK`.
- **`TadHome`** (`tad_home.gd`) is a small world with its own light, for a SubViewport. `make_bed()` is how far "the shelf" has got, `night()` shuts the
  doors and lights his lamp, `lamp = TadHome.LOW` turns it down. `SPOTS` and `WALKS` are where people can stand and walk: `only=tad_home` fails if
  furniture gets in the way of Tad, 1 m wide and 2 m tall with his comb. The kart garage shows it by day, and goes by the flags `tad_measured` and `tad_bed`, which `scripts/towns/tad_day.gd` sets (`divide-quest.md`).
- **`Tad`** (`scripts/tad.gd`) is the man himself, a `KitCreature`. `wink()` shuts one eye for a moment, `after_clog` gives him the scar, the cracked lens
  and the sling, and `glance` turns his head. To seat him, add him to the chair at `TadHome.chair_seat()` with `sit(Tad.Seat.CHAIR)`, or to `body` at
  `TadPlane.BACK` with `sit(Tad.Seat.PLANE)`. Pictures: `scratch/tad_look/home.gd`; his faces are painted by `faces.py` there.
- `KartHut.light_window(true)` lights his window from outside, for the last shot of the first night.
- Pictures: `res://scratch/kart/tad.tscn -- <dir> [names]`, and `flypast.tscn -- <dir>` for the flypast over The Divide, as frames.
- `tad.py` is written in the game's axes (`G(x, up, towards you)`), so a place in it is the same place in the scripts.

## Gotchas
- **A room is seen from inside** (2026-12-28): draw only the side of each board that faces in, and leave it out of the ink (`k.bare`), or its line shows
  from behind. Then the camera can also look in from outside, through the hull.
- **Compatibility lays a sun with shadows on more strongly than Forward+** (2026-12-28): the same 0.6 washed cream to white and turned brick red orange.
  `TadHome.night()` gives it 0.36 there.
- **Budgets:** houses are 2,200 to 7,800 triangles and the grand house 9,100, against 8,000 for a house and 12,000 for a landmark.
  The big blocks are 11,000 to 15,700, over the landmark budget: four stand in a town, and `far` is a third of that. `k.thrift` takes the bend
  out of short boards, which cut them by a sixth.
- **Bend last.** Build straight, then `lean()`, so doors and windows stay on their walls. The dark box behind the planks is cut into
  rows for this: as one flat piece it poked out through the boards of a tall leaning wall.
- **A tall one leans out over its neighbour** (seven floors: a metre). Space them by the roofs, not only by the foot.
- **Pip stuck on a flat landing** (2026-12-27): his floor ray hit a steep sliver between two boards, 2 cm up. `TownWalker` now minds a steep bit
  only if he would really rise on it.
- Not tried: soft shapes, creatures, anything with a face.
- 2027-01-01: Tad's hands curled on the plane's stick looked like a rude sign from outside, so the plane seat shrinks them away. Look at a posed hand from the player's distance.
