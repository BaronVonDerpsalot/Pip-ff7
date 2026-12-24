import json
# design: a voice invented from a description, no reference. Each is tried on several seeds; the best two become the character's reference.
# perform: (lead-in, line, tail). The lead-in and tail are only there to give the line its run-up, and are cut off.
Z="voice-zero/";C={}
def ch(id,f0,desc,demo,perf,pack=None): C[id]=dict(f0=f0,desc=desc,demo=demo,perf=perf,pack=pack)
ch('firefly',(150,250),["a gutsy middle-aged Yorkshire woman, music hall comedian, big warm chest voice, bone dry","a fierce older Irish woman, natural storyteller, rich, gravelly and mischievous","a plummy, wry English character actress in her fifties, sharp as a tack, playing to the back row"],
 "[grand storytelling] Now then! Sit down, the lot of you, and I'll tell you how it happened. [outraged] He ate it! The whole thing! [collapsing into fondness] And then, bless him, he said sorry to the plate.",
 [("[theatrical, wry] Lose you? Lose YOU?","[theatrical, enormously amused] You're very easy to follow. [rising delight] There are little wet footprints ALL the way here! [dropping to deadpan] Some of them go round in circles.","[laughing] Round and round, like a duck in a sink."),
  ("[urgent] Stop. Stop there, Pip.","[grave, full of dread, a warning from the stage] Pip. It's here. [building, horrified] The swirl-eyed ones are standing by the Organ's pond, and the music's slipping through their fingers!","[commanding] We go now, and we go together."),
  ("[quietly] I'll tell you how far it was.","[subtle, tired, hiding it with a joke] It was a long way, and I'd used most of it on you. [honest] I've got one flicker left. [wry, perking up] Two, if I don't talk.","[fond] So hush.")])
ch('fennick',(85,150),["an ancient, grand Shakespearean stage actor, rolling Rs, tragic and booming","a withering, world-weary English orchestra conductor in his sixties, theatrical, precise, disgusted"],
 "[tragic grandeur] Forty years I have stood upon this rostrum! [explosive] FORTY! [icy] And in all that time, trombone, you have been right once. [sighing hugely] By accident.",
 [("[wounded] You've not heard of it? You have not HEARD of it?","[tragic, magnificent] Nobody has. [swelling with pride] Eleven HOURS, on the Third Unspooling of King Mothrag! [hushed awe] The night the moth flew, and every light it passed went out. [shuddering] You can hear the lights going out in the cellos.","[snapping] Not that anyone has ever let me finish it!")],Z+'peter_yearsley.wav')
ch('mistle',(190,300),["a fretful, fluttery elderly English lady, high comic panic, like a farce","a frantic Welsh woman, comic actress, voice leaping up and down in alarm"],
 "[comic panic] Oh! Oh no. Oh, it's happening again! [shrill] Don't look! [plunging into despair] Everybody's looking. [bright, false] It's fine! It's perfectly fine!",
 [("[startled squeak] Oh! Was that me?","[mortified, flustered] Sorry! That KEEPS happening. [racing, panic climbing] Some of the visitors coming in for the festival have eyes like his had. [horrified] SWIRLY! [flapping] When one of them walks past, I go like THAT!","[wailing] And then I go OUT!")])
ch('teeterlow',(95,170),["a quavering, elderly Yorkshire gentleman, terribly nervous, comic, trembling with dread","a lugubrious, tall, apologetic English character actor, voice cracking with worry"],
 "[trembling] I looked up once. [building horror] There was a branch. And above it, another branch! [voice cracking] It just kept GOING! [collapsing, tiny] I had to have a sit down.",
 [("[wringing his hands] The bunting, yes. It blew away.","[miserable] Some of it's in the reeds. [worse] Some of it's on a ROOF. [mounting terror] One bit is up the Nutkeep Tree, and I am NOT, [shrill] under ANY circumstances, [cracking] going up the Nutkeep Tree!","[panting] I went on tiptoe once. Never again.")])
ch('pellicott',(170,260),["a ferocious Scottish headmistress, crisp, rolling Rs, relishing every number","a brisk, miserly old Edinburgh shopkeeper woman, sharp, triumphant, theatrical"],
 "[ferocious] Eleven! There were ELEVEN spoons on that shelf! [counting, dangerous] One. Two. Three. [silky] Shall I go on? [triumphant] I shall go on!",
 [("[scoffing] Opinion? I'll give you arithmetic!","[ferociously crisp] Look at the ACCOUNTS! Before the treaty, the marsh spent ELEVEN HUNDRED sponges a year on the war. [savouring it, triumphant] The dry lands spent NOTHING on sponges at ALL!","[slamming the book] And that, small person, is a victory.")])
ch('twitch',(170,240),["a prim, elderly English lady clerk, dry, precise, simmering with decades of resentment"],
 "[prim] Item one. Apologies for absence. [icy] There were none. [simmering] There are never any. [suddenly passionate] Nobody is ever SORRY! [prim again] Item two.",
 [("[prim] You want to know who won. Everybody wants to know who won.","[simmering] I've said DRAW at every meeting for nine YEARS. [clipped, proud] It's minuted. [voice falling, betrayed] Nobody reads the minutes.","[brightly brittle] Any other business?")])
ch('bulratha',(140,260),[], "",
 [("[thunderous] Lost? LOST?","[imperious, outraged] They are NOT lost. They are MISSING, which is a constitutional CRISIS! [melting, a worried mother] They went off to hide before the festival, and nobody has told them it's over.","[recovering, haughty] Well? Don't stand there dripping!"),
  ("[grandly] Kneel. No, lower. That will do.","[regal, bestowing] A badge, and fifty pebbles from the royal nothing. Spend them wisely. The cloth stall takes them. [appalled] I have SEEN the sashes. [magnanimous] Buy one anyway.","[dismissing] You may go.")],Z+'caro_davy.wav')
ch('toad',(60,115),["a deep, gravelly, furious old Cumbrian farmer, slow, magnificent in his grumpiness","a very deep, croaky, sour old Englishman, disgusted by everything"],
 "[bellowing] NO! [grumbling] No to that, and no to whatever you say next. [outraged] They've got a TRUMPET down there! [bleak] I had a nap planned.",
 [("[growling] I know what you're going to ask.","[a door slamming] NO. [smug] I'm saying it early to save time. [mounting outrage] The noise from that festival goes on ALL! DAY! [final, flat] No.","[muttering] And you can take your hat off.")])
ch('nutley',(100,170),["a pompous, booming English mayor, plummy, self-important, easily deflated","a florid Victorian master of ceremonies, enormous voice, sentimental"],
 "[booming] Friends! Feet! Honoured puddles! [swelling] On this historic DAY, [losing his place] on this, erm. [whispering] Where's page two? [booming again] ON THIS HISTORIC DAY!",
 [("[clearing his throat, booming] Order! Order, please!","[declaiming to a vast crowd] Peach! The committee THANKS you! [confiding, sheepish] The committee can't agree on a reward, [booming again] so you are made an HONORARY MEMBER! [rapidly deflating] You don't get a vote. Nobody gets a vote. [desolate] We just get meetings.","[brave] There is sometimes a biscuit.")],Z+'stuart_bell.wav')
ch('well',(65,130),["an ancient, cavernous, sulking voice, deep, theatrical, fed up for a thousand years"],
 "[cavernous, sulking] Oh, a coin. How lovely. [bitter] Another coin. [erupting] What am I going to SPEND it on? I'm a HOLE!",
 [("[weary] Go on, then. Which one? Let me guess.","[bitter, theatrical] THIRTY YEARS I've been asking that! [mocking, sing-song] Everybody's is the GOLDEN one. [wounded, sulking] I've only GOT the one golden one.","[sniffing] And now it's got a bite out of it.")])
ch('general',(60,110),["a monstrous, scarred old warlord, extremely deep, slow, merciless, gravel and iron"],
 "[merciless] Stand. Still. [slow, crushing] You ran. Nobody. Runs. [roaring] BACK TO THE LINE!",
 [("[merciless] Report.","[slow, monstrous] Find. The little one. [colder] Bring him. Back. [roaring] BACK! TO! THE LINE!","[growling] Now.")])
ch('squirrel',(200,310),["a breathless, gossipy Cockney woman, rattling along at top speed, scandalised and thrilled"],
 "[gabbling] Can't stop, love, can't stop! [scandalised gasp] You'll never guess who's moved in with the badger! [shrieking with laughter] I said to her, I said, in THAT hedge?",
 [("[panting] Letter! Letter for a peach on legs!","[choked up, reading grandly] Little one. Someone said you'd got OUT, and I said, of COURSE he did! [bossy] Wipe your feet wherever you land. Eat something that ISN'T ice cream. [breaking, sobbing] And hum. We do. Always, O.","[wailing] Oh, look at me, I've gone!")])
json.dump(C,open('cast2.json','w'),ensure_ascii=False)
