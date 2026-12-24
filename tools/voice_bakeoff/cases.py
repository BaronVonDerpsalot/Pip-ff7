"""The test script: one voice per character (accent), and each line as acted beats. Beat = (stage direction, words, Higgs tags)."""
import json,re
V={}
def v(id,name,accent,sex,desc,adj,demo): V[id]=dict(name=name,accent=accent,sex=sex,desc=desc,adj=adj,demo=demo)
v('firefly','Firefly','French','female',"A woman in her forties from Paris, speaking English with a strong French accent. Husky, warm, dry and mischievous, a natural storyteller","husky, dry, warm French woman in her forties",
 [("grand storytelling, enjoying herself","Now then. Sit down, all of you, and I will tell you how it happened."),("outraged","He ate it! The whole thing!"),("melting into fondness","And then, bless him, he said sorry to the plate.")])
v('mistle','Mistle','Italian','female',"A young woman from Naples, speaking English with a strong Italian accent. Light, fluttery, fretful, comic, her voice leaping up and down","light, fluttery, fretful Italian young woman",
 [("startled, panicking","Oh! Oh no. Oh, it is happening again!"),("plunging into despair","Everybody is looking at me."),("bright and false","It's fine! It is perfectly, perfectly fine!")])
v('fennick','Fennick Glissade','Austrian German','male',"A grand old orchestra conductor from Vienna in his sixties, speaking English with a strong Austrian German accent. Theatrical, precise, tragic, booming and disgusted","grand, tragic old Viennese conductor with a strong German accent",
 [("with tragic grandeur","Forty years I have stood upon this little box!"),("exploding","Forty!"),("icy, then sighing hugely","And in all that time, trombone, you have been right once. By accident.")])
v('bulratha','Bulratha','Russian','female',"An imperious old grand duchess from Saint Petersburg in her sixties, speaking English with a strong Russian accent. Deep, rich, haughty and thunderous, with a soft heart","deep, haughty old Russian grand duchess",
 [("imperious","You may approach. No. Closer. No. That is too close."),("thundering","Who has moved my chair?"),("melting","Ah. It was the little one. Then the chair is better there.")])
v('toad','Toad','Polish','male',"A very deep, gravelly, grumpy old farmer from Poland, speaking English with a strong Polish accent. Slow, sour, magnificent in his bad temper","very deep, gravelly, grumpy old Polish farmer",
 [("flat and final","No. No to that, and no to whatever you say next."),("with mounting outrage","They have got a trumpet down there. A trumpet!"),("bleak","I had a nap planned.")])
v('well','The well','Spanish','male',"A cavernous, sulking, theatrical man from Seville, speaking English with a strong Spanish accent. Deep, wounded, weary, fed up for a thousand years","deep, wounded, theatrical Spanish man",
 [("sulking","Oh. A coin. How lovely. Another coin."),("erupting","What am I going to spend it on? I am a hole!"),("sniffing, wounded","Nobody ever drops a letter.")])
v('teeterlow','Teeterlow','Swedish','male',"A tall, thin, anxious elderly man from Sweden, speaking English with a sing-song Swedish accent. Apologetic, quavering, lugubrious, trembling with dread","anxious, quavering, apologetic elderly Swedish man",
 [("trembling","I looked up, once. There was a branch."),("with horror building","And above it, another branch! It just kept going!"),("collapsing, tiny","I had to have a little sit down.")])
v('general','The general','Romanian','male',"A monstrous, scarred old warlord from Transylvania, speaking English with a Romanian accent. Extremely deep, slow, merciless, gravel and iron","monstrously deep, slow, merciless Romanian warlord",
 [("merciless","Stand still. You ran. Nobody runs."),("quiet and terrible","I counted you. Every one of you."),("roaring","Back to the line!")])
C=[]
def c(id,ch,kind,title,mood,style,beats): C.append(dict(id=id,ch=ch,kind=kind,title=title,mood=mood,style=style,beats=beats))
E=lambda *t:''.join(f'<|{x}|>' for x in t)
A='emotion:';P='prosody:';S='style:';X='sfx:'
# --- lines from the game, word for word
c('g01','firefly','game',"Finding Pip in the marsh","dry, delighted","wry, amused, delighted, with a deadpan finish",
 [("wry and amused","You're very easy to follow.",E(A+'amusement',P+'expressive_high')),("with delight rising","There are little wet footprints all the way here.",E(A+'elation')),("dropping to deadpan","Some of them go round in circles.",E(P+'pitch_low',P+'speed_slow'))])
c('g02','firefly','game',"One flicker left","sad, quiet","very quiet, exhausted, hiding how hurt she is behind a small joke",
 [("very quiet, exhausted, hiding it","It was a long way, and I'd used most of it on you.",E(A+'sadness',P+'speed_slow')),("barely above a whisper","I've got one flicker left.",E(S+'whispering',A+'sadness')),("with a tiny tired smile","Two, if I don't talk.",E(A+'affection',P+'expressive_low'))])
c('g03','mistle','game',"I go like that","panic, comic","flustered, mortified, racing, comic panic that climbs",
 [("mortified, flustered","Sorry. That keeps happening.",E(A+'shame')),("racing, panic climbing","Some of the visitors coming in for the festival have eyes like his had. Swirly.",E(A+'fear',P+'speed_fast')),("squeaking with alarm","When one of them walks past, I go like that!",E(A+'surprise',P+'pitch_high',P+'expressive_high'))])
c('g04','fennick','game',"The unplayed symphony","grand, tragic","tragic, magnificent, swelling with pride, then hushed with awe",
 [("tragic and magnificent","Nobody has.",E(A+'bitterness',P+'pitch_low')),("swelling with pride","Eleven hours, on the Third Unspooling of King Mothrag.",E(A+'pride',P+'expressive_high')),("with hushed awe","The night the moth flew and every light it passed went out.",E(A+'awe',P+'speed_slow')),("shuddering","You can hear the lights going out in the cellos.",E(A+'awe',P+'pitch_low'))])
c('g05','fennick','game',"Hour two","overcome, near tears","overwhelmed, voice cracking with joy, then beautifully miserable",
 [("whispering in disbelief","Hour two.",E(S+'whispering',A+'awe')),("overwhelmed, voice cracking","We reached hour two!",E(A+'elation',P+'expressive_high')),("beautifully miserable","It lasted four bars, and I shall never be happy again.",E(A+'sadness',P+'speed_slow'))])
c('g06','bulratha','game',"A constitutional crisis","outraged, then soft","imperious outrage melting into a worried mother",
 [("imperious, outraged","They are not lost. They are missing, which is a constitutional crisis!",E(A+'anger',P+'expressive_high')),("melting, a worried mother","They went off to hide before the festival, and nobody has told them it's over.",E(A+'longing',P+'speed_slow'))])
c('g07','toad','game',"No.","grumpy","a door slamming, smug, then mounting outrage, then flat",
 [("smug and sour","I'm saying it early to save time.",E(A+'disgust',P+'pitch_low')),("with mounting outrage","The noise from that festival goes on all day.",E(A+'anger',P+'expressive_high')),("flat and final, a door slamming","No.",E(A+'determination',P+'pitch_low'))])
c('g08','well','game',"The golden spoon","wounded, theatrical","bitter, theatrical, mocking, then wounded and sulking",
 [("bitter and theatrical","Thirty years I've been asking that.",E(A+'bitterness',P+'expressive_high')),("mocking, sing-song","Everybody's is the golden one.",E(A+'disgust',P+'pitch_high')),("wounded, sulking","I've only got the one golden one.",E(A+'sadness',P+'pitch_low'))])
c('g09','teeterlow','game',"The Nutkeep Tree","dread, comic","miserable dread climbing to a shrill, cracking refusal",
 [("miserable","Some of it's in the reeds.",E(A+'sadness')),("worse","Some of it's on a roof.",E(A+'fear')),("with mounting terror, voice cracking","One bit is up the Nutkeep Tree, and I am not, under any circumstances, going up the Nutkeep Tree!",E(A+'fear',P+'pitch_high',P+'expressive_high'))])
c('g10','general','game',"The order","menace","slow, monstrous and merciless, each word a hammer",
 [("slow and monstrous","And the little one.",E(A+'determination',P+'pitch_low',P+'speed_slow')),("colder, each word a hammer","Bring. Him. Back.",E(A+'anger',P+'pitch_low',P+'speed_very_slow'))])
c('g11','bulratha','game',"Default delivery (no special direction)","default, a touch dramatic","an ordinary line, a touch dramatic",
 [("clear and a touch dramatic","Louder means closer. Quieter means you've gone the wrong way, or one of them has stopped humming, and we shan't think about that.",E(P+'expressive_high'))])
c('g12','firefly','game',"Default delivery (no special direction)","default, a touch dramatic","an ordinary line, a touch dramatic",
 [("clear and a touch dramatic","It's black as a boot under there. There's only one of me, and a lot of road. The lamps follow the music. When the village keeps time, they'll come on.",E(P+'expressive_high'))])
# --- emotional stress tests, written for this test
c('s01','firefly','stress',"Quiet grief","sad, quiet","very soft and still, holding back tears, almost no voice left",
 [("very soft, holding back tears","I kept his cup on the shelf.",E(A+'sadness',P+'speed_slow',P+'expressive_low')),("voice breaking, barely there","I don't know why. He isn't coming back for it.",E(A+'sadness',S+'whispering')),("almost silent","It's just... it's where it goes.",E(A+'helplessness',P+'speed_slow'))])
c('s02','bulratha','stress',"Rage, cold to volcanic","fury","icy quiet fury that builds to full volcanic shouting",
 [("icy, dangerously quiet","You gave my children to him.",E(A+'anger',P+'pitch_low',P+'speed_slow')),("shaking with fury, louder","You stood there, and you held the door!",E(A+'anger',P+'expressive_high')),("screaming with rage","Get out! Get out of my house!",E(A+'anger',S+'shouting'))])
c('s03','well','stress',"Helpless laughter","giggling, wheezing","laughing helplessly, wheezing, hardly able to get the words out",
 [("already giggling","He fell in!",E(A+'amusement',X+'laughter')+'Haha! '),("laughing helplessly, gasping for air","He fell in, and he said, is this the queue?",E(A+'amusement',X+'laughter')+'Hahaha! '),("wheezing, wiping his eyes","Oh. Oh, I can't breathe. I haven't even got lungs!",E(A+'elation',X+'laughter')+'Hehehe! ')])
c('s04','mistle','stress',"Whispered terror","terrified, hiding","terrified whisper, breath shaking, then a strangled gasp",
 [("whispering, breath shaking with terror","Don't move. It's right behind the door.",E(S+'whispering',A+'fear')),("barely breathing","It knows my name. It keeps saying my name.",E(S+'whispering',A+'fear',P+'speed_slow')),("with a strangled gasp","Oh no. It's stopped.",E(A+'fear',P+'pitch_high'))])
c('s05','teeterlow','stress',"Sobbing with joy","weeping, happy","weeping with happiness, sobbing between the words",
 [("sobbing with happiness","You came back.",E(A+'relief',X+'crying')+'Huh, huh... '),("weeping, overjoyed","I stood here every single day, and you came back!",E(A+'elation',P+'expressive_high')),("laughing through tears","Look at me. Oh, look at the state of me.",E(A+'affection',X+'sniff')+'Sniff. ')])
c('s06','fennick','stress',"Four moods in ten seconds","whiplash","switching suddenly from charming to furious to heartbroken to brightly polite",
 [("charming, honeyed","My dear friend, how wonderful to see you.",E(A+'affection')),("suddenly furious","You sold my violin?",E(A+'anger',S+'shouting')),("heartbroken","That was my father's.",E(A+'sadness',P+'speed_slow')),("brightly, horribly polite","Well! Do sit down. There's cake.",E(A+'enthusiasm',P+'pitch_high'))])
c('s07','toad','stress',"Tender, against his will","gruff, gentle, quiet","gruff and embarrassed, quiet and unexpectedly gentle",
 [("gruff, embarrassed, quiet","I'm not good at this.",E(A+'shame',P+'pitch_low')),("low and gentle, almost a murmur","You were very small, and it was raining, so I stood over you. That's all.",E(A+'affection',P+'speed_slow',P+'expressive_low')),("mumbling","Don't make a thing of it.",E(A+'contentment',P+'pitch_low'))])
words=lambda b:' '.join(x[1] for x in b)
He=lambda ch:'She' if V[ch]['sex']=='female' else 'He'
def fish(b): return ' '.join(f'[{d}] {t}' for d,t,*_ in b)
def higgs(b): return ' '.join(x[2]+x[1] for x in b)
def box(ch,b):
  d=V[ch];s=f"A {d['adj']} speaks English with a strong {d['accent']} accent, in a clean studio recording, acting for the stage. "
  return s+' '.join(f'{He(ch)} speaks, {x[0]}, "{x[1]}"' for x in b)
esc=lambda s:s.replace('&','&amp;').replace('"','&quot;')
def scen(ch,b,style): 
  d=V[ch];return f'<speak voice="{esc(d["desc"])}. Theatrical stage actor. {esc(style.capitalize())}." gender="{d["sex"]}" scene="Silent recording studio">'+''.join(f'<action>{x[0].capitalize()}.</action>{x[1].replace("&","&amp;")}' for x in b)+'</speak>'
def dump():
  for i,x in V.items(): x.update(text=words(x['demo']),fish=f"[{x['desc']}] "+fish(x['demo']),box=box(i,x['demo']),scen=scen(i,x['demo'],'lively and expressive'),style='lively, theatrical, big swings of emotion')
  for x in C:
    b=x['beats'];x.update(text=words(b),fish=fish(b),higgs=higgs(b),box=box(x['ch'],b),scen=scen(x['ch'],b,x['style']))
  json.dump(dict(voices=V,lines=C),open('cases.json','w'),ensure_ascii=False,indent=1)
dump();print(len(V),len(C),sum(len(x['text'].split()) for x in C),'words')
