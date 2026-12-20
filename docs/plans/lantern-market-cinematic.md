# Lantern Market: arrival cinematic beat sheet and key-still prompts

Chunk 3 of the story run (THE-217), 2026-12-20. Brainstorm for the user to correct; **nothing here has been generated and nothing is built.** Method: `docs/recipes/story-weaving.md`, section 5 (the heaviest medium only where the weight is) and section 2 (arrive: "the place's wonder and its one rule"). Voices: `docs/plans/voice-sheet.md`. Look: `docs/plans/region-looks.md`, `docs/recipes/painting-from-blockout.md`.

## What this cinematic is for
The district's one cinematic (weaving, section 5: one per district). It is the **arrive** beat of Wickwater (`wk_arrive` in `lines/story.txt`), so it does one job: show the place's wonder, and its one rule, in under 40 seconds, and hand Pip over to `lm_welcome` (the in-engine first talk with the ice cream counter, `lines/cutscenes.txt`).

- **Wonder:** the lanterns and the music are one thing, and everyone in the village glows in time.
- **The rule:** everyone tiptoes (Mistle, `wk_mistle_again`), because the Bog Organ sleeps in the middle of it all.
- **The turn it plants:** the market counts. Every scoop is counted twice since the Mouldworks blew (`ice_cream_rain`). Pip's theme (shared, not counted) is shown by contrast, never said: Pip never carries it in words (weaving, section 1).
- **It plants, it doesn't pay off:** a counted tub, a flicker that's a little late, a toad's back turned. The ledger rows are at the bottom.

Tone: warm, a little funny, never scary. Pip is earnest. No real-world references, no lettering anywhere in frame (signs painted blank, words go on in-engine).

## How it's made
- **Key stills** (below) are FLUX paintings, no people, no Pip, no lettering. They carry shots 1, 3, 5 and 7 as slow camera moves in the engine (pan or push on a flat picture) or as a short Flow clip started from the still.
- **Shots with Pip** (2, 4, 6) are staged in the 3D district with the rig, `docs/recipes/cinematics-tracked.md`. Pip is never generated (CLAUDE.md, "Never").
- **Mistle and Firefly** are the existing creature models.
- **Music:** the district tune, soft, with one note that comes in a beat late (Mistle's flicker). Sound design only; no new track needed.

## Beat sheet (about 38 seconds)

| # | Seconds | Shot | Medium | What happens | Line, if any |
| --- | --- | --- | --- | --- | --- |
| 1 | 0 to 6 | Wide vista over the lantern roofs from the causeway end, dusk-gold light | Key still K1, slow push in | Strings of seed-pod lanterns, bunting, one tall chimney with a thread of smoke. A tune with no band in it. Lanterns swell with each phrase. | none |
| 2 | 6 to 11 | Pip small in frame, from behind, walking in down the paved street; Firefly at his shoulder | Tracked rig | He stops and looks up. His hands stay by his sides. | Pip [happy]: "...Oh." |
| 3 | 11 to 17 | Close on the stalls: berries, carvings, quiet pots, a cloth rack. A paw tallies a slate (painted blank) | Key still K2, tiny pan | Every scoop in a tub gets a tick. A second tick, over the first. | Stallholder (off screen): "Forty-one." |
| 4 | 17 to 21 | Pip's face, side on, mid walk | Tracked rig | He tries to see what the counting is for, and can't. He grins anyway. | Pip [happy]: "Is that a game?" |
| 5 | 21 to 28 | Mistle by a lamp post: her glow goes on, off, on, a little late. Beyond her, a toad on a doorstep turns his back | Key still K3 + Mistle model | Lamplight flutters at her flicker. The toad folds his arms. | Mistle [worried, scared]: "Wipe your feet. Three times. There's no mat." |
| 6 | 28 to 34 | Through the arch, the sleeping Bog Organ, huge, breathing; folk tiptoe round it carrying trays | Key still K4, slow tilt up | A breath in, the courtyard holds still, a breath out, the tune goes on. A tray wobbles; a squirrel catches it. | Firefly: "Everyone tiptoes." |
| 7 | 34 to 38 | Back to Pip at the stall, holding out one whole tub he can't believe he's carrying | Tracked rig, then `lm_welcome` takes over | The stallholder's paws stop. Everyone in frame is looking at the tub. | Stallholder: "Oi! You! Is that a TUB?" (the first line of `lm_welcome`) |

Pip's shots are all small in frame or from behind except 4 and 7, so a bad rig angle costs little. If the tracked-cinematic setup isn't ready, shots 2, 4 and 7 can be cut: the stills alone (1, 3, 5, 6) run about 24 seconds and `lm_welcome` follows.

## Key stills

Prompt shell: **scene + style suffix.** Suffix, word for word (`docs/story/screen-prompts.md`, "Style suffix"):

```
Ghibli Art, modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright saturated greens, bright daylight
```

Settings for all of them: FLUX.1-dev fp8, Ghibli-Art LoRA at 1.0, 16:9 at 1920x1088 then crop to 1080, three seeds each (seed luck beats LoRA choice, DECISIONS 2026-12-17). No negative prompt exists, so say what is there. Never write "sunset" or "sunrise" (the trials went sepia): the golden light below is "late afternoon sun low through the lanterns", which stays untested. If it goes sepia, fall back to the suffix's "bright daylight" and let Godot grade the evening in the shot.

**K1: the vista (shot 1).** Establishing still, so no camera sentence and no depth hold needed (screen-prompts, "reveal, insert and establishing stills are cinematic stills").
```
a wide view looking down over a small marsh village from the end of a long wooden causeway, rows of round-roofed timber houses with red lacquered beams, jade-green clay roof tiles and cream plaster walls, strings of round seed-pod lanterns and triangular bunting criss-crossing between the rooftops, the lanterns unlit and pale, a single tall chimney with a thin thread of smoke, wooden walkways between the houses, a calm green marsh and reeds in the foreground, gentle blue sky with soft clouds, no people
```

**K2: the counting stalls (shot 3).** Insert, closer than gameplay.
```
close view of a row of four market stalls on a paved village square, a berry stall with baskets of bright round berries, a carving stall with little carved frogs in a row, a pot stall with plain round clay pots, a cloth stall hung with bunting, striped awnings in red and cream, a large stone ice cream tub with its lid off on the middle counter and a blank slate board leaning against it, wooden counters and woven baskets, lantern strings overhead, nobody behind the counters, no writing anywhere
```

**K3: Mistle's lamp post (shot 5).** Mistle is added in the engine; keep the post and the toad.
```
a quiet corner of a village street at the foot of a tall iron lamp post with a round seed-pod lantern, a wet doorstep with no mat, a timber cottage with a round door, a round-faced toad sitting on the step with his back turned and his arms folded, damp stone and a puddle, ferns in clay pots, soft late afternoon sun low through the lanterns, long gentle shadows, no other figures
```

**K4: the sleeping Organ (shot 6).** The Organ is canon: reeds and hollow bones, house-sized, asleep. Existing models are `assets/creatures/bog_organ_asleep` and `bog_organ_swirl`; use the painting for the *moment*, not as a model sheet.
```
looking through a stone archway into a round courtyard where a gigantic sleeping creature the size of a house lies curled, made of tangled green reeds and long pale hollow bones with a row of pipes along its back, the pipes breathing out tiny puffs of golden light, strings of lanterns hung over the courtyard, a low stone wall worn smooth round a still pond, empty tiptoeing wooden trays on the wall, a heavy hush
```

**K5: the climb (for the cutaway into Committee Hall).** An optional still for the district's far gate, not in the beat sheet above: use it as the loading-free fade between districts.
```
a broad flight of wide shallow stone steps winding up a green hillside between timber houses, terraced gardens and clotheslines of bunting, a pale marble hall with a round roof at the very top in warm light, wooden handrails, potted ferns, a long line of lanterns climbing beside the steps, no people
```

**K6: the sweet shop door (interior spot, door at Square A).** The district has doors to painted interiors that currently borrow the toad and hut interiors (`lantern-market-3d.md`, round 2 and 4): this is the first real one. Interiors are unconstrained (DECISIONS 2026-12-19), so no depth hold.
```
inside a tiny village sweet shop, wooden shelves of glass jars of coloured boiled sweets, a round counter with brass scales and a stack of paper bags, a low arched window with round panes letting in warm light, bunting strung across the ceiling, a worn rug, hanging copper pans, a tall stool, no people, no writing on any label
```

### Generation checklist (for whoever runs it)
- Seeds 101, 202, 303 each: 18 paintings. About 24 s each on a 4090 (`painting-from-blockout.md`), under the watchdog and kill switch (`recipes/runpod-killswitch.md`). Rough cost 0.30 to 0.50 USD including pod start. **Not run; needs the user's yes** (CLAUDE.md, "Money").
- Check each for strays: Ghibli Art adds small people even when told "no people", and lettering on signs (screen-prompts, "What the trials taught").
- Show a contact sheet (all 18 on one sheet, labelled by K number and seed), not file names, when asking the user to choose.

## Ledger rows to add on the user's yes
Plants and payoffs for the arrival, none built yet (`docs/plans/story-plants-payoffs.md`):

| Plant | Where planted | Payoff | Where it pays off | Source |
| --- | --- | --- | --- | --- |
| "Forty-one" scoops, ticked twice | Shot 3, then `lm_stallholder_again` and the rope stall (`lantern-market-lines.md`, quest 3) | The same number measures the causeway: counting that never adds up. In the finale nobody counts. | `ice_cream_rain` payoff; the rope quest's done line | proposed |
| Mistle's flicker a beat late | Shot 5 | Visitors' swirl flicker; the flannel quest | `wk_visitors`; `wk_mistle_again` | canon (`the_worried_fairy`); the timing is proposed |
| The toad's back turned | Shot 5 | His stomp in the murk push | `wk_murk_push` | canon (B35); the shot is proposed |
| "Everyone tiptoes" | Shot 6 | Tiptoe quest: the Organ must not wake | tiptoe | canon (`the_bog_organ_...`) |
| Pip holds a whole tub | Shot 7 | The first counted tub (B29, B38) | `ice_cream_rain` | canon |

## Open for the user
- Should the arrival run before the first walk in, or play the first time Pip reaches the Market Square (as `lm_welcome` does today)? Recommended: the first time he reaches Square A, as a trigger with `when: ch:wk_arrive`, so it can't replay.
- Is dusk-gold right for the arrival, when the district itself is lit by day in play? Recommended: yes for the cinematic, since the lanterns are the wonder; the district stays daylit in play.
