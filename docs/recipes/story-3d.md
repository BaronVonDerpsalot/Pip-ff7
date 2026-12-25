# Story in a 3D square (THE-197)

How a conversation, a cutscene and a quest step play in the 3D Lantern Market district, from the same text files the painted screens use. Code: `scripts/story3d.gd` (class `Story3D`). Data: `lines/story_3d.txt`. Quests: `quests.md`. Cutscene steps: `cutscenes.md`.

## What is wired (the worked example, Market Square)
- The ice cream counter's stallholder is a story NPC (`market_stallholders`). Talk beside them plays `lm_ice_cream_counted`, sets the flag `tub_counted`, and the quest step `count` of `ice_cream_rain` (`lines/quests.txt`) completes. Talking again plays `lm_stallholder_again` (`lines/lantern_market.txt`).
- Walking into the Market Square plays the cutscene `lm_welcome` (`lines/cutscenes.txt`) once: the camera glides to the stallholder, Pip walks over, a few lines, then the flag `lm_welcomed` starts the quest and the camera is handed back.
- Check it: `godot --headless --path . scenes/lantern_market_3d.tscn -- --story` prints `PROBE RESULT PASS`. It clicks through the boxes with `talk`, then saves, resets and loads to check the quest and flags survive.

## Adding a conversation to a person
1. Write the conversation in a lines file (`lines/slice.txt` format, `Speaker [expression]: text`). Reuse a conversation that already exists in `lines/playthrough.txt` or the Story Room export where there is one.
2. In `lines/story_3d.txt` add `== npc <id>` with `square`, `name`, `talk: <conversation> [res://lines/file.txt]`, and optionally `again:` and `sets: <flag>`.
3. In the square's theme in `lantern_market_3d.gd` (`_square_theme`) give one existing creature the id: `_stall_at(..., story_id)` does it for a stallholder (the stall at index 0 of square A is the example). Other creature kinds: add the same `"story": id` key to the `_chunk_npc_list` entry. A story NPC has no bark: Talk starts their conversation instead.
4. The npc flags `met` and `talked` are set by every talk, so quest checks `met:<id>` and `talked:<id>` work with no code.

## People and things to read in the whole of Wickwater (THE-165)
- Any placement in a hand file (`tools/district3d/*_hand.json`) can carry `"story": "<npc id>"`: a creature becomes a
  person to talk to, a `marker` becomes a sign to read. With `"sign": "<name>"` it gets a board with
  its words on (one builder each in `scripts/village_sign.gd`; `scratch/village_signs/look.tscn` takes their pictures). `"story_shapes": {"0": "<id>"}` in a scene's `extra` makes one of
  the board's shapes readable (the Treaty Stone). Pip talks from the side facing the square's centre; big shapes count
  from their edge. A person or sign beats a door when both are in range.
- An npc block may hold `case:` lines, `<checks joined with +> | <conversation> [file] | <flag it sets>`, tried in order
  before `again` and `talk` (`Story3D.pick_talk`). The quest recipe uses them (`quests.md`, "Clone a quest").
- Speakers use short names (Nutley, Mistle); `assets/voice/presets.json` `aliases` gives each a babble voice.
- Each district has its own bark pool: `crowds` in the hand file, and `extra."<District>:<key>".crowd` for a scene with
  its own voices. Barks are kept by hand in `data/lantern_market/barks.json` (`npc-routines.md`, "What passers-by say").
- Check: `godot --headless --path . res://scenes/wickwater_3d.tscn -- --story` (every story NPC placed, clear and
  talking; the treaty end to end; save and load).

## Somebody who moves on, and somebody who shows herself slowly
- `here: <checks>` and `runs_to: <npc>` in an npc block: they stand there only on their turn, then run (or fly, `DriftLight`) on along the streets, waiting for Pip (`NpcTurns`). The post-runner and the bluebells' drifting light.
- `voice: <speaker>` with `sound:` plays one of the sounds for each of that speaker's lines, through the echoing `Dream` bus. `shows: 0.45 | 0.6 | ...` gives a number to each of those lines; `BluebellGlade` reads it as how much of her to show.
- `cam_scene` on the district moves the camera in for a quiet talk (`BluebellGlade._frame`). Set it back to `{}` afterwards.

## Adding a cutscene
1. Add `== name` to `lines/cutscenes.txt`. In 3D these steps play: `camera <npc id | x,z> [s]`, `camera follow [s]`, `walk Pip <npc id | x,z>`, `face Pip <npc id | x,z>`, spoken lines, `say <conversation> [file]`, `box top|bottom`, `wait`, `fade out|in` (with `wash` or `swirl` on the end, a watercolour or murk transition; pictures: `scratch/transitions/look.tscn`), `flag <id>`, `quest <id>`. `zoom` is skipped, so one cutscene can serve a painted screen and a 3D square. Planned shots, the band, crowds and the murk: `cinematics-3d.md`. Positions are metres, `x,z` (x east, z south).
2. In `lines/story_3d.txt` add `== trigger <id>` with `at: x,z`, `radius`, `cutscene` and, if it needs an NPC in the square, `needs: <npc id>`. It plays once per save (`cutscene:<name>` flag). With `needs:`, talking to that NPC while the scene is still due plays it instead of their lines: a player can reach them from another square and never cross `at` (the ice cream stallholder, 25 Dec).
3. `tests/test_cutscenes.gd` reads every cutscene in the file and checks the `say` lines exist.

In 3D a cutscene also plays `light <day|golden|dusk|bluehour|night|murk>` (the sky and lamps), `wake <npc id>...` (a swirl-eyed
villager wakes with their line) and `fart` (Pip lets one off, waking those in range); the painted screens skip `light` and
`wake`. Wickwater's three turns are worked examples: `festival_lights`, `visitors_arrive`, `murk_arrives` and `murk_push`
(`lines/cutscenes.txt`, triggers at the end of `lines/story_3d.txt`).

## Arriving in a district
`scripts/first_sight.gd` (`FirstSight`, started at the end of `district_3d.gd`'s `_ready`) covers the screen on every arrival until the streets round Pip are built, and builds faster meanwhile (`slice_ms`, `Viewport.disable_3d`). The first walk in from the Prologue also gets the reveal (THE-247): the name, the flight over the roofs, Pip through the gate, then `wk_first_sight` in `lines/wickwater.txt`.
- To change the flight, edit `PATH`, `LOOK` and `FLIGHT` at the top of the script. Squares load round `STREAM_AT` while it plays, so anything the camera sees must be within `STREAM_R` of it.
- To see it again, start a new game, or clear the flag `cutscene:wk_first_sight` before leaving the Prologue. Runs with flags after `--` get no plain cover, but walking in from the Prologue always plays the reveal.
- Check it: `tools/first_sight_probe/reveal.tscn` (cases and pictures at the top of `reveal.gd`), and `scratch/first_sight/scout.tscn` for trying camera spots.

## Adding a quest step
Write the quest in `lines/quests.txt` (`quests.md`). A step's check can be a flag a conversation sets (`sets:`), a flag a cutscene sets (`flag <id>`), `talked:<npc>`, `met:<npc>`. A cutscene starts a quest with `quest <id>`, or the quest starts itself with `starts:`.

## Using it in another 3D square
`Story3D.new()` as a child of the square's scene, then `setup(host)`. The host needs `_pip`, `_cam`, `_cam_follow`, `_cam_focus`, `_cam_yaw`, `_cam_pitch_eff`, `_cam_dist`, `_ground_y(x, z)` and `npc_position(id)`. In its physics step it takes Pip's stick from `story.drive` while `story.busy`, and it calls `story.talk(id)` on Talk and `story.check_triggers(pip_xz)` every so often. `lantern_market_3d.gd` is the worked copy (`_story_npc_near`, `npc_position`).

## Gotchas
- (2026-12-19) The conversation box is a CanvasLayer on the current scene, so it needs nothing 3D-specific. It is the host's job to hold Pip still while it is open (`story.busy`).
- (2026-12-19) A trigger waits for its `needs` NPC to be placed, because squares are built as Pip nears them; a cutscene that aims the camera at a missing NPC would skip its first steps.
- (2026-12-22) From high up the village looks like a few models on a lawn. The good views are at roof height (12 to 16 m), looking down a street, with roofs in the near corners.
- (2026-12-22) Blending the day sky towards the golden one gives a grey-brown sky. Warm the sunlight and leave the sky alone.
- (2026-12-19) Portraits come from `assets/portraits/`, which is empty in the repo, so boxes show the speaker's initial until they are painted.
- 2026-12-22: a MultiMesh whose shader reads `COLOR` needs `use_colors = true` with white per instance, or the Compatibility renderer multiplies the paint by nothing and it comes out black.
- 2026-12-22: an additive glow can't be seen on pale streets by day. Lay a coloured halo over them (normal blending) and put the additive one on top.
- 2026-12-22: the story probe failed at random on the build machine because strolling villagers got in the way of a talking spot. Reach people and bins with `_reach_alone`, and judge a spot with `_fixed_in_way`, which ignores walkers.
- 2026-12-22: a centrepiece goes at `[0, 0]` of its clearing. The bluebells looked off-centre because the board's offset put them 5 m from the ring of trees. `drop_props`, `strollers` and `crowd` in the hand file clear the rest of the clearing out.
- **Naming a button in a line** (2026-12-23, THE-298): write `{run_toggle}`, `{what_now}`, `{fart}` or any input action in a
  conversation and it shows the key or pad button in use (`ButtonHints.fill`).
- **A prompt out in the world** (2026-12-23, THE-283): use `WorldPrompt` (`scripts/ui/world_prompt.gd`), not a Label: `say("{talk} Go in: Bathhouse")`
  draws the button or key and changes over with the player. Cheap to call every frame; about 8 draw calls while it shows. Pictures: `tools/ui/world_prompt_probe/`.
- **Late starts** (2026-12-23, THE-298): a side quest that can begin after the festival needs a `case: flag:festival_over` opening
  after its waiting case, or its giver says the festival is tonight when it has been.
