# Recipe: how the land between the districts looks

Each district's surroundings take after it, and the most isolated land is plain (THE-486, 2 Jan 2027). Looks only: wonders and wrecks are `../plans/tidesend-wilds.md`. How the land is laid: `one-map.md`.

## Where things are
| Want to change | File |
|---|---|
| whose country a place is, and its ground colours | `scripts/towns/wild_country.gd` (`EARTH`, `NEAR`, `FAR`) |
| what grows in each, along its roads, over them, in clusters | `scripts/towns/wild_growth.gd` (`COUNTRY`, `AVENUE`, `OVER`, `CLUSTERS`; sizes and distances in `KINDS`) |
| how the ground is painted, far flowers, cloud shadows | `scripts/towns/wild_ground.gdshader` |
| what is in the air: petals, down, little lights at night, the clocks' seeds | `scripts/towns/wild_air.gd` (`AIRS`) and its shader |
| steam from the pipes, kites on the masts | `wilds.gd` (`_shows`), with the districts' own `Steam` and `Kites` |
| the grass | `scripts/towns/wild_grass.gd` |
| the models | `tools/plank_kit/wilds.py`, then `tools/plank_kit/build.py` (`plank-kit.md`) |

- A country fades from its district's edge (`NEAR`, 20 m) to nothing (`FAR`, 128 m). Past that it is meadow, and heather on high ground.
- A new kind: a row in `KINDS`, then name it in a country. One with a radius is solid to Pip. Solid things are on `TownWalker.EDGE`, so the camera isn't shoved by them, and they thin out in front of him.
- Everything is worked out on another thread (`work_out`), then stood a 60 m square at a time.

## Odd things off the road
`scripts/towns/wild_helping.gd` and `lines/helping/wild.txt` (THE-497): two kettles on two hills, a front door with no house, an echo, a row of stones to knock over, signs to follow, a slow race and toadstools that play notes.
The user wants "interesting but inconsequential things that make exploring kinda fun", so no story may read them, and they keep out of the way of the big ideas in `../plans/tidesend-wilds.md`.
- It is a `HelpingQuest` with a `HelpingFolk`, as in `in-trouble.md`, so talking, farting, scenes and keeping all work as in a district. What is kept is `town:wild:<key>`. Outside the Swamp Wood a fart is theirs; inside it is the wood's.
- **Another one:** find a place with `scratch/helping/wild_spots.tscn -- --at=name,x,y,reach,flat|top,clear,metres from a road` (world metres in, the wilds' own out), add it to `clear_of()` and `PLACES` (the "?" on the maps), build it in `set_up`, and give it a line in `things()` or somebody in `cast()`.
- Give it something to be seen by from far off: smoke, a bright colour, something tall. Everything else of it is hidden past `SEEN`.
- Check: `wilds.tscn -- --check=helping` (50 s). Pictures: `scratch/helping/people.tscn -- --who=kettles` (or `door`, `echo`, `stones`, `signs`, `race`, `ring`).
- **Gotcha** (2027-01-02): `ground.deck(way, p, 12.0)` doesn't say how near a road is. Measure to `WildGround.roads()`: the door first stood in the middle of the High Road.
- **Gotcha** (2027-01-02): a number kept in a `PackedFloat32Array` is a hair off the one you put in, so `>= 1.02` never came true. Leave a little room.

## Somebody on a road
`scripts/towns/road_people.gd` (`WHO`) and `lines/road_people.txt` (THE-493): a badger who guards the middle of the Quay road, a toad in a boat beside the Market road. The roads had 280 m with nobody.
- Another: a row in `WHO` (the road's name, how far along, metres out), its talks `wild_<id>_1` and on, and what it stands in. Nothing grows within 6 m of it.
- The Market road has the sea a few steps off on both sides nearly all the way, so a joke about there being no water is no good there.
- **Gotcha** (2027-01-02): a file called `<something>_folk.gd` in `scripts/towns/`, or `lines/<something>.txt` beside it, is taken for a new district by `tools/districts/district.py`.
- Check, and pictures: `scratch/newcomer/road_folk.tscn`.

## See it
`scratch/looks/stage.tscn -- --town=wilds --set=look --pics=<dir>` under `xvfb-run` (places in `scratch/looks/wilds.json`, in the wild's own metres: the world's plus 740, 760). Busiest of the ten: 1.23 million triangles.
Then `wilds.tscn -- --check=roads`, `=country`, and `tidesend.tscn -- --around=<district>`.

## Gotchas
- A trunk that the camera could bump into pulled it in 4 m as he crossed into Cypress Banks (2 Jan 2027). `--around` catches it.
- Some kits' "trees" are houses (Cypress's `parasol`, `longleaf`): look at the kit's sheet before planting one.
- The Swamp Wood is over 400 things to draw and used to be drawn from the Quay, 800 m off: `WOOD_SEEN` in `wilds.gd` hides it past 420 m (2 Jan 2027: 1,060 draw calls there, 450 after).
