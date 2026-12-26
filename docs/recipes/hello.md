# Pip's hellos, and farting near people (THE-251, LPR-01, THE-333)

Pip can say hello to anyone who isn't an enemy, in any 3D district. Code: `scripts/npc_react.gd` (`NpcReact`), driven from
`scripts/district_3d.gd`; sounds: `scripts/pip_voice.gd`; the sickness: `scripts/npc_sick.gd` and `scripts/sick_clip.gd`;
everything else people make of a fart: `scripts/fart_folk.gd` (`FartFolk`), its words in `lines/fart_folk.txt`.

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

**Somebody on the floor** (the user, 2026-12-25: "Christine finds it funny to fart on them while they're down"). A loud hello knocks them
flat for `LIE_S`. Each fart in that time, even while they are still falling, gets words and a fountain and keeps them there longer. The third
(`NEVER_AFTER`) is "I'm never getting up ever again", and they don't: a passer-by stays for the rest of the game (flag `never_up`,
saved), loses their routine, grumbles as Pip goes by, answers Talk, and has a sign beside them when he comes back. Past `NEVER_MOST` of
them the first gives in. Keepers and story people say it, sulk for `SULK_S` and get up.

**On their feet**, whoever speaks up is sick about half the time (`_way`): a gasp as it hits them (`== sick`), and a longer line once
they have their breath back (`== after`, or their own: `after_frog`, `after_child`, `after_<npc id>`; `after_words`). Otherwise they judge it out of ten, send one back, hold their
breath till they're purple, keel over, lose their temper or blame whoever is beside them. A second fart before they've finished being
sick puts them on the floor, and so does any Mega, all of them at once. If he holds one in near people they see it coming (`dread`), and
for `GRUDGE_S` after a fart they have something to say about it in place of their usual words. To add a line, add it to the file. To add
a way: a list of words, a case in `takes_it` and its name in `_way`.

No bought or Mixamo clip is used: the sickness is keyed by hand on the shared rig, so every biped has it, and bodies with no bones
(the goose) tip instead. A better clip named `sick` in any of `KitCreature.CLIP_FILES` replaces it with no code change; keep its
heaves at `SickClip.HEAVES`, or change those, so the pouring keeps time.

## Check it
- `python3 tools/run_tests.py --probes fart-folk`: in the real square, down for good and still there later. The same scene takes pictures.
- `run_tests.tscn -- only=npc_react`, and `only=marsh_view_3d` for the marsh.
- Pictures: `scratch/react/town.tscn` (a line, the hellos, a fart, a shop) and `scratch/react/studio.tscn` (a clip as a filmstrip);
  the commands are at the top of each script. In the cloud, turn the render loop off and `force_draw` only the frames you keep, as
  `town.gd` does: that took it from over 9 minutes to under 5.

## Gotchas
- 2026-12-25: a fart can cut in on a hello. Every reaction takes a `turn` from `_begin` and checks `_still(n, body, turn)` after each wait.
  `at_it` in the entry says it is one of ours; the market clock sets `reacting` alone, and its dancers are left to it.
- 2026-12-25: the shared `faint` clip only sits down. `knock_down` is the one that ends flat, and well clear of where the feet were, so
  the round shadow has to be moved under them.
- 2026-12-22: anything that moves or animates people must skip an entry with `reacting`, or the clip is cut off and they slide.
- 2026-12-22: probes that press Talk and expect the conversation at once need `_react.greets = false` (`_skip_story_triggers` sets it).
