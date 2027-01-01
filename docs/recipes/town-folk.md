# Recipe: people in a town from the map tool

What is behind each house is planned by district: `build-a-part.md`, step 5, "Every house matters, at three volumes".

The Divide is the first (THE-356): `scripts/towns/divide_folk.gd` is the cast, on top of `scripts/towns/town_folk.gd`, which any
later town can use. Wickwater's villagers are a different system (`npc-routines.md`).

## What is where
- `town_crowd.gd`: walking about, cheaply. `town_folk.gd`: named people with stops, talk, strangers with one line each, shut doors,
  signs to read, hellos and farts (`NpcReact`), the talk camera, race day.
- `divide_folk.gd`: who, where, which talk next (`next_for`), props, and four scenes (`arrive`, `bribe`, and a swirl for each cousin).
- `kit_outfit.gd`: clothes (`npc-look.md`, "Clothes made by script").
- Talk: `lines/divide.txt` (named), `lines/divide_street.txt` (what strangers call out, by bank and by whether the bridge is down), `lines/divide_passing.txt`
  (what one says when Pip stops them) and `lines/divide_doors.txt` (shut doors). The last two are `TownFolk.next_short`: the least heard first, and `_12b` is
  the same door or person the next time.
  Talks in `LATER` are played only by the quest (`divide-quest.md`).

## Jobs (THE-435)
`scripts/towns/town_work.gd` (`TownWork`) puts some of the strangers to work. In a district's cast, in place of `add(STRANGERS)`:
`add(STRANGERS - set_to_work(WORKERS))`, so nobody is added. It finds the work itself: front doors (sweep), lamp posts (polish), crates and barrels
(count, or carry one to another pile), net racks and crab pots (mend), flower boats (water) and the water's edge (fish). A district with none of
a thing just has none of that job. `THINGS` says which model wants what; `ORDER` who gets picked first. The tools and movements are `NpcJobs`'.
A worker tells Pip about the job first (`lines/town_work.txt`, `work_<job>_1`, in any district: `TownFolk._short_for`), and has a stranger's lines after that. A new job needs lines there. A hello, a fart or a talk puts the tool down until it's over.
Check: part of `--check=folk`. Pictures and cost: `scratch/town_work/look.tscn -- --out=<dir>`, with and without `--bare`.
The Divide, 14 at work (2026-12-31): about 8 more draw calls in a view beside a worker, the same triangles, at most 0.2 ms a frame more in a cloud
machine. Tools are only drawn within 34 m.

## A new town
1. Extend `TownFolk`. In it, call `person(id, who, stops)` for each named person. A stop is a place, a way to face, a clip and how long.
2. Override `next_for` (which talk, whatever order Pip meets people in), `side_of` for strangers' lines, `door_talk`, `street_talk`, `tags_at`.
3. Hang it on the town as `the_divide.gd` does (`_peopled`, `_offer`, `_use`, `_follow`, `race_day`).
4. New speakers need a babble voice (`tools/voice/pack_voices.py`, `assets/voice/presets.json`) and a portrait
   (`tools/portraits/divide_folk.tscn` renders them from the same bodies and clothes).
5. Give it a `check()` like the one here.

## Check it
`godot --headless --path . res://scenes/grey/the_divide.tscn -- --check=folk`: every named person can be reached at every stop, nobody
stands in a wall or falls off a walkway, 1,920 talks in a random order all find a line, every playable line is heard, every door
answers, race day clears the streets and puts them back. Pictures of any talk or scene: `scratch/divide_folk/scenes.tscn`.

## What it costs (2026-12-27)
55 people: 0.26 ms a frame on a cloud machine, and 70,000 to 180,000 more triangles and 40 to 100 more draw calls in the busiest views
(`scratch/divide_folk/cost.tscn`). The phone was smooth at 220 people (`plank-kit.md`, "What a phone takes").

## Gotchas
- **A walkway isn't on the map** (2026-12-27): two stops on the same upstairs walkway got a route along the street, and the walker fell.
  `_go_on` now goes straight along when both stops are up there.
- **People block the talk camera** (2026-12-27): `_sees` tries other angles, but a servant beside his master fills the picture. Stand them behind.
- **`--import` doesn't compile scripts** (2026-12-27): run the scene headless for 20 frames to see parse errors.
- **Doors come from the kit** (2026-12-27): `kit.json` says where each model's front doors are (`fronts`). A new model needs
  `python3 tools/plank_kit/build.py doors`, or nobody answers.
- **Tests don't run with `--script`** (2026-12-27): "Identifier not found: ScreenChanger" means that. Use `tools/run_tests.py`.
- **A town's people have no model file** (2026-12-31): `NpcJobs` measures arms once per model, and every `KitCreature` has an empty
  `scene_file_path`, so they would all have had the first one's arms. It keys those by creature and size.
