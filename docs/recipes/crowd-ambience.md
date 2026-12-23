# Crowd ambience (THE-229)

The 3D districts play two looping beds whose loudness follows the villagers near Pip. Code: `scripts/crowd_ambience.gd` (`CrowdAmbience`), ticked by `district_3d.gd` next to `NpcRoutines`.
- `crowd_murmur`: everyone out of doors within 16 m counts, nearer ones more; full at about nine people.
- `market_bustle`: only villagers queueing or standing in a group within 12 m; full at about five. A quiet lane stays quiet and a busy stall gets clatter.
- Beds ease over 1.6 s, drop 6 dB under a conversation, and stop playing below -46 dB (no cost when empty). The cost is one pass over the routine states four times a second.
- `lake_lapping` (THE-232): follows how near Pip is to the shore of a big lake, full within 3 m, silent past 30 m, and it does not duck for talk.
- Files: `assets/audio/ambience/`, real CC0 recordings cut by `python3 -I tools/audio/make_ambience.py <sources folder>` (`docs/audio/sources.md`). The old synthesiser (`make_crowd_placeholders.py`) would overwrite them, so don't run it into `assets/`. Drop another recording of the same name over one and nothing else changes; remove a file and that bed is skipped.
- Sounds that belong to a place (the fountain, the reeds, birds) are `place-sounds.md`. Not done: panning toward the crowd.

## What to look for (free, no attribution if possible)
Mono or stereo, loopable, 20 to 60 s, no music, no single loud voice or word you can make out, no dog or siren.
- `crowd_murmur`: "crowd murmur", "restaurant ambience walla", "market crowd", "busy square ambience" (walla is the film word for background talk). Several people at a distance is better than a close crowd.
- `market_bustle`: "medieval market ambience", "marketplace", "street market", "stall clatter", "cart wheels cobblestones", "coins and crates".
- Where: Freesound.org (filter License: Creative Commons 0), OpenGameArt.org (filter CC0), Kenney.nl (audio packs, CC0), and Pixabay's sound effects (free, no attribution). CC0 and Pixabay need no credit; CC BY needs a line in the credits.
- Convert to Ogg Vorbis, quality 3 to 4, 22 or 44 kHz: `ffmpeg -i in.wav -c:a libvorbis -q:a 4 crowd_murmur.ogg`. Keep the loop point click-free (a short crossfade of the end into the start) and normalise so the peaks sit near -3 dB; the game sets the level.
- Keep the source file and its licence page in `../kept-assets/audio/`, never in the repo.

## Gotchas
- **Freesound from the cloud** (2026-12-21): the download button needs a login, but every sound's page and its `-hq.mp3` preview are open. Search with `?f=license:"Creative Commons 0"`, and check the page links `publicdomain/zero`. A few pages answer 403; pick another.
- **A crowd with no words** (2026-12-21): lay two walla recordings over shifted copies of themselves and low-pass at about 3 kHz.

## Hums to follow
`scripts/story_hum.gd` (made and ticked by `CrowdAmbience`) lets the player find something by ear: each entry in `HUMMERS` is a story npc, its loop, the flag that ends it and the flag it waits for. It is heard from 45 m and grows as Pip nears. Bulratha's three tadpoles hum one tune in three parts on one clock, and the band's fat reed drones once the band has asked for it. `tools/audio/make_hum.py` makes the loops from nothing, so no credit is owed. Checked by its printed levels only; nobody has judged it by ear yet.
