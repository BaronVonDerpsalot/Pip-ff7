# Recipe: a big moment in 3D (planned shots, light, music, a crowd)

For a cutscene in a 3D district that has to land: the festival lights, the visitors, the murk push, the road lamps (THE-243). The step kit is `scripts/cinema3d.gd` (class `Cinema3D`), used by `Story3D` for every step it doesn't know itself. Steps are written in `lines/cutscenes.txt`; the header there lists them, and the comment over each function in `cinema3d.gd` has every option. A plain talk with one camera move doesn't need this: `story-3d.md`.

## How to stage one
1. **Write the beats first**, one line each: what changes, and what the player should feel. One big change per scene (lanterns catch, murk pours in), and hold it back until something sets it up.
2. **Dress it**: `bars on 0`, `light`, `place Pip`, `cast` whoever is needed. Do this under a `fade out`, or the player sees people appear.
3. **Shoot it**: a cut is `shot` with no seconds; a move is a second `shot` with seconds and `&`, so it runs on under the lines. Wide to say where we are, close for each person who matters, then wide again for the change. Yaw 0 looks from the south, 90 from the east; Pip is about 1.15 m tall, so a close shot is 3 to 4 m away with `up=1`.
4. **Cut on the music**: `music <mood>` brings the band in by stems, `beat 4` waits for the beat. `lamps catch 16`, `stomp` and `dance` keep the same clock.
5. **Hand it back**: set the flags, `bars off 0.8 &`, `camera follow 1.8`. `Cinema3D.end()` clears the cast, the lamps, the spot and the parade whatever happens; `keep <ids>` leaves people standing until Pip is 45 m away from them.
6. **Look at it** (below), then run `--story` and `--chain`.

## A quest giver's opening (THE-292)
A named character handing Pip a real quest gets a directed scene the first time. Not errands, not chatter: if everybody gets one, nobody has.
1. Put `scene: <conversation> | ask_<who>` on their block in `lines/story_3d.txt`. The words stay in their lines file.
2. Write `== ask_<who>` in `lines/cutscenes.txt`: `bars on`, `place Pip <who>+x,z` (a fixed mark, so every shot can be planned), `aside 3`, the first shot, then `say <conversation> <file> &` and a `cue <a few words of the line>` before each cut. `light back` gives the light back.
3. The quest's flag, items and pebbles are set by the talk as ever, played or skipped. Cancel or Menu skips it. It plays once (`cutscene:ask_<who>`).
4. Look at every line, in about half a minute: the wickwater scene with `--resolution 960x540 --fixed-fps 10 ... -- --openings --npc=<id> --shot=/tmp/o`. Without `--npc` it checks them all.

What worked: the dialogue box covers the bottom quarter, so `up=0.5` for somebody Pip's size, `up=0.9` for Bulratha. Close on a speaker at 2 to 3 m, about 35 degrees off the line between them and Pip. One idea a scene: the heron's camera does the looking up for him, the light goes for Fennick's moth and for the word Organ.
A rewritten line needs its `cue` looked at; `tests/test_cutscene.gd` names it.

## Looking at it without a graphics card
Stills, about a minute and a half with loading, two scenes at once on four cores:
```
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 10 \
  res://scenes/wickwater_3d.tscn -- --shot=/tmp/s --cutscene=murk_push --npc=toad_stomper --at=8,200 --light=murk --chapter=wk_murk \
  --play --every=1.5 --flags=murk_arrived,cutscene:murk_arrives,linked:wk_murk --wake=organ_1,organ_2,organ_3
ffmpeg -framerate 1 -pattern_type glob -i '/tmp/s/*.jpg' -vf scale=384:-1,tile=5x7 -frames:v 1 sheet.jpg
```
`--every` draws only the frames it saves. `--flags` and `--wake` set the story up, `--square=RR.f2` loads a place with no story npc. For a film with sound, drop `--every` and the Dummy audio, and add `--write-movie x.avi --fixed-fps 15` before the scene and `--pace=2.2` after `--play`, so the lines stay up long enough to read. The barrow race: `--shot=<dir> --race-shots`.

## The recorded tracks (private)
`track <id>` puts a whole recorded track from `screen_music.json` in place of the band's stems. Without the file the stems carry on, so a scene must work both ways. They start only where nobody has to be on the beat: `festival` once every lantern has caught, `race` while the race clock runs. `fireworks.ogg` replaces the made-up pops. Files: `music.md`, "District music".
Between the murk's arrival and the push the stems play, one by one as people wake (`murk-fight.md`).
While a scene or the race has the music, `DistrictMusic.held` is true. `drop_music()` hands it back: Pip 60 m away, `music off`, or the race over.

## The barrow race
`scripts/barrow_race.gd` draws it (rivals, gates, chevrons); `race_tick` in `district_3d.gd` still keeps the clock and decides. The way round is `route:` in the `== race` block, with a `|` at each checkpoint. Rivals' paces are at the top of the script: they speed up when Pip is ahead and ease off when he is behind, so it stays a race.

## A cutaway to somewhere else (THE-295)
`general_glimpse` leaves the village for the bottom of Lowmere without loading anything. `lair on` (`scripts/lowmere_glimpse.gd`) builds a small set at 0,2600, far out of sight, and puts its own sky and fog on the camera (`Camera3D.environment` beats the scene's), so nothing in the village has to be changed or put back, and Pip stays where he was. Inside it the floor is flat (`Cinema3D._floor`) and everybody `cast` is lit from behind. Each creature is one `cast` line, so a new model is one word to swap. To see it, use the stills command above without `--npc`, with `--cutscene=general_glimpse --chapter=wk_murk`: its trigger fires wherever Pip is, so `--npc` starts it before he has got there.

## A district's own moment (THE-211)
One short scene per district that Cancel or Menu can skip. Put `moment: yes` on its `== trigger` in `lines/story_3d.txt`: the skip hint shows, and a skip fades out, still runs the script's remaining `flag`, `quest`, `item`, `behind` and last `light` steps, and hands everything back. The piano and the dream have no `moment:`, because they must be seen.
- **A room for half a minute:** `room on toad | chamber | baths` (`scripts/moment_set.gd`), its middle at 0,2600, under a fade. Walls are one-sided, so the camera can stand behind any of them. `place Pip 0,2602` brings him in; `room off`, `bars off 0`, `camera follow 0`, `fade in` ends it. A new room: one builder function and its name in `knows`.
- **Acting no clip has:** `bend <who> <bone> <x,y,z> [s]`, `tap`, `lean`, `hold`, `breathe` (comments in `cinema3d.gd`). A squirrel's raised paw is `RightForeArm 0,0,-45` with `RightArm 0,0,-105`; more folds it into the head. Pip's is `upper_arm.R 0,0,-100`.
- **Check them all:** `for o in lm_welcome,reed_row_foot baths_silent,committee_vote festival_lights murk_push; do godot --headless --fixed-fps 60 --path . res://scenes/wickwater_3d.tscn -- --moments --only=$o & done; wait`, about 40 seconds. It plays each one, and skips it early and halfway.

## Gotchas
- (2026-12-23) After dark Pip is painted in the night's colour (`FairyLights`), so in a lit room he is mauve until `ambient_mix` is 0. `room on` does that.
- (2026-12-23) `KitForms.baked(root)` frees the root. Freeing it again crashes Godot outright.
- (2026-12-23) `act=sit` puts the feet at the cast's own height. For a chair, make the sitter big enough for its feet to reach the floor (the toad is `h=1.55` in there), or they stick out through the front of it.
- (2026-12-23) Pip walking toward the camera needs its yaw to be the way he is heading, and the crowd kept outside the camera's own distance.
- (2026-12-21) Lanterns catching at `dusk` don't read, the sky is too bright. `bluehour` is the light for lanterns, fireworks and glows.
- (2026-12-21) A crane that pulls back in a village ends inside a roof. Keep it under about 25 m and look at the last frame.
- (2026-12-21) A parade can't be timed against lines, because people read at their own pace. Put it where the shot needs it with `march to <metres>` under the cut.
- (2026-12-21) Headless and still runs go faster than the music plays, so the beat clock ignores the music there (`free_beat`). A film with `--write-movie` keeps both together.
- (2026-12-21) A named flier that hangs near Pip gets flown through by the camera on its way home. `uncast` it before `camera follow`.
- 2026-12-22: a scene that hides or changes things all over the village must keep checking for late ones: squares go on building for
  seconds after a jump. The festival's lights "never went out" because the late ones came on by themselves (`_late_lamps`, `cinema3d.gd`).
- (2026-12-22) A player needs `plays=fiddle|pipe|drum act=idle_2` on `cast` (`KitBand` moves the hands to the beat). `idle` swings the whole body round to look behind, which turns a musician's back to the camera; `idle_2` stands 25 degrees off to one side, so add 25 to the yaw. New instrument: a model in `tools/instruments/make_instruments.py`, a hold in `KitFit.HOLDS`, the hands in `KitBand._move`.
- (2026-12-22) Under a fade, `ready` before `lamps` or `dance`: it waits (8 s at most) for the streets round Pip. A new step also goes in the verb list in `scripts/cutscene.gd`, or it is skipped with only a warning.
- (2026-12-22) A lantern is a speck from 20 m. What reads as "they came on one by one" is the halo (`_catch`) and a shot along a row of lamps, not a wide one from above.
- (2026-12-23) Point a cutaway only at something you have looked at: the Treaty Stone is still a plain orange block, the second drummer has swirl eyes from the start, and the Nutkeep Tree is 160 m from the heron, so it isn't built while he talks.
- (2026-12-23) After any change to a set (the bandstand got a canopy), film every scene that uses it again: the festival's best
  shot spent six seconds inside the new roof. `tools/critic/cut.sh` does one scene in two minutes. A jump to a late chapter plays the
  earlier scenes too unless their `cutscene:<id>` flags are in `--flags`.
- (2026-12-23) A line that says "everyone" needs an everyone: `crowd 36 <point> <yaw> 7.6 13.5` brings an audience, `keep crowd`
  leaves them there. Then cut close to a few of them. From 30 m a dance is dots.
- (2026-12-23) `shot <somebody>` from 2 to 3 m ends up behind Pip's head unless a `place Pip <somebody>+x,z` comes first.
- (2026-12-24) Nobody goes on one frame. `end()` fades out whoever isn't kept, fades back whoever a shot had hidden, and has the
  dancers stop one by one. `leave <id> <x,z> <m/s> [clip speed]` walks somebody off through the crowd and carries on after the scene
  (the heron). The fades need Forward+, so cloud stills don't show them.
- (2026-12-24) To find what snaps, log every head that moves over 16 cm in a frame at `--fixed-fps 10`. That found villagers going
  from the dance straight into a fidget, which no still shows.
- (2026-12-24) `bend heron Neck2|Neck3|Head x,0,0`: up is Neck2 30, Neck3 -38, Head -62.
