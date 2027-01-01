# Sand and mud that remember, and the sea that lights up

Pip's steps on a beach or a mudbank leave dents with depth, wading through mud leaves a trench, and at night his steps and the ripples in the shallows glow blue (THE-454).
It is in every Tidesend district: `tidesend_town.gd` makes one `TownTracks` while the map is built. The Strand has the sand and the shallows, The Divide the mud.

## How it works
- **A step is a mark**, a place, a time and a kind, in `scripts/towns/town_tracks.gd`. It is made when Pip's toe bone is at its lowest, so prints are where his feet really go, at any speed. Other people leave shoe prints near him.
- **The marks are drawn from above into small pictures**: a fine one 22 m wide round Pip, a coarse one of 88 m, and one of 44 m for the water (rings, and glow). They are drawn again only when there is a new mark, and about five times a second while marks wear. With no marks there are no pictures, and at most two towns hold any.
- **The ground's shader follows the slanted look into the dent** (`tracks.gdshaderinc`): the near wall hides the floor, the sun throws a shadow in it, and a dent near sea level holds water. No triangle is added.
- **The sea wipes them**: a print goes in 1.4 s once the water reaches it. Otherwise dry sand keeps one 7 minutes, damp sand about 3, mud about 1. The numbers are the constants at the top of `town_tracks.gd`.
- **Night** is the `stars` that `town_dusk.gd` sets, so whatever makes an evening makes the glow. No story makes night on the Strand yet.
- **On Low** dents are only shaded, with no depth. Steps by tier: `STEPS`.
- **Switches**: "Prints in sand and mud" and "Sea that lights up", with the other Tidesend effects in the debug menu.

## Check it
- `strand.tscn -- --check=tracks`: prints on sand, none on the pier, splashes in the shallows, and the tide wiping them.
- `scratch/tracks/views.tscn -- --pics=<dir> --only=dry,wet,wash,night` for pictures; `--town=the_divide --only=mud` for the trench; `--tier=0` to `3`; `--time` compares frames with it on and off.

## Gotchas
- **The low tide's edge used to be the edge of the drawn sand**, where the bed dropped away, so there was nowhere to paddle. The sand now goes on 6 m under the water (`APRON` in `town_ground.gd`).
- **Forward+ in the cloud crawls with the render loop off**: the uploads pile up undrawn. Turn off the viewport's 3D while he walks (`disable_3d`), and on for the picture.
- **Creating it belongs in `_build_map`**: the Strand road puts a town up in its own order, and a town set up in `_ready` alone has no tracks there.
- **The cloud can't time it.** On and off were the same there (860 against 867 ms a frame, no graphics card), which says nothing about a laptop.
