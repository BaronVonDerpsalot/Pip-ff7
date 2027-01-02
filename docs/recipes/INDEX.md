# Recipe index: when you are about to...

Find the recipe at the moment you need it. Read the page before starting; if a recipe is missing for what you are
about to do, say so and write one when you finish (`/reflect`). Anything over one session: also `staged-build.md`.

**Read only what bears on the job.** For a long recipe, list its headings and gotcha titles first
(`grep -noE '^#{1,3} .*|^- \*\*[^*]*\*\*' docs/recipes/<file>.md`), then read just those lines. A gotcha
without a bold title doesn't show, so read the whole recipe if you are about to change how that system works.

| When you are about to... | Read |
|---|---|
| build a whole part of the game (the next region), or work out what comes next in one | `build-a-part.md` |
| build any feature over one session (minigame, quest, cinematic, NPC, shop) | `staged-build.md` (a glimpse first, MVP, user test, polish) |
| make a puzzle, or anything that teaches the player | `staged-build.md` ("A stranger first") |
| finish anything the user has to see or hear, or read what he made of it | `review-list.md` |
| run a review run (the user talks their notes on a live call), or are handed a pasted `REVIEW NOTES` block | `review-call.md` |
| write a line about Pip, Tad or the tide, dress somebody in livery, add a chapter, or send an update | `world-rules.md` |
| touch the title screen, or add a place Pip can save in | `title.md` |
| change a menu, the pause screen or the dialogue box, add a key or button, or use the debug menu | `ui.md` |
| add or change a quest, pickup, reward or flag | `quests.md`, then `story-spine.md` for where it sits in the order |
| write a conversation, cutscene or cinematic | `cutscenes.md`, `story-3d.md`, `story-weaving.md`; tracked shot: `cinematics-tracked.md` |
| change the Prologue's marsh screens in 3D, or switch them on | `marsh-3d.md` |
| change the birds, butterflies, dragonflies, fish rings or fireflies, or give a new 3D place some | `wildlife.md` |
| change the paper lanterns on Lantern Lake, or launch something else there | `lake-lanterns.md` |
| write anything about King Mothrag, the Spool or the moth, or add a question whose answer shows up in the world | `her-canon.md` |
| stage a big moment in 3D (planned shots, light, band, parade, murk) or change the barrow race | `cinematics-3d.md` |
| change how Pip walks, runs or looks (moods, blinks, his talking picture), or put him in a new scene | `pip-loops.md`; new clips or props from his rig: `pip-blender.md` |
| add or change a villager or creature model, its clips, colours or face | `creature-kit.md` |
| make or change Pip's LoRA training set | `pip-lora.md` |
| change the sleeping giant in the cliff, give him another head, or bury anything else huge in the land | `giant.md` |
| find a bone, axis or weight limit on Pip's rig | `pip-rig.md` (work on a copy) |
| change or retune the murk fight (nine to keep awake before the push) | `murk-fight.md` |
| change how the village looks after dark (windows, lamp halos, stars, moon), add a house model, or change Tidesend's night sky | `night-look.md` |
| change the piano scene after the finale, its song or its notes | `night-piano.md` |
| polish a cinematic (camera marks, painted stills, crossfade) | `cinematic-polish.md` |
| change the ending, the album or the credits roll, or where it plays | `ending.md` |
| add a mistake, a stat or a track to the headbutting dev log | `devlog-credits.md` |
| change Extras, or give Christine a private film or QR code | `extras.md` |
| make or change the music video, or film any cinematic in the 3D village | `music-video.md` |
| make a video of Pip in AI-painted worlds or styles | `world-walk-video.md` |
| put Pip in a scanned room (Gaussian splats), or draw splats at all | `../../scratch/splat_room/README.md` (a test) |
| build a room Pip can walk into, or change one of them, or add a lost thing | `rooms.md` |
| change the rope seller's quest, or lay anything thin on the paving | `rope-walk.md` |
| add or change a surprise, a running gag, a thing to poke or a set piece in the town | `surprises.md` |
| change Pip's freestyle rap, its words or its listening program | `rap.md` |
| put a joke or a memory on a wall as graffiti | `graffiti.md` |
| add to or change the lore glossary in the pause menu | `glossary.md` |
| hold the session the user has asked for on his jotted-down ideas. **Never raid it for other planning** (DECISIONS, 2027-01-01) | his private [Pip notebook](https://claude.ai/artifact/535cMFP2wexs5iFZqqAcfo) (database collection `notes`; opens only on the account that made it, m35). Don't copy notes into the repo or board. When one goes in, set its `status` to `used` and say where in `outcome` |
| write or change any words the player sees | `writing-taste.md` (what the user likes, by kind of writing), `../plans/voice-sheet.md` |
| write barks, signs, lore books, filler text | `world-filler.md` |
| go through the notes the user took on lines while playing, or change how they take them | `dialogue-notes.md` |
| add or place a minigame | `minigame-spots.md`, `platformer.md`, `rhythm`/`music.md`, `minigames-3d.md` (3D contract, arena host) |
| change the zorbing hill, its ball or Pip's outfit in it | `zorbing.md` |
| add a question whose answer becomes canon, use an answer in a line, or read what she picked | `canon-questions.md` |
| make something she says in one district turn up in a later one | `../plans/her-choices.md` (what is agreed), then `canon-questions.md` |
| set up, change or read the post box her answers go to | `answer-sync.md` |
| work on the Hello snap game, or give it Pip's own voice | `hello-snap.md` |
| make villagers walk, chat, queue, gather or follow a day, or change what passers-by or Pip and Firefly say as they walk, or give a villager more to say | `npc-routines.md`, `npc-wander.md` |
| change Pip's hellos, swap in his recorded voice, or change what a fart does to people nearby | `hello.md` |
| fix a character that comes apart, stretches or bends wrongly when it moves, or check a new rig | `character-rigs.md` |
| change how a creature or NPC looks | `npc-look.md`, `npc-repaint-bake.md`, `character-expressions.md` |
| dress somebody, recolour their clothes, or make a new outfit | `clothes-kit.md` |
| add a foe, group, fart, item or move in battle | `battle-data.md` |
| add an item or reward | `quests.md` ("Pickups, counters and rewards"), `lines/menu.cfg` |
| add or move a searchable bin, or change what is in one | `bins.md` |
| lay out a town or district from above, or read the map the user has drawn | `town-map.md` |
| start a new town (a region) on the shared builder, or change the builder without changing a town | `town-builder.md`, `scene-builder-3d.md` |
| build or dress a 3D district, houses, props | `scene-builder-3d.md`, `lantern-market-3d.md`, `house-models.md`, `blockout.md` |
| paint a screen, make Pip hide behind things | `painting-from-blockout.md`, `blockout-to-screen.md`, `screens-layering.md`, `/occlusion` |
| make a painted 2D screen move with shaders (water, reeds, willows) | `screens-shader-motion.md` |
| strip signatures, fake sign lettering or people out of new paintings | `strip-painting.md` |
| add motion to a painting (water, foliage, lanterns) | `motion-overlay.md`, `object-effects.md`, `fluid-sim.md` |
| flash, pair or tune the cartridge board | `cartridge.md` |
| change Pip's phone app (Pocket Pip), or let a game be tipped or blown on through the phone | `pip-phone.md` |
| make new 3D models, slim one, put them in the town, or add shared animations | `new-models.md` |
| give a Tidesend district its look (ground, water, trees, washing, lanterns, haze, landmark) | `tidesend-look.md` |
| put ponds, streams, an estuary, cliffs or a cave into a Tidesend district | `town-land.md` |
| strew rocks, boulders, gravel, shrubs or driftwood over a Tidesend district | `town-scatter.md` |
| join two Tidesend districts, change what is remembered there, or add a district to the walk | `district-joins.md` |
| move a Tidesend district or a road between them, change the wild country, or after changing any district's map | `one-map.md` |
| change how the land between Tidesend's districts looks: its ground, flowers, trees, road sides | `wild-country.md` |
| build or plan anything in the wild country between Tidesend's districts, or a wonder (a huge thing seen in passing) | `../plans/tidesend-wilds.md` (what goes where, and the effects budget), `one-map.md` |
| change the nebula pools, or the glowing paint on Pip's feet | `nebula-pools.md` |
| dress a road between two Tidesend districts (trees, signs, things left about) | `road-dressing.md` |
| put foes on a road between districts, or open a battle on top of a town | `road-fights.md` |
| add or bin something somebody says in a fight | `road-fights.md`, "What they say" |
| change The Divide's quest, its levers and tide, or the washing minigame | `divide-quest.md` |
| put somebody in trouble in a town (shout, handkerchief, green mark), or change a town's quest strip or trail | `in-trouble.md` |
| put a small odd thing in the wilds, off the roads | `wild-country.md`, "Odd things off the road" |
| change the cafe, the painter, the peacock, the tea stall, the mimes or the friends on the ferry in The Divide | `divide-ways.md` |
| change the moles in The Divide's cave, the digging game or their talk on the bench | `divide-cave.md` |
| put a shop somewhere, sell something new, give Pip something to wear or pay him pebbles; or change Posy and her cart | `posy-shop.md` |
| change gear, its numbers, or the bonk shop and outfitter | `gear.md` |
| change levels, what gives experience, or what a level brings | `levels.md` |
| end a day in Tidesend, add an evening at Tad's, write a condition (`when:`, `starts:`, `case:`), or check the districts work in any order | `tidesend-days.md` |
| dress a new district of Tidesend, or find out why somebody there has no voice, face or music | `tools/districts/district.py <id>` (`build-a-part.md`, "The lists") |
| give a district of Tidesend its buildings, lamps, colours and spectacle before its story; or change Croaksworth's Reach | `district-looks.md` |
| change Bell Tower Quay, its climb, its bell, its tide, its stilt-lickers or who lives there; or put a climb or a ring of light in another district | `quay.md` |
| change Spawnbury's Strand, its digging, its tide, its barge or who lives there | `strand.md` |
| change the Swamp Wood: its lamps, posts, roots, camps, or Firefly's light in it | `swamp-wood.md` |
| put people in a Tidesend town: who stands where, talk, strangers, shut doors | `town-folk.md` |
| make a Tidesend house, boat or dock prop out of planks and tin, by script, with no credits; or use Tad's plane, his home or Pip's bed | `plank-kit.md` |
| use ComfyUI, RunPod or Meshy | `comfyui.md`, `runpod-killswitch.md` first, `runpod-models.md` |
| run something on Google Colab from a cloud thread | `colab.md` |
| compare voice models or make spoken lines on RunPod | `../../tools/voice_bakeoff/README.md` |
| build a screen, wire it in, change the flow | `screens-flow.md`, `screens-bulk-wiring.md` |
| change the renderer, the default look, or a full-screen shader | `renderer.md` |
| change the graphics quality tiers, or check the laptop spec sheet | `quality-presets.md` |
| change the ground grass, camera distance or house outline strength | `grass-jam.md` |
| change how a fart bends the light or flattens the grass in Tidesend, or make something else feel one | `fart-effects.md` |
| change the rooms behind Tidesend's windows, or who stands in them; or change a plank model that has a window | `window-rooms.md` |
| change how the grass or reeds move for Pip's feet and farts, or make another plant do it | `grass-stir.md` |
| change the roads, cobbles, square floors or how they meet the grass | `roads.md` |
| change the steam at the baths or the chimney smoke | `town-steam.md` |
| change the footprints in sand and mud, or the glow in the sea at night | `tracks.md` |
| change Tidesend's puddles, give another district some, or touch the late one | `puddles.md` |
| change the rain shower, or add other weather | `rain-shower.md` |
| change a district's landmark (washing, brass pipes, lantern tree, maypole, flags), or add one | `landmarks.md` |
| change the ponds' or the lake's water, the rings Pip leaves in it or the lamps' shine on it, or add a pond | `village-water.md` |
| change the map, minimap, district fog or the signs at the district gates | `map.md` |
| plan a region's scenes on the map board | `region-specs.md` |
| edit the map board's Overworld view or `overworld.json` | `overworld-json.md` (the game doesn't read the file yet) |
| shorten a loading wait, or make the build smaller | `loading.md` |
| find out why the game stutters or dips (record and read an FPS log) | `fps-logging.md` |
| find out what broke while the user played (errors, crashes, freezes) | `crash-logs.md` |
| go through the notes the user took while watching someone play, or change the phone companion | `companion.md` |
| hunt visual bugs: people in tables, walking on the spot, floating, clipping, camera in walls, text over text | `visual-sweep.md` |
| review the game for polish: what falls flat, dead stretches, unanswered presses | `game-critic.md` |
| spend spare quota fast, or sweep for bugs, soft locks or contradictions with many helpers | `quota-sweep.md` |
| run Godot, tests, probes or screenshots | `ci.md` ("Run them yourself"), `godot.md`, `playtest-helper.md`; in a cloud thread `godot-cloud.md`, on the PC `godot-ziva.md` |
| write GDScript | `godot.md` ("Gotchas") |
| change shaders or 3D rendering, or chase frame time | `godot-3d.md`, `renderer.md` |
| use git or GitHub, delete branches or files, or work across worktrees | `git-and-github.md` |
| have a bot play the story through, or check a place can be walked to | `playthrough-bot.md` |
| give a character a babble voice, or change one | `babble-voices.md` |
| ask the user to record something, or use one of their recordings | `voice-studio.md` |
| save, load, release or deliver | `saves.md`, `release.md`, `delivery.md` |
| make or fix an Android or TV-stick build | `android.md`, then `delivery.md` ("Gotchas") |
| send Christine new content after she has the game | `updates.md` |
| swap accounts ("nearly there", "swapping"), or ask whether past jobs had the right model | `look-back.md`, `../model-log.md` |
| use the board, Linear, artifacts | `board-and-tools.md`, `review-pack.md` |
| switch branches on the Windows PC | `branch-picker.md` |
| compare a batch of generated style samples | `style-browser.md` (the browser is retired; its gotchas still apply) |
| change photo mode, Pip's album, his captions or the stats page | `photo-and-stats.md` |
| change how loud anything is against the rest, who may speak over whom, make somebody call out to Pip, or add a voice | `sound-mix.md` |
| sound, stems, music | `music.md`, `stems.md` |
| make music react to the game, or pick which tracks are worth using as stems | `../plans/stems.md` |
| crowd or ambient sound that follows the villagers | `crowd-ambience.md` |
| the sound of a place (fountain, steam, reeds, birds, night), or footsteps by ground | `place-sounds.md` |
| a timed course, race or tiptoe | planned: `docs/plans/recipe-candidates.md` (row 1) |
| kart racing, or laying out Tidesend (its racetrack comes first) | `kart.md` (the test drive, the race in The Divide, and the garage and its parts), `town-map.md` ("Every district holds a lap"), then the plans: `docs/plans/kart-racing.md`, `docs/plans/tidesend-racing.md` |
| change the Cypress Banks sneak tests (the climb, the break-in, the heist): their levels, lights, people or feel | `sneak.md` |
| change the Floating Market's insult game: its lines, rules, stalls or feel | `insult-market.md`, and for lines the `market-insults` skill |

Add a row when you add a recipe. `/pickup` and `docs/handover/TEMPLATE.md` point here.
