# Racing in Tidesend, on one page

Proposed 2026-12-27 for the user to correct. Agreed so far: racing is part of Tidesend; whoever wins the Tide Cup decides the tide; the cousins' outfits; karts that look like karts; every district can earn a track, now that the race in The Divide (THE-357) is built and he calls it amazing; and the garage and the three racers, which he read and annotated on 27 Dec. **New** marks what he hasn't seen yet. He reads and edits it as a Claude Doc: https://claude.ai/artifact/3darAbH8sjz7ocDqDqGjuH (THE-355)

**In one line:** the cousins are fighting over who comes first, so the town settles it the only sensible way, with a race.

## Why they race
- **The Tide Cup is the old agreement.** The story page says the cousins once had a tense sort of deal about the water. This was it: whoever's team won the Cup decided the tide until the next one.
- **The murk ended it.** Greed made each of them want all the water, more than they wanted a fair chance at it. They called off the Cup and hid the gate handles instead.
- **The jammed gate cut the track in half.** The lap runs over it, so nobody has raced since.
- **So Pip's quest brings racing back.** The gate comes down, both cousins claim the bridge, and the lap is whole again. They're no wiser, but they have a better way to argue.
- The Cup is a teacup. One cousin has the cup, the other has the saucer, and each says theirs is the trophy.

## What they race
**Karts that look like karts, and Pip builds his own.** The boat on wheels isn't lost. It's one of the bodies you can win.

## The garage
It's Tad Fairweather's, in the upturned boat he lives in just outside The Divide (`pilot-mentor.md`): half biplane, half pile of spare parts.

- **You pick four things:** a body, wheels, an exhaust, and one silly thing for the top. Then a colour. The kart turns round in front of you with Pip sat in it.
- **The exhaust is where the fart comes out,** so every one sounds different. There's a hole in the seat, so Pip can feed the engine.
- **Tad has to explain the hole.** He's noticed what Pip can do, and he's built something for it. But he's far too much of a gentleman to say what it's for, and he ties himself in knots trying. Then Pip farts, and Tad says something like "better out than in".
- **Most parts come from people Pip has helped.** Some are won from rivals. So Christine fills the garage by talking to everybody, which she does anyway, even if she never wins a race.
- **Parts only nudge the driving.** The body changes how hard you shove, the wheels how much you slide, and the exhaust whether a boost is short and hard or long and gentle. The silly thing never touches the driving, but each one has its own gimmick to see or hear.
- **The red kart you've been driving stays exactly as it is.** It's the middle of everything, and you can always go back to it.
- **No bars or numbers.** Tad tells you what a part does, in his own words.

| Part | To start with | From people in The Divide | Won |
| --- | --- | --- | --- |
| Body | The red kart | Reader Plashett's bathtub. The tide came when he said it would, and he's gone off baths | The boat on wheels |
| Wheels | Plain ones | Nettle's mangle rollers, or Dilly's spare ferry pulleys | |
| Exhaust | A plain pipe | The Sopwells' second teapot. Each thought they were hiding it from the other | Isolde's tuba |
| Silly thing | | The Mudge children's fishing rod, or Captain Oakes's ship's bell | Bartle's tall hat, or Isolde's lampshade |

The gimmicks (new): an old boot swings about on the end of the rod, the bell dings at every bump, the hat pops up on a boost, and the lampshade lights up in a drift.

## Who races
It's two against two, and Pip makes up the numbers. These are the three you've already raced, with names and sides. Their karts are built from the same parts: tall and mustard for the Archduke, low and blue for the Duchess.

| Racer | Side | How they drive |
| --- | --- | --- |
| **Bartle Grubb**, an otter | The Archduke's | Right in front of you, on purpose |
| **Isolde Flick**, a frog | The Duchess's | Beautifully, until she thinks somebody's watching |
| **Morris Dabney**, a newt | Whichever side Pip turned down | Politely. He owns a tall hat and a lampshade, and changes on the start line |

## The races
- Pip picks a side each time, and the other cousin is insulted until the next one.
- **The winner decides the tide.** Until the next race, the harbour rests where the winning side likes it (new): high for the Archduke, so his boats float, or low for the Duchess, so her wardrobe dries out. Pip's levers can still change it.
- **Every district can earn a track,** each with its own reason to race: a delivery, a chase, a duel, a relay.
- **The Tide Cup is the big one.** It crosses several districts near the end of the region. The drowned streets are a short cut until the bell rings on the last lap and the water comes back.
- Still to come in The Divide: a leap off the bluff, and a ghost of your best lap to race.

## How the racing opens up
The user, 2026-12-28: "The first races, being fun only, should be winnable without jumps, drifting, or farts. Then, as the opposition gets tough, tad helps pip gain the upper hand using his natural... Talents".

| | When | The others | What Pip can do | What's said |
| --- | --- | --- | --- | --- |
| **1. For fun** | From the start | Taking it easy | Steer | `ask_fun`, `grid_fun` |
| **2. It counts** | Pip knows the story (`DivideFolk.knows_sides`), and races for a cousin | Trying. There's a harbour riding on it | Still only steer, so it's hard to win and not impossible | `ask_counts`, once; `grid` |
| **3. The hop** | He has finished a race for a cousin, and Tad is home: the next visit to the garage | | Hop and drift, with a very small fart on each hop | `dv_tad_race_word`, `dv_tad_hop` |
| **4. They've practised** | His next race for a cousin | Out of reach: this one is meant to be lost (the user, 2026-12-29). His own side's driver is just quicker | | `grid_hop` |
| **5. The seat** | He has finished a race for a cousin since the hop: the next visit to the garage | | The big farts, for the boosts. Holding one in makes it bigger, and he can hardly steer while he does | `dv_tad_catching_up`, `dv_tad_seat`, `dv_tad_seat_hold` |
| **6. All of it** | After that | As quick as they get | | `grid_fart` |

- **Winning never opens anything, and losing never shuts it.** Finishing is enough.
- **A race for fun stays easy for good,** with whatever he has learned by then, so it's the place to try things.
- **After a race that opens a visit,** the finish card says so (`tad_watching`), or nobody would know to go. If Tad isn't home yet, it waits until he is.
- **The garage opens as it does now,** once Tad has landed, and Pip can build there before any of this. Until the seat is done the engine only says "tk" (`dv_tad_engine_not_yet`).
- **A save that has had something from Tad keeps it.**

## How it shows when nobody is racing
- **Two teams, two colours:** mustard yellow and deep blue, on the servants, the drivers, the karts and the flags. One look tells you whose side anything is on.
- **The track is part of the street:** painted posts on the bends, rope bumpers on the corners, old skid marks, lap times chalked on walls.
- **A few people, not everybody.** Mr Tolliver is the race steward, and a servant from each side quietly slips him a coin before the start. The Mudge children race a crate. Nettle can't stand any of it, because of the mud on her washing.
- **Each district has a job.** The Archduke's yard is in Croaksworth's Reach and the Duchess's is on Spawnbury's Strand. The bell on Bell Tower Quay starts every race.

## Racing that lasts (new)
The user, on this page: "I'm not sure if I want racing to be a novelty. We're big mario kart players in the house, so if done right, this could be a thoroughly enjoyed feature." So racing goes on past Tidesend. These are suggestions for how:
- **Two of you on one screen.** This is the one I'd most like to try. It needs two pads, and two views cost more to draw than one, so it's a PC and TV thing first. The phone may not manage it.
- **Race whenever you like.** A Race choice on the title screen, with every track and kart part you've found, and no story in the way.
- **Every region has tracks, and its own twist.** Tidesend has the tide. Tendwell's short cuts could grow while you race, and Lowmere's could only show in lamplight. Wickwater already has a lap from the test drive.
- **The garage comes too.** Tad gives Pip the key, so the karts carry on.

Tidesend is still where racing is what the town is about. Everywhere else, it's something people love doing.

## Where I'd push back
1. **Start the garage small.** The 13 parts in the table already make 108 different karts, before colours. Add more once you've played with it.
2. **No best kart.** Any kart should be able to win, and losing never costs you a part. Otherwise she'll build the fast one instead of the funny one.
3. **Try it on the TV.** Casting adds a delay nobody has measured yet, and that decides how forgiving the steering has to be.
4. **The story never waits on winning.** Christine wanders off the main path, and some people hate racing games. Win, lose or skip, the story carries on.
5. **Fewer tracks, better tracks.** Four you know by heart beat twelve you've driven once. Each one gets the tuning The Divide's had before the next is started.
6. **Racing doesn't mend the feud.** That belongs to the Halfway Path, where the cousins finally stand on the same plank.

## For whoever builds the garage
THE-361. Not in the doc. The user picked it as the next racing job on 27 Dec, as a first version. One thread, Opus 5.6 at medium. Read `../recipes/kart.md` and `../recipes/staged-build.md` first.
- **Script-made parts, no credits.** `KartModel._ready` builds the red kart from boxes today. Split it into a body, wheels, exhaust and topper, each a small
  function with a colour, and keep `_melt`, so a built kart costs no more to draw than now. Rivals use the same parts through `data/kart/divide_race.json`.
- **Handling goes through shares, never the numbers at the top of `KartBody`.** `pace` and `hold` are there already, but `KartRace` sets both back to 1 as
  it runs, so a kart's own share has to be multiplied in after that. Boost length and shove need a share each. Start within 4% either way: at 17 m/s
  on this lap that is about a second and a half a lap. All four shares at 1 must drive exactly as the red kart does.
- **Prove no kart is best** with the bot: `scratch/kart/race.tscn`, the same `pace` for every build, and compare lap times.
- Parts he owns and the kart he built go in the run's save, not `user://kart_race.json`.
- How each part drives (working defaults, matching Tad's lines). Bodies: red is the middle, the bathtub is heavy and shoves, the boat is light and gets
  shoved. Wheels: plain is the middle, mangle rollers slide, ferry pulleys grip. Exhausts: plain is the middle, the teapot is short and hard, the tuba long and gentle.
- Every body has the hole in its seat, and the exhaust joins on under it.
- One screen, worked by up, down, left, right and talk, so the pad, keyboard and phone are equal. No typing, no menus inside menus.
- First version: the parts The Divide can give, the hangar plain but with room for a small biplane, Tad's lines agreed with the user. Then he tests.
