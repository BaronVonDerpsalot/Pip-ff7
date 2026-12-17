# Screen prompts: Pip 2

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

A generation-ready, style-free prompt for every Story Room screen, in the order they should be made: the vertical slice's three screens first, then the rest parked in game order. Nothing past the slice should be generated until the slice ships (CLAUDE.md, BRIEF). This is a queue, not a run.

Source: the Story Room export in `data.json` (handover `ho-20261208-0136-010b11`), its 204 screen specs. The scene text is the spec's own `contents`, unchanged. Everything else (camera, ground, light, mood, what hides Pip) is added here. This is a derived file. If the story changes, the Story Room is the original; refresh this from a fresh export.

## How a prompt is built

`prompt = scene prompt (below, per screen) + style suffix (this section, one place)`. The style is never in the per-screen text.

### Style suffix (settled 2026-12-08, DECISIONS)

| Field | Value |
| --- | --- |
| Model | FLUX.1-dev fp8, on ComfyUI on RunPod |
| LoRA | strangerzonehf Ghibli Art, strength 1.0, trigger words `Ghibli Art` |
| Suffix | `Ghibli Art, modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright saturated greens, bright daylight` |
| Depth hold | Shakker-Labs Union Pro 2.0 ControlNet, strength 0.7, ending at 0.8, fed a depth map |
| Size | 16:9, full HD in the end |

Confirmed by the repaint thread (PR 20): the suffix above is exactly the wording it used for the boardwalk and stream. Sizing: `tools/screens/flux_repaint.py` paints at 1920×1088 (FLUX wants multiples of 16) with the depth map padded 4 px top and bottom, then crops to 1920×1080. New screens should be sized the same way.

### What the trials taught (project memory, 2026-12-08)

- Daylight with a blue sky works. "Warm low sunset" went sepia. Never write "sunset" or "sunrise" in a scene prompt. The dusk and dawn wording below dodges it, but only `day` is proven; `dawn`, `dusk` and `night` are untested with this LoRA and may need a round of tuning before the queue reaches them.
- Ghibli Art adds small people even when told "no people". FLUX.1-dev has no negative prompt, so the "Avoid" line is only a nudge. Check every result for strays, and for lettering on signs.
- Without the depth hold the camera drops to eye level (the marketplace came out that way). The hold is not optional.
- InstantX's LoRA looked flat on the market, so it is out.

### The depth hold needs a depth map, and new screens have none (open question)

The three slice screens have their own. Every other screen starts from nothing. Options, cheapest first: a plain ground-plane ramp (near and white at the bottom, far and dark at the top) as a generic gameplay-camera depth map; or the depth map of the nearest slice screen as a camera template; or a rough Blender block-out for the special cases. Pick one before the first queue run. A generic ramp is my recommendation, tried first on the layout and indoor screens, which have the least in common with the marsh.

## Fields on each screen

- **Header:** the Story Room spec id (use it as the file name), its note, then shot kind, time, place, and the spec's canon tag (`canon`, `mixed` or `invented`).
- **Prompt block:** camera, scene, walkable ground, foreground, light, mood, avoid, in that order. For `playable` screens the camera is the fixed gameplay camera (BRIEF; `recipes/screens-flow.md`, "Style block"): raised about two storeys, 45° down, ground fills the lower half, thin band of horizon along the top. `layout` screens look steeply down (about 70°) so they read as maps. `reveal`, `insert` and `establishing` stills are cinematic stills, not gameplay: they keep whatever viewpoint the scene text gives, and get no camera sentence, no walkable ground and no occlusion work.
- **Walkable:** the spec's `route`, in plain words: which edge the path comes in at, which it leaves by, so exits line up between neighbouring screens. After it, who or what stands there, from the spec's `stand`. Characters are placed in-engine, never painted in.
- **Pip walks behind:** foreground things that should hide him, **guessed by matching words in the scene text** (reeds, posts, trunks, arches, and so on). Treat it as a prompt to look, not a measurement: confirm on the picture.
- **`/occlusion` SAM 3 terms:** the guesses above plus the walkable surface, as terms to feed the `/occlusion` skill's SAM 3 pass.
- **Mood:** the spec's own where it has one (only the garden village does). Otherwise **derived from keywords** in the scene text, marked in the line. Edit freely.
- **Variants:** a state of a screen (restored, hypnotised, and so on) is an edit pass on the base picture with the same seed and depth hold, not a fresh generation.
- **Flags:** `padding` (a filler screen with no beat of its own), `optional side screen`, `mystery`, `close-up`.

## Gaps and calls for Mike

1. The slice's boardwalk and stream are Flow sunset stills and clash with the Ghibli marsh. Repainting them needs his yes (and a DECISIONS line); the prompts are ready.
2. Signs: generate blank and overlay the words, or ask FLUX to paint them? Default here is blank, because FLUX lettering is unreliable. Planning's call.
3. Wide (scrolling) screens are allowed (DECISIONS, 2026-11-28) but the wide-screen recipe isn't written (board, Parking lot). Every prompt here is plain 16:9. Which screens go wide is a later call.
4. Characters (16), items (12) and cinematics (12) are not in this file. They aren't screens, they have different routes (Meshy for characters, Pip's rig for Pip), and the repo's recipes don't cover them yet.

## Counts

- Tier 0, the slice: 3 screens (the marsh is painted; the boardwalk and stream need a repaint).
- Parked queue: 185 base screens, plus 19 state variants inside them (together the 204 screen specs). By shot kind, the 185: 157 playable, 13 reveal, 7 layout, 5 insert, 3 establishing.
- By section: flashback 3, Monarch's Wallow marsh 29, hub 1 46, road to hub 2 39, hub 2 35, road to hub 3 32, hub 3 1.


## Tier 0: the slice (do these first)

The slice (BRIEF): Pip arrives in Monarch's Wallow and walks about three connected marsh screens, meets the hypnotised mole at the marsh's far exit, and farts him awake. The three screens in the game are `marsh`, `boardwalk` and `stream`, chained in that order. They were painted before the Story Room's screen specs existed, so they are not spec ids. Their nearest story specs are `m1_arrival_morning_01` (marsh), `m1_deeper_bog_day_01` (boardwalk, a plank path through reed beds) and `m1_deeper_bog_day_02` (stream, a footbridge over a channel). The prompts below describe the pictures that are actually in the game.


### S1. `slice_marsh` — The marsh path (screen `marsh`, first slice screen)
`playable` · time: day (light wording tested) · place: Monarch's Wallow · status: **painted**, FLUX.1-dev + Ghibli Art, daylight (PR 17, `assets/screens/marsh/marsh_willow_bg.jpg`) · where the mole guards the exit in M6
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant treeline and sky along the top. An open green marsh meadow crossed by one winding dirt path. The path enters at the bottom edge right of centre, swings left across the middle, curls back right and runs away up the centre-left to a far treeline. Thick banks of bright grass and clover edge both sides of the path. Shallow ponds with floating moss lie in the grass on either side. A huge weeping willow with a thick trunk, wide exposed roots and long hanging fronds fills the upper right, its roots reaching down to the path's right edge. Clumps of tall marsh grass and a few cattails fill the lower-left foreground. A few small red-and-brown mushrooms and stones by the path. Walkable ground: the dirt path only, one clear continuous surface with nothing tall standing on it. Lighting: bright daylight, blue sky with white clouds. Mood: calm, open, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: the dirt path from the bottom edge to the far end up the centre-left. The far end is the exit to the boardwalk; the mole stands in front of it in M6, so keep the last stretch of path open and visible.
- Pip walks behind: the willow's fronds and trunk, the grass banks either side of the path, the cattails and grass clumps lower left.
- `/occlusion` SAM 3 terms already used: grassy bank, reeds; also try: tree trunk, hanging foliage, cattails, dirt path.
- This prompt is **reconstructed from the finished painting**. The original wording and seed (4102 was the trial seed) are in Mike's ComfyUI workflow, not the repo. Nothing to generate here unless the marsh is repainted.

### S2. `slice_boardwalk` — The boardwalk over the pool (screen `boardwalk`, second slice screen)
`playable` · time: day (light wording tested) · place: Monarch's Wallow · status: **needs repaint**: the current picture (`assets/screens/boardwalk/boardwalk_bg.jpg`) is a Flow still in sunset light and is the wrong palette next to the Ghibli marsh
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of sky along the top. A narrow, old, mossy plank boardwalk crosses a flooded marsh pool diagonally, from the bottom-left corner up to the upper right. It is held up by three or four leaning wooden posts, with a couple of planks tilted and a small gap showing water beneath. It ends on a muddy bank at the upper right and the walkway continues out of the picture there. Tall reeds and cattails fill the whole background and both sides, taller than the posts. Still pools of water either side reflect the blue sky and clouds. Small red-and-white mushrooms and puddles on the muddy bank in the foreground. Walkable ground: the boardwalk and the muddy bank at each end, with nothing tall standing on it. Lighting: bright daylight, blue sky with white clouds. Mood: quiet, a little precarious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: the boardwalk from the bottom-left corner to the upper-right bank, plus the near mud at the bottom. Boardwalk exit at the far end leads on to the stream screen.
- Pip walks behind: the two or three posts that stand beside the planks, the reeds along both sides.
- `/occlusion` SAM 3 terms already used: wooden post, reeds, wooden boardwalk, dirt path, grassy bank, footbridge.
- Depth hold: use the screen's own depth map (`boardwalk_depth.png`, 16-bit red/green in the game's format, so convert it to plain greyscale for the ControlNet) to keep the camera and layout; the new painting then lines up with the existing walk area and shapes.
- Whether the slice's Flow screens are repainted is not in `docs/DECISIONS.md` yet (the 2026-12-08 line says only that it is decided once the trial marsh is walked, and Mike has since landed the marsh). It needs his yes before this is generated.

### S3. `slice_stream` — The footbridge over the stream (screen `stream`, third slice screen)
`playable` · time: day (light wording tested) · place: Monarch's Wallow · status: **needs repaint**: the current picture (`assets/screens/stream/stream_bg.jpg`) is a Flow still in sunset light
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of sky along the top. A shallow marsh stream curves across the middle of the picture from the right edge round to the left, with floating weed on its surface. A muddy path comes in at the bottom right, crosses the stream on a short broken plank footbridge held up by four leaning posts, and carries on along the far bank up to the upper left. Tall reeds and cattails frame both sides and rise in the left foreground, taller than the posts. Grassy banks with a few small red-and-white mushrooms and a couple of muddy puddles on the near and far banks. Walkable ground: the path and the footbridge, with nothing tall standing on it. Lighting: bright daylight, blue sky with white clouds. Mood: quiet, a little rickety, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: the path from the bottom-right edge over the bridge to the far bank and out at the upper left. The stream's far end has no exit in the game yet.
- Pip walks behind: the bridge posts, and the tall reeds and cattails on both sides, left foreground especially.
- `/occlusion` SAM 3 terms already used: wooden post, reeds; also try: footbridge, dirt path, grassy bank.
- Depth hold: use `stream_depth.png` converted to greyscale, as for the boardwalk.
- Same decision gate as the boardwalk: Mike's yes to repaint before generating.

## Parked queue: everything beyond the slice, in game order

Not to be generated until the slice ships (CLAUDE.md: "Build ahead of the active milestone" is off the table). Each entry is ready to paste when it is time.


## Queue section: Opening flashback (the game-show door)

### 1. `fb_door_day_01` — Establishing still of the door
`establishing` · time: day (light wording tested) · place: — · canon tag: mixed
Beat: Pip 2 opens on the game-show door and a "last time on PIP" recap
```
A single freestanding ornate door standing on its own in a green grassy meadow at the edge of a small village of cottages, daytime, clear sky. There is no wall or building around the door. The door frame is lined with rows of round light bulbs, all lit, with gold trim and red velvet panels on the door itself, like a game-show or casino entrance. The door is closed. Behind the door is just more meadow. Low green hills in the distance. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an establishing still of the door, not a playable screen.

### 2. `fb_door_day_02` — Alternative with the sign
`insert` · time: day (light wording tested) · place: — · canon tag: mixed
Beat: Pip 2 opens on the game-show door and a "last time on PIP" recap
```
A single freestanding ornate door standing on its own in a green grassy meadow, daytime. No wall or building around it. The door frame is lined with rows of round lit light bulbs, gold trim and red velvet panels. Above the door frame is an arched sign in gold lettering is left blank. The door is closed. Meadow grass and a few daisies at its base. Low green hills behind. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an insert, a close detail of the door and its sign.
- Text on screen (exact): "GAME 2". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 3. `fb_jammed_day_02` — Insert of the jammed door
`insert` · time: day (light wording tested) · place: — · canon tag: canon · close-up
Beat: Pip 2 opens on the game-show door and a "last time on PIP" recap
```
Close view of the handle and edge of an ornate door. Red velvet panel, gold trim, a column of round light bulbs down the frame with most of them dark and two flickering. The brass handle is bent downward and a thin line of white light leaks out around the door's edge. Daytime, grass at the bottom of the frame. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an insert, a close detail of the jammed door.


## Queue section: Monarch's Wallow: the marsh (hub 1's approach)

### 4. `m1_arrival_morning_01` — The very first screen, where Pip lands
`playable` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small patch of soggy ground in a marsh, morning. Reeds stand on all sides, taller than a small child. Mist lies on the ground at knee height. Three small pools around the patch are perfectly still and reflect the reeds like glass. A narrow muddy path leads out of the patch between the reeds on the far side. Pale sky. Walkable ground, one clear continuous surface with nothing tall standing on it: a start screen with no way in. One path out, through the reeds at the top edge, centre. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: start screen, no way in: Pip arrives here. One path out, through the reeds at the top edge, centre. Characters/props: Pip appears in the middle of the soggy patch.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, reeds.

### 5. `m1_arrival_morning_02` — Reveal shot of the reeds' scale from Pip's height
`reveal` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
A marsh in the morning, seen from just above the mud. Reeds tower overhead on both sides of a narrow squelchy path. Mist at the bottom of the frame hides the mud. A still pool on the left reflects the reed tops and pale sky. The path disappears into mist ahead. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still from Pip's height, not a playable screen.

### 6. `m1_sign_morning_01` — The sign screen
`playable` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: mixed
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh path in the morning, mist at knee height. A crooked wooden signpost leans sideways among reeds beside the path. Its painted board is left blank. In front of the sign, half sunk in the mud, lies a small woven reed doormat. Still pools on either side. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge; the path runs straight up past the leaning signpost. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge and leaves at the top edge; the path runs straight up past the leaning signpost.
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost.
- `/occlusion` SAM 3 terms to try: dirt path, reeds, wooden post.
- Text on screen (exact): "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 7. `m1_sign_morning_02` — Readable insert of the sign
`insert` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon · close-up
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Close view of a crooked wooden sign board on a post, leaning to one side among reeds, morning light, mist below. Hand-painted lettering on weathered planks is left blank. Moss on the top edge of the board, one nail sticking out. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an insert, a close detail of the sign.
- Text on screen (exact): "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 8. `m1_lilypad_pool_morning_01` — The frog's lily pad
`playable` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide still pool in a marsh, morning, surface as smooth as glass and reflecting the sky. One large lily pad floats near the middle, with smaller lily pads scattered around the edges. Tall reeds ring the pool. Mist at knee height on the banks. A muddy path runs along the near bank. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom-left along the near bank, follows the bank, and leaves at the top-right corner. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom-left along the near bank, follows the bank, and leaves at the top-right corner. Characters/props: The frog on the big lily pad in the middle of the pool.
- Pip walks behind (guess from the scene text): reeds along the path edges, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: dirt path, grassy bank, reeds.

### 9. `m1_light_in_mist_morning_01` — The pale light showing the way
`playable` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh path in the morning disappearing into thick mist. Reeds on both sides. Partway along the path, hovering at head height inside the mist, is a single small pale light. Still pools glint on either side of the path. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge into the mist. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge into the mist. Characters/props: The pale light hovers partway along the path at head height.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, reeds.

### 10. `m1_light_in_mist_morning_02` — The light moves on
`playable` · time: morning (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music."
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the morning, thick mist. A trail of firm tussocks leads across a shallow pool to the far bank. Far along the trail, in the mist, a single small pale light hovers at head height. Reeds on both banks. The water between the tussocks is still. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the tussock trail. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the tussock trail. Characters/props: The pale light, far along the tussock trail.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: stepping stones, fence, grassy bank, reeds.

### 11. `m1_deeper_bog_day_01` — Path filler deeper in
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime, mist thinning. A path of grey wooden planks laid flat on the mud winds between reed beds, some planks tilted or half sunk. A fallen tree lies across a pool on the right with moss along its trunk. Still black-green water. A few cattails. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the plank path winds between the reed beds and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, cattails, tree trunks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the plank path winds between the reed beds and leaves at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, cattails, tree trunks.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, cattails, reeds, tree trunk.

### 12. `m1_deeper_bog_day_02` — Path filler, fork
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A muddy path splits in two around a small island of reeds. The left branch leads to a short wooden footbridge over a channel. The right branch leads to a row of stepping stones across a pool. A leaning wooden post with no sign on it stands at the fork. Mist low on the water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and splits round the reed island: left over the footbridge, leaving by the left edge (to the slippery gulch); right over the stepping stones, leaving by the right edge (onward). Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost, posts or poles, hanging branches, vines or bunting, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and splits round the reed island: left over the footbridge, leaving by the left edge (to the slippery gulch); right over the stepping stones, leaving by the right edge (onward).
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost, posts or poles, hanging branches, vines or bunting, rocks.
- `/occlusion` SAM 3 terms to try: footbridge, dirt path, stepping stones, hanging foliage, reeds, rock, wooden post.

### 13. `m1_deeper_bog_day_03` — Path filler with an oddity
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A wide still pool with a path around its edge. Lily pads on the pool are arranged in five neat parallel rows, like lines on a page of music, with round water lilies dotted along the rows. Reeds behind. Thin mist. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge, follows the path round the pool, and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge, follows the path round the pool, and leaves at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, reeds.

### 14. `m1_slippery_gulch_day_01` — The "slippery gulch" from the sign
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow muddy gully in a marsh, daytime. The sides of the gully are wet, shiny mud. On the gully floor stand three full-size ping pong tables in a row: dark green tops with white edge lines and a white centre line, low nets stretched across the middle, folding metal legs. They are old and worn: paint chipped at the corners, one net sagging, rust on the legs, the legs sunk ankle-deep in mud. A layer of wet mud is smeared across every table top, with puddles standing on them. A single plank leads down into the gully. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the right edge, down the single plank into the gully. A dead end: the way out is back up the plank. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the right edge, down the single plank into the gully. A dead end: the way out is back up the plank.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, floor.

### 15. `m1_slippery_gulch_day_02` — Closer view across a table top
`reveal` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented · padding (no beat)
```
Looking across the top of an old ping pong table standing in a muddy marsh gully, daytime, from just above the table's surface. The dark green top has a white centre line and a worn white edge, chipped at the corner, slick with a thin layer of wet mud and a few standing puddles. The net in the middle sags. Two more muddy ping pong tables stand behind it in a row. Reeds line the top of the gully, mist above. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still across a table top, not a playable screen.

### 16. `m1_first_tub_day_01` — B3, the first tub
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: canon
Beat: The first tub
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A small mossy hummock rises out of a still pool. Sitting upright on top of the hummock is a round lidded ice cream tub, the lid knocked slightly askew, a little frost on its side. Reeds around the pool. A row of stepping stones leads out to the hummock from the near bank. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the near bank and leaves at the right edge; the stepping stones are a short detour out to the tub on the hummock. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge along the near bank and leaves at the right edge; the stepping stones are a short detour out to the tub on the hummock. Characters/props: The tub on the hummock is part of the set: a pickup.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: stepping stones, grassy bank, reeds, rock.

### 17. `m1_scattered_tubs_day_01` — Wider marsh showing tubs scattered by the blast
`layout` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: canon
Beat: The first tub
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A wide stretch of marsh seen from high up, daytime. Reed beds, winding channels and pools. Round lidded ice cream tubs are scattered across it: some upright on hummocks, some tipped on their sides in the mud, some floating, one caught in the top of the reeds. A plank path crosses the scene diagonally. Route readable as a clear lighter-coloured ground surface against its surroundings: the plank path crossing it from bottom-left to top-right is the route through the area. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the wider marsh. The plank path crossing it from bottom-left to top-right is the route through the area.

### 18. `m1_frog_log_afternoon_01` — The frog's drumming spot, normal state
`playable` · time: afternoon (light wording near-tested) · place: Monarch's Wallow · canon tag: mixed
Beat: The fairy and the frog
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh clearing in the afternoon. At the edge of a still pool lies a big hollow log on its side, its top worn smooth and slightly dished from use. Small pale lights hover in the reeds around the clearing, evenly spaced. A muddy bank, cattails, lily pads on the pool. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the top edge; the clearing opens round the log at the pool's edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, cattails, buildings and stalls, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the top edge; the clearing opens round the log at the pool's edge. Characters/props: The frog drummer behind the log; Mistle hovering in the reeds nearby.
- Pip walks behind (guess from the scene text): reeds along the path edges, cattails, buildings and stalls, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: building, cattails, grassy bank, reeds.
- Variant **gone wrong** (`m1_frog_log_afternoon_02`): an edit pass on this picture (same seed and depth hold), not a new generation: Make the small pale lights in the reeds uneven: some bright, some dim, two out completely. Add a faint purple tint to the mist close to the log.

### 19. `m1_frog_log_afternoon_03` — Hint 2, the purple smoke drifts away after the frog wakes
`reveal` · time: afternoon (light wording near-tested) · place: Monarch's Wallow · canon tag: canon
Beat: The fairy and the frog
```
A marsh in the afternoon seen from low among the reeds. A big hollow log in the foreground at the edge of a pool. Above the reed tops, a small puff of purple smoke drifts away from the log in a thin trail, heading across the open marsh toward a flat horizon. The pale lights in the reeds are all steady and bright. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still of the smoke drifting off, not a playable screen.

### 20. `m1_camp_night_01` — Where Pip sleeps on his first night
`playable` · time: night (light wording untested) · place: Monarch's Wallow · canon tag: invented
Beat: Firefly comes down the hill
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A dry grassy hummock in a marsh at night, under a leaning tree with low branches. A hollow at the base of the trunk is lined with dry reeds. Black pools around the hummock reflect stars. A few small pale lights hover far off in the reeds. A hill rises at the back edge of the marsh, its top dark against the sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the hummock and leaves at the top edge toward the hill. A rest stop. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quiet and a little eerie, but warm and readable. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge onto the hummock and leaves at the top edge toward the hill. A rest stop. Characters/props: Pip sleeps in the reed-lined hollow at the foot of the tree.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, reeds, tree trunk.

### 21. `m1_camp_dawn_01` — Same camp at dawn, the morning Firefly arrives
`playable` · time: dawn (light wording untested) · place: Monarch's Wallow · canon tag: invented
Beat: Firefly comes down the hill
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A dry grassy hummock in a marsh at dawn, under a leaning tree with low branches, a hollow lined with dry reeds at the base of its trunk. Mist on the pools. Behind the marsh a grassy hill rises with a narrow dirt path winding down its slope into the reeds. First light along the top of the hill. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the hummock and leaves at the top edge toward the hill. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge onto the hummock and leaves at the top edge toward the hill. Characters/props: Pip waking in the hollow at the foot of the tree.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: dirt path, hanging foliage, reeds, tree trunk.

### 22. `m1_hill_path_dawn_01` — The hill Firefly comes down
`playable` · time: dawn (light wording untested) · place: Monarch's Wallow · canon tag: invented
Beat: Firefly comes down the hill
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A grassy hillside at dawn sloping down into a marsh. A narrow dirt path zigzags down the slope between gorse bushes and flat rocks, then becomes a plank path where the grass gives way to reeds and pools at the bottom. Mist sits on the marsh below. One flat rock halfway down has a dent worn in it like a seat. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the marsh; the path zigzags up the hill and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the marsh; the path zigzags up the hill and leaves at the top edge. Characters/props: Firefly's seat: the flat rock with the dent, halfway up.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, grassy bank, reeds, rock.

### 23. `m1_hill_path_dawn_02` — Looking up the hill from the marsh, for her entrance
`reveal` · time: dawn (light wording untested) · place: Monarch's Wallow · canon tag: invented
Beat: Firefly comes down the hill
```
Looking up a grassy hill from the edge of a marsh at dawn. Reeds in the foreground. A narrow dirt path zigzags up the slope between gorse bushes and flat rocks to the top of the hill. The sky above the hilltop is pale and brightening. Mist lies across the bottom of the frame. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still up the hill for Firefly's entrance, not a playable screen.

### 24. `m1_reed_bridge_day_01` — Run and chase screen, straight
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: "Squirrels! Run!"; Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A floating walkway made of thick bundles of reeds tied together with twine runs straight across a wide pool, sagging slightly in the middle. Tall reeds on both banks. Marsh trees with low twisting branches overhang the far end. Still water, lily pads along the walkway's edges. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge, runs straight across the pool along the reed walkway, and leaves at the top edge under the overhanging trees. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, runs straight across the pool along the reed walkway, and leaves at the top edge under the overhanging trees.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, reeds, tree trunk.

### 25. `m1_reed_bridge_day_02` — Chase screen, forked bridge
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. Floating walkways made of tied reed bundles branch in three directions from a small round reed platform in the middle of a pool. One walkway leads to a tree with low branches, one to a reed bank, one away across the pool. One walkway has a gap where a bundle has drifted loose. Lily pads. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the round platform. Walkways leave by the left edge (to the tree with low branches) and the top edge (across the gap where a bundle drifted loose); the walkway on the right stops at a reed bank. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge onto the round platform. Walkways leave by the left edge (to the tree with low branches) and the top edge (across the gap where a bundle drifted loose); the walkway on the right stops at a reed bank.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: grassy bank, hanging foliage, reeds, tree trunk.

### 26. `m1_low_branches_day_01` — Chase along low branches
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooded part of a marsh in the daytime. Gnarled trees grow out of the water with thick low branches stretching horizontally just above the surface, their branches touching from tree to tree so they form a continuous winding path. Moss on top of the branches. Black water beneath. Reeds between the trunks. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the right edge and winds along the low branches to leave at the left edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the right edge and winds along the low branches to leave at the left edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: dirt path, hanging foliage, reeds, tree trunk.

### 27. `m1_treetop_post_day_01` — Oddity: the squirrels' treetop post route
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The upper branches of marsh trees in the daytime. Ropes are strung from tree to tree with small wooden message tubes hanging from them on hooks. A tiny wooden letterbox with a slot is nailed to one trunk, a little roof over it. A rope ladder hangs down toward the marsh. Marsh and reed beds visible far below between the leaves. Walkable ground, one clear continuous surface with nothing tall standing on it: reached up the rope ladder at the bottom edge. A dead end for the character; the rope lines run off left and right, the squirrels' route, not the character's. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: reached up the rope ladder at the bottom edge. A dead end for Pip; the rope lines run off left and right, the squirrels' route, not his.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, reeds, tree trunk.

### 28. `m1_dark_stretch_day_01` — A dark stretch Firefly has to light
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh under a thick canopy of overgrown trees in the daytime. Almost no light reaches the ground. A narrow plank path runs between roots and black pools, only its first few planks visible, the rest disappearing into darkness. Hanging moss drapes from the branches. A single sliver of daylight hits the water far along the path. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the plank path runs into the dark and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the plank path runs into the dark and leaves at the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, hanging foliage, tree trunk.

### 29. `m1_dark_stretch_day_02` — Dark stretch variant with roots
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A dense dark thicket in a marsh in the daytime, almost no light under the canopy. Huge arching tree roots rise out of black water and form low tunnels. A path of flat stepping stones runs under the arches. Hanging moss. The far end of the tunnel opens onto bright reeds in daylight. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge under the root arches and leaves at the top edge, where the tunnel opens onto daylight. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge under the root arches and leaves at the top edge, where the tunnel opens onto daylight.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, stepping stones, hanging foliage, reeds, rock, tree trunk.

### 30. `m1_cornered_stump_day_01` — Dead end where the squirrel is cornered and reads the letter
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: Catch the squirrel
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A path of low branches ends at a wide tree stump standing in a pool, its top flat and smooth like a table. Behind it a wall of thick reeds. A hollow in the side of the stump holds a small bundle of rolled papers tied with string. Lily pads around the stump. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the low branches. A dead end at the stump. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge along the low branches. A dead end at the stump. Characters/props: The squirrel post-runner, cornered on top of the stump.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: dirt path, fence, hanging foliage, reeds, tree trunk.

### 31. `m1_toad_house_afternoon_01` — The toad's house
`playable` · time: afternoon (light wording near-tested) · place: Monarch's Wallow · canon tag: invented
Beat: The toad who won't
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A squat round house of mud and flat stones at the edge of a marsh, afternoon, half sunk into a grassy bank. The round windows are stuffed with moss. The shutters are nailed shut. A wooden sign hammered into the mud by the door is left blank In the far distance behind the house, across the reeds, strings of bunting and the tops of a village's thatched roofs. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the bank; the path ends at the toad's door. The village in the distance can't be reached from here. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost, hanging branches, vines or bunting, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the left edge along the bank; the path ends at the toad's door. The village in the distance can't be reached from here. Characters/props: The toad, if he answers, in his doorway by the sign.
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost, hanging branches, vines or bunting, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, building, grassy bank, hanging foliage, reeds, rock, wooden post.
- Text on screen (exact): "NO MUSIC. NO VISITORS. NO.". Generate the sign blank; add the words in the engine or Affinity. Planning's call.
- Variant **dusk** (`m1_toad_house_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk. Light the distant village with many small hanging lights.

### 32. `m1_toad_interior_day_01` — Inside the toad's house
`playable` · time: day (light wording tested) · place: Monarch's Wallow · canon tag: invented
Beat: The toad who won't
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a small round house with mud walls, daytime. The walls are padded all over with stuffed moss and old cushions nailed in place. One armchair facing the wall, a small table with a single cup on it, a woven rug. The round window is plugged with moss and only a thin line of light comes through. A row of extra cushions stacked by the door. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the door at the bottom edge, no other way out. Characters/props: The toad in the armchair facing the wall.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence.


## Queue section: Hub 1: Monarch's Wallow village (the festival village)

### 33. `h1_approach_afternoon_01` — The boardwalk approach
`playable` · time: afternoon (light wording near-tested) · place: Monarch's Wallow village · canon tag: mixed
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long raised boardwalk of grey planks on posts crossing open marsh toward a village on a clearing of dry land, afternoon. At the end of the boardwalk, where the planks meet solid ground, stands an arch woven from reeds, hung with strings of triangular cloth bunting. Beyond the arch, round thatched huts on dry grassy ground. Reeds and pools on both sides of the boardwalk. Mist low on the water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, hanging branches, vines or bunting, the arch or gate, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: festive and busy-looking even without people; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, hanging branches, vines or bunting, the arch or gate, buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, arch, building, hanging foliage, reeds, wooden post.

### 34. `h1_approach_dusk_01` — The approach at dusk
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: mixed
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long raised boardwalk of grey planks on posts crossing a marsh toward a village on a clearing of dry land, dusk. Small round lights hang from the boardwalk posts every few metres. A wooden arrow sign nailed to a post is left blank. At the far end, a reed arch hung with bunting where the boardwalk meets the grass, and behind it round thatched huts with lit windows. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost, posts or poles, hanging branches, vines or bunting, the arch or gate), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost, posts or poles, hanging branches, vines or bunting, the arch or gate.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, arch, building, hanging foliage, reeds, wooden post.
- Text on screen (exact): "FESTIVAL THIS WAY". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 35. `h1_gate_dusk_01` — Through the arch, a first glimpse of the Organ
`reveal` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: mixed
Beat: The festival village
```
An entrance arch woven from thick reeds standing where a boardwalk meets dry grassy ground, dusk. Strings of triangular cloth bunting hang from it, and small round lights are tucked into the weave. Through the arch, a lane between round thatched huts leads to a wide open courtyard, and at the far end of the lane, lying in a very shallow pond, rises the curved back of a huge sleeping creature made of reeds and pale bones, with tall bone pipes standing up from it. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still through the arch, not a playable screen.

### 36. `h1_courtyard_day_01` — Village centre, main screen
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village on a clearing of dry land in a marsh, daytime. A large open courtyard of packed earth and flat stones fills the centre, ringed by round thatched huts with walls of woven reed and mud. In the middle of the courtyard is a large pond of very shallow clear water, with water lilies and a low stone edge. Lying in the middle of the pond is a huge sleeping creature the size of a house, the shallow water only lapping around its belly and legs: made of tangled reeds and long pale hollow bones, with bone pipes of different lengths standing up from its back like the pipes of an organ, its large eyes closed. Strings of small hanging lanterns made from seed pods run between the huts. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Characters/props: Villagers on the flagstones round the pond's edge, never in the water. The Organ lies in the pond as part of the set.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, lantern, pillar, reeds, rock.
- Variant **restored** (`h1_after_courtyard_dawn_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dawn. Add a fresh flower garland over one bone pipe, festival bunting half taken down and folded on the flagstones, lanterns glowing faintly, and mist on the marsh beyond the huts.

### 37. `h1_courtyard_dusk_01` — Village centre at dusk
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village courtyard of packed earth and flat stones on a clearing in a marsh, dusk, ringed by round thatched huts with lit windows. Strings of glowing seed-pod lanterns run between the huts. In the middle of the courtyard, a large pond of very shallow water with a low stone edge and water lilies. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature made of tangled reeds and pale hollow bones sleeps, bone pipes of different lengths standing up from its back like an organ, a faint wisp of breath coming from the top of one pipe. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Characters/props: Villagers on the flagstones round the pond's edge, never in the water. The Organ lies in the pond as part of the set.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, lantern, pillar, reeds, rock.

### 38. `h1_courtyard_night_01` — Village centre at night
`playable` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village courtyard on a clearing in a marsh at night. All the seed-pod lanterns strung between the round thatched huts are lit, and their reflections lie on a large pond of very shallow water in the middle of the courtyard. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of tangled reeds and pale hollow bones sleeps, its bone pipes standing up from its back like an organ, lantern light catching their tops. Stars above, mist at the edges of the clearing where the marsh begins. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: festive and busy-looking even without people; hushed and still. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed. Characters/props: A few villagers out late by the pond's edge. The Organ lies in the pond as part of the set.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, lantern, pillar, reeds.
- Variant **hypnotised** (`h1_hyp_courtyard_night_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Put out every lantern and leave a few hanging broken. Make the creature in the pond rise up onto its legs, standing in the shallow water, eyes open with purple spiral swirls, purple mist venting from its bone pipes. Tint the pond water faintly purple. Darken the hut windows.

### 39. `h1_courtyard_overhead_day_01` — Layout or map shot of the whole hub
`layout` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival village
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A round village on a clearing of dry land in a marsh, seen from high above in the daytime. A large open courtyard of packed earth and flat stones in the centre. A large pond of very shallow water fills the middle of the courtyard, and lying curled up in the middle of the pond, the water barely covering its legs, is a huge creature of reeds and pale bones with bone pipes standing up from its back. Round thatched huts ring the courtyard, with narrow lanes leading out between them like spokes. A big tree on one side, a bandstand on another. Boardwalks lead off from the clearing's edge across the open marsh. Route readable as a clear lighter-coloured ground surface against its surroundings: the lanes leaving the courtyard like spokes are the routes out. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the whole hub. The lanes leaving the courtyard like spokes are the routes out.

### 40. `h1_organ_low_dusk_01` — The sleeping giant, close to its scale
`reveal` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival village
```
Looking across a pond of very shallow water at dusk from just above the surface. Filling the middle of the frame, lying in the shallow water with it lapping around its belly and legs, a huge sleeping creature made of tangled reeds and long pale hollow bones, bone pipes of different heights standing up from its back like the pipes of an organ, one large eye closed, small water lilies floating around it. Behind it, round thatched huts with lit windows and strings of glowing seed-pod lanterns. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still of the sleeping Organ, not a playable screen.

### 41. `h1_organ_close_day_01` — Close on the sleeping face, for the tiptoe quest or an intro beat
`insert` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: canon · close-up
Beat: The festival village
```
Close view of the head of a huge sleeping creature lying in the very shallow water of a pond, daytime. The head is made of woven reeds and pale bone, with one large closed eye, a long bone snout resting in the shallow water with ripples around it, reeds growing between the bones like hair. A dragonfly sits on the closed eyelid. A small stone-edged bank of the pond in the foreground. Lighting: bright daylight, blue sky with white clouds. Mood: a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an insert, a close detail of the Organ's face.

### 42. `h1_quiet_signs_day_01` — Pond edge with signs
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The low stone edge of a large pond of very shallow water in a village courtyard, daytime. Small hand-painted wooden signs on short posts stand along the edge every few metres, each reading (left blank) Straw mats laid on the flagstones along the path as padding. In the pond behind the signs, the reed-and-bone flank of a huge sleeping creature lying in the shallow water. Round thatched huts across the courtyard. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the flagstone path round the pond. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the left edge and leaves at the right edge along the flagstone path round the pond.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, reeds, rock, wooden post.
- Text on screen (exact): "SHHH. ORGAN SLEEPING.". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 43. `h1_courtyard_north_day_01` — Courtyard, north side
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The north side of a village courtyard of packed earth and flat stones on a clearing in a marsh, daytime. A curved row of round thatched huts with walls of woven reed and mud, round doors and flower boxes of marsh flowers under the windows. Seed-pod lanterns hang between them. Along the near side, the low stone edge of a pond of very shallow water with water lilies, and the tips of tall bone pipes from a creature lying in the pond. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the pond side; leaves by the left and right edges along the curve of huts. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the bottom edge from the pond side; leaves by the left and right edges along the curve of huts. Characters/props: Villagers at their round doors.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, building, lantern, pillar, reeds, rock.

### 44. `h1_courtyard_south_afternoon_01` — Courtyard, south side
`playable` · time: afternoon (light wording near-tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The south side of a village courtyard on a clearing in a marsh, afternoon. Between two round thatched huts a wide gap opens onto a lane. Barrels and a coil of rope stacked against one hut's wall. A small rowing boat turned upside down on the flagstones beside the low stone edge of a pond of very shallow water. In the pond, the reedy tail of a huge sleeping creature trails in the shallow water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the top edge from the pond and leaves through the gap between the huts at the bottom edge, onto the lane. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the top edge from the pond and leaves through the gap between the huts at the bottom edge, onto the lane.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: paved lane, building, fence, rock.

### 45. `h1_lane_washing_day_01` — Side street
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow lane of packed earth between two rows of round thatched huts in a village on a clearing in a marsh, daytime. Washing lines strung across the lane overhead with small cloths and tiny jackets hanging on them. Flower pots on the doorsteps. At the end of the lane, a glimpse of a sunlit courtyard and the tall bone pipes of a creature lying in a pond. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge into the courtyard. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, pipes or pillars), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge into the courtyard.
- Pip walks behind (guess from the scene text): buildings and stalls, pipes or pillars.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, pillar.

### 46. `h1_lane_washing_dusk_01` — Same side street at dusk
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow lane of packed earth between round thatched huts at dusk. Washing lines overhead with small cloths drying. Windows lit. A string of seed-pod lanterns glows along the eaves. At the end of the lane, a courtyard with a shallow pond reflecting the lights, and the dark outline of bone pipes standing up from a huge sleeping shape. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge into the courtyard. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge into the courtyard.
- Pip walks behind (guess from the scene text): buildings and stalls, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, lantern, pillar.
- Variant **hypnotised** (`h1_hyp_lane_night_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to night. Put out every lantern and window. Add low purple mist rolling along the ground at ankle height, doors left open, and a purple glow at the end of the lane with the silhouette of a huge creature standing in the courtyard.

### 47. `h1_lane_barrels_day_01` — Back lane, crooked and cluttered
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A crooked back lane behind a row of round thatched huts in a village on a clearing in a marsh, daytime. Rain barrels under the eaves, stacked clay pots, a wheelbarrow with a wonky wheel, fishing nets hung to dry on a fence. The lane bends out of sight. Over the hut roofs, the tops of tall pale bone pipes stick up from the courtyard beyond. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and bends out of sight at the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, buildings and stalls, pipes or pillars), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the bottom edge and bends out of sight at the right edge.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, buildings and stalls, pipes or pillars.
- `/occlusion` SAM 3 terms to try: paved lane, building, fence, pillar.

### 48. `h1_marsh_edge_boardwalk_day_01` — Where the dry clearing ends and the marsh begins
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a village on a clearing of dry land, daytime. The grass ends at a low bank and a plank boardwalk on posts carries on out across the marsh. A row of round thatched huts stands back from the bank. Crates, a rowing boat and fishing nets on the grass by the boardwalk's start. Reeds and pools beyond. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the bank; the boardwalk leaves from the top edge out across the marsh. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, buildings and stalls, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge along the bank; the boardwalk leaves from the top edge out across the marsh.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, buildings and stalls, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building, grassy bank, reeds, wooden post.

### 49. `h1_squirrel_tree_day_01` — Side area, the squirrels' tree
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An enormous old tree growing at the edge of a village courtyard on a clearing in a marsh, daytime. Its trunk has round doors and little windows cut into it at several heights, with rope ladders, small balconies and rope bridges linking them. Bunting strung between its branches. A ring of flat stones around the base of the trunk. Round thatched huts nearby. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and loops round the ring of stones at the trunk's foot; a dead end on the ground. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and loops round the ring of stones at the trunk's foot; a dead end on the ground. Characters/props: Squirrels in the trunk's doorways and on its balconies.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: footbridge, building, hanging foliage, rock, tree trunk.

### 50. `h1_squirrel_tree_dusk_01` — Looking up the squirrel tree at dusk
`reveal` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Looking up the trunk of an enormous old tree at dusk. Round doors and small lit windows cut into the trunk at many heights, rope ladders and tiny balconies, rope bridges running out to other trees. Seed-pod lanterns hang from the branches. The sky above the branches is deep orange. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still up the trunk, not a playable screen.

### 51. `h1_frog_homes_day_01` — Side street at the clearing's edge
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The marshy edge of a village clearing, daytime. A row of big hollow logs lies along the bank where the grass meets the water, with round doors cut into their ends and little chimneys poking out of the top. Each has a lily-pad doorstep floating in front. A path of flat stones runs behind them. Reeds and a pool. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the flat-stone path behind the log homes. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the flat-stone path behind the log homes. Characters/props: Frog folk on their lily-pad doorsteps.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: dirt path, grassy bank, reeds, rock.

### 52. `h1_fairy_nooks_dusk_01` — Side street, fairy homes
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A tall dense wall of reeds at the edge of a village clearing at dusk. Dozens of tiny alcoves are hollowed out of the reed wall at different heights, each with a miniature doorway, some with a soft glow inside. A path of flat stones runs along the foot of the wall. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the stone path at the foot of the reed wall. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the stone path at the foot of the reed wall. Characters/props: Fairies at the doorways of the glowing alcoves.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, fence, reeds, rock.

### 53. `h1_bandstand_day_01` — The band's spot, before tuning (B14 quest 1)
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village; Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A round open wooden bandstand on the edge of a village courtyard, daytime, raised on a low stone base with a pointed reed-thatch roof, facing a shallow pond. On its floor: a row of reed pipes on a stand, two drums made from hollow logs (one with its drum skin torn), a stringed instrument with one string missing, and a stack of chairs. Seed-pod lanterns hang from the roof edge. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the flagstones; the bandstand is a dead end facing the pond. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge onto the flagstones; the bandstand is a dead end facing the pond. Characters/props: Fennick Glissade and the band on the bandstand.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: paved lane, floor, building, lantern, pillar, reeds, rock.
- Variant **hypnotised** (`h1_hyp_bandstand_night_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to night. Put out the lanterns. Scatter the instruments dropped across the floor, hang torn streamers from the roof, and add purple-black sludge creeping up one post. Faint purple light from the courtyard.

### 54. `h1_market_day_01` — Village market lane
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide lane of packed earth leading off a village courtyard on a clearing in a marsh, daytime, lined with small wooden stalls with reed awnings. Stalls hold baskets of berries, coils of rope, clay pots, folded cloth and small carved things. Bunting strung overhead between the round thatched huts behind the stalls. No ice cream on any stall. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the courtyard and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, hanging branches, vines or bunting, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the courtyard and leaves at the top edge. Characters/props: Stallholders behind the stalls (generic).
- Pip walks behind (guess from the scene text): reeds along the path edges, hanging branches, vines or bunting, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, hanging foliage, reeds.

### 55. `h1_back_jetty_dusk_01` — Village edge, where the Organ's protection ends
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooden jetty at the back of a village on a clearing in a marsh, dusk, reaching out from the grassy bank into open marsh. The seed-pod lanterns along the jetty stop at its end. Beyond the last lantern the open marsh is dark, with low thick mist and a faint purple tint on the horizon. Behind the jetty, the lit village. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the village; the jetty runs out and stops at the top edge. A dead end: the marsh beyond is off limits. Frame the walkable ground with taller things nearer the camera than the ground's edge (banks, bushes and tall grass, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the village; the jetty runs out and stops at the top edge. A dead end: the marsh beyond is off limits.
- Pip walks behind (guess from the scene text): banks, bushes and tall grass, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: grassy bank, lantern.

### 56. `h1_hut_interior_day_01` — A marsh folk home interior
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a round thatched hut, daytime. Walls of woven reed and mud and a pointed thatched ceiling with beams. A round window looking out onto a courtyard. A small clay stove, a table with three stools, hammocks hung along one side, shelves of clay jars, a woven rug on a packed earth floor. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the door at the bottom edge, no other way out. Characters/props: Whoever lives here, by the stove or the table.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: floor, reeds.

### 57. `h1_hut_interior_night_01` — Interior variant at night
`playable` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a round thatched hut at night. A seed-pod lantern hangs from the ceiling beam. A clay stove with a small fire. Hammocks along one wall, a table with a cloth and two cups. Through a round window, a courtyard with lanterns and the dark outline of tall bone pipes. Shelves of jars and bundles of dried reeds. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: warm lamp and candle light, soft deep-blue shadows. Mood: festive and busy-looking even without people. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: an interior: enters through the door at the bottom edge, no other way out. Characters/props: Whoever lives here, by the stove or the table.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: floor, fence, lantern, pillar, reeds.

### 58. `h1_festival_dusk_01` — Festival main screen
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival, where the dread starts
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A festival in a village courtyard on a clearing in a marsh, dusk. Bunting criss-crosses the courtyard on long strings from hut to hut. Small wooden game stalls with striped reed awnings stand around the courtyard. Seed-pod lanterns glow everywhere. A decorated bandstand on one side. In the middle, a large pond of very shallow water with a rope barrier around its stone edge, and lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of reeds and pale bones sleeps with bone pipes standing up from its back, a garland of flowers draped carefully over one pipe. Walkable ground, one clear continuous surface with nothing tall standing on it: the festival hub. Lanes leave between the huts by all four edges; the path rings the roped-off pond. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, hanging branches, vines or bunting, buildings and stalls, rocks, pipes or pillars), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the festival hub. Lanes leave between the huts by all four edges; the path rings the roped-off pond. Characters/props: Visitors at the game stalls and along the rope barrier, the band on the bandstand, the squirrel committee (Nutley, Pellicott, Twitch) in the middle of it all.
- Pip walks behind (guess from the scene text): reeds along the path edges, hanging branches, vines or bunting, buildings and stalls, rocks, pipes or pillars.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, hanging foliage, lantern, pillar, reeds, rock.

### 59. `h1_festival_dusk_02` — Festival from the opposite side
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival, where the dread starts
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A festival in a village courtyard at dusk, seen across a pond of very shallow water toward a decorated bandstand. Lying in the shallow water between, the reedy back of a huge sleeping creature with bone pipes standing up from it. Paper streamers and bunting hang from the bandstand's thatched roof. Game stalls with striped awnings stand around the courtyard on either side. Seed-pod lanterns reflect on the water. A rope barrier runs around the pond's stone edge. Walkable ground, one clear continuous surface with nothing tall standing on it: the festival hub from the other side: the path rings the pond, lanes leave at the left and right edges, the bandstand is across the pond at the top. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the festival hub from the other side: the path rings the pond, lanes leave at the left and right edges, the bandstand is across the pond at the top. Characters/props: The band on the bandstand; visitors at the stalls on both sides.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, buildings and stalls, rocks, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, hanging foliage, lantern, pillar, rock.

### 60. `h1_festival_night_01` — Festival at night
`playable` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival, where the dread starts
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A festival in a village courtyard on a clearing in a marsh at night. Hundreds of seed-pod lanterns on lines strung over a large pond of very shallow water. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of reeds and pale bones sleeps, lantern light on its bone pipes. Game stalls around the courtyard with their awnings lit from inside. The bandstand is decorated with streamers. Stars overhead. Walkable ground, one clear continuous surface with nothing tall standing on it: the festival hub. Lanes leave between the huts by all four edges; the path rings the pond. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: festive and busy-looking even without people. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: the festival hub. Lanes leave between the huts by all four edges; the path rings the pond. Characters/props: Visitors at the lit stalls and round the pond; the band on the bandstand.
- Pip walks behind (guess from the scene text): reeds along the path edges, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, lantern, pillar, reeds.
- Variant **wrecked** (`h1_hyp_festival_night_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Wreck the festival: tip the stalls over, tear the awnings, scatter prizes, snap the bunting into the pond, break the rope barrier, trample a flower garland at the water. Put out every lantern. Add a purple glow rising from the pond.

### 61. `h1_festival_games_dusk_01` — A game stall area
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The festival, where the dread starts
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A row of festival game stalls on the flagstones of a village courtyard at dusk. One stall has a line of lily pads floating in a shallow trough with numbers painted on them. One stall has a ring-toss game with upright reeds as targets. One has a stack of hollow nut shells to knock down with a ball. Prize shelves with small carved frogs and cloth bunting. Lanterns overhead. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the row of stalls. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, hanging branches, vines or bunting, buildings and stalls, rocks, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the row of stalls. Characters/props: A stallholder behind each stall; players in front.
- Pip walks behind (guess from the scene text): reeds along the path edges, hanging branches, vines or bunting, buildings and stalls, rocks, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: paved lane, building, hanging foliage, lantern, reeds, rock.

### 62. `h1_festival_gate_dusk_01` — Where the affected visitors arrive (the dread starts)
`playable` · time: dusk (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The festival, where the dread starts
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The entrance arch of woven reeds at the edge of a village clearing at dusk, where a boardwalk from the marsh meets the grass, hung with festival bunting and small lights. Inside the arch, the lit festival. Outside the arch, the boardwalk leads away across the marsh into low mist that has a faint purple tint. Two of the lights on the arch are dim. A few muddy footprints lead off the boardwalk onto the grass. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the festival and leaves through the arch onto the boardwalk at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, hanging branches, vines or bunting, the arch or gate), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the festival and leaves through the arch onto the boardwalk at the top edge. Characters/props: The first swirl-eyed visitors coming in off the boardwalk.
- Pip walks behind (guess from the scene text): reeds along the path edges, hanging branches, vines or bunting, the arch or gate.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, arch, hanging foliage, reeds.

### 63. `h1_barrow_course_afternoon_01` — Barrow race course layout
`layout` · time: afternoon (light wording near-tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Festival barrow race
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A race course seen from high above, afternoon, running in a loop around the outside of a round village on a clearing in a marsh. The track is made of planks and packed mud, with wooden ramps over two narrow channels, a puddle section and a tight bend around a big tree. A start and finish line of painted planks with bunting on two poles. Little wooden stands for spectators along one side. Route readable as a clear lighter-coloured ground surface against its surroundings: the loop round the village is the route. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the race course. The loop round the village is the route.

### 64. `h1_sq_reed_bed_day_01` — Quest 1, cutting a fresh reed
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A dense reed bed at the edge of a village clearing in a marsh, daytime. One clump of reeds in the middle stands taller and greener than the rest, with thick hollow stems. A narrow trampled path leads into the reeds from the grass. A small wooden stool and a bundle of already-cut dry reeds tied with twine by the path. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge from the grass; the trampled path leads into the reeds and stops at the tall green clump. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge from the grass; the trampled path leads into the reeds and stops at the tall green clump.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, reeds.

### 65. `h1_sq_squirrel_nest_day_01` — Quest 1, the nest with the pinched string
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. High in the branches of a big tree in a marsh, daytime. A large round squirrel nest of twigs and moss sits in a fork of the branches, with a long shiny instrument string woven through it in loops, one end dangling down. A rope bridge leads to the nest from another branch. Thatched village roofs and a courtyard far below. Walkable ground, one clear continuous surface with nothing tall standing on it: enters along the rope bridge at the left edge; a dead end at the nest. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters along the rope bridge at the left edge; a dead end at the nest.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: footbridge, hanging foliage, tree trunk.

### 66. `h1_sq_drying_frames_day_01` — Quest 1, the new drum skin
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A sunny patch of grass at the edge of a village clearing in a marsh, daytime. Wooden frames stand in a row, each with a giant round lily leaf stretched tight and drying across it like a drum skin. Pegs around the edge of each frame. A bucket of water and a coil of twine on the grass. Reeds and open pools behind. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the grass in front of the frames. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the grass in front of the frames.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: reeds.

### 67. `h1_sq_tadpole_reeds_day_01` — Quest 2, hide-and-seek area A
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A maze of shallow clear pools divided by narrow banks of reeds at the edge of a village clearing in a marsh, daytime. Lily pads, water weed, smooth pebbles on the pool floors. Narrow mud paths wind between the pools. The reeds are tall enough to hide what is in the next pool. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the mud paths wind between the pools and leave at the left, top and right edges. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the mud paths wind between the pools and leave at the left, top and right edges. Characters/props: One tadpole hiding in a pool.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, floor, reeds.

### 68. `h1_sq_tadpole_reeds_day_02` — Quest 2, hide-and-seek area B
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A shallow pool among reeds in a marsh, daytime. A half-sunk upturned clay pot lies on the pool floor with an opening facing out. Lily pads overhead cast round shadows on the water. A fallen reed bundle makes a little bridge across one corner. Reeds all around. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; a dead end at the pool. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; a dead end at the pool. Characters/props: A tadpole in the upturned clay pot.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: footbridge, floor, reeds.

### 69. `h1_sq_tadpole_reeds_day_03` — Quest 2, hide-and-seek area C
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow channel of shallow water in a marsh, daytime, overhung by low reeds on both sides so it forms a green tunnel. The water is clear, with stones and roots on the bottom. A round water lily floats near the far end. A plank laid across the channel at the near end. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge over the plank; a dead end where the reeds close over the channel. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge over the plank; a dead end where the reeds close over the channel. Characters/props: A tadpole by the water lily at the far end.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, reeds, rock.

### 70. `h1_sq_bunting_tree_day_01` — Quest 3, the bunting stuck up a tree
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A lone tall thin tree standing on a hummock in an open marsh, daytime. A long piece of triangular cloth bunting is tangled in its top branches, well out of reach, fluttering. The trunk is smooth with no low branches. Pools and reeds around the hummock. A stepping-stone path leads to it. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the stepping stones; a dead end at the tree. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks, hanging branches, vines or bunting, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge along the stepping stones; a dead end at the tree. Characters/props: Mr Teeterlow, if he comes, stays at the bottom of the stepping stones.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks, hanging branches, vines or bunting, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, stepping stones, hanging foliage, reeds, rock, tree trunk.

### 71. `h1_sq_bunting_reeds_day_01` — Quest 3, bunting scattered in the reeds
`playable` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An open marsh in the daytime. Short pieces of triangular cloth bunting are snagged across the reeds, one on a cattail, one floating on a lily pad, one draped over a leaning wooden post in the middle of a pool. A plank path winds between them. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the plank path winds up to the top edge past the snagged bunting. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, cattails, posts or poles, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the plank path winds up to the top edge past the snagged bunting.
- Pip walks behind (guess from the scene text): reeds along the path edges, cattails, posts or poles, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, cattails, hanging foliage, reeds, wooden post.

### 72. `h1_sq_tiptoe_route_day_01` — Quest 5, the stealth route past the Organ
`layout` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A village courtyard of flat stones seen from high above, daytime. A large pond of very shallow water fills the middle, and lying in the middle of the pond, the water barely covering its legs, a huge creature of reeds and pale bones sleeps, bone pipes standing up from its back. A path of flagstones runs around the pond's low stone edge. Some flagstones along the path are loose and tilted, with a few scattered pebbles and dry twigs between them. A stall stacked with clay pots and a wooden crate at one end of the path, a bandstand at the other. Route readable as a clear lighter-coloured ground surface against its surroundings: the flagstone path round the pond, from the pot stall to the bandstand, is the route. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the stealth route. The flagstone path round the pond, from the pot stall to the bandstand, is the route.

### 73. `h1_sq_tiptoe_route_day_02` — Quest 5, the tense close pass
`reveal` · time: day (light wording tested) · place: Monarch's Wallow village · canon tag: invented
Beat: Win the village over
```
Looking along a flagstone path at the stone edge of a pond of very shallow water, daytime, from just above the ground. Some flagstones ahead are loose and tilted, with dry twigs across them. Right beside the path, filling the side of the frame, lies the huge sleeping flank of a creature made of reeds and pale bones, lying in the shallow water with ripples around it, one bone pipe arching high overhead. Small (left blank) signs on posts along the path. Lighting: bright daylight, blue sky with white clouds. Mood: a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, signs and banners left blank (text goes on in the engine or Affinity).
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still of the close pass, not a playable screen.
- Text on screen (exact): "SHHH". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 74. `h1_hyp_courtyard_night_02` — Looking up at the hypnotised Organ
`reveal` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The murk push (hub 1 finale)
```
Looking up from the stone edge of a very shallow pond at night. Towering above, a huge creature of tangled reeds and pale hollow bones stands on its legs in the shallow water, purple mist pouring from the tops of its tall bone pipes into the dark sky. Its two large eyes have purple spiral swirls. The water at the bottom of the frame reflects the purple light. The outlines of dark thatched huts and unlit lanterns behind. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people; hushed and still; a heavy, sleepy hush. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still up at the hypnotised Organ, not a playable screen.

### 75. `h1_hyp_pond_edge_night_01` — The pond edge overrun
`playable` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The murk push (hub 1 finale)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The flagstone edge of a shallow pond in a village courtyard at night. The lanterns on posts along the edge are dark. Puddles of purple-black sludge lie across the flagstones and trail into the water. The (left blank) signs lean crooked or lie face down. Faint purple light from the pond and from the mist overhead. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the flagstone path round the pond. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, railings, fences, walls or hedges, rocks, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people; hushed and still; a heavy, sleepy hush. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the left edge and leaves at the right edge along the flagstone path round the pond. Characters/props: Murk creatures in the sludge puddles on the flagstones.
- Pip walks behind (guess from the scene text): posts or poles, railings, fences, walls or hedges, rocks, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, fence, lantern, rock, wooden post.
- Text on screen (exact): "SHHH. ORGAN SLEEPING.". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 76. `h1_hyp_village_edge_night_01` — The murk breaking in at the jetty
`playable` · time: night (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The murk push (hub 1 finale)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooden jetty at the back of a village on a clearing in a marsh at night. A tide of purple-black sludge with lumpy shapes in it is pouring up out of the marsh, over the end of the jetty and onto the grassy bank toward the huts. The lanterns along the jetty have gone out from the far end inward; only the nearest two still glow, dimly. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h1_back_jetty_dusk_01: enters at the bottom edge from the village; the jetty runs out to the top edge, where the murk is coming in. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, banks, bushes and tall grass, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h1_back_jetty_dusk_01: enters at the bottom edge from the village; the jetty runs out to the top edge, where the murk is coming in. Characters/props: Murk creatures coming up over the end of the jetty.
- Pip walks behind (guess from the scene text): buildings and stalls, banks, bushes and tall grass, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: building, grassy bank, lantern.

### 77. `h1_after_smoke_horizon_dawn_01` — Hint 2 payoff, smoke trails heading off
`reveal` · time: dawn (light wording untested) · place: Monarch's Wallow village · canon tag: canon
Beat: The murk push (hub 1 finale); Walking on: he can't not help
```
Looking out over an open marsh at dawn from the end of a village jetty. Several thin trails of purple smoke drift across the sky above the reeds from different directions, all heading the same way, toward one point on the flat horizon. The marsh below is still, with mist on the pools. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still of the smoke trails, not a playable screen.

### 78. `h1_exit_boardwalk_dawn_01` — Leaving hub 1, the road out
`playable` · time: dawn (light wording untested) · place: Monarch's Wallow village · canon tag: invented
Beat: The murk push (hub 1 finale); Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long plank boardwalk leading away from the grassy edge of a village clearing at dawn, out across open marsh toward the horizon. A wooden signpost at the start of the boardwalk with one blank arm pointing out along it. Behind, the village's thatched roofs and a few lanterns. Ahead, reeds, pools and low mist. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the village and leaves along the boardwalk at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: festive and busy-looking even without people; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the village and leaves along the boardwalk at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, lantern, reeds, wooden post.


## Queue section: Road, hub 1 to hub 2 (three routes)

### 79. `r12_leave_morning_01` — First screen out of hub 1
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long plank boardwalk on posts crossing open marsh, morning. Far behind, a small village of round thatched huts on a dry clearing, with the tall pale tips of bone pipes just visible over its roofs. Ahead, the boardwalk runs on into reeds and pools with low mist. A single seed-pod lantern hangs from the last post nearest the village; the posts beyond have none. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the village and leaves along the boardwalk at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: festive and busy-looking even without people; hushed and still. Avoid: no people or other creatures except the set piece named in the scene, no lettering.
```
- Walkable: enters at the bottom edge from the village and leaves along the boardwalk at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, buildings and stalls, pipes or pillars, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building, lantern, pillar, reeds, wooden post.

### 80. `r12_leave_midday_01` — First sign the murk is thicker out here
`playable` · time: midday (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A plank boardwalk on posts crossing open marsh, midday. The planks are dry and grey. Halfway along, a puddle of purple-black sludge lies across two planks and drips between them into the water. A few reeds beside it are wilted and grey. Open pools and reeds on both sides, a flat horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the boardwalk, past the sludge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the boardwalk, past the sludge. Characters/props: Murk creatures by the sludge puddle.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, reeds, wooden post.

### 81. `r12_fork_morning_01` — The fork, where the three routes split
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small dry island of grass in a marsh, morning, where three paths split. To the left, a wide raised path of old flat stones runs off across open marsh. Straight ahead, a narrow mud path leads into a wood of trees standing in water. To the right, a line of huge lily pads big enough to stand on leads out across open shallow water. In the middle of the island stands a crooked wooden signpost with three arms, reading (left blank), (left blank) and (left blank). Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the island. Three routes leave: the stone causeway by the left edge, the mud path into the wood by the top edge, the lily pads by the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (the signpost, tree trunks, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge onto the island. Three routes leave: the stone causeway by the left edge, the mud path into the wood by the top edge, the lily pads by the right edge.
- Pip walks behind (guess from the scene text): the signpost, tree trunks, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, rock, tree trunk, wooden post.
- Text on screen (exact): "THIS WAY / THAT WAY / NOT THAT WAY". Generate the sign blank; add the words in the engine or Affinity. Planning's call.
- Variant **dusk** (`r12_fork_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk. Add two thin trails of purple smoke crossing the sky, heading the same way.

### 82. `r12_fork_overhead_day_01` — Map shot of the three routes
`layout` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A marsh seen from high above in the daytime. A small grassy island in the lower middle of the frame with a signpost on it. From the island, three routes lead away toward the top of the frame: on the left a long raised stone causeway across open marsh, in the middle a dense wood of trees standing in water, on the right a wide stretch of open shallow water dotted with lines of giant lily pads. At the top of the frame all three meet at a wide flat of mud and channels. Route readable as a clear lighter-coloured ground surface against its surroundings: . Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the three routes, from the island at the bottom to the mud flats at the top.

### 83. `r12_a_causeway_morning_01` — Route A, straight stretch
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide raised path of old flat stones running straight across open marsh, morning. The stones are worn smooth and moss grows in the cracks between them. Every so often a short square stone post stands at the path's edge with a notch carved in its top. Reeds and still pools on both sides. Low mist on the water. Flat horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: route A, first screen: enters at the right edge from the fork and turns to leave along the causeway at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route A, first screen: enters at the right edge from the fork and turns to leave along the causeway at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, reeds, rock, wooden post.

### 84. `r12_a_causeway_midday_01` — Route A, collapsed section
`playable` · time: midday (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A raised path of old flat stones across a marsh, midday. Ahead, a section of the path has collapsed into the water, leaving a gap of dark water between two broken edges. Three long planks have been laid across the gap side by side, one of them cracked. Fallen stones lie under the water on either side. Reeds, pools, open sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge, crosses the collapsed section on the planks, and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, crosses the collapsed section on the planks, and leaves at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, reeds, rock.

### 85. `r12_a_causeway_afternoon_01` — Route A, murk on the path (fight screen)
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A raised path of old flat stones across a marsh, afternoon. Several puddles of purple-black sludge lie across the stones, one of them large enough to cover the whole width of the path. One of the short square stone posts at the path's edge has toppled over into the reeds. The reeds nearest the sludge are wilted and grey. Pools on both sides. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the causeway, through the sludge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, posts or poles, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the causeway, through the sludge. Characters/props: Murk creatures in the sludge across the path (a fight screen).
- Pip walks behind (guess from the scene text): reeds along the path edges, posts or poles, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, reeds, rock, wooden post.

### 86. `r12_a_tower_stump_dusk_01` — Route A, landmark
`playable` · time: dusk (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A raised path of old flat stones passing a ruined round stone tower at dusk. Only the bottom of the tower is left, about two storeys high, with no roof. An arched doorway faces the path and a small niche is cut into the wall beside it with a stub of candle in it. Ivy and reeds grow up the stones. Open marsh all around. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the causeway, past the ruined tower; its doorway is a side room. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the causeway, past the ruined tower; its doorway is a side room.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, fence, reeds, rock.

### 87. `r12_a_boulder_door_afternoon_01` — Route A, oddity at a bend
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented · mystery
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A raised path of old flat stones bending around a huge round grey boulder in a marsh, afternoon. In the side of the boulder is a small round wooden door with a brass knocker and a doormat in front of it. A tiny window with a curtain sits above the door. No chimney, no path to it other than the causeway. Reeds and pools around the boulder's base. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and bends round the boulder to leave at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and bends round the boulder to leave at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, reeds, rock.

### 88. `r12_a_causeway_night_01` — Route A at night, smoke overhead
`playable` · time: night (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide raised path of old flat stones running across open marsh at night. Short square stone posts along its edge. Several thin trails of purple smoke drift across the starry sky above, all heading the same way toward one point on the horizon. Black pools on either side reflect the stars and the purple trails. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the causeway. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the causeway.
- Pip walks behind (guess from the scene text): posts or poles, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, rock, wooden post.

### 89. `r12_b_wood_edge_morning_01` — Route B, entering the wood
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a wood standing in water, morning. Open marsh in the foreground gives way to tall trees with grey trunks rising straight out of still dark water. A narrow mud path leads in between the first trunks and then becomes a walkway of tree roots. Hanging moss drapes from the lower branches. Inside the wood, it gets darker quickly. Walkable ground, one clear continuous surface with nothing tall standing on it: route B, first screen: enters at the bottom edge from the fork and leaves into the wood at the top edge along the root walkway. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route B, first screen: enters at the bottom edge from the fork and leaves into the wood at the top edge along the root walkway.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: dirt path, hanging foliage, tree trunk.

### 90. `r12_b_root_bridges_midday_01` — Route B, root walkways
`playable` · time: midday (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a wood of trees standing in still dark water, midday. Thick tree roots arch out of the water and join up from trunk to trunk, forming a winding walkway just above the surface. A few shafts of daylight come down through the canopy onto the water. Hanging moss. A fallen branch lies across one of the root arches. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and winds along the root arches to leave at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting, the arch or gate), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and winds along the root arches to leave at the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting, the arch or gate.
- `/occlusion` SAM 3 terms to try: floor, arch, hanging foliage, tree trunk.

### 91. `r12_b_dark_hollow_day_01` — Route B, the dark stretch where Firefly's light is needed
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Deep inside a wood of trees standing in water, daytime. The canopy is closed overhead and almost no light reaches the ground. Only the nearest roots of a winding root walkway are visible; beyond them the walkway disappears into darkness. A few drops of water glint on the hanging moss. Small pairs of pale eyes reflect from between the trunks in the dark. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the root walkway runs into the dark and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the root walkway runs into the dark and leaves at the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: floor, hanging foliage, tree trunk.

### 92. `r12_b_sock_trees_afternoon_01` — Route B, oddity
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented · mystery
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A part of a wood where the trees standing in the water are all dead, grey and leafless, afternoon. From one low branch of every tree hangs a single sock, each one different: striped, spotted, long, short, one with a hole in the toe. No pairs. A root walkway winds between the trees. Still dark water, a little mist. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and winds between the dead trees to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and winds between the dead trees to the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, tree trunk.

### 93. `r12_b_giant_trunk_dusk_01` — Route B, fallen giant as a bridge over murk
`playable` · time: dusk (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a wood standing in water at dusk. An enormous fallen tree trunk lies across a wide channel as a bridge, its bark peeling and moss along its top. The water in the channel beneath is covered in purple-black sludge, with bubbles rising through it. Root walkways lead up to each end of the trunk. Hanging moss, last orange light through the branches. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the fallen trunk over the sludge to leave at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: warm lamp light with a little blue evening light at the windows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the fallen trunk over the sludge to leave at the top edge. Characters/props: Murk creatures in the sludge below the trunk.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: floor, hanging foliage, tree trunk.

### 94. `r12_b_wood_exit_morning_01` — Route B, leaving the wood toward the flats
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The far edge of a wood of trees standing in water, morning. The trees thin out and the root walkway drops down onto a wide flat of wet mud crossed by shallow channels. Beyond the trees, open sky and a flat horizon. Water marks on the last trunks show bands of wet and dry bark well above head height. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and drops off the root walkway onto the mud flats at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and drops off the root walkway onto the mud flats at the top edge.
- Pip walks behind (guess from the scene text): tree trunks.
- `/occlusion` SAM 3 terms to try: dirt path, tree trunk.

### 95. `r12_c_lily_flats_morning_01` — Route C, main stretch
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide stretch of open shallow water, morning, clear enough to see the mud on the bottom. Huge lily pads, each big enough to stand on, float in a winding line across the water as a path. A few clumps of reeds stand on their own here and there. Low mist on the water. A flat horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: route C, first screen: enters at the left edge from the fork and winds across the lily pads to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route C, first screen: enters at the left edge from the fork and winds across the lily pads to the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: dirt path, reeds.

### 96. `r12_c_lily_gap_midday_01` — Route C, pads drifted apart
`playable` · time: midday (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Open shallow water in a marsh, midday. A winding line of huge lily pads big enough to stand on runs across the water, but halfway along, three pads have drifted apart, leaving wide gaps of open water between them. A long stick floats in one of the gaps. A clump of reeds nearby. Bright open sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the pads to the top edge; the drifted gaps have to be bridged. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the pads to the top edge; the drifted gaps have to be bridged.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: footbridge, reeds.

### 97. `r12_c_lily_tubs_dusk_01` — Route C, ice cream pickups
`playable` · time: dusk (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Open shallow water in a marsh at dusk. A winding line of huge lily pads big enough to stand on crosses the water. Round lidded ice cream tubs float among the pads, some upright, one sitting on a lily pad of its own, one tipped on its side with the lid floating next to it. The water reflects the orange sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the pads to the top edge, past the floating tubs. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the pads to the top edge, past the floating tubs.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: .

### 98. `r12_c_lily_rain_afternoon_01` — Route C in the rain
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Open shallow water in a marsh in light rain, afternoon, grey sky. Rain dimples the water's surface. A winding line of huge lily pads big enough to stand on crosses the water, with small puddles collecting on top of each pad. A few clumps of reeds bending in the wind. The far end of the line fades into grey. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the pads to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the pads to the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: reeds.

### 99. `r12_c_upside_pool_night_01` — Route C, oddity
`playable` · time: night (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Open shallow water in a marsh at night, with a line of huge lily pads crossing it. In the middle of the pads lies one perfectly round, perfectly still pool of water with a stone rim. The night sky above is dark and starry, but the reflection in the round pool shows a bright blue daytime sky with white clouds and a sun. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the pads to the top edge, past the round pool. Frame the walkable ground with taller things nearer the camera than the ground's edge (rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the pads to the top edge, past the round pool.
- Pip walks behind (guess from the scene text): rocks.
- `/occlusion` SAM 3 terms to try: rock.

### 100. `r12_c_lily_murk_morning_01` — Route C, murk fight screen
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Open shallow water in a marsh, morning. A winding line of huge lily pads crosses the water. Several of the pads ahead have turned grey and curled at the edges, with puddles of purple-black sludge sitting in their middles. The water around them has a purple sheen. The pads behind are green and flat. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the grey pads to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the grey pads to the top edge. Characters/props: Murk creatures on the sludge-filled pads (a fight screen).
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: .

### 101. `r12_flats_low_morning_01` — The flats at low water
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide flat of wet shiny mud crossed by narrow shallow channels, morning, the water out. Small rowing boats sit stranded on their sides on the mud. Tall wooden posts stand in the mud at intervals, each painted with white measuring marks and numbers up its length. Bands of stranded weed lie across the mud. Flat horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge, where the three routes meet, and leaves at the top edge along the channels. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, where the three routes meet, and leaves at the top edge along the channels.
- Pip walks behind (guess from the scene text): posts or poles.
- `/occlusion` SAM 3 terms to try: dirt path, wooden post.
- Variant **high water** (`r12_flats_high_afternoon_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Bring the water in: flood the flats with calm water up to the highest marks on the posts, so only their tops show. Float the boats upright, tied to the posts. Leave a line of flat stepping stones just above the surface. Change the time to afternoon.

### 102. `r12_flats_rush_midday_01` — The flats mid-tide, water rushing in
`playable` · time: midday (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide flat of mud in a marsh, midday, with water pouring in through a deep channel in a fast wide stream, spreading out over the mud in thin sheets. A stranded rowing boat is starting to float. A tall wooden post painted with white measuring marks stands in the channel with water piling up against it. Weed and an ice cream tub carried along in the flow. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge, beside the channel the water is rushing in through. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge, beside the channel the water is rushing in through.
- Pip walks behind (guess from the scene text): posts or poles.
- `/occlusion` SAM 3 terms to try: dirt path, wooden post.

### 103. `r12_flats_tideline_morning_01` — The tide line, a pickup and oddity screen
`playable` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented
Beat: Walking on: he can't not help
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a wide mud flat in a marsh, morning. A curved line of stranded things marks where the water reached: weed, shells, sticks, a single boot, a broken oar, and three ice cream tubs, one still sealed. Above the line the ground is dry and cracked; below it, wet shiny mud running out to distant water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge, crossing the tide line. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge, crossing the tide line.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: dirt path.

### 104. `r12_flats_sluice_afternoon_01` — First jammed sluice, teasing hub 2's problem
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: canon
Beat: Walking on: he can't not help; Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooden sluice gate across a channel on a wide mud flat, afternoon. The gate is a frame of thick posts with a sliding wooden panel and a big wheel on top for lifting it. Purple-black sludge is packed into the gate's runners, jamming it half-shut. On one side of the gate the water is piled up high and spilling over the top; on the other side the channel is almost dry mud. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge, crosses the channel beside the jammed sluice, and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, the arch or gate, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, crosses the channel beside the jammed sluice, and leaves at the top edge.
- Pip walks behind (guess from the scene text): posts or poles, the arch or gate, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, arch, building, wooden post.

### 105. `r12_flats_first_sight_dusk_01` — First sight of hub 2
`establishing` · time: dusk (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: canon
Beat: Walking on: he can't not help; Hub 2: the stilt village
```
Looking across a wide mud flat at dusk toward a village in the distance. The village is made of tall huts standing on long wooden stilts out in the flat. The huts on the left half of the village have water up to their doors, with boats tied to their windows. The huts on the right half stand on dry mud, their stilts fully exposed and their ladders hanging in the air. Lights in a few windows. A sluice gate in the foreground channel, jammed. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an establishing still of hub 2 in the distance, not a playable screen.

### 106. `r12_flats_first_sight_morning_01` — First sight of hub 2, alternative
`reveal` · time: morning (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: canon
Beat: Walking on: he can't not help; Hub 2: the stilt village
```
Looking along a wet mud flat at morning from just above the mud, toward a village of tall huts on long wooden stilts in the distance. Half the village stands in deep water up to its doorsteps; the other half stands high and dry on mud with its stilts showing. Channels of water in the foreground lead toward it. Tall posts painted with white measuring marks along the way. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still of hub 2 in the distance, not a playable screen.

### 107. `r12_d_shipwreck_day_01` — Diversion, a ship miles from any sea
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A large old wooden sailing ship lying tilted on its side in the middle of a marsh, daytime, half sunk in mud. Its main mast is snapped halfway up and its sails hang in grey rags. Reeds grow up through gaps in the hull. A plank leads from the reeds up to a hole in its side. Nothing but flat marsh in every direction. Walkable ground, one clear continuous surface with nothing tall standing on it: a side screen: enters at the bottom edge through the reeds; the plank up into the hole in the hull is the way in. The way out is back the way you came. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a side screen: enters at the bottom edge through the reeds; the plank up into the hole in the hull is the way in. The way out is back the way you came.
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, reeds.

### 108. `r12_d_shipwreck_hold_day_01` — Diversion, inside the wreck
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside the hold of an old wooden ship lying tilted on its side, daytime. The floor slopes steeply. Shafts of daylight come through gaps in the planks. Puddles of marsh water in the low corner, reeds growing through the boards. Barrels lashed to the wall, a hammock still hanging, and a neat stack of ice cream tubs in one dry corner with a sign on top reading (left blank). Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the hole in the hull at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the signpost, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: an interior: enters through the hole in the hull at the bottom edge, no other way out.
- Pip walks behind (guess from the scene text): reeds along the path edges, the signpost, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence, reeds, wooden post.
- Text on screen (exact): "MINE". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 109. `r12_d_tub_nest_afternoon_01` — Diversion, oddity
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A huge bird's nest at the top of a dead tree standing in a marsh, afternoon. The nest is built from empty ice cream tubs and their lids, woven together with sticks and reeds. Two lids stick out of the side like a roof. A rope ladder hangs down the trunk to a small grassy hummock. Reeds and pools all around. Walkable ground, one clear continuous surface with nothing tall standing on it: a side screen: enters at the bottom edge onto the hummock; the rope ladder climbs to the nest. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, tree trunks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a side screen: enters at the bottom edge onto the hummock; the rope ladder climbs to the nest.
- Pip walks behind (guess from the scene text): reeds along the path edges, tree trunks.
- `/occlusion` SAM 3 terms to try: reeds, tree trunk.

### 110. `r12_d_murk_pit_day_01` — Diversion, murk fight arena
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A round pit in a marsh, daytime, about ten metres across, filled with purple-black sludge. Bubbles rise and burst on its surface. A ring of old planks laid on the mud runs around its edge. The reeds around the pit have gone grey and flat. A single ice cream tub floats in the middle of the sludge. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the plank ring and leaves at the top edge round the far side of the pit. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge onto the plank ring and leaves at the top edge round the far side of the pit. Characters/props: Murk creatures rising out of the pit (a fight arena).
- Pip walks behind (guess from the scene text): reeds along the path edges.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, reeds.

### 111. `r12_d_murk_pit_night_01` — Same arena at night
`playable` · time: night (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A round pit of purple-black sludge in a marsh at night, its surface faintly glowing purple. A ring of old planks laid on the mud around its edge. Grey flattened reeds around it. A thin trail of purple smoke rises from the middle of the pit and drifts off toward the horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: same as r12_d_murk_pit_day_01: enters at the bottom edge, leaves at the top edge round the plank ring. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as r12_d_murk_pit_day_01: enters at the bottom edge, leaves at the top edge round the plank ring. Characters/props: Murk creatures rising out of the pit (a fight arena).
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, fence, reeds.

### 112. `r12_d_wrong_lights_dusk_01` — Diversion, a hypnotised-creature encounter spot
`playable` · time: dusk (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small clearing among reeds in a marsh at dusk, around a still pool. The small pale lights that usually hover in the reeds are all in the wrong places: some sit on the ground, some hang upside down from the reed tips, and two glow from under the surface of the pool. A faint purple tint in the mist. A flat rock in the middle of the clearing. Walkable ground, one clear continuous surface with nothing tall standing on it: a side screen: enters at the bottom edge into the clearing; a dead end. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; hushed and still; a heavy, sleepy hush. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a side screen: enters at the bottom edge into the clearing; a dead end. Characters/props: A hypnotised creature on the flat rock in the middle.
- Pip walks behind (guess from the scene text): reeds along the path edges, rocks.
- `/occlusion` SAM 3 terms to try: reeds, rock.

### 113. `r12_d_ferry_crossing_afternoon_01` — Diversion, a rope ferry over a deep channel
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide deep channel through a marsh, afternoon. A flat wooden raft is tied to a thick rope stretched across the channel between two posts, one on each bank. A pulley wheel turns on each post. On the near bank, a small wooden hut on short stilts with a bell hanging from a post beside it and a painted board reading (left blank). Nobody around. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge to the near bank; the raft crosses the channel to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, buildings and stalls, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge to the near bank; the raft crosses the channel to the top edge.
- Pip walks behind (guess from the scene text): posts or poles, buildings and stalls, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: building, grassy bank, wooden post.
- Text on screen (exact): "RING FOR FERRY". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 114. `r12_d_ferry_hut_interior_day_01` — Inside the empty ferry-keeper's hut
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a small wooden hut on stilts by a marsh channel, daytime. A narrow bed with a patchwork blanket, a stool, a small table with a half-eaten bowl of something and a spoon left in it. Coils of rope and a spare pulley wheel on hooks on the wall. A calendar on the wall with every day crossed off up to one. The door is open onto the channel. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the open door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the open door at the bottom edge, no other way out.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence.

### 115. `r12_d_camp_night_01` — Rest stop
`playable` · time: night (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A flat platform of old stones raised a little above the marsh at night. In the middle, a ring of stones with the embers of a small fire. A lean-to shelter of sticks and reeds against a low broken wall. A pile of dry reeds for bedding. Black pools around the platform reflect the stars. Faint purple trails cross the sky. Walkable ground, one clear continuous surface with nothing tall standing on it: a rest stop: enters at the bottom edge onto the stone platform and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a rest stop: enters at the bottom edge onto the stone platform and leaves at the top edge. Characters/props: Pip sleeps on the reed bedding under the lean-to.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: fence, reeds, rock.

### 116. `r12_d_camp_dawn_01` — Same rest stop at dawn
`playable` · time: dawn (light wording untested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A flat platform of old stones raised a little above a marsh at dawn. A ring of stones with a cold fire in it, a thin line of smoke still rising. A lean-to shelter of sticks and reeds against a low broken wall. Mist across the pools around the platform. First light along the horizon. Walkable ground, one clear continuous surface with nothing tall standing on it: same as r12_d_camp_night_01: enters at the bottom edge, leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: early morning light, pale blue sky warming to soft pink at the horizon, low mist, still bright and saturated. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as r12_d_camp_night_01: enters at the bottom edge, leaves at the top edge. Characters/props: Pip waking under the lean-to.
- Pip walks behind (guess from the scene text): reeds along the path edges, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: fence, reeds, rock.

### 117. `r12_d_fungus_shadow_day_01` — Optional foreshadowing of hub 3's light-hating fungus
`playable` · time: day (light wording tested) · place: The road from hub 1 to hub 2 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The underside of a fallen log lying across a pool in a marsh, daytime. A patch of pale grey fungus grows along the shaded half of the log, in thin overlapping layers. It stops in an exact straight line where a shaft of sunlight falls across the log; there is not a single speck of it in the sunlit part. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the bank past the fallen log. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the bank past the fallen log.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: .


## Queue section: Hub 2: the stilt village

### 118. `h2_entrance_morning_01` — Entering hub 2 from the flats
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a village of tall narrow huts on long wooden stilts standing out on a wide mud flat, morning. A line of flat stepping stones crosses the wet mud to a ladder leading up to the first stilt platform. Nailed to the ladder's post is a painted board reading (left blank). The huts are built of dark tarred planks with sloping shingle roofs, linked by rope walkways. Shallow channels of water wind across the mud. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge over the stepping stones and climbs the ladder to the first platform at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge over the stepping stones and climbs the ladder to the first platform at the top edge.
- Pip walks behind (guess from the scene text): posts or poles, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, stepping stones, building, rock, wooden post.
- Text on screen (exact): "TIDE TIMES: NOBODY KNOWS". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 119. `h2_overview_high_day_01` — Map shot of the whole hub
`layout` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. A village of tall narrow huts on long wooden stilts seen from high above on a wide mud flat, daytime. A wide straight channel runs through the middle of the village from top to bottom, crossed by three big wooden sluice gates. At the head of the channel stands a large building on stilts with wheels and chains on its roof. The left half of the village is flooded deep, water up to the hut doors, with boats tied everywhere. The right half stands on dry cracked mud with no water at all. Rope walkways link the huts. Route readable as a clear lighter-coloured ground surface against its surroundings: flooded half left, beached half right, the sluice house at the head of the channel. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the whole hub. Flooded half left, beached half right, the sluice house at the head of the channel.

### 120. `h2_split_afternoon_01` — The divide, the hub's problem in one shot
`playable` · time: afternoon (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide wooden sluice gate across a channel in the middle of a village of tall narrow huts on long stilts, afternoon. The gate is jammed with purple-black sludge packed into its runners. On the left side the water is piled high, almost to the top of the gate, and the huts behind it stand in water up to their doors. On the right side the channel is empty mud and the huts behind it stand high and dry on bare stilts with ladders hanging in the air. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen. Walkways run along both sides of the jammed gate: the flooded half leaves by the left edge, the beached half by the right edge, and the sluice house is up the channel at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (the arch or gate, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: the hub screen. Walkways run along both sides of the jammed gate: the flooded half leaves by the left edge, the beached half by the right edge, and the sluice house is up the channel at the top edge. Characters/props: Archduke Croaksworth on the beached side, Grand Duchess Spawnbury on the flooded side, glaring at each other across the channel.
- Pip walks behind (guess from the scene text): the arch or gate, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, arch, building.

### 121. `h2_split_dusk_01` — The divide at dusk
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village of tall narrow huts of dark tarred planks on long stilts at dusk, split down the middle by a channel with a jammed wooden sluice gate. On the left the water is up to the doorsteps and lit windows reflect in it. On the right the huts stand on bare stilts over dry mud, their ladders hanging metres above the ground, a few windows lit. A thin trail of purple smoke crosses the orange sky. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h2_split_afternoon_01: flooded half left, beached half right, sluice house up the channel at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, the arch or gate, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h2_split_afternoon_01: flooded half left, beached half right, sluice house up the channel at the top edge. Characters/props: Croaksworth on the beached side, Spawnbury on the flooded side.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, the arch or gate, buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, arch, building, fence.

### 122. `h2_drowned_lane_morning_01` — A flooded street
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A street between two rows of tall narrow huts on stilts, morning, flooded completely. Calm water fills the street up to the hut doorsteps. Small rowing boats are tied to window shutters and door handles. Washing lines strung between the huts hang just above the water, the lowest cloths trailing in it. A door stands open with water lapping at the threshold. Walkable ground, one clear continuous surface with nothing tall standing on it: flooded: the character crosses by the doorsteps and moored boats, from the bottom edge to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: flooded: Pip crosses by the doorsteps and moored boats, from the bottom edge to the top edge. Characters/props: Flooded-side villagers at their doorways.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, buildings and stalls.
- `/occlusion` SAM 3 terms to try: building, fence.

### 123. `h2_drowned_lane_dusk_01` — Flooded street at dusk
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A flooded street between two rows of tall narrow huts of dark tarred planks on stilts at dusk. The water is up to the doorsteps and perfectly calm, reflecting lit windows and the orange sky. Rowing boats tied to the shutters. A lantern hangs from a hook over one door, its light on the water. An upturned bucket floats past. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge. Characters/props: Flooded-side villagers at their lit doorways.
- Pip walks behind (guess from the scene text): buildings and stalls, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, paved lane, building, lantern.

### 124. `h2_drowned_lane_rain_afternoon_01` — Flooded street in the rain
`playable` · time: afternoon (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A flooded street between tall narrow huts on stilts in light rain, afternoon, grey sky. Rain dimples the water, which reaches the doorsteps. Rowing boats tied to window shutters are half full of rainwater. A wooden plank is propped from one doorway to a boat. Water runs off the shingle roofs in streams. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, paved lane, building.

### 125. `h2_drowned_rooftops_day_01` — The rooftop walkways, the only dry route
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The rooftops of a flooded village of tall narrow huts on stilts, daytime. Long planks have been laid from roof to roof across the sloping shingles to make a walkway above the water, with rope handrails tied to chimneys. Below, the streets are full of water up to the doors. A ladder leans from one roof down to a boat. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge up the ladder from the boat and runs along the plank walkway over the roofs to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge up the ladder from the boat and runs along the plank walkway over the roofs to the top edge.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building.

### 126. `h2_drowned_market_day_01` — The raft market
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A market on rafts in a flooded village, daytime. Wooden rafts lashed together with rope float between tall huts on stilts, each raft holding a small stall with a canvas awning: baskets of fish, coils of rope, jars, folded nets, oars for sale. Planks bridge the gaps between rafts. A rope runs from one hut to another with a pulley carrying a basket across. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and hops raft to raft over the planks to the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and hops raft to raft over the planks to the right edge. Characters/props: Stallholders on the rafts (generic).
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, footbridge, building.

### 127. `h2_drowned_square_night_01` — What used to be the village square
`playable` · time: night (light wording untested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide open space in a flooded village at night, surrounded by tall narrow huts on stilts with a few lit windows. Only the tops of things stick out of the calm water: the roof of a well, the back of a bench, a signpost with its arms just above the surface, a lamp post with its lamp still lit. Stars reflect on the water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; a dead end until the water drops. Frame the walkable ground with taller things nearer the camera than the ground's edge (the signpost, posts or poles, buildings and stalls, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quiet and a little eerie, but warm and readable. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; a dead end until the water drops.
- Pip walks behind (guess from the scene text): the signpost, posts or poles, buildings and stalls, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: building, lantern, wooden post.

### 128. `h2_drowned_interior_day_01` — Inside a flooded hut
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a tall narrow hut of dark planks, daytime, flooded to knee height. A wooden chair and a rug float on the water. Everything dry has been stacked as high as it will go: pots, books and a basket piled on a table, a mattress balanced on top of a wardrobe. A ladder leads up through a hatch to a loft. Daylight through a small window ripples on the ceiling. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge; the ladder through the hatch leads up to the loft. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the door at the bottom edge; the ladder through the hatch leads up to the loft.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 129. `h2_beached_lane_morning_01` — A stranded street
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A street between two rows of tall narrow huts on long wooden stilts, morning, with no water at all. The huts stand high above dry cracked mud on bare stilts. Their ladders hang down from the doors and stop well above the ground. Rowing boats lie tipped on their sides in the mud beneath the huts. A tide line of dried weed runs along the stilts high above head height. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and runs up the dry mud between the stilts to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and runs up the dry mud between the stilts to the top edge. Characters/props: Beached-side villagers up in their doorways, out of reach.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, building.
- Variant **dusk** (`h2_beached_lane_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk. Light a few windows high above the ground, and add long stilt shadows across the mud.

### 130. `h2_beached_lane_midday_01` — Stranded street, midday glare
`playable` · time: midday (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A street of tall narrow huts on long bare stilts over dry cracked mud, midday, bright sun. A wooden jetty runs out from a hut's doorstep and ends in mid-air over the mud, a mooring post at its end with a rope hanging down to a boat lying on the ground. A few shallow puddles left in the cracks. Dried weed on the stilts high up. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h2_beached_lane_morning_01: bottom edge to top edge over the dry mud. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h2_beached_lane_morning_01: bottom edge to top edge over the dry mud. Characters/props: Beached-side villagers up in their doorways.
- Pip walks behind (guess from the scene text): posts or poles, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, paved lane, building, wooden post.

### 131. `h2_beached_underside_day_01` — Beneath the stranded huts
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. Underneath a village of huts on tall stilts, daytime, on dry mud. A forest of wooden stilts in every direction, crusted with dried weed and barnacles up to a high water mark. Things the water left behind lie on the mud: a lost cart wheel, an anchor, tangled nets, a single oar, a teapot. Daylight comes down between the hut floors above in stripes. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge under the huts and leaves at the top edge between the stilts. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge under the huts and leaves at the top edge between the stilts. Characters/props: Stilt-lickers clinging to the stilts.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, floor, building.

### 132. `h2_beached_interior_day_01` — Inside a stranded hut that has tilted
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a tall narrow hut of dark planks, daytime, the whole room tilted at a steep angle. Everything has slid into the low corner: a table, chairs, pots, a rug, books and a bed, all piled up together. Pictures on the walls hang crooked at the same angle as the floor. A window on the high side shows sky; a window on the low side shows dry mud. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the door, no other way out.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 133. `h2_beached_boots_afternoon_01` — Mystery, the row of boots
`playable` · time: afternoon (light wording near-tested) · place: The stilt village (hub 2) · canon tag: invented · mystery
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooden jetty on stilts running out over dry cracked mud from a village of tall huts, afternoon. Along the end of the jetty stands a neat row of eleven pairs of boots of different sizes, all lined up side by side, all pointing out toward the distant water. Nothing else on the jetty. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the huts; the jetty is a dead end over the mud. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the huts; the jetty is a dead end over the mud.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, building.

### 134. `h2_beached_channel_door_day_01` — Mystery, the door in the channel floor
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented · mystery
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A dry channel running between huts on tall stilts, daytime, its floor bare mud and stones now the water has gone. Set flat into the floor of the channel is a small round wooden door with iron bands and a keyhole, like a trapdoor, with weed dried across it. Water marks on the channel walls show it is normally deep underwater. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and runs up the dry channel floor to the top edge, past the round door. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and runs up the dry channel floor to the top edge, past the round door.
- Pip walks behind (guess from the scene text): buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, floor, building, rock.

### 135. `h2_sluice_house_day_01` — The sluice house, likely the hub's fix point
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A large building of dark tarred planks on thick stilts at the head of a wide channel, daytime. A waterwheel turns slowly on one side. Along its roof runs a gantry with a row of big iron wheels and long wooden levers, with chains running down from them into the channel to three sluice gates below. Purple-black sludge drips from two of the chains. Ladders and a rope walkway lead to its door. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge up the ladders and the rope walkway to the door at the top. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge up the ladders and the rope walkway to the door at the top. Characters/props: Bartholomew Lodgemoor on the gantry, re-jamming the gates.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: wooden boardwalk.
- Variant **restored** (`h2_restored_sluice_day_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Clean all the sludge off. Set the waterwheel turning, open all three sluice gates with water flowing evenly through them, and string bunting along the roof gantry.

### 136. `h2_sluice_house_dusk_01` — The sluice house at dusk
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A large building of dark planks on thick stilts at the head of a channel at dusk, with a waterwheel stopped on one side. A gantry of big iron wheels and levers on its roof, chains running down into the water to sluice gates. One window lit. Purple-black sludge clogs the waterwheel's paddles. The village of huts on stilts stretches away behind. Walkable ground, one clear continuous surface with nothing tall standing on it: same as h2_sluice_house_day_01: up the ladders and walkway from the bottom edge to the door. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: same as h2_sluice_house_day_01: up the ladders and walkway from the bottom edge to the door. Characters/props: Bartholomew Lodgemoor on the gantry.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building.

### 137. `h2_sluice_interior_day_01` — Inside the sluice house
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a sluice house, daytime. Big wooden and iron gears fill one wall, linked by chains that run down through holes in the floor. A row of long wooden levers stands in a line, each with a painted number on its handle. Purple-black sludge oozes out between the teeth of one gear and has jammed it. A tall glass tube on the wall holds water with marks painted up its side. Daylight through high windows. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: an interior: enters through the door at the bottom edge, no other way out. Characters/props: Bartholomew Lodgemoor at the levers.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence.

### 138. `h2_sluice_gauge_day_01` — The water-level gauge board
`insert` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented · close-up
Beat: Hub 2: the stilt village
```
Close view of a large painted wooden board on the wall of a sluice house, daytime. A big arrow-shaped pointer on a pivot swings across three painted sections labelled (left blank), (left blank) and (left blank). The pointer is stuck hard over at one end, with a smear of purple-black sludge on its pivot. Lighting: bright daylight, blue sky with white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an insert, a close detail of the gauge board.
- Text on screen (exact): "DROWNING / FINE / BEACHED". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 139. `h2_sluice_gate_main_afternoon_01` — The main jammed gate
`reveal` · time: afternoon (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Looking up at a huge wooden sluice gate across a wide channel from the dry mud at its foot, afternoon. The gate is a frame of thick posts with a sliding wooden panel, an iron wheel on top. Purple-black sludge is packed into the runners on both sides and has set like tar. Water spills over the top of the gate in a thin sheet from the flooded side above. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still up at the main gate, not a playable screen.

### 140. `h2_sluice_gate_side_morning_01` — A small side sluice, puzzle piece
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small wooden sluice gate across a narrow side channel between huts on stilts, morning. It has a square sliding panel and a hand crank on a post beside it, but the crank's handle is missing, leaving just a square iron stub. A lump of purple-black sludge sits in the gate's runner. Water on one side, mud on the other. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the bank, past the side sluice, and leaves at the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, the arch or gate, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge along the bank, past the side sluice, and leaves at the right edge.
- Pip walks behind (guess from the scene text): posts or poles, the arch or gate, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, arch, building, wooden post.

### 141. `h2_sluice_gate_night_01` — Jammed gate at night
`playable` · time: night (light wording untested) · place: The stilt village (hub 2) · canon tag: canon
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wooden sluice gate across a channel at night between huts on tall stilts. The gate is jammed, with faintly glowing purple sludge packed into its runners. Water piled high on one side, dry mud on the other. A lantern hangs from the gate's frame. Stars reflect in the high water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the walkway over the gate. Frame the walkable ground with taller things nearer the camera than the ground's edge (the arch or gate, buildings and stalls, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the walkway over the gate.
- Pip walks behind (guess from the scene text): the arch or gate, buildings and stalls, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: dirt path, arch, building, lantern.

### 142. `h2_rope_walkways_day_01` — Walkways between huts high up
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. High among a village of tall narrow huts on stilts, daytime. Rope walkways with plank floors sag between the huts' doorways, crossing each other at different heights. A small platform where three walkways meet has a bench and a potted plant. Below, the ground is far down. Washing lines run alongside the walkways. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge; the crossing walkways leave by the right and top edges. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge; the crossing walkways leave by the right and top edges. Characters/props: A villager on the bench where three walkways meet.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, floor, building.

### 143. `h2_tide_bell_dusk_01` — Landmark, the tide bell tower
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A tall thin wooden tower on stilts in the middle of a village of huts on stilts, dusk. At its top, under a little shingle roof, hangs a large bronze bell with a long rope dropping all the way down to a platform at its base. Painted marks run up the tower's legs like a measuring stick. The orange sky behind. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge to the platform at the tower's foot; a dead end. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge to the platform at the tower's foot; a dead end.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: building.

### 144. `h2_floating_hut_day_01` — Oddity, a hut that came off its stilts
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented · mystery
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A tall narrow hut of dark planks floating on its side in deep water at the edge of a flooded village, daytime, broken stilt stumps sticking out of its floor. Despite this, smoke rises from its chimney, a lit lantern hangs by its door, and a washing line with clothes on it is strung from its chimney to a pole. A rowing boat is tied to it. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the walkway at the village's edge; the floating hut is out in the water beside it. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, tree trunks, buildings and stalls, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the walkway at the village's edge; the floating hut is out in the water beside it.
- Pip walks behind (guess from the scene text): posts or poles, tree trunks, buildings and stalls, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, floor, building, lantern, tree trunk, wooden post.

### 145. `h2_tallest_hut_night_01` — Mystery, the hut nobody can reach
`playable` · time: night (light wording untested) · place: The stilt village (hub 2) · canon tag: invented · mystery
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The tallest hut in a village of huts on stilts at night, standing on stilts twice as long as the rest, at the edge of the village. It has no ladder and no walkway to it. One window is lit. A rope runs from its doorway down through a pulley to the ground, with an empty basket hanging at the bottom. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge to the pulley basket; the hut itself can't be reached. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quiet and a little eerie, but warm and readable. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge to the pulley basket; the hut itself can't be reached.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: building.

### 146. `h2_breathing_mud_morning_01` — The breathing marsh, oddity
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide mud flat beside a village on stilts, morning. Long straight rows of small bubbles rise from the mud at the same moment, as if the ground is breathing out. Shallow pools on the flat have rings of wet mud around them, layer inside layer, showing water levels rising and falling. Mist lies low over the mud. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the edge of the mud flat. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the edge of the mud flat.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: dirt path.

### 147. `h2_boatyard_day_01` — Side area, boat-building platform
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide wooden platform on stilts at the edge of a village, daytime, used as a boatyard. A half-built boat sits on wooden blocks with its ribs showing. Planks, pots of tar, coils of rope and wooden mallets on the deck. A crane made of a long pole and pulley hangs over the edge with a finished boat dangling from it above the mud. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge onto the platform; a dead end at the crane. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge onto the platform; a dead end at the crane. Characters/props: Boatbuilders at the half-built boat (generic).
- Pip walks behind (guess from the scene text): posts or poles, buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, building, wooden post.

### 148. `h2_lookout_dusk_01` — Lookout platform, smoke on the horizon
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small lookout platform at the top of a ladder on a tall pole at the edge of a village on stilts, dusk. A brass telescope on a stand points out over the mud flats toward the horizon. On the far horizon, thin trails of purple smoke drift together toward one point. A stool and a notebook on the platform floor. Walkable ground, one clear continuous surface with nothing tall standing on it: reached up the ladder at the bottom edge; a dead end. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: reached up the ladder at the bottom edge; a dead end.
- Pip walks behind (guess from the scene text): posts or poles.
- `/occlusion` SAM 3 terms to try: dirt path, floor, wooden post.

### 149. `h2_pair1_low_day_01` — Pair 1, low water
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow channel between two huts on tall stilts, daytime, at low water. The channel floor is bare mud. A small rowing boat sits on the mud at the bottom of a tall wooden post. High up on the post, out of reach, is a little platform leading to a hut's back door. A rope ladder hangs from the platform and stops far above the boat. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the mud. At low water the platform to the back door (top edge) is out of reach, so the way on is closed. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge along the mud. At low water the platform to the back door (top edge) is out of reach, so the way on is closed.
- Pip walks behind (guess from the scene text): posts or poles, buildings and stalls.
- `/occlusion` SAM 3 terms to try: dirt path, floor, building, wooden post.
- Variant **high water** (`h2_pair1_high_day_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Fill the channel with deep calm water so the rowing boat floats high, right beside the platform, with the rope ladder reaching down into it.

### 150. `h2_pair2_low_day_01` — Pair 2, low water
`playable` · time: day (light wording tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A gap between two walkways of huts on stilts, daytime, at low water. A long log lies on the mud far below the gap, tied at each end with rope to the stilts. The walkways end at the edge of the gap. A narrow path of stones runs across the dry mud below. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge on the walkway. At low water the character climbs down to the stone path, crosses the mud and climbs out at the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge on the walkway. At low water Pip climbs down to the stone path, crosses the mud and climbs out at the right edge.
- Pip walks behind (guess from the scene text): buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, building, rock.
- Variant **high water** (`h2_pair2_high_day_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Fill the gap with water so the tethered log floats up level with the walkways and bridges the gap. The stone path on the bottom is now deep underwater and out of sight.

### 151. `h2_restored_morning_01` — The village after the fix
`playable` · time: morning (light wording near-tested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village of tall narrow huts of dark tarred planks on stilts, morning, with calm water at the same level throughout, a little below every doorstep. Ladders reach down to the water. Rowing boats float upright beside the huts. The sluice gates in the central channel stand open and clean, water flowing gently through them. Washing lines full of laundry. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen, restored: walkways run both ways from the channel to the left and right edges; the sluice house is up the channel at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: the hub screen, restored: walkways run both ways from the channel to the left and right edges; the sluice house is up the channel at the top edge. Characters/props: Villagers out on the walkways; Croaksworth and Spawnbury on the same walkway, still not speaking.
- Pip walks behind (guess from the scene text): buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building.

### 152. `h2_restored_dusk_01` — Restored village at dusk, leaving for hub 3
`playable` · time: dusk (light wording untested) · place: The stilt village (hub 2) · canon tag: invented
Beat: Hub 2: the stilt village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A village of tall narrow huts on stilts at dusk, with calm even water around all of them, lit windows reflected in it. Boats tied at every ladder. At the edge of the village a plank walkway leads off across the marsh toward a line of greener ground on the horizon, where tall plants and vines rise against the sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the village; the plank walkway leaves at the top edge toward hub 3. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the village; the plank walkway leaves at the top edge toward hub 3.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, building, hanging foliage.


## Queue section: Road, hub 2 to hub 3 (three routes)

### 153. `r23_leave_morning_01` — First screen out of hub 2
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A plank walkway on short posts leading away from a village of tall huts on stilts, morning, across the last of a wide mud flat. Ahead, the mud gives way to firm grassy ground rising gently toward low hills, with tall plants and tangled vines along the skyline. Behind, the stilt huts stand in calm water. A thin trail of purple smoke crosses the sky toward the hills. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the stilt village and leaves along the plank walkway at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, hanging branches, vines or bunting, railings, fences, walls or hedges, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge from the stilt village and leaves along the plank walkway at the top edge.
- Pip walks behind (guess from the scene text): posts or poles, hanging branches, vines or bunting, railings, fences, walls or hedges, buildings and stalls.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, building, fence, hanging foliage, wooden post.

### 154. `r23_mud_to_grass_midday_01` — Where the marsh ends
`playable` · time: midday (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a marsh at midday, where wet mud meets dry ground. The last plank walkway ends at a low bank of grass. Beyond it, rough meadow with tall wild flowers and seed heads climbs gently uphill. On the mud side, reeds and puddles. A single old wheelbarrow full of soil and sprouting weeds sits on the bank where the planks end. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge along the last planks and leaves uphill across the meadow at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge along the last planks and leaves uphill across the meadow at the top edge.
- Pip walks behind (guess from the scene text): reeds along the path edges, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: wooden boardwalk, dirt path, grassy bank, reeds.

### 155. `r23_fork_morning_01` — The fork, where three routes split
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A grassy rise on rough meadow ground, morning, where three paths split. To the left, a path leads into a wood of old gnarled fruit trees. Straight ahead, a narrow tunnel opening is cut into a huge wall of tangled brambles and hedges. To the right, a flight of old stone steps climbs a slope of overgrown stepped fields. In the middle stands a wooden signpost with three arms, but all three arms point in exactly the same direction, and they is left blank, (left blank) and (left blank). Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the rise. Three routes leave: the orchard path by the left edge, the bramble tunnel by the top edge, the terrace steps by the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (the signpost, tree trunks, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: enters at the bottom edge onto the rise. Three routes leave: the orchard path by the left edge, the bramble tunnel by the top edge, the terrace steps by the right edge.
- Pip walks behind (guess from the scene text): the signpost, tree trunks, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, fence, rock, tree trunk, wooden post.
- Text on screen (exact): "UP / ALSO UP / UP, BUT LONGER". Generate the sign blank; add the words in the engine or Affinity. Planning's call.
- Variant **dusk** (`r23_fork_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk. Add two thin trails of purple smoke crossing the sky, heading the same way.

### 156. `r23_fork_overhead_day_01` — Map shot of the three routes
`layout` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from high above, looking steeply down at about 70 degrees so the whole layout reads like a map, with a thin strip of horizon or sky at the top edge. Rising countryside seen from high above in the daytime. At the bottom of the frame, the edge of a mud flat and a grassy rise with a signpost. Three routes lead away uphill: on the left a wood of old fruit trees in loose rows, in the middle a dense dark mass of brambles and hedges with a thin tunnel path winding through it, on the right a slope of stepped fields with stone walls and a staircase. At the top of the frame they all meet at a long high garden wall covered in vines. Route readable as a clear lighter-coloured ground surface against its surroundings: . Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a layout shot of the three routes, from the rise at the bottom to the garden wall at the top.

### 157. `r23_a_orchard_morning_01` — Route A, main stretch
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An old orchard gone wild, morning. Gnarled fruit trees stand in loose rows that have mostly lost their shape, branches heavy with apples and pears, long grass and wild flowers between them. Fallen fruit in the grass. A faint old cart track runs between the rows. Dappled sunlight. Walkable ground, one clear continuous surface with nothing tall standing on it: route A, first screen: enters at the right edge from the fork and follows the cart track out at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route A, first screen: enters at the right edge from the fork and follows the cart track out at the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, tree trunk.
- Variant **dusk** (`r23_a_orchard_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk with long orange light between the trees.

### 158. `r23_a_orchard_wilted_midday_01` — Route A, murk wilt patch
`playable` · time: midday (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An old wild orchard at midday. On one side of a cart track the fruit trees are green and heavy with fruit. On the other side the trees are grey and drooping, their leaves curled and their fruit shrivelled and dark, the grass beneath them dead and flat. A puddle of purple-black sludge sits at the foot of the nearest grey tree. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the cart track, between the green side and the grey side. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the cart track, between the green side and the grey side. Characters/props: Murk creatures by the sludge at the grey tree.
- Pip walks behind (guess from the scene text): tree trunks.
- `/occlusion` SAM 3 terms to try: tree trunk.

### 159. `r23_a_orchard_overgrown_afternoon_01` — Route A, murk overgrowth (fight or puzzle screen)
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An old orchard in the afternoon where one fruit tree has grown wildly out of control. Its branches have swollen to enormous size and twisted across the cart track, burying an old wooden ladder and a fruit cart in tangled wood. Its fruit has grown as big as barrels and lies split on the ground. Purple veins run through its bark. The trees around it are normal size. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the overgrown tree blocks the cart track until it's cut back, then the way leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the overgrown tree blocks the cart track until it's cut back, then the way leaves at the top edge.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting.
- `/occlusion` SAM 3 terms to try: hanging foliage, tree trunk.

### 160. `r23_a_press_house_day_01` — Route A, landmark, the old cider press house
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small stone building in the middle of a wild orchard, daytime, its roof half fallen in and a tree growing up through the gap. Through the open doorway, a huge old wooden fruit press with a big screw handle. Barrels stacked against the outside wall, one of them sprouting a sapling. Fallen apples everywhere. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the track; the press house doorway is a side room. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the track; the press house doorway is a side room.
- Pip walks behind (guess from the scene text): tree trunks, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: fence, rock, tree trunk.

### 161. `r23_a_orchard_night_01` — Route A at night, oddity
`playable` · time: night (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An old wild orchard at night under a clear starry sky. One fruit tree in the middle of the orchard glows faintly from inside each of its fruit, like small lanterns hanging in its branches. The trees around it are dark. A cart track runs past it. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the track, past the glowing tree. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the track, past the glowing tree.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: hanging foliage, lantern, tree trunk.

### 162. `r23_b_tunnel_mouth_morning_01` — Route B, entering the brambles
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. A wall of tangled brambles, thorny hedges and climbing plants rising three times the height of a door, morning. A narrow tunnel has been cut into it, its walls and roof made of the bramble itself, with cut stems along the edges. A pair of old rusty shears hangs from a nail on a post beside the entrance. Blackberries on the outer brambles. Walkable ground, one clear continuous surface with nothing tall standing on it: route B, first screen: enters at the bottom edge from the fork and leaves into the tunnel at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route B, first screen: enters at the bottom edge from the fork and leaves into the tunnel at the top edge.
- Pip walks behind (guess from the scene text): posts or poles, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence, wooden post.

### 163. `r23_b_tunnel_midday_01` — Route B, inside the tunnels
`playable` · time: midday (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a tunnel cut through dense brambles and hedges, midday. Light comes through the roof in small green-tinted spots. The walls are thick with thorns, leaves and blackberries. The path is packed earth scattered with fallen leaves. The tunnel splits into two ahead, one branch lower than the other. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; ahead it splits, the low branch leaving by the left edge, the main tunnel by the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; ahead it splits, the low branch leaving by the left edge, the main tunnel by the top edge.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence, hanging foliage.

### 164. `r23_b_tunnel_blocked_afternoon_01` — Route B, regrown blockage (growth puzzle tease)
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a tunnel cut through brambles, afternoon. Ahead, the tunnel is blocked by a thick plug of fresh green growth that has grown across it, with new shoots still curling. Cut stems on the floor show it was cleared once before. Thorns, leaves and blackberries on the walls. Spots of light through the roof. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the regrowth blocks the way to the top edge until the character clears it. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the regrowth blocks the way to the top edge until Pip clears it.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 165. `r23_b_clearing_day_01` — Route B, a clearing in the middle of the brambles
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small round clearing in the middle of a huge mass of brambles, daytime, open to the sky. The bramble walls rise steeply on all sides. In the middle, a stone bench and a little stone birdbath full of rainwater. Three tunnel openings lead out of the clearing in different directions. Wild flowers in the grass. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; tunnels leave by the left, top and right edges. Frame the walkable ground with taller things nearer the camera than the ground's edge (rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; tunnels leave by the left, top and right edges.
- Pip walks behind (guess from the scene text): rocks.
- `/occlusion` SAM 3 terms to try: rock.

### 166. `r23_b_grey_tunnel_dusk_01` — Route B, murk-wilted tunnel
`playable` · time: dusk (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a tunnel cut through brambles at dusk. The brambles here have turned grey and brittle, their leaves dead and their blackberries shrivelled black. Gaps in the dead walls let in orange light. Purple-black sludge lies in a long streak down the middle of the path. Further back, the tunnel walls are still green. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves at the top edge along the dead tunnel. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: warm lamp light with a little blue evening light at the windows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves at the top edge along the dead tunnel. Characters/props: Murk creatures along the sludge streak.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 167. `r23_b_tunnel_exit_morning_01` — Route B, coming out the far side
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. The exit of a tunnel cut through a huge wall of brambles, morning. Through the opening, a sunny slope of meadow and, at the top of the rise, a long high stone wall covered in climbing vines and flowers. Thorns and blackberries around the opening's edges. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and leaves out of the tunnel mouth at the top edge, onto the meadow. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and leaves out of the tunnel mouth at the top edge, onto the meadow.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: floor, fence, hanging foliage, rock.

### 168. `r23_c_terraces_morning_01` — Route C, main stretch
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A hillside of old stepped fields, morning, each level held up by a low dry-stone wall. The fields are overgrown with long grass, wild herbs and leggy vegetables that have gone to seed. A flight of worn stone steps climbs straight up through the levels. A broken wooden gate hangs open on one level. Walkable ground, one clear continuous surface with nothing tall standing on it: route C, first screen: enters at the left edge from the fork and climbs the stone steps to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, the arch or gate, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route C, first screen: enters at the left edge from the fork and climbs the stone steps to the top edge.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, the arch or gate, rocks.
- `/occlusion` SAM 3 terms to try: arch, fence, rock.
- Variant **dusk, from the top** (`r23_c_terraces_top_dusk_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dusk. Add a view from the top of the steps: a long high garden wall covered in vines on the skyline ahead.

### 169. `r23_c_terraces_collapsed_midday_01` — Route C, a broken level
`playable` · time: midday (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A hillside of old stepped fields at midday. One of the dry-stone walls has collapsed, spilling stones and earth down onto the level below and burying part of the staircase. A path of loose stones picks its way around the slip. Overgrown grass and herbs on the remaining levels. A rusty watering can half buried in the slip. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge; the loose-stone path climbs round the slip to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright midday daylight, clear blue sky with a few white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge; the loose-stone path climbs round the slip to the top edge.
- Pip walks behind (guess from the scene text): rocks.
- `/occlusion` SAM 3 terms to try: dirt path, rock.

### 170. `r23_c_terraces_wilt_afternoon_01` — Route C, murk wilt
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A hillside of old stepped fields in the afternoon. The upper levels are green and overgrown. The lower levels have gone grey: the plants are dead and flat, the soil is cracked, and purple-black sludge has pooled in the corner of one field against its wall. The stone steps climb through both. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and climbs the steps through the grey levels to the green ones at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and climbs the steps through the grey levels to the green ones at the top edge. Characters/props: Murk creatures by the pooled sludge.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: fence, rock.

### 171. `r23_c_scarecrows_dusk_01` — Route C, mystery, the scarecrows
`playable` · time: dusk (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide stepped field on a hillside at dusk, overgrown with long grass. Seven scarecrows stand spread across the field on wooden poles, each dressed differently in old clothes and hats. All seven have been turned on their poles to face exactly the same direction, toward the same point on the far horizon. The orange sky behind them. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge and crosses the field between the scarecrows to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge and crosses the field between the scarecrows to the top edge.
- Pip walks behind (guess from the scene text): posts or poles.
- `/occlusion` SAM 3 terms to try: wooden post.

### 172. `r23_wall_approach_morning_01` — The approach
`playable` · time: morning (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented
Beat: Hub 3: the garden village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long high stone wall running across a grassy hilltop, morning, covered from end to end in climbing vines, ivy and flowering plants. A tall wooden gate in the middle of the wall stands closed, with vines grown across it. Paths from three directions meet at a worn patch of ground in front of the gate. Over the top of the wall, the tops of tall trees and plants. Walkable ground, one clear continuous surface with nothing tall standing on it: enters from the left, bottom and right edges, where the three routes meet; the gate at the top edge is shut. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging branches, vines or bunting, railings, fences, walls or hedges, the arch or gate, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright clear morning daylight, pale blue sky, light low mist, still fully saturated colour. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters from the left, bottom and right edges, where the three routes meet; the gate at the top edge is shut.
- Pip walks behind (guess from the scene text): tree trunks, hanging branches, vines or bunting, railings, fences, walls or hedges, the arch or gate, rocks.
- `/occlusion` SAM 3 terms to try: arch, fence, hanging foliage, rock, tree trunk.

### 173. `r23_wall_wilt_afternoon_01` — The wall, murk wilt along part of it
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented
Beat: Hub 3: the garden village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A long high stone wall covered in climbing vines, afternoon. On one stretch of the wall the vines are green and flowering. On the next stretch they hang dead and grey, and the bare stone shows through, streaked with purple-black stains running down from the top of the wall. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the foot of the wall. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, railings, fences, walls or hedges, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright afternoon daylight, blue sky with white clouds, long soft shadows. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the foot of the wall.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, railings, fences, walls or hedges, rocks.
- `/occlusion` SAM 3 terms to try: fence, hanging foliage, rock.

### 174. `r23_vine_gap_day_01` — Growth-mechanic tease, a gap with a dead vine
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented
Beat: Hub 3: the garden village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A deep narrow ditch running along the outside of a garden wall, daytime. On the near side, a planted stake with a dried-up vine wrapped around its base, its shrivelled tip reaching out over the ditch and stopping halfway. On the far side, a matching stake with nothing on it. A wooden watering can sits next to the near stake, empty. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the ditch; the way across to the right edge only opens once the vine is grown. Frame the walkable ground with taller things nearer the camera than the ground's edge (hanging branches, vines or bunting, railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge along the ditch; the way across to the right edge only opens once the vine is grown.
- Pip walks behind (guess from the scene text): hanging branches, vines or bunting, railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: fence, hanging foliage.
- Variant **grown** (`r23_vine_gap_grown_day_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Make the vine green and thick, grown right across the ditch from the near stake to the far stake, forming a bridge with a flat woven top. Make the watering can wet with water dripping from its spout.

### 175. `r23_first_sight_dusk_01` — The gate, last screen before hub 3
`reveal` · time: dusk (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented
Beat: Hub 3: the garden village
```
Looking up at a tall wooden gate in a high stone wall covered in vines, dusk. The gate stands slightly open and a warm light shows through the gap. A few vine tendrils curl out through the opening toward the path. Lanterns hang from hooks on either side of the gate, one lit, one dark. Purple smoke trails cross the sky above the wall. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: quietly wrong: purple-black murk creeping into an otherwise living place; festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: a reveal still up at the gate, not a playable screen.

### 176. `r23_d_greenhouse_day_01` — Mystery, the greenhouse in the middle of nowhere
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. A small old greenhouse of wooden frames and glass panes standing alone in the middle of rough meadow, daytime, with no path to it. Most of the panes are cracked or missing, and weeds grow tall all around it. Inside, on a single wooden table, sits one plant in one clay pot, healthy and green. A watering can beside it is still dripping, and there is a wet ring on the table around the pot. Walkable ground, one clear continuous surface with nothing tall standing on it: a side screen: enters at the bottom edge through the long grass; a dead end at the greenhouse. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: hushed and still. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a side screen: enters at the bottom edge through the long grass; a dead end at the greenhouse.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 177. `r23_d_shed_day_01` — Rest stop, the gardener's shed
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small wooden garden shed on the edge of a wild meadow, daytime, its door hanging open on one hinge. Tools hang on the outside wall: a spade, a rake, a hoe. A rain barrel by the door. A bench out front with a folded blanket on it. Climbing beans grow all over the roof. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge past the shed; the shed door is a side room. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges, buildings and stalls), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge past the shed; the shed door is a side room.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges, buildings and stalls.
- `/occlusion` SAM 3 terms to try: building, fence.

### 178. `r23_d_shed_interior_day_01` — Mystery, the seed drawers
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. Inside a small wooden garden shed, daytime, light through a dusty window. One wall is a cabinet of dozens of small wooden seed drawers, each with a handwritten label: (left blank), (left blank), (left blank), (left blank), and so on. One drawer near the bottom is labelled (left blank) and has been nailed shut. A workbench with clay pots, twine and a trowel. A hammock in the corner. Walkable ground, one clear continuous surface with nothing tall standing on it: an interior: enters through the door at the bottom edge, no other way out. Frame the walkable ground with taller things nearer the camera than the ground's edge (railings, fences, walls or hedges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: an interior: enters through the door at the bottom edge, no other way out.
- Pip walks behind (guess from the scene text): railings, fences, walls or hedges.
- `/occlusion` SAM 3 terms to try: floor, fence.
- Text on screen (exact): "BEANS / MARROW / SUNFLOWER / PEAS / DO NOT". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 179. `r23_d_marrow_tunnel_afternoon_01` — Oddity, a giant hollow marrow used as a house
`playable` · time: afternoon (light wording near-tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant interior wall or ceiling along the top. An enormous marrow, as long as a cottage, lying on its side in a wild vegetable patch, afternoon. It has been hollowed out and turned into a home: a round wooden door in one end, two small round windows cut into its side with curtains, and a little tin chimney poking out of the top with a thread of smoke rising from it. A doormat at the door. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge past the marrow house. Frame the walkable ground with taller things nearer the camera than the ground's edge, overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge past the marrow house. Characters/props: Whoever lives in the marrow, at its round door.
- Pip walks behind (guess from the scene text): nothing obvious: add overlapping foreground edges when generating.
- `/occlusion` SAM 3 terms to try: floor.

### 180. `r23_d_overgrown_cart_day_01` — Murk overgrowth arena
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A wide clearing in rough meadow, daytime, where a patch of plants has grown wildly out of control. Grey-green stalks as thick as tree trunks have grown up through and around an old wooden cart, lifting it off the ground and holding it in the air. Purple veins run up the stalks. The grass around the patch is flattened. Puddles of purple-black sludge between the stalks. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge into the clearing; a fight arena, leaving at the top edge once it's cleared. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge into the clearing; a fight arena, leaving at the top edge once it's cleared. Characters/props: Murk creatures among the stalks.
- Pip walks behind (guess from the scene text): tree trunks.
- `/occlusion` SAM 3 terms to try: tree trunk.
- Variant **night** (`r23_d_overgrown_cart_night_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to night. Make the purple veins in the stalks glow faintly.

### 181. `r23_d_wilted_flower_bridge_day_01` — Oddity, a giant dead flower as a bridge
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A small steep-sided stream gully in rough meadow, daytime. A single giant flower, its stem as thick as a tree trunk, has wilted and fallen across the gully, its huge dry grey head resting on the far bank as a bridge. Its dry petals lie scattered in the stream below. Green grass and wild flowers on both banks. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and crosses the dead flower over the gully to the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, banks, bushes and tall grass), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and crosses the dead flower over the gully to the right edge.
- Pip walks behind (guess from the scene text): tree trunks, banks, bushes and tall grass.
- `/occlusion` SAM 3 terms to try: footbridge, grassy bank, tree trunk.

### 182. `r23_d_well_day_01` — Mystery, the well
`playable` · time: day (light wording tested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. An old round stone well in a patch of meadow, daytime, with a small tiled roof over it on two posts. Instead of a bucket, a wooden ladder leads down inside the well into darkness. A hand-painted sign hangs from the roof beam reading (left blank). Grass has grown tall around the well and over the path to it. Walkable ground, one clear continuous surface with nothing tall standing on it: a side screen: enters at the bottom edge through the long grass; a dead end at the well. Frame the walkable ground with taller things nearer the camera than the ground's edge (the signpost, posts or poles, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, signs and banners left blank (text goes on in the engine or Affinity).
```
- Walkable: a side screen: enters at the bottom edge through the long grass; a dead end at the well.
- Pip walks behind (guess from the scene text): the signpost, posts or poles, rocks.
- `/occlusion` SAM 3 terms to try: dirt path, rock, wooden post.
- Text on screen (exact): "BACK IN 5 MINUTES". Generate the sign blank; add the words in the engine or Affinity. Planning's call.

### 183. `r23_d_fungus_lantern_dusk_01` — Second optional hint at hub 3's light-hating fungus
`playable` · time: dusk (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen, mystery
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. The edge of a wood at dusk. A patch of pale grey fungus grows across the dark ground under the trees in thin overlapping layers. In the middle of the patch, a single lit lantern has been set on a flat stone, and the fungus stops in a neat circle all the way around it, leaving bare earth in the ring of light. Nobody around. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge and leaves at the right edge along the wood's edge, past the ring of light. Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, rocks, lamp posts or hanging lanterns), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: evening light, deep blue sky fading to soft pink and gold at the horizon, small warm lanterns or lit windows glowing, colours vivid and saturated. Mood: festive and busy-looking even without people. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the left edge and leaves at the right edge along the wood's edge, past the ring of light.
- Pip walks behind (guess from the scene text): tree trunks, rocks, lamp posts or hanging lanterns.
- `/occlusion` SAM 3 terms to try: lantern, rock, tree trunk.

### 184. `r23_d_camp_night_01` — Rest stop on the rise
`playable` · time: night (light wording untested) · place: The road from hub 2 to hub 3 · canon tag: invented · padding (no beat), optional side screen
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A flat grassy rise at night overlooking the marsh below. A ring of stones with the embers of a small fire. A fallen log to sit on. A lean-to made of bean poles and leafy vines. In the distance below, a village of huts on stilts stands in calm water with a few windows lit. Purple smoke trails cross the starry sky. Walkable ground, one clear continuous surface with nothing tall standing on it: a rest stop: enters at the bottom edge onto the rise and leaves at the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (posts or poles, hanging branches, vines or bunting, buildings and stalls, rocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: clear moonlit night, deep saturated blue sky with a bright moon and stars, soft cool light on the ground, warm lantern glow where the scene has lights, crisp and readable. Mood: quietly wrong: purple-black murk creeping into an otherwise living place. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: a rest stop: enters at the bottom edge onto the rise and leaves at the top edge. Characters/props: Pip sleeps under the lean-to.
- Pip walks behind (guess from the scene text): posts or poles, hanging branches, vines or bunting, buildings and stalls, rocks.
- `/occlusion` SAM 3 terms to try: building, hanging foliage, rock, wooden post.
- Variant **dawn** (`r23_d_camp_dawn_01`): an edit pass on this picture (same seed and depth hold), not a new generation: Change the time to dawn. Make the fire cold with a thin line of smoke still rising. Add mist over the marsh below.


## Queue section: Hub 3: the garden village

### 185. `h3_garden_village_day_01` — Drafted by Claude from the record and the hub 3 beat
`establishing` · time: day (light wording tested) · place: The garden village (hub 3) · canon tag: mixed
Beat: Hub 3: the garden village
```
A village inside a high stone garden wall covered in climbing vines, daytime. Small houses stand among raised beds, trellises and vegetable patches, with paths of packed earth between them. A deep ditch runs across the village, bridged by a thick living vine with its stems woven flat on top. Watering cans sit beside the beds. In one corner the plants along a path have wilted grey and flat, with purple-black stains on the soil; across the path a bean plant has overgrown and swallowed a garden shed, its stalks as thick as tree trunks. Lighting: bright soft daylight through the windows, warm light on the floor. Mood: Tended and green, with something wrong in one corner. Avoid: no people, no animals, no characters, no lettering.
```
- Not a playable screen, so no walkable ground and no occlusion work. Story Room route note: an establishing still of the garden village, not a playable screen.
