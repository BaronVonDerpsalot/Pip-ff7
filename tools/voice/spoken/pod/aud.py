import json
v=lambda n:f"vctk/p{n}_023.wav"
J=[]
def add(id,ref,text,n=3,**k):
  for s in range(1,n+1): J.append(dict(id=f"{id}_{s}",ref=ref,text=text,seed=s*101,temperature=.9,top_p=.9,**k))
FF={"a":"[dry, warm, understated, quietly amused] You're very easy to follow. [deadpan] There are little wet footprints all the way here. [small laugh] Some of them go round in circles.",
"b":"[tired and soft, making light of it so he won't worry] It was a long way, and I'd used most of it on you. [shaky breath] I've got one flicker left. [wry] Two, if I don't talk.",
"c":"[hushed, urgent, frightened but steady] Pip. It's here. The swirl-eyed ones are standing by the Organ's pond, and the music's slipping through their fingers."}
for k,n in dict(manchester=236,cardiff=253,athlone=266,edinburgh=262,newcastle=282).items():
  for l,t in FF.items(): add(f"firefly-{k}-{l}",v(n),t)
C={
"fennick":(["voice-zero/peter_yearsley.wav","voice-zero/stuart_bell.wav",v(258)],"[grand, weary, precise, an old conductor] Nobody has. [relishing it] Eleven hours, on the Third Unspooling of King Mothrag. [hushed, lost in the memory] The night the moth flew, and every light it passed went out. You can hear the lights going out in the cellos."),
"mistle":([v(225),v(276),"voice-zero/caro_davy.wav"],"[anxious, breathless, apologising] Sorry. That keeps happening. [nervous, words tumbling out] Some of the visitors coming in for the festival have eyes like his had. [small voice] Swirly. [flustered] When one of them walks past, I go like that."),
"teeterlow":([v(270),v(287)],"[nervous, gentle, apologetic] Some of it's in the reeds. Some of it's on a roof. [building dread] One bit is up the Nutkeep Tree, and I am not, [firm, panicking] under any circumstances, going up the Nutkeep Tree."),
"pellicott":([v(234),v(264)],"[brisk, clipped, counting] Look at the accounts. Before the treaty, the marsh spent eleven hundred sponges a year on the war. [triumphant, very dry] The dry lands spent nothing on sponges at all."),
"twitch":([v(276),v(228)],"[quiet, exact, dry] I've said draw at every meeting for nine years. It's minuted. [lowered voice, a little hurt] Nobody reads the minutes."),
"bulratha":(["voice-zero/caro_davy.wav",v(257)],"[imperious, furious dignity, a duchess] They are not lost. They are missing, which is a constitutional crisis. [voice softening, worried mother] They went off to hide before the festival, and nobody has told them it's over."),
"toad":([v(227),v(256),v(286)],"[flat, grumpy, dry] No. [pause] I'm saying it early to save time. The noise from that festival goes on all day. [flatter] No."),
"nutley":(["voice-zero/stuart_bell.wav",v(226)],"[pompous, at a podium] Peach, the committee thanks you. [confiding, deflating] The committee can't agree on a reward, so you are made an Honorary Member. [apologetic] You don't get a vote. Nobody gets a vote. [sighs] We just get meetings."),
"well":([v(281),v(245)],"[bored, long-suffering, deep] Thirty years I've been asking that. [exasperated] Everybody's is the golden one. [quiet, sulky] I've only got the one golden one."),
"general":(["voice-zero/peter_yearsley.wav","alba-mackenna/merchant.wav",v(326)],"[low, slow, menacing, cold military command] Find the little one. [pause] Bring him back. [quieter, colder] Back. To. The line."),
"merchant":(["alba-mackenna/merchant.wav"],"[cheeky market trader, calling out] Berries! Lovely berries! [conspiratorial] Fell off a cart. [indignant] Not a metaphor, there was a cart."),
"squirrel":([v(282),v(269)],"[fast, breathless, gossiping while running] Can't stop, can't stop, up's quicker! [gasps, thrilled] There were three Mothrags, you know. [conspiratorial giggle] And I know which was the handsome one."),
}
for k,(refs,t) in C.items():
  for i,r in enumerate(refs): add(f"{k}-{i+1}",r,t)
ST={
"corpsing":"[trying to be solemn, already losing it] We are gathered here today, to say goodbye, to Gerald. [stifled laugh] Who was, [snorts, voice cracking] sorry. Sorry. [breathless laughing] Who was struck by his own canoe. [helpless wheezing laughter] On land!",
"grief":"[bright, brittle, holding it together] No, I'm fine, honestly. I just found his other glove. [voice starting to wobble] It was in my coat. [shaky breath] All this time, I thought he'd lost it, [breaking, crying] and I told him off about it. [sobbing] I told him off.",
"whisper-rage":"[whispering, shaking with fury, teeth clenched] Do not. Raise your voice. In this library. [inhales sharply] I have been here for thirty one years, [furious whisper, building] and in all that time, nobody, [spitting each word] nobody, has microwaved a fish.",
"terror":"[barely audible, terrified whisper] Don't move. [trembling breath] It's behind you. It's been behind you since the kitchen. [voice cracking, panicked] Why are you smiling? [horrified] Why are you both smiling?",
"drunk-love":"[drunk, slurring, overflowing with affection] You. You are my best friend. [hiccup] No, listen. Listen. [tearful, sincere] When my mum met you, she said, who's that. [sniffs] And I said, [voice breaking with pride] that's Barry.",
"sleepy":"[half asleep, mumbling, yawning] Mm. No, I'm awake. [long yawn] I'm listening. You were saying about the, [drifting off, mumbled] the boiler. [very faint, dreaming] Put it back in the duck.",
"flip":"[cheerful, sing-song] Happy birthday to me, happy birthday to me. [stops, hollow] Nobody's coming, are they. [long pause, small sniff] No. [forced brightness, voice wobbling] More cake for me, then! [bursts into tears]",
"shout":"[screaming over a storm, desperate] Hold the rope! Hold the bloody rope! [straining, exhausted] I've got you! I've got you! [relieved, laughing and crying at once] Oh, you idiot. You absolute idiot. I've got you.",
}
SR=dict(corpsing=v(236),grief=v(266),terror=v(225),sleepy=v(270),flip=v(253),shout=v(282))
SR.update({"whisper-rage":"voice-zero/caro_davy.wav","drunk-love":v(286)})
for k,t in ST.items(): add("stress-"+k,SR[k],t,5)
json.dump(J,open('aud.json','w'),ensure_ascii=False);print(len(J))
