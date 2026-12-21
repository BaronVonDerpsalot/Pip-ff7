# Fully 3D minigames: inventory, how each plays, build order

Planning only, 2026-12-21. A proposal for the user to correct: nothing here is decided until it has a line in `docs/DECISIONS.md`, and nothing is built. Section 2 is picked (DECISIONS 2026-12-21); the pilot in section 6 is still open on a decision card. Not scheduled: Christmas stays the active milestone (DECISIONS 2026-12-18), so this is ready-to-start work for after it, or for a side track if the user pulls it in.

## 1. Where the twelve stand today

All twelve are wired as creatures in the world (`data/minigames/spots.json`, `docs/recipes/minigame-spots.md`). In the 3D district, Pip talks to the creature, the game fades to the minigame's own scene, and a fade back reloads the district and puts Pip where he stood. Each game is built on a painting or its own flat canvas, not on the place it stands in. Every game already uses live 3D for something (Pip is `PipLive3D` in most; frogs are the creature kit), so "fully 3D" means the world and the camera, not the characters.

| Game | Kind today | What it takes from the background | Pip | Other 3D already |
|---|---|---|---|---|
| Frog duet | `Node3D`, own camera | nothing (own lily pads, WorldEnvironment) | live rig, fart clip | frogs in 4 skins |
| Mushroom snake | `Node3D`, own camera | nothing (swimming trip ground) | live rig as the snake head | all |
| Pip's platformer | `Node3D`, plane-locked, follow camera | nothing in play; `marsh_wide_bg.jpg` is still preloaded | live rig hung as a flat sprite, run clip only | Kenney blocks, 10 SuperTux levels |
| Keep the band awake | `Node2D` | `h1_bandstand_day_01_bg.jpg` is the whole stage | `PipLive3D` as a `Sprite2D`, runs along the front | frogs are 2D drawn |
| The frog choir (tune) | `Node2D` | same bandstand painting | same | frogs 2D drawn |
| Fart flight | `Node2D` scroller | `marsh_wide_bg.jpg` as a parallax strip | `PipLive3D` side-on, fart clip per flap | none |
| Stone skimming | `Node2D` | none: its own horizon, a water shader and a hand-made camera model (4 m high, focal 700) | `PipLive3D` from behind | none |
| Symbol sudoku | `Control` | none (a drawn rock) | a face beside the grid | none |
| Dance-off | `RhythmStage` | `marsh_willow_bg.jpg`, dimmed | 4-direction sprites | 4 live frogs (`FrogTroupe`), mole is a sprite |
| Conduct the choir | `RhythmStage` | `stream_bg.jpg`, dimmed | 4-direction sprites | 4 live frogs |
| Lullaby tiptoe | `RhythmStage` | `boardwalk_bg.jpg`, dimmed 0.62 | sprites | none (beast is drawn) |
| Mushroom stacking | `RhythmStage` | `marsh_willow_bg.jpg`, dimmed | sprites | none |

Also in the repo and not minigames: the tap-along calibration and the rhythm menu. They stay 2D (calibration is a settings screen).

Two things that matter for the plan:
- The 2D `RhythmStage` games draw Pip as four-direction sprites. The live rig has idle, run and fart clips only (no dance, tiptoe, jump or eat), and rig work happens on a copy with the user's yes before anything reaches `assets/` (CLAUDE.md). So the games that need new Pip motion go last.
- The 3D district is at about 30 fps at times on the user's GTX 1050 Ti Max-Q, CPU and vertex bound (2026-12-21 perf audit). Anything that plays inside the district must not make that worse.

## 2. How a game is hosted (open choice, card 1)

Three ways to make a game 3D; the plan assumes the third.

- **A. Own diorama for every game.** Each game keeps its scene change and becomes a small 3D set (own camera, own props). Simplest and safest for frame rate. But the place the creature stood in is gone, the district reloads on return, and the "loadless as possible" goal (DECISIONS 2026-12-19) is broken twelve times.
- **B. Everything in the place.** Each game runs in the live district with the camera held on a mark. The best feel, and no loads. But some games are not the place (a SuperTux platformer level, a trip snake that needs its own ground, a flight corridor), and the whole district stays resident while you play.
- **C. One contract, two hosts (recommended).** Each game is written once as a `Minigame3D` node that does not know where it is. It runs in the place (the host reuses the district, holds the camera on a mark and pauses what is outside a bubble) or in a sealed arena (a small scene with its own light; also the standalone F6 and debug-menu scene). Each spot in `spots.json` says which host it uses. Games where the place is the game go in the place; the rest go in the arena.

The contract, kept small (a sketch, to be settled in the pilot):
- `camera_mark() -> Dictionary`: position, look-at, fov, and how long the glide takes. The host glides the chase camera to it and back. That is the same move as the cinematic polish chain's route B without the painted crossfade, so it is cheap.
- `enter(host, pip, anchor: Transform3D)` and `exit() -> Dictionary` (result, for the played flag and score). `finished` fires when the game is done; `MinigameLink`'s hold-Esc/B leave stays as the escape.
- Input: only the input actions, as now. The host takes Pip's walking away for the game's length and gives the actions to the game.
- World bubble (place host only): while a game runs, chunks beyond a radius of the mark stop drawing and ticking, ground cover and NPC routines outside it freeze, and the district's chase-camera house check is off (the mark is hand-placed with a clear sightline). That should make a game cheaper than free-walking, but it needs measuring on the PC.
- What survives: the arena scenes (`scenes/minigames/*.tscn`, `scenes/rhythm/*.tscn`) still run on their own, so each game keeps a probe that works headless, and the debug menu still lists them.
- `spots.json` gains `host: "place" | "arena"`, and for place games an `anchor` in district metres (the `lantern_market` coordinate is already there). The `dimension` field on each game then reads "3d" for all.

A painted plate behind a held camera (the cinematic chain) is a possible later polish for a place game, not part of this plan: it brings back plates, occlusion and frozen NPCs, which the 3D-first decision was made to leave behind. If a game's place looks too plain in 3D, fix it in the look pass.

Assumption to confirm: the world and characters go 3D, but meters, rhythm arrows, score and prompts stay 2D HUD on top. Rhythm lanes and timing bars read better flat, and a diegetic version of each is expensive for little gain. If the user wants diegetic UI, sudoku (section 3) is the one place it matters.

## 3. Each game in 3D

Effort is in threads of one Sonnet session (S: one; M: one or two; L: two to four), including a Godot run and a screenshot. Camera values are starting guesses to test.

**Stone skimming. In the place (the jetty or any shore). S.**
Camera: held behind and above Pip's shoulder, looking out over the water, fov 40; a short glide, then fixed. Input: talk or fart stops each meter (unchanged). Assets: a water plane (reuse the ripple code in `stone_skim_water.gdshader`, or the fancy world water shader), a far bank and sky from the district, the stone as a small mesh, ripple rings as decals. The old maths already works in metres (camera 4 m up), so the throw maps one to one. Risk: low, but it needs real open water in front of the spot. Check that Lantern Market has any; if not, the arena gets a pond and the spot moves, or the Prologue marsh hosts it. Pilot candidate.

**Keep the band awake and The frog choir (tune). In the place at a bandstand. M for the first, S for the second.**
They share a stage, so build once. Camera: side-on, low and wide, fov 30 to 35, held in front of the bandstand. Input: move left and right along the stage front, hold fart to charge (unchanged). Assets: a bandstand (Lantern Market already has Bandstand Green at its east gate and the 2D game's painting was of the bandstand), four or three real kit frogs that nod off by posing bones on top of the one frame the frog rig has (as `BeatFrog` does), music stands that tip over (Kenney or a Meshy prop), Pip's fart puff. The sag and drift in the music is audio code, unchanged. Risk: low to medium. The choir's tune stems are private (`local_music/`, git-ignored), so a shipped build uses the made-up tune; that is existing behaviour, not new. The frogs need a "falling asleep" posture authored as bone offsets.

**Conduct the choir (rhythm). In the place on the log by the stream, or arena. S.**
The frogs are already live 3D (`FrogTroupe`), so this swaps the backdrop sprite for a held camera on a real log and stream, with the cue strip kept as a HUD. Pip stands in front, waving. He conducts with idle only (sprites replaced by the live rig doing idle), so no new clips. Risk: low. Needs a log and stream set; build it with the stage kit.

**Frog duet. Arena first, place later. S.**
Already 3D with its own camera; the lily pads and four frogs are in its scene. Re-home it as a `Minigame3D`, keep the arena as is, and optionally host it in a pond in the place (pads dropped on water around Pip). Camera: it already pulls in on Pip; keep that. Risk: low.

**Mushroom snake. Arena. S.**
Already 3D. The camera pull-out and the swimming ground are the point, so this one stays its own place (the "trip"): the host fades into the arena with a colour wash, which suits a mushroom trip. Re-home to the contract only. Risk: low.

**Pip's platformer. Arena. S to re-home, optional M to polish.**
Already 3D (plane-locked, Kenney blocks, ten SuperTux levels with a picker). It is a sealed level set, so it stays an arena. Work: drop the preloaded `marsh_wide_bg.jpg`, replace the flat Pip sprite with the live rig as a real node (the plane lock stays), and put the level behind a Kenney or Nature MegaKit sky. Jump and land clips on the rig would help; they are rig work on a copy and need the user's yes first, and are not a blocker (he squashes and stretches today). Risk: low.

**Fart flight. Arena, as a flight corridor. M.**
Today it is a 2D scroller over `marsh_wide_bg.jpg`. In 3D, Pip flies along a straight corridor in a strip of marsh that spawns ahead of the camera and recycles behind it (reed clumps, hanging willow fronds from the Nature MegaKit, herons as the existing creature). Camera: side-on, a fixed offset that follows his X, a gentle bob; one button flaps. Gravity and obstacle spacing port directly, because the game is already plane logic. Not placed in the world: a corridor of that length is its own place, and a camera chasing down a real street would hide the spawn trick. Risk: medium for the endless strip and its frame rate on the web build (a MultiMesh of reeds, as the fancy world does).

**Mushroom stacking. Arena, as a tabletop well. M.**
The logic is a 9 by 15 grid and stays a grid. In 3D the pieces become chunky mushroom clusters (built from primitives and a toon fill, or Meshy at the user's credit cap, eight shapes) falling in a glass-sided well on a table in the market, camera held front-on with a mild perspective, Pip beside it eating cleared rows (idle plus a mouth and cheek flash, since he has no eat clip). Risk: medium. The art is the cost: eight convincing mushroom pieces, and keeping them readable at a glance as stacked, lit and shadowed.

**Symbol sudoku. Arena, grid shown on a 3D rock. S to M.**
A pure puzzle. In 3D the rock is a slab prop, the grid and picker stay the existing `Control` drawn into a `SubViewport` shown on the rock's face, Pip sits beside it giving wrong hints, the camera is held close and head-on, looking at the rock. The grid, picker and difficulty choice are untouched. This is the one case where the HUD is the game, so it stays 2D drawn on a 3D thing. Risk: legibility on a TV across the room from a pad, so test the viewport texture at living-room size; fall back to a full-screen overlay of the same control with the 3D rock behind it.

**Lullaby tiptoe. In the place at the Organ, needs a new clip. M, blocked on one rig clip.**
This is the game that most wants to be in the place: a huge beast sleeps across the way, and the district already has a sleeping Bog Organ with models `bog_organ_asleep` and `bog_organ_swirl`. The spot is data, so it can move to the Organ Courtyard. Camera: low, side-on along the footprint path, tracking Pip's X; the eye opening and the roar are the beast's own pose and a light. Tap on the beat to step. Pip's creeping step needs a tiptoe clip or a slowed walk with a lean (a lean script exists). Do the lean version first (no rig change), and flag a real tiptoe clip as an optional rig job. Risk: medium: the beast's expressive wake-up (opening eyes) and the beat audio sync on web (`BeatClock` calibration exists and carries over).

**Dance-off. In the place on the festival square, needs clips. L, blocked on rig clips.**
Four-direction poses for Pip and a hypnotised mole, with four live frogs copying behind them. In 3D the poses need real animation: four dance clips for Pip, and a mole model with matching clips (`old_mole` exists in the creature kit; whether its rig can pose is unchecked). Without new clips it can ship with bone-pose tricks (as `BeatFrog` does for frogs), but Pip has a full rig and a pose by bone offsets looks stiff beside frogs. Camera: front-on, a little high, fov 35, with the frogs in an arc behind. The arrows stay as a lane HUD. Risk: high: this is the biggest unknown and the one place where rig work (on a copy, with LFS, with the user's yes) is probably needed. Last.

## 4. Groups

| Group | Games | Why together |
|---|---|---|
| 1. Contract and pilot | stone skimming | proves the host, the camera hold and the leave in the district |
| 2. Stage games | band awake, tune choir, frog choir | one stage kit, one frog-posing helper, live frogs already exist |
| 3. Already 3D, just re-home | frog duet, mushroom snake, platformer | mostly wrapping in the contract and removing the leftover backdrops |
| 4. New 3D worlds | fart flight, mushroom stacking, sudoku | each needs its own bit of art or world |
| 5. Needs Pip clips | lullaby, dance-off | blocked on rig work on a copy, so they follow the user's yes |

## 5. Build order

1. **Contract and pilot.** `Minigame3D`, the place host (camera glide, bubble, input hand-over, leave) and the arena host; stone skimming on top. One thread, measured on the PC for frame rate with the FPS logger (`docs/recipes/fps-logging.md`) with and without the bubble.
2. **Stage kit and band awake**, then **tune choir** and **frog choir** on the same stage (they are mostly reuse after the first).
3. **Re-home the three already-3D games** (frog duet, snake, platformer). Cheap, makes `spots.json` uniform.
4. **Fart flight, then sudoku, then mushroom stacking** (the art-heavy one goes last in the group, so a Meshy spend is asked for only if the primitives fail).
5. **Lullaby (lean version), then dance-off** once the user says yes to rig clips on a copy.

Each step follows the staged-build recipe: an MVP the user plays, then one polish issue. Total: roughly eleven to sixteen Sonnet threads, with Opus only if the host's camera and bubble turn out to be tricky debugging.

## 6. Pilot (open choice, card 2)

Recommended: **stone skimming** at its jetty. It has the least game logic (two meters and a throw), so everything that goes wrong is the host's fault, and it needs only the water and the held camera. It does not test movement along a stage or a posed creature; that is step 2's job. Alternative: band awake as the pilot, which proves more (movement input, four creatures, a stage prop) but mixes host bugs with game bugs, and costs more if the host design changes.

## 7. Risks and open questions

- **Frame rate in the place** (the biggest). The bubble is a guess; step 1 measures it. If the district cannot hold 30 fps with a game running, every place game falls back to the arena host, which is why the contract has two hosts.
- **Water at the jetty.** Unverified that the district has open water at the old Back Jetty position (`lantern_market: [78, -12]`); check before the pilot, and move the spot if not.
- **Camera marks are hand-placed.** The district camera pulls in when a house is in the ray; a mark must have a clear sightline, set per spot. Marks live in `spots.json` beside the anchor so they can be moved with one edit, like the spots.
- **Pip's clips.** Dance, tiptoe, jump, eat. Rig changes only on a copy, and bringing the result into `assets/` waits for the user's yes (CLAUDE.md, high-stakes).
- **Audio sync on the web build.** Rhythm games lean on `BeatClock` and the per-device calibration; carried over unchanged, but test them in the web build once, not only on the PC.
- **Look.** Place games inherit the 3D look pass (THE-180); an arena has to match it, so use the same toon fill, ink lines and light (`scripts/pip_toon.gdshader`, `pip_hull.gdshader`).
- **Not planned here:** a painted plate behind any game, new minigames, and music beyond what exists.
