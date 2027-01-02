# Recipe: Bell Tower Quay, its climb, its bell, its tide and its stilt-lickers

Tidesend's third dressed district, built in one night (2027-01-02, THE-478) as the trial of building a whole district in one go. It is a first version for the
user to judge. The story: `../plans/quay-story.md`. Every line is in `lines/quay*.txt`, and **the user has read none of them yet**. On its own:
`scenes/grey/quay.tscn`. In the town: review spot 528.

## Where things are (`scripts/towns/`)
| What | File |
|---|---|
| The town itself: the tide, the leaning houses, what each button does, sitting on the ledge | `quay.gd` |
| Who stands where and says what, the frogs in bedsheets | `quay_folk.gd` |
| The quest, the lickers on the houses' legs, the boat graveyard, Mrs Keel's kettle, the pebbles to find | `quay_quest.gd` |
| The tower, the big bell, the rope ride down | `quay_bell.gd` |
| Climbing a wall, for any district | `quay_climb.gd`, `pip_climb_pose.gd` |
| The handbells on the wharf | `quay_bells.gd` |
| The gold ring of light, the bats at dusk, the glowing mud | `bell_light.gd`, `bat_ribbon.gd`, `mud_glow.gd` |
| The seven buildings, made by script | `tools/plank_kit/quay.py`, in `assets/houses/quay/` |
| Which house stands on which pin | `scratch/quay/rows.py` writes `tools/town_map/maps/quay.json`; then bake the map |

## The climb
A face is a flat piece of wall: `{mid, out, side, half, tall, name}` in `QuayClimb.faces`. Pip takes hold by walking at it, the stick moves him over it, Talk lets go, and a
fart is a boost that also sweeps off what is above him. `add_licker(model, face, along, up, pace)` puts something on it to avoid: a touch puts him back on the ledge below, never
further. To climb something new, append a face and give the top a floor (`quay_quest.gd`, `_build_mast`: a mast, in 30 lines). Mrs Keel's gloves (`gloves`) make him half as fast again.

## The tide
It goes by the bell, not a clock. The first ring sends it out for 150 s of mud; Mr Peel's little bell warns him 25 s before it is back, and ringing again sends it out again. It waits
while anybody talks. Once all four houses are free it stays as he rings it. Coming back to a save finds it out.

A line that says what the sea is doing may only play while it is: small talk goes through `QuayFolk.stale`, and a stranger's talk takes the tide in its name (`qy_passing_high_1`), or `before`/`after`
for the street's lean. Mr Plumb used to say the sea had gone out with it up to his knees.

## The lean
`quay.gd`, `_tip`: every street house in `TIPSY` is tipped 5 to 8 degrees when the town is built, and `straighten(secs)` stands them all up in a wave. Under about 4 degrees nobody can see it, because the kit
is crooked to begin with. Window panes are one mesh laid where the walls were, so call `_houses._hang_rooms()` after moving a house.

## Checking it
- `godot --headless --path . scenes/grey/quay.tscn -- --check=quest` (or `land`, `climb,tide`): the whole quest in about 20 s, or walking everywhere, or all four walls and the bell.
- Pictures: `scratch/quay/stage.tscn -- --pics=<dir> --only=folk,low,end,bell,sit,night,climb,ride`, with `xvfb-run` and `--fixed-fps 60`. Run several at once: most of each run is loading.

## Gotchas
- 2027-01-02: a new kit folder has no lit windows until it is added to `FOLDERS` in `tools/plank_kit/panes.py` and that is run, and nothing says so by day.
- 2027-01-02: one house per pin looked finished on the map and empty on the ground: 26 houses became 108 before it read as a street. Look down each street at Pip's height before calling a district dressed.
- 2027-01-02: a loading town waits for its folk to say `settled`. A half-written `QuayFolk` hung the whole game with no error.
- 2027-01-02: a picture or a check runs with `_auto` on, which stops the lickers and the tide. Turn it off for a moment to see them where they live.
- 2027-01-02: things on a wall need to be a good deal bigger than life: at 0.7 m the lickers passed for shutters.
- 2027-01-02: the tide walks anybody standing over water "ashore", and a thing he has climbed counts as water. Up the tower it fetched him down to the street. `quay.gd`'s `_ashore` lets him be when he is over 1.2 m up; any other tall thing in the sea needs the same. A picture found it, not a check.
- **Anywhere the sea can cut off needs a way home** (2027-01-02): the wrecked mast is climbed at low water, and the tide came in under him, so he could
  neither leave the crow's nest nor walk off the seabed. Now he jumps in and swims ashore (`quay.gd`, `_into_the_sea`). Check: `run_tests.py --probes quay-mast`.
