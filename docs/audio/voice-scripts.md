# Voice recording scripts (Sims-style babble)

Mike records these in his own voice. Later, a tool chops the takes into syllables and plays them back pitched and shifted per character, so nobody ever hears the words. The words only exist to make the lines easy to read and easy to act. Get the feeling right and let the sentences do the phonetics.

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

## The babble tool

Built on 9 December 2026 from the first takes (neutral, happy, grumpy and all the noises).

- `tools/voice/build_banks.py <raw folder> assets/voice` reads every take in the raw folder and picks its bank from a word in the file name: a mood (neutral, happy, grumpy or angry, sad, scared, sly, sleepy, surprised) or a noise (laugh, gasp, sigh, hmm, effort, pain, little, body). Two takes of the same bank are joined. It cuts speech into syllable-sized units at the dips in loudness, and noises into whole noises at the silences. Speech banks keep each recorded phrase whole. Then it writes one `.ogg` and one `.json` index per bank for each character in `assets/voice/presets.json`, with the pitch and formants shifted by Praat's "Change gender". It needs `pip install praat-parselmouth soundfile numpy` and ffmpeg. A run takes about a minute.
- `presets.json` sets each character's pitch, formant, range, speed and default mood. Pitch, formant and range are baked into the banks, so after changing them, run the tool again. Speed and mood are read live.
- `scripts/babble.gd` (`Babble`) speaks a line by playing runs of three to five neighbouring units straight from one recorded phrase, so most of what you hear is continuous speech. The run edges fade, and each run fades out under the start of the next, because cutting at the units' own edges sounded stunted. It uses about one unit per four or five letters, pauses at commas and full stops, ends a question on a rising unit, and ends other lines on the natural tail of a recorded phrase. `react(character, "laughs")` plays one noise.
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
