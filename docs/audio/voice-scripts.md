# Voice recording scripts (Sims-style babble)
To record anything new for the game, use the voice studio (`docs/recipes/voice-studio.md`). What follows is the older
babble plan.

The user records these in his own voice. Later, a tool chops the takes into syllables and plays them back pitched and shifted per character, so nobody ever hears the words. The words only exist to make the lines easy to read and easy to act. Get the feeling right and let the sentences do the phonetics.

Nothing here is decided for the game yet. This is a recording script and a plan, not a feature.

## How the scripts work

- There are eight moods, plus a block of noises. Each mood block is ten lines and takes about a minute to a minute and a half, with gaps. Record each block as one take.
- Every mood block covers all the sounds of English on its own (checked, see "Coverage" at the end), so any mood can make any character babble without borrowing from another mood.
- The lines are written for a UK accent. Read them in your own voice, not a "proper" one.
- The words are throwaway. Mumble a word, swap it, or ad-lib a better line in the same mood: all fine. What matters is that you keep acting.
- Some lines are tongue-twisty on purpose (squelches, splashes, three thrushes). That's to catch consonant clusters, which make the babble sound like real speech instead of baby talk.

## Recording tips

- **Mic:** a hand-span away (15 to 20 cm), slightly off to one side so plosives (p, b) don't pop. Same distance for every take, so all the moods match.
- **Room:** a soft room (a bedroom beats a kitchen). Curtains shut, fridge and fans off if you can.
- **Room tone:** at the start of every file, ten seconds of silence with you sitting still. The tool uses it to strip the background hiss.
- **Gaps:** leave about a second of silence between lines. Don't stop recording for mistakes: pause, then read the line again. The tool keeps the last good read.
- **Level:** shouts (angry, scared, surprised) shouldn't clip. Set the level on the loudest line of the angry block first, then leave it alone.
- **Format:** WAV, 48 kHz, 24-bit (16-bit is fine), mono.
- **Energy:** give each mood a big, clear read, like a cartoon voice actor. Character pitch-shifting flattens things, so slightly too much beats too little.
- **Pace:** natural speed. Don't slow down to be clear; the tool will find the syllables.
- **Where the files go:** raw takes stay out of git, in `../kept-assets/voice/raw/`. Only the processed syllable banks come into `assets/` later.

### File names

`vox_mike_<mood>_t<NN>.wav`, one file per take, for example:

| Block | File |
|---|---|
| Neutral | `vox_mike_neutral_t01.wav` |
| Happy | `vox_mike_happy_t01.wav` |
| Sad | `vox_mike_sad_t01.wav` |
| Grumpy | `vox_mike_grumpy_t01.wav` |
| Scared | `vox_mike_scared_t01.wav` |
| Sly | `vox_mike_sly_t01.wav` |
| Sleepy | `vox_mike_sleepy_t01.wav` |
| Surprised | `vox_mike_surprised_t01.wav` |
| Noises | `vox_mike_noises_t01.wav` |

A second go at a block is `t02`, and so on. Keep every take; the tool can use them all.

---

## The scripts

### 1. Neutral

A helpful villager giving directions. Calm, friendly, a bit chatty.

1. The bridge over the bog is just past the third willow, then left at the squelchy bit.
2. Old Mole keeps his lollies in a tin under the floorboards, next to a jar of buttons.
3. Every well in the lands belongs to the Old Wellfellow, though nobody has ever seen him.
4. Mind the geese by the pond. They usually behave, but they get very cross on Thursdays.
5. If you're looking for the market, it's that way, past the toad with the enormous hat.
6. The fairies' lights flicker in time with the music, so you can follow the tune through the dark.
7. We measure the rain in thimbles here. Three thimbles makes a splendid year.
8. Turn the brass wheel twice, then pull the rope, and the drawbridge should squeak down. It usually holds.
9. It's your choice, but I'd avoid the noisy end of the marsh at night. The boardwalk's poor there.
10. Here's your change: four buttons, a pine cone and half a biscuit. Sorry, we're out of crumpets.

### 2. Happy and excited

Bouncing on the spot. Everything is the best thing ever.

1. Ice cream! There's ice cream! An actual tub of it, just sitting there in the grass!
2. Hooray, the bridge works! Look, I can jump up and down on it and it doesn't even wobble!
3. I've never seen so many fireflies. It's like the stars came down for a party!
4. Three cheers for Saint Ondril, patron of gutters and puddles and splendid splashes!
5. Guess who found the treasure? Me! Under a squashy mushroom, of all places!
6. We're having a feast tonight: pies, plums, crumbly cheese, and a whole bucket of sprouts!
7. You came back! Oh, this is pure joy, the best thing since the big flood!
8. Bring your drums, bring your flutes, bring your grandad! Everybody's invited, even the newts!
9. The music's playing, the lights are twinkling, and the frogs are doing their little dance!
10. Brilliant! Absolutely brilliant! Do it again, but louder, and with feathers this time!

### 3. Sad

Quiet, slow, a lump in the throat. Not sobbing, just low.

1. He's gone. Packed his little bag and walked off into the fog without a word.
2. I used to sing every morning. I can't remember the last time I did.
3. The lights went out one by one, and nobody came to light them again.
4. She left her scarf on the hook by the door. I haven't had the heart to move it.
5. It's only a broken cup, I know. But it was my mother's, and I treasured it.
6. We waited by the well all winter, near the old chestnut tree. The rain just kept falling.
7. Nobody visits the old jetty any more. The boards are soft and the ropes have rotted through.
8. Poor thing. He's been sitting there so long, the moss has grown over his shoes.
9. I'd give every toy and lolly I own to hear that squeaky laugh once more.
10. Never mind. Leave it. Truly, it doesn't matter now.

### 4. Angry and grumpy

A cross old villager who has had Enough. Stompy, sharp, spitting consonants.

1. Who left a puddle of frogspawn on my doorstep? Again!
2. Get your grubby little paws off my turnips!
3. No, I will not "just cheer up". I've had a dreadful week, my knees ache, and nobody asks.
4. Twelve squirrels. Twelve! Stomping across my thatched roof at three in the morning!
5. That goose nudged me into the pond. If it bites me one more time, I'm writing a very strongly worded letter.
6. Don't you shrug at me. You squashed the strawberries and I'm sure you think it's funny.
7. This bridge was built properly, by proper builders, before all this flimsy nonsense.
8. What's that smell? Was that you? It's disgusting! Open a window!
9. Leisure, they call it. Leisure! I asked for a quiet life and got a marsh full of fairies.
10. Out! Out of my garden, and take your noisy drum and your spoons with you!

### 5. Scared

Whispering, then panicking. Wide eyes, quick breaths.

1. Did you hear that? Something moved in the reeds. Something big.
2. Don't go near the water. Please. Something lives down there, and it isn't friendly.
3. It's dark, it's cold, and I'm fairly sure the trees are watching us. Ghosts, probably.
4. There were footprints by the well this morning. Huge ones. With claws.
5. Shh! Keep still. If we breathe very quietly, maybe it'll just shuffle past.
6. That's not a usual noise. Why is the fog purple? Fog isn't supposed to be purple!
7. I'm not scared. I'm just standing behind you. Strategically.
8. Run! Don't scream, just run! Over the bridge, quick, before it snaps!
9. Hello? Who's there? I've got a stick and I'm not afraid to wave it about!
10. Oh no, oh no, oh no. The lantern's going out. Stay together, everyone!

### 6. Sly and sneaky

Leaning in, voice low, very pleased with yourself.

1. Psst. Over here. I winked, didn't you see? Want to buy a slightly used crown?
2. Nobody needs to know about the missing pie. It can be our little secret.
3. Of course it's genuine treasure. Would this honest face lie to you?
4. Shall we just borrow the key? We'll put it back. Probably.
5. I happen to know where the mayor hides his biscuits. For a small fee, naturally.
6. Tiptoe, tiptoe. Squeeze through the gap, avoid the creaky board, and don't knock the jars.
7. Distract the guard with a song, and I'll slip round the back.
8. Those aren't stolen. They're rescued. From a very tidy shelf.
9. Between you and me, the Convocation hasn't voted on anything for thirty years.
10. Pure luck, I'm sure. Nothing to do with the dice I swapped. Shall we play again?

### 7. Sleepy

Half awake, slurring a little, yawning through words. Let the lines drift.

1. Mmm. Five more minutes. Maybe six.
2. Is it morning already? It can't be. The sun's barely awake.
3. I was having such a lovely dream about a warm bath full of custard.
4. Just going to rest my eyes here. Not sleeping. Resting.
5. Who keeps humming? It's very soothing. Very... soothing.
6. Wake me when the soup's ready. Or when the world ends. Whichever's first.
7. My blanket's all twisted round my feet like a sleepy snake. Annoying.
8. The frogs are croaking a lullaby, and the boardwalk's gently rocking. So cosy.
9. Sorry, where was I? Something about a treasure boat? Or a pleasure boat? Sure, one of those.
10. Night night, little fireflies. Turn your glow down, there's good lads. Yes, you too, Huw.

### 8. Surprised

Big double-takes. Up in pitch, sudden stops.

1. What? A talking squirrel? Since when?
2. Whoa! Where did all this ice cream come from?
3. You're joking. The mayor is a frog? He's been a frog the whole time?
4. Goodness me, it's enormous! I thought it'd be the size of a teacup!
5. Wait, wait, wait. You built this ship out of spoons?
6. Hang on, that's my hat! How did you get my hat? And why is it full of jam?
7. It opened! After three hundred years, the door just opened!
8. Oh! Oh my! There's a whole village under the lake, with a pleasure garden and everything!
9. Huh. I truly did not expect the bridge to sing. Are you sure it's not a noisy bird?
10. No way. No way! You actually found it, you absolute marvel!

### 9. Noises

No words. Three of each, all a bit different, with a second's gap between. Skip any that feel silly; add any that feel fun.

- **Laughs:** a giggle, a chuckle, a big belly laugh, a snorty laugh, an evil cackle.
- **Gasps:** a small gasp, a big shocked gasp, a delighted gasp.
- **Sighs:** a happy sigh, a weary sigh, a dreamy sigh, a fed-up huff.
- **Hmms:** thinking ("hmmm"), doubtful ("hmm?"), yes ("mm-hm"), no ("mm-mm"), "uh-oh".
- **Effort:** a grunt lifting something heavy, pushing, landing a jump, "hup!".
- **Pain and disgust:** "ow!", "ouch", "oof", "ugh", "bleurgh".
- **Little reactions:** "ooh", "aah", "aww", "eh?", "huh?", "oi!", "whee!", "yay!", "tsk", "pfft", "brrr".
- **Body:** a yawn, a sniff, a cough, a hiccup, a shiver, a short whistle.

---

## Round three: the phrase bank (current plan)

Cutting inside speech gives hard joins whatever the script, because words run into each other. So the phrase bank cuts nothing: each phrase is recorded as its own file, and the game plays whole phrases, chained to fit the line. That's how The Sims does it.

- **Record with `tools/voice/recorder.html`.** Download it, open it in Chrome and allow the microphone. It shows one phrase at a time with its tone and meaning. Space starts and stops recording and moves on, R redoes the last take, P plays it, N adds a note. Takes stay in the browser until you clear them, so you can stop and come back. "Download all" gives a zip of named WAVs plus a `manifest.json`. Unzip it into `kept-assets\voice\phrases\`.
- **The script lives in the recorder:** a room-tone take, five tones (neutral, happy, grumpy, scared, sly) of 25 phrases each from one word to a full breath, about a quarter of them questions, and a few kept words.
- **Kept words** are recorded plainly and stay unmangled in the game. Add your own in the recorder with "Add kept word". In `lines/*.txt`, put a word in braces, `{Pip}`, and the babble plays your recording of it, shifted to the character's voice like everything else. The braces are hidden in the text box, and a braced word with no recording is babbled like any other.
- **Rebuild:** `python tools/voice/build_banks.py ../kept-assets/voice/raw ../kept-assets/voice/phrases assets/voice`. Phrase tones replace the older English banks of the same name, and the noises carry over.

---

## Round two: gibberish scripts (superseded by the phrase bank)

The first takes were real English, and the babble gave away too much of it whenever it played more than a syllable or two. These scripts are the same scenes in gibberish. Each line has its meaning underneath in brackets: act the meaning, say the gibberish. The words don't need to be read perfectly. If you trip, say something else that sounds like it and keep acting.

- A few little words come back often, so it starts to feel like a language: **ba** (the), **en** (and), **ob** (of), **ti** (to), **zu** (you), **mi** (I or me), **mip** (my), **na** (no or not), **ish** (is), **dor** (there), **bosh** (they), **hoo-ba** (who).
- Spelling: **zh** as in treasure, **dh** as in this, **th** as in thin, **oo** as in moon, **yoo** as in music. Everything else as it looks.
- Lines 11 to 13 of each block are tongue-twisters to catch consonant clusters (spl, str, skr, shr and friends). Say them in the block's mood, as if they meant something.
- Record exactly as before: one take per block, the mood word in the file name, into `kept-assets\voice\gibberish\`. The noises from round one are kept, so there's no need to redo them. `build_banks.py` reads both folders, and a gibberish bank replaces the English bank of the same mood.

### 1. Neutral

A helpful villager giving directions.

1. Brindle ob ba wassock, flim pash ba thurrow, en skwelchy noy ti lorp. *(Over the bridge, past the willow, then left at the squelchy bit.)*
2. Oldo Mumble keppa sa loppins unda floo, nesky jarra bumbits. *(Old Mole keeps his lollies under the floor, next to a jar of buttons.)*
3. Evvy wella blong Oldo Welfa. Neeby zhoo vistik, dhoba. *(Every well is the Wellfellow's. Nobody's seen him, though.)*
4. Minda gooshes bai pondle. Ooshly fine, bat Thurzhy bosh grump. *(Mind the geese by the pond. Usually fine, but grumpy on Thursdays.)*
5. Markit? Splee oy-wa, pash ba toady wiv ba graffo hat. *(The market? That way, past the toad with the huge hat.)*
6. Fairlins glimmer tikka-tok wiv ba moozik, so floh ba toon. *(The fairies' lights flicker with the music, so follow the tune.)*
7. Wee mezhla ba ranyo in thimbits. Thrisp thimbits? Splendo yeer. *(We measure the rain in thimbles. Three? A splendid year.)*
8. Turna brassy weel, pully roap, en ba drawbig skweeks dow. *(Turn the wheel, pull the rope, and the drawbridge squeaks down.)*
9. Yor choyss, bat avoy ba noysy endle. Ba boardy's pyoor dair. *(Your choice, but avoid the noisy end. The boards are poor there.)*
10. Hee-yar: fawla bumbits, pinecob, en hoffa biskle. Soz! *(Here: four buttons, a pine cone and half a biscuit. Sorry!)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 2. Happy and excited

Bouncing on the spot.

1. Eyska krim! Dair-ish eyska krim! Tubbo grandee, jus spluffin in ba grazz! *(Ice cream! There's ice cream! A whole tub, just sitting in the grass!)*
2. Hoo-raya, brindle wurko! Lookit, boing boing, na wobbo! *(Hooray, the bridge works! Look, I'm bouncing and it doesn't wobble!)*
3. Neffa spied so menny flitterbugs! Starrlo cum dow fo partee! *(Never seen so many fireflies! Like the stars came down to party!)*
4. Thrisp cheerz fo Sanky Ondril, prakky splashoo en glorio gutterz! *(Three cheers for Saint Ondril, patron of splashes and glorious gutters!)*
5. Hoo-ba fownd ba trezhla? Mee! Unda skwodgy mushrim! *(Guess who found the treasure? Me! Under a squashy mushroom!)*
6. Feestin tonyo: pyzos, plumbles, crumbo cheeza, en bukko sprowtz! *(A feast tonight: pies, plums, crumbly cheese and a bucket of sprouts!)*
7. Zu kimba! Pyoorla joy! Bestest tingle sinss ba floodle! *(You came back! Pure joy! Best thing since the big flood!)*
8. Bring zu drumbits, bring zu flootles, bring zu grandoo! Evvybuddo! *(Bring your drums, your flutes, your grandad! Everybody!)*
9. Moozik plingo, lightsy twinklin, en froglins dancey-dance! *(The music's playing, the lights twinkle, and the frogs are dancing!)*
10. Brillo! Abso-brillo! Agga, bat loudo, wiv fevvers! *(Brilliant! Do it again, but louder, with feathers!)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 3. Sad

Quiet, slow, a lump in the throat.

1. Ee gonna. Pakka liddo baggle, walkoff inna fogga. Na werd. *(He's gone. Packed his bag and walked into the fog. Not a word.)*
2. Mi yoosta singo evvy mornle. Na rememba ba lasso tyme. *(I used to sing every morning. Can't remember the last time.)*
3. Lightses wenna owt, wun bai wun. Neeby kimba ti lighta. *(The lights went out one by one. Nobody came to light them.)*
4. Shee leffa scarfo on hookit bai ba doorla. Na moova. *(She left her scarf on the hook by the door. I can't move it.)*
5. Onli brokko cuppa. Bat ish mip muvva's. Mi trezhla it. *(Only a broken cup. But it was my mother's. I treasured it.)*
6. Wee wayta bai wella, neer ba chessno. Ranyo jus kep fallo. *(We waited by the well, near the chestnut. The rain kept falling.)*
7. Neeby vizza jettle now. Boardies soffo, roapses rotta thru. *(Nobody visits the jetty now. The boards are soft, the ropes rotted.)*
8. Pyoor tingle. Sitta dor so longo, mossle growa ova sa shooz. *(Poor thing. He's sat there so long, the moss grew over his shoes.)*
9. Mi giva evvy toy en loppin, jus ti heera dat skweeky laffle. *(I'd give every toy and lolly to hear that squeaky laugh.)*
10. Neffa mynd. Leeva. Troolo. Na matta now. *(Never mind. Leave it. Truly. It doesn't matter now.)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 4. Angry and grumpy

Stompy, sharp, spitting consonants.

1. Hoo-ba leffa frogspoggle on mip doorstep? AGGA! *(Who left frogspawn on my doorstep? Again!)*
2. Gerroffa mip turnips, zu grubbo liddo pawzles! *(Get off my turnips, you grubby little paws!)*
3. NA, mi na "cheer up". Dreddo week, mip kneez akka, en neeby askz! *(No, I won't "cheer up". Dreadful week, knees ache, and nobody asks!)*
4. Twelvo skwirrels. TWELVO! Stompo on mip thatched roofle at thrisp inna mornle! *(Twelve squirrels! Stomping on my thatched roof at three in the morning!)*
5. Dat goosh nudged mi inna pondle! Wun more en mi writa STRONGLO letta! *(That goose nudged me into the pond! Once more and I'm writing a strong letter!)*
6. Na shrugga at mi! Zu skwasha ba strawbles, en mi shoor zu thinka funni! *(Don't shrug at me! You squashed the strawberries, and I'm sure you think it's funny!)*
7. Dis brindle bilda PROPPO, bai proppo bildaz! Na dis flimzo nonsenz! *(This bridge was built properly, by proper builders! Not this flimsy nonsense!)*
8. Wossa smello? Ish ZU? Disgusto! Oppa windle! *(What's that smell? Was that you? Disgusting! Open a window!)*
9. Lezhla, bosh calla. LEZHLA! Mi askz quieto, getta marsh fulla fairlins! *(Leisure, they call it! I ask for quiet and get a marsh full of fairies!)*
10. OWT! Owta mip gardle, en takka zu noysy drumbo en zu spoonzles! *(Out! Out of my garden, and take your noisy drum and your spoons!)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 5. Scared

Whispering, then panicking.

1. Zu heera dat? Sumfo moova inna reedles. Sumfo GRANDEE. *(Did you hear that? Something moved in the reeds. Something big.)*
2. Na go neer ba wotta. Pleezo. Sumfo livva dow dor. *(Don't go near the water. Please. Something lives down there.)*
3. Ish darko, ish coldo, en mi fairly shoor ba treez wotcha. *(It's dark, it's cold, and I'm fairly sure the trees are watching.)*
4. Footprintses bai wella dis mornle. Hyoojo wunz. Wiv clawzles. *(Footprints by the well this morning. Huge ones. With claws.)*
5. Shh! Keepa still. Breeva kwieto, maybo ish jus shuffla pash. *(Shh! Keep still. Breathe quietly, maybe it'll just shuffle past.)*
6. Na yoozhla noyz! Wy ish ba fogga purpo? Fogga na purpo! *(That's not a usual noise! Why is the fog purple? Fog isn't purple!)*
7. Mi na skarra. Mi jus... standa bahindo zu. Strategicko. *(I'm not scared. I'm just standing behind you. Strategically.)*
8. Runna! Na skreem, jus RUNNA! Ova brindle, kwikko, bifor ish snappa! *(Run! Don't scream, just run! Over the bridge, quick, before it snaps!)*
9. Hullo? Hoo-ba dor? Mi gotta stikko, en mi na fraida wava! *(Hello? Who's there? I've got a stick and I'm not afraid to wave it!)*
10. Oh na, oh na, oh na. Lantle goin owt. Stay togevvo! *(Oh no. The lantern's going out. Stay together!)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 6. Sly and sneaky

Leaning in, low, very pleased with yourself.

1. Psst. Ova heer. Mi winked, zu spy? Wanna bya slytly yoozed crownle? *(Psst. Over here. I winked, did you see? Want to buy a slightly used crown?)*
2. Neeby needa knowz bowt ba missin pyzo. Ow liddo seekrit. *(Nobody needs to know about the missing pie. Our little secret.)*
3. Ob korz ish proppo trezhla. Dis onnest fayzo lie? *(Of course it's real treasure. Would this honest face lie?)*
4. Shalla jus borro ba keyz? Putta bakko. Probbo. *(Shall we just borrow the key? We'll put it back. Probably.)*
5. Mi happa knowz wair ba mayo hydes sa biskles. Fo smollo fee. *(I know where the mayor hides his biscuits. For a small fee.)*
6. Tippy-toe, tippy-toe. Skweeza thru ba gappo, avoy ba creaky boardle. *(Tiptoe. Squeeze through the gap, avoid the creaky board.)*
7. Distrakka ba guardle wiv songlo, en mi slippa rown ba bakko. *(Distract the guard with a song, and I'll slip round the back.)*
8. Bosh na stollo. Bosh RESKYOOD. Fromma very tydo shelf. *(They're not stolen. They're rescued. From a very tidy shelf.)*
9. Bitweena zu en mi, ba Convoco na vota fo thirto yeerz. *(Between you and me, the Convocation hasn't voted in thirty years.)*
10. Pyoorla lukko, mi shoor. Na dysso mi swappa. Playa agga? *(Pure luck, I'm sure. Nothing to do with the dice I swapped. Again?)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 7. Sleepy

Half awake, yawning through words.

1. Mmm. Fyvo more minnits. Maybo sikko.
2. Ish mornle? Na be. Ba sunno barely wakko. *(Is it morning? Can't be. The sun's barely awake.)*
3. Mi havva luvly dreemo... warma baffle... fulla custid. *(I was having a lovely dream... a warm bath full of custard.)*
4. Jus resta mip eyez heer. Na sleepo. Resta. *(Just resting my eyes here. Not sleeping. Resting.)*
5. Hoo-ba hummin? Ish very soovo. Very... soovo. *(Who keeps humming? It's very soothing.)*
6. Wakka mi wenna soopo ready. Or ba wurld endz. Whichevvo. *(Wake me when the soup's ready. Or the world ends. Whichever.)*
7. Blankit all twisto rown mip feet, laika sleepy snakel. Annoyo. *(My blanket's twisted round my feet like a sleepy snake. Annoying.)*
8. Froglins croaka lullabye, en ba boardy rokko. So cozzo. *(The frogs croak a lullaby, the boardwalk rocks. So cosy.)*
9. Soz, wair mi? Sumfo bowt trezhla boatle? Plezhla boatle? Shoor. *(Sorry, where was I? A treasure boat? A pleasure boat? Sure.)*
10. Nytey nyte, flitterbugs. Turna zu glowo dow, dair's goodo ladz. *(Night night, fireflies. Turn your glow down, good lads.)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*

### 8. Surprised

Big double-takes.

1. Wo? Talko skwirrel? Sinss WENNA? *(What? A talking squirrel? Since when?)*
2. Whoa! Wair dis eyska krim kimba fromma? *(Whoa! Where did all this ice cream come from?)*
3. Zu jokko. Ba mayo ish FROGGLE? Ba whole tyme? *(You're joking. The mayor's a frog? The whole time?)*
4. Goodniz mi, ish ENORMO! Mi forta teacup-syzo! *(Goodness, it's enormous! I thought it'd be teacup-sized!)*
5. Wayta, wayta, wayta. Zu bilda shippo outta SPOONZLES? *(Wait. You built a ship out of spoons?)*
6. Hang onna, ish MIP hatto! Howza zu getta mip hatto? Wy fulla jammo? *(Hang on, that's my hat! How did you get it? Why's it full of jam?)*
7. Ish oppa! Thrisp hundro yeerz, en ba doorla jus OPPA! *(It opened! Three hundred years, and the door just opened!)*
8. Oh! Oh mi! Whole villij unda ba lakko, wiv plezhla gardle! *(Oh my! A whole village under the lake, with a pleasure garden!)*
9. Huh. Na expekka ba brindle ti singo. Zu shoor ish na noyzy burdle? *(Huh. Didn't expect the bridge to sing. Sure it's not a noisy bird?)*
10. Na way. NA WAY! Zu fownd it, zu absoluto marvo! *(No way! You actually found it, you absolute marvel!)*
11. Splee spronga strabbo skrimble, shrimpo snurgel, smaydha swibble! *(A tongue-twister: say it in the mood, mean whatever you like.)*
12. Twonk! Prayla trink, krabba froojay, blair kweelo thrung, glib plodder klob! *(Same again.)*
13. Grubba drib brindle, flitchy skwee slab, fyoo chooba dwerng! *(Same again.)*


---

## The babble tool

Built on 9 December 2026 from the first takes (neutral, happy, grumpy and all the noises).

- `tools/voice/build_banks.py <raw folder> assets/voice` reads every take in the raw folder and picks its bank from a word in the file name: a mood (neutral, happy, grumpy or angry, sad, scared, sly, sleepy, surprised) or a noise (laugh, gasp, sigh, hmm, effort, pain, little, body). Two takes of the same bank are joined. It cuts speech into syllable-sized units at the dips in loudness, and noises into whole noises at the silences. Speech banks keep each recorded phrase whole. Then it writes one `.ogg` and one `.json` index per bank for each character in `assets/voice/presets.json`, with the pitch and formants shifted by Praat's "Change gender". It needs `pip install praat-parselmouth soundfile numpy` and ffmpeg. A run takes about a minute.
- `presets.json` sets each character's pitch, formant, range, speed and default mood. Pitch, formant and range are baked into the banks, so after changing them, run the tool again. Speed and mood are read live.
- `scripts/babble.gd` (`Babble`) speaks a line by playing runs of one to two neighbouring units (three to five sounded smoother but gave away the English; with gibberish takes, longer runs should be safe) straight from one recorded phrase, so syllables keep their natural joins. The run edges fade, and each run fades out under the start of the next, because cutting at the units' own edges sounded stunted. It uses about one unit per four or five letters, pauses at commas and full stops, ends a question on a rising unit, and ends other lines on the natural tail of a recorded phrase. `react(character, "laughs")` plays one noise.
- A phrase bank (from the recorder) is played differently: whole phrases, about 0.075 seconds of speech per letter of text, at most four to a clause, and ending on a question phrase when the clause ends in "?". Words in `{braces}` play from the character's `keep` bank.
- `DialogueBox` babbles every line whose speaker has a preset (the name, lowercased: "Mole" uses `mole`). When the box advances, the line before is cut off.
- A mood that hasn't been recorded yet falls back to the character's default mood. Lines don't carry a mood yet, so each character speaks in its default one.

---

## Coverage

Each mood block was checked against the CMU pronouncing dictionary for every English consonant and vowel, and by hand for the British vowels that dictionary doesn't separate.

- **Consonants (24):** p b t d k g f v th (thin) th (this) s z sh zh (treasure) h ch j m n ng l r w y. Every block has all 24. The rare one is "zh", which is why treasure, measure, usually, leisure and pleasure keep turning up.
- **Vowels and diphthongs:** the vowels in kit, dress, trap, lot, strut, foot, fleece, goose, palm or bath, thought, nurse, comma, face, price, choice, goat, mouth, near, square, cure or poor. Every block has all of them.
- **Consonant clusters:** every block has some of the starting clusters (spl, spr, str, skr, skw, thr, shr, sm, sn, sl, sw, tw, kw, pl, bl, kl, gl, fl, pr, br, tr, dr, kr, gr, fr, and the "y" glide in music, few, huge, cute) and the ending clusters (-nts, -ndz, -ldz, -sks, -sts, -ŋz, -ŋkt, -tʃt, -dʒd, -mz, -vd, -ft, -kst). Across the eight blocks, each cluster in that list appears at least once.
- **Syllable shapes:** single vowels (oh, I), open syllables (go, see), closed syllables (dog, cup) and heavy ones (squelchy, thatched, footprints) all appear in every block.

If you ad-lib or swap lines, keep a treasure, measure, usually or pleasure word somewhere in the block, and the "oy" sound (noise, choice, boy, avoid), since those are the easiest to lose.
