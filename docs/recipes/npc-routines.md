# Villager routines in a 3D square (THE-207)

A villager comes out of a house, walks to a stall, chats with the keeper, ambles back and goes in. Code: `scripts/npc_routines.gd` (`NpcRoutines`), driven from `scripts/district_3d.gd`. Data: `lines/routines.txt`. Showcase: Market Square in Lantern Market (four routines).

## Check it
`godot --headless --path . scenes/lantern_market_3d.tscn -- --routines` prints `PROBE RESULT PASS`: every routine runs 600 simulated seconds, no villager stuck or standing inside a building or prop, chats happen, far villagers freeze, story people hold still, and the per-tick cost is printed. Also run `-- --story` (quests unchanged).

## The file
- `== spots <square id>`: `name: x, z` in metres (x east, z south). Doors, benches, crossings. `stall_<n>` needs no entry: it is the spot in front of stall n (the builder knows it; stall numbers present in a square are printed by the probe, e.g. square A has 0, 1, 3, 5, 7).
- `== chat <id>`: lines `Name: text`. The first speaker is whoever walked up; lines show as bubbles over each head, 2.4 s apiece.
- `== routine <id>`: `square:`, `who:` (`stroller <slot>`, the slot is the villager's number in the square, or `npc <story id>`), optional `home:` (a spot; the villager starts indoors and fades in there), `delay: a-b` seconds before the first step, `loop: no`. Then `steps:` and one step per line.

Steps: `leave_house`, `walk_to <spot>`, `chat_with <stall_n | routine id> <chat id>`, `wait <s | a-b>`, `say "text"`, `stroll_home` (slow walk to home, then fades in at the door and out of the world), `enter_house`. The list loops. A chat with a routine id skips itself if that person is indoors or busy; one with a stall keeper walks up to the stall front. Stall keepers who carry a story id are never chat partners and never walk.

## Rules
- Pathing: straight at the spot, sidestepping blockers (fixed buildings and props) by 35 to 110 degrees, on the district's walk ground. Other villagers are ignored, so nobody blocks anybody. A watchdog puts a villager on the spot after 5 s without progress and counts it; the probe fails on any, so fix the spot, not the watchdog.
- Cost: only villagers within 34 m of Pip move; the rest stand frozen. Animations pause while standing (the walk clip is the only one the creatures have). `NpcRoutines.tier`: 2 all in range, 1 nearest four at 15 Hz, 0 off. The low-spec presets should set it; nothing sets it yet. Measured about 0.1 to 0.2 ms a tick headless with four moving (the probe's `COST` lines); judge real frame time with `--fps` on the PC.
- Story people (`story` id): the whole scene holds while a conversation, cutscene or interior is open, a story person faces Pip, and stands still when Pip is within 5 m so Talk finds them. Still, give a quest giver a short loop near their post. The Market Square stallholder has no routine.
- Indoors: the node is hidden, the blocker is moved away, barks are skipped. Doors fade by scaling; real transparency does not work on these materials in Compatibility.

## Adding routines to another square
1. In the builder's `_square_theme`, strollers already carry `slot` and `sq`; stalls carry `stall`. Anything else you want to bind needs `"node"`, `"blk"` (a blocker dict with `"mover": true`), `"sq"` and `"slot"` in its npc dict, and the node's shadow blob as meta `blob`.
2. Add `== spots <id>` with doors and benches. Pick spots on open ground, a metre or two from props.
3. Add routines and chats. Run `--routines` (add the square's spots to the probe if it is not Market Square).

## Gotchas
- (2026-12-19) A new `class_name` needs one `--import` before a scene run sees it.
- (2026-12-19) The probe calls `_routines._bind()` itself: the district's own frame tick has already used up the half-second bind timer.
- (2026-12-19) Assigning a freed node to a typed variable errors; check `is_instance_valid` on the untyped dictionary value first (unloaded squares free their villagers).
- (2026-12-19) Not yet judged by eye: the scale fade at doors, the bubble size and how the walkers look walking (the clip is the creatures' one walk cycle).

## Markers and quality (THE-207)
- Each villager with a routine and out of doors carries a bobbing cyan diamond and a name tag (fixed screen size, shows through walls). Debug menu, "Mark routine villagers" on 3D districts, on by default for now. Cyan so it isn't taken for the gold minigame rings or violet door beacons.
- The graphics preset caps routines: `Quality.routine_tier()` gives 1 on Low and Medium (nearest four, 15 Hz), 2 on High and Max.
