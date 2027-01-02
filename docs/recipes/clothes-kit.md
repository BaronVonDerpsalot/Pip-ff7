# Recipe: the clothes kit (outfits made by script)

Proper clothes for any kit creature on two legs, cut by script: no credits, no pod (THE-473, 2027-01-02). Code: `scripts/clothes_kit.gd`. The
Archduke, the Duchess and their servants wear it. Simple flat hats, the mimes and the neckerchief are still `KitOutfit`'s (`npc-look.md`).

## Dressing somebody
`"outfit": "archduke"` in their entry (`DivideFolk.DUKE`), or `KitOutfit.wear(body, "archduke")`.

**Another colour:** `"colours": "teal"` beside it, a name from `ClothesKit.PALETTES`, or your own: `{"main": Color("b04a3c")}`. Trim and metal
are worked out if you leave them out. `ClothesKit.recolour(piece, ...)` changes clothes already on. The mesh doesn't change, so it costs nothing.
No purple: that's the murk's. **The cousins' colours and hats stay the brightest and the silliest in town** (the user, 2027-01-01), so give
nobody else `gold` or `royal`, and nobody else the shine (`SILK`).

## Making an outfit
1. Write `_cut_<name>()` from the pieces there are (coat, cuffs, stiff collar, waistcoat, lace, breeches, tall hat, skirt, blouse, pallu, frill,
   lampshade), and add its name and palette to `WARDROBE`.
2. A new piece is one `sheet()`: a function from (u, v) to a place on the body, in shares of the creature's height. `reach(angle, height)` says how
   far out the body comes there. `hold` is a bone, `trunk` (goes with the nearest skin) or `hang` (the legs push it below the hips).
3. New printed cloth is a region in `tools/clothes_kit/cloth.py` and the same row in `REGIONS`. Run it, then import.
4. Look: `tools/clothes_kit/fit.tscn -- --out=/tmp/fit.png --turns=0,35,180 duke frog:spawnbury:1.1:1.2:duchess:teal`, and in a talking clip too
   (`--clip=argue --at=1.1`). It always cuts afresh. `bones.tscn -- <creature>` prints a body's joints and girth.
5. **Bake:** `godot --headless --path . tools/clothes_kit/fit.tscn -- --bake`, every time a piece changes. The game loads `assets/clothes/*.res`.
   It bakes for everybody in `PEOPLE` in `fit.gd`, so add a new wearer there; with no file it is cut on the spot, about a tenth of a second.
6. New clothes on a named person mean a new picture in the talk box: `tools/portraits/divide_folk.tscn -- archduke archduke_swirl`.

## Another body
Pieces are drawn on the old frog, and `theirs(height)` moves them to the same knees, hips, neck and crown on anybody else, so most bodies just work.
Hats go by the size of the head. Somebody modelled in clothes of their own (the `_bright` frogs and toads) also loses the triangles the new clothes
hide (`_still_shows`, kept with the cut mesh), or theirs would poke through. Somebody who gets the murk's swirls needs their eyes in
`KitCreature.KIT`: draw the head's texture seen from the front and read the middles off it.

## The look
- **One mesh and one cloth for a whole outfit**, so it draws like one more body however many buttons it has. 8,000 to 12,000 triangles: fine for named
  people, too many for a crowd.
- **Folds twice:** in the shape (pleats, tails) and painted in the cloth. With only one of the two it looks flat.
- **The shine** (`silk` in `pip_toon.gdshader`) is the nebula pools' glint, softer: a pale sheen that slides as you move, and a few slow sparks.
  Pale gold, green and blue only. Filmed close to with `scratch/clothes/flash.tscn` and counted with `tools/flash_check.py`, with `--plain` as the control.

## Gotchas
- **Compatibility does its sums on colours as shown, Forward+ on light.** Dividing a texture by a fixed number comes out different in each, and too
  bright in one. Divide by a colour the shader was given instead (`area_mode` 3).
- **Three lampshades on top of each other are a Christmas tree.** One enormous one and a little one knocked sideways read as a hat.
- **The shoulders' skin runs up into the jaw**, so a sleeve cut from skin gives it a beard: `_off_jaw`.
- **Collars go on `Spine`, not `neck`.** The neck leans in the talking clips and takes the collar off the coat with it.
