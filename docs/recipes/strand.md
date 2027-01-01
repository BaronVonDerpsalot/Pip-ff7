# Recipe: Spawnbury's Strand, its dig, its tide and its barge

Tidesend's second dressed district, built 2027-01-01 as a first version for the user to judge. The story: `../plans/strand-story.md`. Every line is in
`lines/strand*.txt`, and **the user has approved none of them yet**. On its own: `scenes/grey/strand.tscn`. In the town: teleport to review spot 526.

## Where things are (`scripts/towns/`)
| What | File |
|---|---|
| The beach, the tide's clock, benches, getting aboard | `strand.gd` |
| Who stands where and says what; Bix and where he has moved to | `strand_folk.gd`, on top of `town_folk.gd` |
| The quest, what is kept, the barge floating | `strand_quest.gd` |
| Digging with his paws, for any beach | `beach_dig.gd` |
| Mrs Burridge's room | `beach_home.gd` |
| The barge's hull, deck and gangplank | `strand_barge.gd` |
| Meshy's models, with their sizes | `beach_things.gd` |

## Who lives on the front
Every house is pinned in `tools/town_map/maps/strand.json`: `house` (the Duchess, `villa`), `hats` (Miss Tuffet), `frogs` (a guesthouse), `b1` to `b10` (the new
fronts, no names) and `k1` to `k8` (the older houses, held as they were). `scratch/strand/placed.tscn -- --town=strand` prints what stands where, and any
house in a street, in another house or on a spot somebody stands.

## The dig
- `dig.bury(id, at, Hole.new(paws, crusts, tugs), thing, sink, peep)` puts something down there. `paws` is how many it takes. A `crust` is a depth where only a fart
  gets through, and a `tug` is a depth where it pulls back. The name's pieces take 24 to 32, the anchor 52.
- `dig.ended(id, how)` says how it finished. The quest listens to it.
- Half a hole is kept in the save.

## The tide
It turns by itself: 110 s low, a bell 9 s before it turns, 28 s high. It waits while anybody is talking. A bench skips the wait. If it reaches Pip, it walks him up the beach.

## Going back to Mrs Burridge (THE-449)
Each time the sea has been in and out since she last had something for him, she has one more thing ready: a footstool and 12 pebbles, a hook his height
and 20, then her front door key. `StrandQuest.HERS` holds the talks in order, `burridge_got` how many he has had, `sea_in` whether the sea has been; all kept in the
save. Arriving on the Strand again counts as a tide. A lamp stands lit by her hatch, and the tide's own message says so, while something is waiting. Between
gifts, and after the key, she has her usual talk. With the key the prompt says "go in" and nobody knocks.
- The room: `BeachHome.ready_for_him` (0 to 3) says what is in it. The key on his neck is made by script in `pip_wear.gd`, as the jar lamp is.
- Pictures of every line, and the lamp: `scratch/strand/burridge_glimpse.tscn -- <dir> [--only=d_key_7]`. The quest check covers the order and the pay.
- The dialogue box covers the lower third of the picture: aim a camera in her room below what it is to show.

## The Duchess is never in two places
From when he has met her here until she has said her last thing (`st_duchess_letters`), she and her maid are out of The Divide (`StrandQuest.has_duchess()`, read by
`the_divide.gd`, `_cousin_abroad`). Somebody else who travels can be done the same way. Both are only asked as he arrives, so she never vanishes in front of him.

## Check it
- `strand.tscn -- --check=tracks` is for the footprints (`tracks.md`).
- `strand.tscn -- --check=quest` has a test player do the whole quest, and steps aboard at every tide. `low`, `mid`, `high`, `sea` and `land` walk the beach. Run them side by side: all in one go takes over two minutes.
- `scratch/strand/memory.tscn` saves and loads it inside the whole town, and looks for the Duchess in The Divide.
- `scratch/strand/scenes.tscn -- --pics=<dir> --only=views` (or `talks`, `dig`, `found`, `bench`, `float`) takes pictures of it.
- Faces in the talk box: `tools/portraits/divide_folk.tscn -- pennick bix` (any names). It does both districts.

## Gotchas
- 2027-01-01: every plank-kit build warns "Mesh fill is not valid", old houses too, and the models look whole. Don't chase it for a new shape.
- 2027-01-01: `strand.tscn -- --check=quest` fails "high: and walks about on deck" on main before any house change (seen 21:00 UTC). Later that evening it passed twice, so it comes and goes.
- 2027-01-01: sand that looked golden in the cloud's usual pictures was brown mud in Forward+, which is what the PC draws. Take one set with Vulkan before calling a colour done
  (`apt-get update`, then `mesa-vulkan-drivers`, `VK_ICD_FILENAMES` on `lvp_icd.json`, `--rendering-method forward_plus`).
- 2027-01-01: a camera put seaward of a dig always sees the hole. From the land side the barge gets in the way.
- 2027-01-01: a made-up save for The Divide needs `dv_tad_flypast` in `heard`, or it is taken for an old one and the finished gate is undone.
- 2027-01-01: a plank house's porch box stops Pip short of its door, so "near the door" has to reach out to the porch's edge (`porch` in `plank_houses.gd`). The check had passed with one door in fourteen knockable.
- 2027-01-01: anything he can stand on outside the shore line gets him walked up the beach by a moving tide, which reads as a teleport (the barge's ramp and gangplank). `scratch/ny_review/strand.tscn` boards at three tides.
