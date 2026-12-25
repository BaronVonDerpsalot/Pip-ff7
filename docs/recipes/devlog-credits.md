# Recipe: the headbutting dev log (credits gag)

`scenes/devlog_credits.tscn` (THE-179; scripts in `scripts/devlog/`, data and music in `assets/devlog/`) is a rough version. The
creator beats his head on a wall in time to the music, once for each real mistake, while real counts fill up beside him. "Let's
make the whole thing 3D" takes his head off. Pip dropkicks him, 28 villagers stomp on the rest, Claude asks politely and then
stomps too, the credits roll, and Pip flies off in a biplane (THE-263). After the song, one last look: cans
fountain out of the creator's backside (`CODA` in `devlog_credits.gd`). About 2 minutes 15.

**It opens from the title's Extras** (`extras.md`), where Esc or B skips it. The scripts that make its music and count its
stats are still in `tools/devlog_credits/`. The Christmas ending is a different thing: `ending.md`.

## Watch it
- In the editor: open the scene, F6. On the command line, add `-- --track=kawaii` (or `denpa`, `chiptune`) to pick the music.
- Pictures: `-- --shots=/tmp/x --at=49,144.6,228` with `--fixed-fps 30` saves those beats and draws nothing else (12 s for nine).
- Video with sound: `--write-movie out.avi --fixed-fps 30 ... -- --track=denpa --quit`, then ffmpeg to mp4.

## Change it
- **Mistakes**: a line each in `mistakes.txt`: when, what, pain (1 to 10), the damage, proof. More pain hits harder and bleeds more. A
  damage that starts with a number counts up and fills a bar. The line starting `!` is the one that takes the head. The bars are shared
  out again by themselves, and the hits get harder down the list. 8 before the `!` and 5 from it is the pace the user likes (THE-179), so swap
  lines rather than add them (the rest wait, commented out). `MORE_BARS` in `make_music.py` makes it longer. Real ones only, from `docs/devlog/moments.md`, the history or the board.
- **Stats**: `make_stats.py` counts them into `stats.json`. The green bars are counted, or carry their source under `NOTED` in that
  script. Those with dates show the true total on the date of the mistake on show; the rest fill evenly to the true number. The red
  bars are jokes, except the headbutts and villagers, which count what's on screen.
- **Music**: `make_music.py` makes three tracks from nothing (the only borrowed tune is "Jingle Bells", 1857), so there's no licence.
  For another track, put the ogg and a `.json` beside it with its bpm, first beat, and the bars where the parts start.
- **Villagers**: `CAST` in `party.gd`; after `PATIENT` of them they land every beat. **Claude**: `claude.gd` (the computer at his side, a starburst on its screen, until it gets up), landing `CLAUDE_BEFORE` beats
  before the credits. **The maker**: `maker.gd`; a real model keeps `swing`, `bend`, `hit`, `lose_head` and `damage`. His back curves in the two shaders (`bend`, `bend_from`, `bend_long`) until `back` in `LEAVES`, when it turns into the old hinge at the hips on purpose.

## Known gaps
- `art`: the computer with cables for hair, the room, the jacket, scarf and goggles are boxes and balls. Pip's
  dropkick is his idle pose thrown sideways, and his wink is the blink from his idle on one eye. Four-legged villagers glide.
- `art`: hats sit at a guessed height, so they float or sink on some villagers.
- `feel`: hits, cameras and caption lengths need the user's eye. It was judged from the cloud, never on the PC.
- `ui`: it skips, but can't pause.
- `data`: the two `NOTED` stats are typed in by hand.

## Gotchas
- (2026-12-22) A scene whose script won't parse still opens and runs for ever, showing nothing. Run it once `--headless --quit-after 200`
  and look for `SCRIPT ERROR` before any long capture.
- (2026-12-22) A cloud clone is shallow, so `git log` shows 50 commits. `git fetch --unshallow --filter=blob:none origin main` gets the
  whole history in seconds, without the big files.
