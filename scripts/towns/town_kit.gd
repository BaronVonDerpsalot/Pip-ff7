class_name TownKit
extends RefCounted
## What one town brings to the shared builder (scripts/district_3d.gd) beyond its map: which houses it is built from, which
## stand in named places, and what its stall keepers and passers-by say. Wickwater's is scripts/towns/wickwater_kit.gd; a
## new town makes its own and sets `kit` in its scene's `_setup`. What a kit leaves empty, the town does without.
## How-to: docs/recipes/town-builder.md.

const TT := "res://assets/town3d/"

## The town's name in the story files: a `== trigger`, `carry` or `race` block in lines/story_3d.txt belongs to Wickwater
## unless it says `town: <id>`, so one town's spots on the ground don't go off in another.
var id := ""
## Villagers' one-line remarks, by id (the shape of data/lantern_market/barks.json). "" for none.
var barks_path := ""
## The houses round the squares. A district's look (scripts/district_look.gd, "houses") picks among them by number.
var houses: Array[String] = [TT + "house_a.glb", TT + "house_b.glb", TT + "shop.glb"]
## Square id -> [model, width in metres]: a named place with its own house in the first free slot of its ring.
var pinned := {}
## The same for one big building a square; it wins over `pinned`.
var landmarks := {}
## Small, middling and wide: what a board's plain "building" block turns into.
var building_houses: Array[String] = [TT + "house_a.glb", TT + "shop.glb", TT + "house_b.glb"]
var stall_barks: Array[String] = []   ## bark ids, stall keepers'
var street_crowd: Array[String] = []  ## bark ids, passers-by
var free_house_prefixes: Array[String] = []   ## squares `--freehouses` rebuilds from the free kit
var steam_prefix := ""      ## squares whose id starts with this have bath steam ("" for none)
var bunting_square := ""    ## the square that is bare until Pip brings its bunting back (HallBunting)


func stall_bark(i: int) -> String:
	return "" if stall_barks.is_empty() else stall_barks[i % stall_barks.size()]


func crowd_bark(i: int) -> String:
	return "" if street_crowd.is_empty() else street_crowd[i % street_crowd.size()]
