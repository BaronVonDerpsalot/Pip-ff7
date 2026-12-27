# Kart racing on a real circuit in Tidesend: can it be done, and how

Planned 2026-12-25. Only what has a line in `docs/DECISIONS.md` is decided. Built so far: the test drive and the race in The Divide (`../recipes/kart.md`). The user, on 2026-12-27 after trying it on the PC: "Ha! AMAZING!" Still to hear: the phone's frame rate, and the delay when cast to a TV. The user's question: "kart racing. A real circuit in a real part of the next region. Can it be done?"

**Answer: yes.** We already have most of the parts. Two things decide whether it is good: that part of Tidesend is laid out as a racetrack first and a town second, and the steering has to survive the delay of casting a phone to a TV.

## What we already have
| Part | Where | What it gives the kart race |
|---|---|---|
| Moving something fast down a bending course by hand-written numbers, not the physics engine | Zorbing (`docs/recipes/zorbing.md`) | Steering, drift in bends, ramps, falling off and being put back, rails, medals by time |
| Rivals, checkpoints, gates, arrows on the ground, race music, easy mode | The barrow race (`scripts/barrow_race.gd`) | Rivals that follow the road at a set pace, and the race rules |
| Playing in the live village with no loading screen | The place host (`docs/recipes/minigames-3d.md`) | Pip talks to a host, the camera glides back, the race starts where he stands |
| Roads that run into each other and follow the land | `docs/recipes/roads.md` | The track itself, drawn as part of the town |

New work: the kart's feel, a closed lap that knows how far round everyone is, rivals that overtake and make mistakes, and a chase camera for speed.

[Kenney's Starter Kit Racing](https://store.godotengine.org/asset/kenney/starter-kit-racing/) (MIT code, CC0 models and sounds, 1.5 MB, Godot 4.6 and up) is worth taking for its kart models, engine and skid sounds. Its driving code is a ball pushed by the physics engine, with no laps or rivals (read, not run), so ours should stay on the zorbing method: it is easier to tune and cheaper on a phone.

## The user's brief (2026-12-25)
"The idea would be for the kart racing to take place on real streets of the region, with villagers hidden away, and barricades put up. I'd design the layout of that area as a racetrack first, so it plays beautifully."

So the track comes first and the streets, houses and squares are fitted round it. On race day:
- villagers are hidden away;
- barricades close every side street, so the lap can't be lost and there is one way to go. They also help the phone: what is behind them and out of sight needn't be drawn.
- when the race ends the barricades go and it is an ordinary part of town again.

## The track comes before the town
Since 2026-12-27 every Tidesend district must hold a lap, checked by a tool: `../recipes/town-map.md`, "Every district holds a lap". What
racing means to the town is proposed in `tidesend-racing.md`.

Wickwater's map has almost no loops, because it was laid out for walking. Measured from `data/districts/wickwater.json`: four small ones of 146 to 255 m, and one of 827 m through Lantern Market, Bandstand Green and Organ Courtyard. A kart wants a lap of about 600 m: at the test drive's 17 m/s (Pip runs at 6.9) that is about 37 seconds, so three laps take a little under two minutes.

So the order for that area is: draw the lap, drive it in grey boxes, change it until it is fun, and only then put the town round it. The numbers to start from:
- one closed loop of 500 to 700 m on real streets, with no dead ends or steps on it;
- road at least 10 m wide (Wickwater's streets are 10 m) and 12 to 14 m on the main straight, so four karts fit side by side;
- bends you can see coming, a hill or a jump, and one tight corner to be remembered by;
- side streets that meet the lap at a mouth a barricade can close, and stalls and posts kept off the road.

### Proposed: the Tide Cup
Start on Bell Tower Quay under the tide bell, run along the Floating Market, climb the banks at Cypress Banks, drop to Spawnbury's Strand past the beached barge, and back to the quay.

The twist comes from Tidesend's own canon (DECISIONS 2026-12-16), where the bell rings as the tide turns and the Sunken Quarter can only be walked at low tide. For two laps the tide is out and the drowned streets are a short cut. On the last lap the bell rings, the water comes in, and the short cut is gone or a gamble. The two frog cousins make natural rival team owners. Boost is a fart, fuelled by beans picked up on the road, as in zorbing.

## Risks, worst first
1. **Delay between the pad and the picture when she casts to the TV.** Casting always adds some, and a kart needs quick steering more than anything built so far. We have not measured it. Ways round it: a USB-C to HDMI cable instead of casting ([Samsung lists the S23](https://www.samsung.com/us/support/answer/ANS00062657/) as able to do it), playing on the phone's own screen, and forgiving steering with a little help towards the road.
2. **Speed on the phone.** The Android copy uses the simpler renderer and starts on Medium quality, and we have no frame rate from any phone yet. A kart crosses town two and a half times faster than Pip runs, three times on a boost, and the town builds itself 110 m ahead, which at 17 m/s is about 6 seconds away. That is likely to stutter if left as it is. So the race loads its whole loop behind the start countdown and holds it, hides the villagers, and switches off what is behind the barricades and can't be seen from the track. Rivals follow the road by sums, with no physics. If it still can't hold a steady 30 fps on the phone, the same streets run as a separate, lighter copy, and the player sees no difference apart from a fade.
3. **Feel.** Karts are only fun when the steering, drift and sense of speed are right, and that takes several rounds of the user playing. It is the reason to try it early, in plain grey boxes.
4. **Only one district of Tidesend is drawn** (The Divide, 27 Dec). The feel can be proven first in grey boxes and in Wickwater; a circuit across several districts can't be finished before they are.
5. **The camera at speed** among houses: walking has a check that keeps houses from blocking the view. The race needs a lower, fixed chase camera and nothing overhanging the track.

## Order of work
1. **Test drive, before any of Tidesend is drawn.** A plain kart with Pip in it and no rivals, on two tracks: a first grey-box draft of the lap, for the feel, and a 237 m loop of real streets round Market Square, Dumpling Quarter and Awning Maze in Wickwater, for speed among real houses. Reached from the debug menu only. It comes as a PC copy and an Android copy, with the frame rate written to a log. This answers risks 1 to 3 and tells us the road width and corner sizes the lap needs. One thread, Opus 5.6 at medium. No Meshy or RunPod: a kart made of boxes stands in. Built 25 Dec: `docs/recipes/kart.md`. **The user's verdict, 2026-12-27:** "I tried karting on mobile, and it was amazing." Which lap, which phone and what frame rate aren't noted, and casting to the TV is untried.
2. **Design the lap with the user, before that part of Tidesend is laid out.** The lap is a short list of numbers (bends, widths, hills), as zorbing's hill is, so a change is quick to drive again. It is driven in grey boxes until the user says it plays beautifully. Then the rest of the area is planned round it, and its shape is fixed.
3. **The race, once those streets stand in 3D.** The first is The Divide's: the build brief below.
4. **Polish**, after the user has played it (`docs/recipes/staged-build.md`): proper karts, a kart per character, crowd, music, time trial with a ghost of her best lap. Karts from Meshy cost about 15 credits each at the last measured price, so about 60 for four. That needs the user's yes.

Done looks like: the user drives three laps from a talk with the host, on the PC and on the phone, at a steady 30 fps or better on the phone, and wants another go.

## Build brief: the race in The Divide
THE-357. One thread, Opus 5.6 at medium. **Don't start until The Divide's scenery is on main.** Read `../recipes/kart.md`, `../recipes/town-map.md` and
`../recipes/staged-build.md` first. No paid models: box karts, and the villagers there already are.

**The user said yes to (2026-12-27):** one full race on The Divide's lap, tuned until he doesn't want to put it down, before any other track.
If it gets there, there is no limit on tracks. The plan he said yes to names five things:
- **Rivals with grudges.** They block, boast, make mistakes, and remember what you did to them last race.
- **A track that changes mid-race.** The bell rings, the tide comes in, and the short cut becomes harbour.
- **One trick, easy to learn and hard to master.** A fart boost out of a drift: hold it longer for more, too long and you spin.
- **A different reason to race each time** (a delivery, a chase, a duel, a relay). That is for the tracks after this one.
- **It matters.** Winning changes the town: flags, gossip, who is smug at the bakery.

**Suggested, not agreed** (`tidesend-racing.md`, still with him): the Tide Cup and its backstory, boats on wheels, the cousins' servants as the
rivals, Tolliver as steward, a leap off the bluff, a ghost of your best lap. Build so these can change: names, colours and lines in data. Check
that page and `DECISIONS.md` for his answer before writing any line.

**What is there already**
- The driving: `scripts/kart/kart_body.gd`. **He called it amazing, so don't change its numbers.** The spin and the longer boost are new: put them
  behind a switch, and let him feel both.
- The lap: 621 m, only once the gate is freed. `tools/town_map/lap.py` finds it, and `best(map)[0]["ring"]` in it is the line, a point every 2 m, to
  start `data/kart/divide.json` from. Run the checker again first: the scenery may have moved things.
- The race rules, and rivals that keep a pace along a line: `scripts/barrow_race.gd`. Laps, countdown, card and touch buttons: `kart_game.gd`.
- `kart_place.gd` clears the streets, but it was written for Wickwater's builder. The Divide runs on `scripts/towns/` (`TownGround.height`,
  `set_tide`, `free_gate`), so expect to write its host.

**What is new, hardest first**
1. Rivals that overtake, block and make mistakes, and stay close without looking as if they cheat. By sums along the line, no physics.
2. A short cut. `KartCourse` knows one line, so it needs a branch that still counts how far round everyone is. The Mud Cut as drawn is 152 m
   against the West Front's 172, and 3.5 m wide: too narrow, and hardly worth taking. Agree a better line with whoever owns the map.
3. The tide coming in during a race, with nobody trapped: whoever is on the harbour floor when it turns is washed back to the road.

**Order**
1. The lap with nobody on it, driven by the bot, then by him. Move bends now, while it is cheap.
2. Three rivals. Then the tide and the short cut. Then the spin.
3. A host to talk to, easy mode, and a skip. Win, lose or skip, the story carries on (suggested).
4. One thing in the town that changes when he wins. The rest of "it matters" goes in the polish issue, which this thread must make.

**Done when:** a bot finishes three laps against the rivals at both tides without getting stuck; it holds 30 fps or better on the phone; the PC and
phone copies are with him; and he wants another go. Ask which device he raced on, and whether he has tried it cast to the TV: that delay is
still unmeasured, and easy mode's steering help depends on it.

## Open for the user
- The Tide Cup idea and its route: right, or somewhere else? The brief above settles real streets, barricades and track first; the tide and the place are only proposals.
