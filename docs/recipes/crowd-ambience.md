# Crowd ambience (THE-229)

The 3D districts play two looping beds whose loudness follows the villagers near Pip. Code: `scripts/crowd_ambience.gd` (`CrowdAmbience`), ticked by `district_3d.gd` next to `NpcRoutines`.
- `crowd_murmur`: everyone out of doors within 16 m counts, nearer ones more; full at about nine people.
- `market_bustle`: only villagers queueing or standing in a group within 12 m; full at about five. A quiet lane stays quiet and a busy stall gets clatter.
- Beds ease over 1.6 s, drop 6 dB under a conversation, and stop playing below -46 dB (no cost when empty). The cost is one pass over the routine states four times a second.
- Files: `assets/audio/ambience/crowd_murmur.ogg` and `market_bustle.ogg`. They are synthesised placeholders (`python3 -I tools/audio/make_crowd_placeholders.py`, needs numpy and ffmpeg). Drop real recordings of the same names over them and nothing else changes; remove a file and that bed is skipped.
- Not done: sounds at fixed places (a fountain, a forge), footsteps, or panning toward the crowd.

## What to look for (free, no attribution if possible)
Mono or stereo, loopable, 20 to 60 s, no music, no single loud voice or word you can make out, no dog or siren.
- `crowd_murmur`: "crowd murmur", "restaurant ambience walla", "market crowd", "busy square ambience" (walla is the film word for background talk). Several people at a distance is better than a close crowd.
- `market_bustle`: "medieval market ambience", "marketplace", "street market", "stall clatter", "cart wheels cobblestones", "coins and crates".
- Where: Freesound.org (filter License: Creative Commons 0), OpenGameArt.org (filter CC0), Kenney.nl (audio packs, CC0), and Pixabay's sound effects (free, no attribution). CC0 and Pixabay need no credit; CC BY needs a line in the credits.
- Convert to Ogg Vorbis, quality 3 to 4, 22 or 44 kHz: `ffmpeg -i in.wav -c:a libvorbis -q:a 4 crowd_murmur.ogg`. Keep the loop point click-free (a short crossfade of the end into the start) and normalise so the peaks sit near -3 dB; the game sets the level.
- Keep the source file and its licence page in `../kept-assets/audio/`, never in the repo.
