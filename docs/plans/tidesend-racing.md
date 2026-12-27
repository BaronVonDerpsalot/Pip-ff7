# Racing in Tidesend, on one page

Proposed 2026-12-27 for the user to correct. Agreed so far: racing is part of Tidesend; whoever wins the Tide Cup decides the tide; the cousins' outfits; karts that look like karts; and every district can earn a track, now that the race in The Divide (THE-357) is built and he calls it amazing. **New** marks what he hasn't seen yet. He reads and edits it as a Claude Doc: https://claude.ai/artifact/3darAbH8sjz7ocDqDqGjuH (THE-355)

**In one line:** the cousins are fighting over who comes first, so the town settles it the only sensible way, with a race.

## Why they race
- **The Tide Cup is the old agreement.** The story page says the cousins once had a tense sort of deal about the water. This was it: whoever's team won the Cup decided the tide until the next one.
- **The murk ended it.** Greed made each of them want all the water, more than they wanted a fair chance at it. They called off the Cup and hid the gate handles instead.
- **The jammed gate cut the track in half.** The lap runs over it, so nobody has raced since.
- **So Pip's quest brings racing back.** The gate comes down, both cousins claim the bridge, and the lap is whole again. They're no wiser, but they have a better way to argue.
- The Cup is a teacup. One cousin has the cup, the other has the saucer, and each says theirs is the trophy.

## What they race
**Karts that look like karts, and Pip builds his own.** The boat on wheels isn't lost. It's one of the bodies you can win.

## The garage (new)
It's in the rooster's hangar, the upturned boat he lives in just outside The Divide (`pilot-mentor.md`): half biplane, half pile of spare parts.

- **You pick four things:** a body, wheels, an exhaust, and one silly thing for the top. Then a colour. The kart turns round in front of you with Pip sat in it.
- **The exhaust is where the fart comes out,** so every one sounds different.
- **Most parts come from people Pip has helped.** Some are won from rivals. So Christine fills the garage by talking to everybody, which she does anyway, even if she never wins a race.
- **Parts only nudge the driving.** The body changes how hard you shove, the wheels how much you slide, and the exhaust whether a boost is short and hard or long and gentle. The silly thing does nothing at all.
- **The red kart you've been driving stays exactly as it is.** It's the middle of everything, and you can always go back to it.
- **No bars or numbers.** The rooster tells you what a part does, in his own words.

| Part | To start with | From people in The Divide | Won |
| --- | --- | --- | --- |
| Body | The red kart | Reader Plashett's bathtub. The tide came when he said it would, and he's gone off baths | The boat on wheels |
| Wheels | Plain ones | Nettle's mangle rollers, or Dilly's spare ferry pulleys | |
| Exhaust | A plain pipe | The Sopwells' second teapot. Each thought they were hiding it from the other | Isolde's tuba |
| Silly thing | | The Mudge children's fishing rod, or Captain Oakes's ship's bell | Bartle's tall hat, or Isolde's lampshade |

## Who races (new)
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

## How it shows when nobody is racing
- **Two teams, two colours:** mustard yellow and deep blue, on the servants, the drivers, the karts and the flags. One look tells you whose side anything is on.
- **The track is part of the street:** painted posts on the bends, rope bumpers on the corners, old skid marks, lap times chalked on walls.
- **A few people, not everybody.** Mr Tolliver is the race steward, and a servant from each side quietly slips him a coin before the start. The Mudge children race a crate. Nettle can't stand any of it, because of the mud on her washing.
- **Each district has a job.** The Archduke's yard is in Croaksworth's Reach and the Duchess's is on Spawnbury's Strand. The bell on Bell Tower Quay starts every race.

## Where I'd push back
1. **Start the garage small.** The 13 parts in the table already make 108 different karts, before colours. Add more once you've played with it.
2. **No best kart.** Any kart should be able to win, and losing never costs you a part. Otherwise she'll build the fast one instead of the funny one.
3. **Try it on the TV.** Casting adds a delay nobody has measured yet, and that decides how forgiving the steering has to be.
4. **The story never waits on winning.** Christine wanders off the main path, and some people hate racing games. Win, lose or skip, the story carries on.
5. **Keep it Tidesend's.** Later regions can have the shape, and perhaps one race. If every region is about racing, none of them is.
6. **Racing doesn't mend the feud.** That belongs to the Halfway Path, where the cousins finally stand on the same plank.

## For whoever builds the garage
THE-361. Not in the doc, and not started: it waits for the user's yes.
- **Script-made parts, no credits.** `KartModel._ready` builds the red kart from boxes today. Split it into a body, wheels, exhaust and topper, each a small
  function with a colour, and keep `_melt`, so a built kart costs no more to draw than now. Rivals use the same parts through `data/kart/divide_race.json`.
- **Handling goes through shares, never the numbers at the top of `KartBody`.** `pace` and `hold` are there already, but `KartRace` sets both back to 1 as
  it runs, so a kart's own share has to be multiplied in after that. Boost length and shove need a share each. Start within 4% either way: at 17 m/s
  on this lap that is about a second and a half a lap. All four shares at 1 must drive exactly as the red kart does.
- **Prove no kart is best** with the bot: `scratch/kart/race.tscn`, the same `pace` for every build, and compare lap times.
- Parts he owns and the kart he built go in the run's save, not `user://kart_race.json`.
- One screen, worked by up, down, left, right and talk, so the pad, keyboard and phone are equal. No typing, no menus inside menus.
- First version: the parts The Divide can give, the hangar plain but with room for a small biplane, the rooster's lines agreed with the user. Then he tests.
