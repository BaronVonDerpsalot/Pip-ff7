# The wild country between Tidesend's districts: what happens out there

Pitched and answered by the user on 2026-12-31 and 2027-01-01 (DECISIONS). **Only the Swamp Wood is built, as a first pass.** The land itself is, in plain grey: `../recipes/one-map.md`.
The user walks the distances first (review items 312 and 313), because moving a district moves the ground under all of this.

| Where | What | Where it stands |
|---|---|---|
| The High Road, Cypress Banks to the Quay, 1 km | The thing that walks | **Yes** ("I love this") |
| The Swamp Wood, between the Reach and Cypress Banks | The lamps | **Yes** ("Love the updated swamp wood idea") |
| The Salt Flats, between The Divide and the Floating Market | Four wrecks | **Yes** ("Love the salt flats") |
| The High Moor, round the Bell road | An ordinary road, and one ride | **Interested, not agreed** ("I'm not against it!", "Not a bad idea!") |
| The Dune Coast, north of the Strand | The gap in the stars | He loves the place, and asked for an easy puzzle in it; the one below has no answer yet |
| The Broken Hills, east of The Divide | The giant in the cliff | **Yes** ("Oooooh I love it!", and "This is superb!" of the way through his head), if he can be made to look like part of the land |

The Green Man is a yes as well, and has no place yet.

What he said yes to is the pitch. Details marked **New** were added in writing this up, and he hasn't seen them.

**Small things off the roads** (a joke, a toy, a toad with a kettle) are built and aren't part of this plan: `../recipes/wild-country.md`, "Odd things off the road" (THE-497).

## For all of them
- **The Strand road's rule** (`../recipes/road-fights.md`): the game saves as Pip leaves a district and not again until he reaches one. What he finds is only his once he has it home.
- **One big thing per wild,** and the rest left quiet.
- No references to the Odyssey: it may be a game of its own (the user, 2027-01-01).

## The High Road: the thing that walks
The long enemy road: about 2 minutes 25 at a run, with the usual gangs in clearings. One murk brute is on it as well.
- It never sleeps and never runs. When it sees Pip it turns and walks towards him, and it doesn't stop.
- **It is a menace for a long time.** Far too strong at first, and beaten much later. The user: "The idea of him being a menace until he's beatable, over a longer period, is superb." He also sees "a bit of spirited away in there".
- Each time Pip gets away it has something new stuck in it: a signpost, a door, half a rowing boat.
- Beaten, it gives up the lot, and the road is safe for good.
- **New:** it has to be escapable every time, so it is slower than Pip's run and never stands across the only way on. Being caught is an ordinary fight he will lose, or can run from.
- **New:** ordinary foes never get harder to match Pip, and nor does this. He grows; it doesn't. Which level beats it goes through the simulator (`battle-roster.md`).
- It is a baddie, so it must look properly menacing (`../planning.md`, "Creature mood"). The junk is the only funny thing about it.

## The Swamp Wood: the lamps
Taken from the Boo levels in Mario at the user's suggestion: "Christine loves them."
- **They only move when Pip isn't looking.** Pale things carry jar lamps through the trees. Face one and it stops dead and hides behind its lamp. Turn away and it comes. The player sees it over his shoulder; he can't.
- **The fart comes out of the back,** and a fart is what stops them. So he has to turn round, let one creep right up, and hold his nerve.
- **The wood cheats.** The path brings him back to the same stump until he follows the lamps that sway in the wind, not the ones being held. There is a false way out, and a secret one that leads to the good loot.
- **The big one.** He has been steering by the moon. Then the moon hides behind its hands.
- **The end.** Farted clean of the murk, they are the wood's old lamplighters, and terribly shy. They go back to lighting the way. One follows him home at a distance and hides whenever he looks round.
- **New:** "looking" means the way Pip faces, not the camera, or the player can never see one move. Wickwater's shy statue (`scripts/shy_statue.gd`) is the nearest thing already built, but it goes by what is in view.

**Notes on building it go in `docs/recipes/swamp-wood.md`,** not here: how it fits together, how to check it and what caught people out.

**Built 2027-01-01 (THE-444), first playable pass, waiting for the user's verdict.** The one-clearing lamp test passed on its mechanic, and he asked for much more: towering trees walked through in a winding way, the lamps seen through the gaps, clearings, puzzles, fights on a touch, a wider fart gap, a quest or legendary item, and perhaps camps where Firefly rests.
Now at about 400 by 570 in the wild's metres (`scripts/towns/swamp_wood.gd`; check it with `scratch/swamp_wood/check.tscn`): nine clearings, the stump (follow the swaying lamp three times), three posts to light, two camps, a chest off the way, and the old one at the far end. The prize is a jar lamp Pip wears on his back (agreed 2027-01-01).
Claude's placeholders, for him to overrule: a touch is a fight and winning only lays the carrier out for 90 s; a tap of a fart reaches 3 m behind; the old one needs three big farts or three beatings; Talk sends Firefly ahead and calls her back, and she dims over 5 minutes until a camp rests her; the dusk, lamp light and mist are `wood_dusk`, `wood_lamps` and `wood_mist` in the effects switches.
**Firefly's light (THE-452, 2027-01-01, waiting for the user's eye):** the one light with shadows is now hers, so the trees' shadows swing as she flies, and it hangs in the mist in beams the trunks cut (`scripts/towns/firefly_light.gd`). What she has left reads off it: 13 m and gold when full, 4.5 m, ember red and flickering when nearly out. A fart she is near enough to eat sends it up for about two seconds, even when she is full. What her light holds still is unchanged: the gold ring, not the whole pool. Switches: `wood_firefly`, `wood_beams`.
**Firefly's two lessons (THE-444, 2027-01-01, waiting for the user's verdict).** He had reached the old one without ever sending her ahead: "Maybe the game could force a situation where she's needed, to teach it?" So two places can't be passed without her, each with a short talk (`lines/wood.txt`, draft) the first time:
- **The pale roots,** before the stump, curl up only while her light is on them. They teach sending and calling.
- **The heavy root,** after the first camp. Heaving it takes 6 s and both hands, and a lamp comes up behind him, faster while he lifts. It never fights there, it only makes him let go. Sent at a lamp, she now goes right up to it, and holds it while he lifts. A fart on the lamp first buys 25 s, which also works. A second heavy root on the way out of the bog asks for it again with nobody explaining.
Feeding her isn't forced: the words that say she is fading now say that a fart beside her helps.
Not built: Firefly being carried off in a jar, the moon, the secret false way out, and a lamplighter following him home.
- **The camps are scenes** (2027-01-01, asked for in the review of item 336; the words are drafts). The first rest says what a camp does, and Pip keeps watch with his ears. At the last camp he makes a shadow horse for Firefly, and the lamps back away from it. The shadow is the user's idea ("Reckon pip could do some shadow puppets"). Every other rest is about five seconds, with no words.

## The Salt Flats: four wrecks, each further out
The sea fills the channels behind him first, so the danger is the way back. Caught, he washes up at the nearest district without whatever he had just found.
1. **The one on her side.** Every corridor is a shaft and every door a hatch. The mud boots are at the top (the user's idea, THE-433), and the furthest wreck can't be reached without them.
2. **The one that isn't wrecked.** Stay aboard when the tide comes in and she floats, and carries him somewhere he can't walk to.
3. **The one still sailing.** An old captain, nine years hard aground, thinks they're making good time. Pip can tell him, or be his crew for a bit. He knows Captain Oakes (`divide-story.md`).
4. **The furthest.** Far too big, with door handles over Pip's head. In the wheelhouse a speaking tube goes down through the hull into the seabed. He says hello, and nothing. He farts in it. After a long time, from much too far down: "...Pip?" The first hint of what is in the Sunken Quarter (`tidesend-districts.md`).
- **New:** the tide turns by itself until Day 4, and by Pip's bell after that, so the flats have to work both ways.

**First build:** wreck 1 and the sea coming in behind him, in grey. The tide is the risk.

## Firefly in the wood and on the flats (proposed, no answer yet)
The user asked for it (2027-01-01): "You have to protect her, but she has to light the way. If she gets too far from you, you can get swamped or the murk can set in. If she stays too close, you don't get a heads up on something that needs it. High tension balancing acts across 2 scenes, each with a slightly different mechanic, both requiring teamwork with firefly." What follows is Claude's design for it.

**The shared idea: one light between two.** In her own words, "I light the way, you keep me lit."
- **Hold a button and she flies ahead,** the way Pip faces, further the longer it is held. Let go and she comes back, which takes as long as it took. That is the only new control. Which button is open: LB sprints and RB is spoken for in some places.
- **Out there** she sees what he can't, but he stands in the dark and she burns down faster.
- **By his side** he is safe, and walks into whatever he couldn't see.
- **Only his farts fill her up,** and only when she is close enough to eat one (canon).
- **No bars.** How she is doing is the size and beat of her light. How he is doing is on him: purple up his legs in the wood, wet sand up them on the flats.
- **She always comes when he lets go** and never wanders off, so that losing her is never the game's fault. Nothing here is a game over, and she can't be lost for good.

**The wood: she watches his back.** Patience.
- A lamp carrier stops if Pip is facing it **or her light is on it.** So two of them can watch two ways, and there are three carriers.
- She is also the only way to tell the lamps apart from a distance: her light shows whether there are hands on one. Ahead checking the next lamp, or behind guarding him, and never both.
- **They want her.** No plotting in it: they go to light the way moths do, and she is the brightest thing in the wood. Left out too long, one puts her in a jar and walks off with her. The wood goes dark but for one light going away through the trees, and Pip goes after it. In the Mouldworks her glow was rationed, so this is the scene where his temper goes.
- **Too long in the dark himself,** and the murk creeps up him and slows him down. A fart shifts it.
- **The clever move:** let one creep up, call her in behind him, and fart. It feeds her and she goes up like a flare, and every carrier in the clearing stops for a few seconds.

**The flats: she reads the ground, then minds the sea.** Hurry.
- **Walking out,** firm sand shines her light back and soft sand swallows it. So the wet sand effect is also the map. Too close, and he finds the soft patch with his legs, and has to fart himself out.
- **The wind is her trouble here,** because of her torn wing. It pushes her off line the further out she is, and spray dims her. Pip is a windbreak if he walks on the right side of her.
- **At a wreck he has to choose.** Take her in, and he can see but nobody is watching the tide. Leave her on the mast, and she flashes when the sea turns, but he is feeling his way round inside in the dark.
- **The way home in fog:** he can't see her, and she can't see him. He farts, and she flashes back. He walks to the flash, and farts again.

**Order:** turning his back passed (2027-01-01). A first cut of her is in: send and call, her light holds a carrier, farts feed her, camps rest her. The rest of this design has no answer yet.

## The High Moor: an ordinary road, and one ride
The user's reading: "a normal passage with regular enemies most of the time, but first time (or a special trigger time) it's the bike + bomb speed movie".
- Most days it is a road with foes on it.
- Once, there is a bicycle at the top with a murk puffball in the basket. Once he is going, dropping below a certain speed sets it off. It is downhill to the Quay, through a washing line, a picnic and somebody's wedding.
- **Open:** the first time he comes, or something that sets it off. **New, our pick:** something sets it off, so that he knows the road before it goes mad.
- **Open:** whether he keeps the bicycle.

## The Dune Coast: the gap in the stars (proposed, no answer yet)
The user: "this sounds beautiful. Maybe an easy puzzle made up of gorgeous effects?" What follows is Claude's design for it.
- **What the place does anyway:** the flowers light where Pip runs and stay lit for a minute or so. He slides down dunes on his backside and leaves a glowing stripe, and a fart goes out in a ring.
- **The puzzle:** there is a gap in the night sky over the sea, where some stars have gone out. On the dunes below are a few big shut buds, in the shape of the gap. Running through one opens it, and it sings a note. Joined up by his trail, the shape lifts off the sand and goes up into the gap.
- **Three of them:** a fish (three buds), a boat (five), and one he can't make out until he climbs the highest dune and looks back. It is Pip, with a small light at his shoulder. Pip: "It's a potato." Firefly: "Yes. It's a potato."
- **They stay up there.** The three are in Tidesend's night sky for the rest of the game, over every district.
- **Easy on purpose:** any order works, an opened bud stays open, the trail only has to join them at the end, and a fart ring opens every bud it reaches. Nothing can go wrong, and somebody who never notices the gap has still had a nice run about.
- **Needs:** the sky from `night-look.md`, and his trail kept as a small picture the flowers read. Its effects share the same 4 ms as the other two places.

## The Broken Hills: the giant in the cliff
A sleeping giant with the murk in his dreams. Pip goes through his head and clears it out. The user, 2027-01-01: "Oooooh I love it!", then "This is superb!" of the route below.

**He is the first giant.** The user: "I'd planned for giants to make it into part 3, or maybe part 4. This is a great introduction."

**What he looks like** comes from the user's own old artwork: "the giant is upright and buried up to his neck in the side of a mountain or cliff. He's friendly but sleepy, and his face is huge compared to pips entire body. He's wearing what appears to be an army jumper, and has messy, straw like hair and stubble."
- The jumper, from the photo he sent: olive green ribbed wool, a round neck, and plain cloth patches on the shoulders and elbows.
- **The picture to go by** is one the user sent on 2027-01-01 ("This is a closer representation of him!"): a long lined face, short messy brown hair, a big round red nose, big ears, grey half-shut eyes and a small smile. Moss grows on his hair, brows, cheeks and jaw, roots run down his neck, and only the jumper's ribbed collar shows above the soil, with a tree at his shoulder. He is modelled from it (`../recipes/giant.md`).
- He is friendly, so he is never scary (`../planning.md`, "Creature mood"). The nightmare can be.

**The way through (yes):**
1. **The ear.** A dark warm tunnel, with the breathing going past like a slow train. There is a fair bit of wax. Pip wades.
2. **The brain.** A quiet land of soft pink hills, dreaming. Wherever Pip treads a bit of dream lights up: a boat, a birthday, somebody waving. He is very old, so a lot of them have gone dim.
3. **The nightmare.** The murk sits on one memory, and he has had the same bad dream for about a hundred years. Cleared, it shows what was underneath: something small and nice, somebody saying goodnight.
4. **The way out.** Pip has been holding one in all this time. In the nose, it goes, and the giant sneezes.
5. **The glide home,** on one enormous contented sigh. One short flight, no enemies.

Nobody ever finds out. Pip gets back to town covered in something and says he went for a walk. The murk is there because it goes for memories it can sour.

**He has to look like part of the land, or this gets rethought.** The user, 2027-01-01: "the giant's implementation may actually depend on what we can do with his model and the world. If we can't make him a Convincing part of the landscape, then we might have to rethink his setup. I love the idea of his arm being a bridge, but I wouldn't want him looking superimposed. If the animation isn't right, we could do a start and end frame animation in flow...."
- So the first thing made is a test of his face in a cliff, before anything else here. It stands in the wild off the Quay road (THE-451, `../recipes/giant.md`), and his whole setup is provisional until the user has judged it.
- **At first he is hidden.** The user, on seeing him, 2027-01-01: "He looks great! I think at first, he should be much more set into the rock, camouflaged with moss and rocks... Pip approaching should wake him, loosening the muck from his face." How it is done: `../recipes/giant.md`, "Asleep, and waking".
- He can't roll over, as first pitched, now that he is buried upright. Instead he wakes at the end and frees one arm, and his hand is a bridge for good.
- If that movement doesn't work in the game, it can be a Flow clip from a start frame to an end frame.

**His story (yes, 2027-01-01, "Number 1 is beautiful!"):** he's Norman (a working name), a lookout who nodded off a hundred years ago and has the same nightmare, that his friends found him asleep and left him. They had tucked him in: the cliff is a blanket. The whole quest, shot by shot, with draft lines the user hasn't judged yet: `norman.md`. He meets Pip awake, so "nobody ever finds out" now means the town.

**Still open.** The climb: a draft has it going up by the collar, the stubble and the ear, with not farting on the way up as before. And whether he is a stranger or an old friend of Tad's: the user isn't sure yet.

**To work out before building:** a bridge that is there for good touches the one map, its roads and the save. The brain is a place of its own, so it is the biggest job in the wilds. And the glide has to feel good, or it goes.

**Dropped, so don't pitch again:** a camp in the hills, in either form (the user, 2027-01-01: "I don't think it's for me"). Murk blobs who blame each other: "they're mindless, for the most part", which holds for blobs anywhere. A family of bickering thieves: he played a small demo.

## The Green Man: a yes, with no place yet
The user, 2027-01-01: "I like the idea of him waking up somewhere", then, of how he wakes, "Perfect. This is a definite for somewhere, please!" **Nothing to build until he has a place.**
- **How he wakes:** Pip farts at the same tree every time he passes. On the fifth go it opens its eyes, and they are watering.
- **Who:** a face made of leaves, who wakes up. He isn't the Broken Hills giant ("He's not the giant at all").
- **The picture:** a short painted clip the user found. An old man's face fills the frame, all oak leaves, with a leaf moustache and beard, red berries on thin vines and amber eyes. He glances sideways and slowly blinks. It is in the project files, `wilds/green-man-reference.mp4`, not in git.
- **Where:** open; the user says "somewhere". Claude suggested the Swamp Wood, as a tree that only looks at you when you have stopped looking at it.

## Wonders: huge, and ordinary to everyone who lives there
The user, 2027-01-01: "I'd like to put some epic wonders like this into the game. Things that are huge, and seem amazing to us, but almost normal to the inhabitants of the game." **Wanted; nothing to build yet.**

**The rule:** a wonder is not a story point, and mustn't look like the start of one. "I wouldn't want to tease Christine with them without a payoff. They're the payoff in themselves."

His list:
- **The giant in the mountain,** above. He is the one wonder that also has something to do in him, so he does have a payoff.
- **A rainbow tree,** below (THE-463).
- **Lantern jellyfish,** below (THE-465).
- **A lighthouse with legs,** below (THE-466).
- **Nebula pools.** Pip can paddle in one, and comes out with glowing feet for about five minutes. That is the whole reward. The user: "Love your addition to the nebula pools!"
  - **By night:** wet, glossy rainbow paint, "coating pip's feet, and slowly dripping off as he leaves a trail of it behind him". The colours come from a record sleeve the user sent: the thin, bright glow under the edges of the lettering, running from red and orange through yellow and green to blue and violet on black. Not the metal of the letters. The picture is in the project files, `wilds/nebula-pools-colour-reference.jpg`, not in git.
  - **By day** they do something different. The user: "incredible glinting that does chromatic aberration, pushed way up past maximum gain". So hard white glints on the water that split into colours at the edges, far too bright on purpose.
  - The Divide has two (THE-462): one with children, where Pip can jump in, and a quiet one. Other districts can have them too; how is in `recipes/nebula-pools.md`.
- **Meteor showers,** below (THE-464). "Every once in a while, a meteor shower happens, and so long as pip's not talking to someone important, firefly gets pip to look. The effect could change every time". Single shooting stars are in already (`../recipes/night-look.md`). He suggests starting from an effect somebody has already made for Godot; nobody has looked for one yet.

**Open:** whether wonders should only ever be far away, "so they can't be expected to be part of the game?" The rainbow tree has something to do at it, as the giant has.

### The rainbow tree
"The rainbow tree should be somewhere in the wilds. It should be huge. Like, gigantic. Visible from outside nkdst districts (and from inside if memory allows). There should be a lovely side story there, nothing critical, and maybe some rainbow gear." (the user, 2027-01-01)
- Read as: gigantic, seen from outside the nearest districts and between them, and from inside them too if the memory it costs can be spared.
- A gentle side story at it, nothing the main story needs. Maybe rainbow gear (gear is a look now, `../recipes/gear.md`).
- **Open:** which wild, what the story is, what the gear is.

### Meteor showers
"100% yes on the meteor showers, with the camera auto focusing. They should both comment on the colour and visuals of the shower, so we'll need a dialogue kit for that." (the user, 2027-01-01)
- The camera turns to the shower and focuses by itself.
- Pip and Firefly both remark on the colours and what it looks like.
- **Needs a dialogue kit:** lines for each of them that fit whichever shower it is.

### Lantern jellyfish
Lantern jellyfish rise out of the sea on one night, and everyone treats it like bin day. "Love the jellyfish, but firefly and tad should join in. There should be a lesson on not becoming jaded by the beauty In life." (the user, 2027-01-01)
- Firefly and Tad join in the night.
- The lesson: don't grow jaded to the beauty in life. The villagers' bin-day shrug is what it is set against.
- **Open:** where, when, and the words.

### The lighthouse with legs
It has moved a bit every time you look. "Love the lighthouse. It should have a plinth at the bottom that has some kind of clue about what's about to happen." (the user, 2027-01-01)
- A plinth at its foot carries a clue.
- Claude's reading, not confirmed: the clue is about what the lighthouse itself is about to do, so that it still pays off on its own.
- **Open:** where it stands, what happens and what the clue says.

### Not settled
- **A sky whale** over at dusk, while a villager just brings the washing in (Claude's pitch): "I'm not sold on the sky whale. Maybe towards the end, or as a simple starter for the next region." (the user, 2027-01-01) No card.
- **An upside-down waterfall** that climbs the cliff at high tide (Claude's pitch): no answer either way.
- **Cloud whales,** where everyone puts a hat on (one of m35's): not yet. "Not keen on the whales yet. They might become a wonder people pay attention to later in the game, but not yet." (the user, 2027-01-01)
- **The Commuter,** something enormous wading along the horizon each dusk, which the shops shut by, and **the late moon,** a second moon that turns up late while people tut: left out. Asked whether both were in: "No, I think we leave them" (the user, 2027-01-01).
- **The stopped wave,** with sheets drying on it (one of m35's): no answer either way.

## Effects for the wood and the flats
The user: "we can really push the boat out with beautiful environmental effects, like lighting and fog and wet footprints etc?" Yes, with a catch. Fewer houses and villagers saves triangles, draw calls and script time. Fog, glow and reflections cost by the pixel, so an empty beach pays full price for them.

**The machine:** his laptop, a GTX 1050 Ti Max-Q. On 31 December, before FXAA, the Strand road ran mostly at 57 to 60 and The Divide's arrival at 48 to 57, on Max at 75% scale (THE-433). Nothing in the wilds has been measured yet.

**The budget.** Targets to test, not measurements. A frame at 60 is 16.7 ms. The place with no effects must come in under about 11 ms, and **all its effects together get 4 ms**, which leaves a little over. If a place goes over, the lowest row goes first.

| Swamp Wood, in the order we'd keep them | Share | How |
|---|---|---|
| Lamps that light the trees and the ground | 1.5 ms | At most 4 real lights near Pip, and Firefly's, which has the only shadows. The rest are glows painted on cards |
| Fog lying between the trees | 1 ms | Cards and a height haze, as `tidesend_mist.gdshader` and `Look3DAtmosphere` do now. They must stay thin: layers over layers are what costs |
| Firefly's beams in the mist | not measured | One box round her, up to 16 steps a pixel, one look-up each. None on Low, 8 steps on Medium |
| Shafts through the leaves, moonlight | 0.5 ms | `town_shafts.gd`, one draw |
| Wet bark and leaves that catch the lamps | 0.5 ms | In the paint they already wear |
| Real volumetric fog | the last 0.5 ms, and likely more | Try it on Max only, and only if the rest leaves room |

| Salt Flats, in the order we'd keep them | Share | How |
|---|---|---|
| Wet sand with the sky in it | 1.5 ms | The sky's own picture looked up in the ground shader, as `tidesend_water.gdshader` does. No screen-space reflections |
| The sea creeping in | 1 ms | The water we have, with a foam edge |
| Footprints that fill with water | 0.5 ms | `marsh_steps.gd` and `marsh_footprint.gdshader`, from the Prologue: two draws in all |
| Haze far off, and the wrecks looming out of it | 0.5 ms | The haze we have |
| Shimmer and blown spray | 0.5 ms | Cards |

**How it's tested**
1. In the first grey clearing of each place, every effect gets its own switch in the debug menu (`TownEffects`).
2. The user stands still, then runs, with the FPS log on (`../recipes/fps-logging.md`): once with everything off, once with each on alone, once with the lot. The cloud can't measure this.
3. Real numbers replace the shares above.
- **Pass:** 60 with 1% lows over 45 on his usual setting.
- Every effect has a cheaper version or an off switch on Medium and Low (`../recipes/quality-presets.md`). Nothing the player needs to see can be one of them: on Low, a held lamp must still look different from a swaying one.

## Order
Not agreed beyond the lamp clearing (THE-444, made). Claude's suggestion: then the High Road (THE-445; the brute, the gangs and the fights exist), then the first wreck (THE-446).
