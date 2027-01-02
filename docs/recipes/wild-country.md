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

## See it
`scratch/looks/stage.tscn -- --town=wilds --set=look --pics=<dir>` under `xvfb-run` (places in `scratch/looks/wilds.json`, in the wild's own metres: the world's plus 740, 760). Busiest of the ten: 1.23 million triangles.
Then `wilds.tscn -- --check=roads`, `=country`, and `tidesend.tscn -- --around=<district>`.

## Gotchas
- A trunk that the camera could bump into pulled it in 4 m as he crossed into Cypress Banks (2 Jan 2027). `--around` catches it.
- Some kits' "trees" are houses (Cypress's `parasol`, `longleaf`): look at the kit's sheet before planting one.
- The Swamp Wood is over 400 things to draw and used to be drawn from the Quay, 800 m off: `WOOD_SEEN` in `wilds.gd` hides it past 420 m (2 Jan 2027: 1,060 draw calls there, 450 after).
