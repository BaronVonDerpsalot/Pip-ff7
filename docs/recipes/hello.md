# Pip's hellos, and farting near people (THE-251, LPR-01)

Pip can say hello to anyone who isn't an enemy, in any 3D district. Code: `scripts/npc_react.gd` (`NpcReact`), driven from
`scripts/district_3d.gd`; sounds: `scripts/pip_voice.gd`; the sickness: `scripts/npc_sick.gd` and `scripts/sick_clip.gd`.

## The three levels
Talk, with no story person, door, exit or minigame in reach, says hello to the nearest person within 3.8 m.
1. Chirpy. They jump, then answer half the time (`ANSWER_CHANCE`). Answered: the next one is level 1 again. Ignored: level 2.
2. Cheeky. The same dice. Ignored: level 3.
3. Insolent and loud. They fall over and get up (`FALL_CHANCE`), or do one of `SHOCKS`, and always answer. Back to level 1.

The level is kept per person, until their square is put away. Someone with something to say is greeted first and then talks, at
most every 90 s. Their words are at the top of `npc_react.gd`; Pip's are his lines, below.

## Pip's lines (THE-329)
`assets/voice/pip_lines.json` holds every hello and everything he says about a fart. The voice studio lists them to record,
and the game picks from the ones that have a recording: the least said first, with the line's own words over his head. **A
line with no recording is never said or shown**, so add as many as you like. To add one, copy a line there: a new `id` ending in
a letter, `say`, `how`, `takes`, and `when`, which is any of:
- `hello1`, `hello2`, `hello3`: the three levels, to anybody. `answered`: after a level 3 has got its hello.
- In place of a `hello1`, `SUITED` of the time: `again` (he has greeted them before), `shop` (behind a stall), `group` (several
  together), `frog` / `squirrel` / `goose` (how their creature's name begins; add a kind in `NpcReact.suits`), and `id:<npc id>` for
  one person in `lines/story_3d.txt`, only once Pip has met them.
- `fart` (half of them, then quiet for 6 s), `fart_big` (a held one), `fart_near` (somebody has caught it; those replace the other two).
Stage directions go in brackets in `say` and aren't shown. `only=npc_react` checks the file.

## Swap in the recorded hellos
The hellos in `assets/audio/pip/` are the user's own (2026-12-24, `voice-studio.md`). The voice studio's line ids are the file names: `hello_l1_1`, `hello_l2_1`,
`hello_l3_1` and so on, as many as you like. The studio's "Put my takes in the game" button does this. By hand: put the recordings (`.wav` or `.ogg`) in
`local_music/sfx/`, which is private, never in git, and wins over the takes in the repo. No code changes. The repo is public: ask the
user before copying a take into `assets/`.

## Farts
`NpcReact.fart` runs on every fart in a 3D district, except during a conversation or cutscene: the nearest six within 5 m
(`SICK_MAX`, `SICK_RANGE`) go green, fold up and are sick twice, with a puddle. The swirl-eyed whom that fart wakes are spared.
On the marsh, `scripts/villager.gd` (`be_sick`) does it for the frog Pip has just woken, before they talk.

No bought or Mixamo clip is used: the sickness is keyed by hand on the shared rig, so every biped has it, and bodies with no bones
(the goose) tip instead. A better clip named `sick` in any of `KitCreature.CLIP_FILES` replaces it with no code change; keep its
heaves at `SickClip.HEAVES`, or change those, so the pouring keeps time.

## Check it
- `run_tests.tscn -- only=npc_react`, and `only=marsh_view_3d` for the marsh.
- Pictures: `scratch/react/town.tscn` (a line, the hellos, a fart, a shop) and `scratch/react/studio.tscn` (a clip as a filmstrip);
  the commands are at the top of each script. In the cloud, turn the render loop off and `force_draw` only the frames you keep, as
  `town.gd` does: that took it from over 9 minutes to under 5.

## Gotchas
- 2026-12-22: anything that moves or animates people must skip an entry with `reacting`, or the clip is cut off and they slide.
- 2026-12-22: probes that press Talk and expect the conversation at once need `_react.greets = false` (`_skip_story_triggers` sets it).
