# Stems: how the music reacts

The Divide's split song (THE-365, 2026-12-27; replaced on 2026-12-28 by a song for each bank) and its kart race's song (THE-366, 2026-12-28) are built; how they work: `../recipes/music.md`. The rest is proposed, for the user to correct (THE-367). He has asked for stems to be used heavily, for races and minigames to have their own music, and for some klezmer. Apart from those two, the ideas below are suggestions until he says yes. Hear most of them on one of his own tracks: https://claude.ai/artifact/PFan6E9Z7K7PwSEzbTjhC6 (private, because it holds Uppbeat audio). He reads and edits this page as a Claude Doc: https://claude.ai/artifact/M732ZMXbtb5aEBHipjPMam

**In one line:** the music is a band that lives in the town. It plays more when things go right, loses players when they go wrong, and the whole band together is saved for the moments that earned it.

## The big one: The Divide's song is split down the middle
- **The Archduke's bank has the drums, bass and guitar.** It stamps about and hasn't got a tune.
- **The Duchess's bank has the tune.** It's lovely, and has nothing to stand on.
- They're the same song, playing at the same time. Out on Dilly's ferry you hear a little of both.
- **Fart at a cousin and the missing half joins in for a few seconds,** while they're nearly nice. Then the grudge comes back and it drops out again. That's what the story already says happens.
- **When the bridge comes down, both halves play together for the first time.** From then on the town has a whole song.

It costs one track and no new story. Nobody has to notice how it works for the bridge to feel good.

## Everywhere, all the time
| When | What the band does |
| --- | --- |
| Pip talks to somebody | The drums step back and the rest gets quieter. They come back on the beat afterwards. Christine talks to everybody, so this one gets heard most. |
| A line is sad or tender | One or two instruments, and nothing else, until the talk ends. |
| The murk is close | The tune goes first, then the rest goes muffled, as if it's next door. A fart brings it all back. |
| A mega fart in public | The band stops dead, then comes back one at a time, pretending it didn't hear. Rarely, or it stops being funny. |
| Night | The same song without its drums. One track does a place's day and its night. |
| Pip helps somebody | One more instrument joins that district for good. A finished district has its whole band. |

## Races
Built for The Divide's kart race (THE-366, 2026-12-28; how it works: `../recipes/music.md`, "The race's song"). Later races copy it.
- **The band grows as Pip moves up the field.** Drums on the start line, the bass at Go, then guitar, piano and the rest for each place gained. In front, everybody plays; drop back and it's the engine room again, so you can hear how you're doing without looking.
- **The last lap goes frantic:** the same song, a tenth faster and higher.
- **A boost** makes the whole band lurch forward, **a spin** drags it down, and **falling in the water** muffles it until Pip is out.
- Each race needs one track with a steady beat and five or six layers. The Divide's is Vroom Vroom Vespa (121 beats a minute); Making Tracks (120) is the next best on paper.

## Bosses
- **The boss has stolen the band.** The fight starts muffled, with hardly any tune, and each stage Pip wins gives him an instrument back. He's winning when it starts to sound like his song.
- **The music comes from Filmstro, not Uppbeat.** It exports real instruments and three strengths of the same track; most Uppbeat boss tracks measured have too few layers to take apart. How to export one: `../recipes/music.md`, "Adding a Filmstro track".
- A new stage lands on the beat. A stunned boss stops the music with him.
- Wickwater's murk scene already brings a band in player by player as the notes are caught (`../recipes/night-piano.md`), so this is a second use of something that works.

## The arrows and buttons game, with lots of tracks
**Do stems make the prompts easier to place? Yes.** The game already makes its own prompts by listening to a song (`scripts/night/song_chart.gd`), but it has to guess from everything at once. With stems it can listen to one instrument.

Measured on seven of his packs with a steady beat: how many notes land on the beat's grid (sixteenths, within 0.03 s).

| Listen to | On the grid | Use it for |
| --- | --- | --- |
| Drums | 96 to 100% on five, 80% and 68% on the other two | Finding the beat, and the easy prompts |
| Guitar | 80 to 99% on five | The main prompts |
| Bass | 52 to 88% | Slow prompts, moved on to the beat |
| Voices | 29 to 37% on four | Holding a button, never tapping |

- **You play an instrument.** Miss, and that instrument drops out for a moment. Catch the next one and it's back.
- **One track is three games:** drums for easy, guitar for normal, both for hard. So a bunch of tracks is a big songbook.
- Nobody writes prompts by hand, but somebody has to play each song once before it goes in.
- The dance-off is different: its steps are written by hand for one tune. It could use the same trick later.
- Bringing Wickwater's minigames back in Tidesend is an idea on the board, not a plan yet.

## Klezmer
The user loves it, and says not to overdo it. So it gets **parties and chases**, and stays out of the everyday music.
- **It's wedding music, so give it the celebrations:** the party when the bridge comes down, or the Court Gala.
- **It's famous for speeding up.** That suits a last lap, a chase, or a minigame that gets faster. A track that speeds up can't swap layers on the beat, so play those ones whole, and pick steady ones for anything that reacts.
- **Never use it for Mr Tolliver or anybody else greedy.** Jewish music behind a character who takes bribes is an old, nasty stereotype, and it's an easy accident to have.

## The rules that keep it good
1. **One change means one thing.** If the drums leave for talking, they don't also leave for something else in the same place.
2. **Save the whole band.** If everything plays all the time there's nowhere to go.
3. **Take away before adding.** Quiet just before a big moment does more than loud.
4. **Change on the beat,** except for farts and falling in water, which are funnier when they're instant.
5. **Don't leave a thin layer on its own.** These stems are pulled out of finished recordings, so one alone can sound watery. Two together hide it. This needs an ear on each track.
6. **Nothing you need to know is only in the music.** There's always something to see too.
7. **The rests stay.** The town already goes quiet between tracks, and that's right.

## Picking tracks
A dozen tracks react. The rest of the list plays whole, as it does now.
- **Look for:** a steady beat, four or more layers that really play, and a minute where they're all in at once.
- **What the 11 packs hold:** every pack has six files, but only three to six have anything in them. Three tracks (In The Countryside, Down The Lazy River, Sunflower Breeze) have no beat steady enough to change on, so they're better played whole or faded slowly.
- **Best for reacting so far, by numbers and not by ear:** Swings & Roundabouts, Making Tracks, Wanderlust, Skylight.
- `python3 -I tools/music/grade_stems.py <folder of packs>` prints this for every pack, about a second each.

## What it costs
- **No credits.** The packs are already being downloaded.
- **Size is why it's a dozen.** The packs average about 42 MB, so 116 would be nearly 5 GB. Cut to its best stretch and squeezed, a track is about 3.5 MB a minute with six layers. A dozen loops of a minute or so come to roughly 40 MB. The last phone build was 138 MB.
- **Speed:** six layers took about 1% of one processor core in the cloud. Not measured on the phone or the TV stick.
- A layer turned right down costs as much as a loud one, so leave empty ones out of the game.

## For whoever builds it
What `Music` (`../recipes/music.md`) has: layers locked together, moods, changes on the beat, stingers. What it needs:
- **Jobs, not file names.** `track.json` says which layers are the `beat`, `low`, `body` and `tune`, so the game can say "drop the beat" on any track.
- **Named changes that stack.** Today there's one ladder from calm to intense. Talking, murk, night, place and laps each need their own say, multiplied together, each letting go by itself.
- **A muffle:** a low-pass filter on the music alone (about 650 Hz for murk, 420 Hz under water; those sounded different enough in numbers, not judged by ear). `GameSettings` makes the buses at run time.
- **Speeding up:** `pitch_scale` raises the pitch as well, and `BeatClock` has to be told.
- **Headroom.** The layers add up to 1.3 to 1.4 times full scale on most packs. Take 4 dB off every layer when cutting.
- **Loops:** `make_loops.py`, on whole bars, from the stretch where every layer plays. Layers come and go inside a song, so bringing one up outside that stretch can bring up silence. Ogg quality 3, with drums and bass in mono.
- **Which half is which** goes by where Pip stands between the banks (`DistrictMusic` changes tracks by district; this is inside one). Make up the level where only half is playing.
- **The files are private,** like all Uppbeat audio: `local_music/`, never the repo. Every piece must do nothing, quietly, when they aren't there.
- The names in the packs (`bass drums guitar other piano vocals`) are the ones Demucs gives, so a track from anywhere else can be split the same way (`../recipes/stems.md`).

## Order
1. **The Divide's split song,** with the talking, murk and stopped-band changes, because they need the same engine work.
2. **The race,** once that engine is in.
3. **The songbook** for the arrows and buttons game.
4. **The first boss,** when there is one.
