"""Who sounds like what. An accent to each species, each voice invented by the model and belonging to nobody.

A voice is: accent, how to describe it, its natural pitch range in Hz, and (for a foreign accent) a speech in its own
language, which is what makes the accent stick when the voice is then cloned into English.
"""
VOICES = {}
LEAD = "Now then! Listen to me, for this matters a great deal!"
TAIL = "And that, my friend, is all there is to say about it!"


def voice(name, accent, sex, low, high, desc, native="", size=1.0, fx=""):
    """size: 1.1 sounds a tenth smaller (pitch and throat together), 0.9 a tenth bigger. fx: well, bin or outside."""
    VOICES[name] = dict(accent=accent, sex=sex, low=low, high=high, desc=desc, native=native, size=size, fx=fx)


FRENCH = "Alors, asseyez-vous, tous, je vais vous raconter comment c'est arrivé. Il l'a mangé ! Tout entier ! Et puis, le pauvre chéri, il a demandé pardon à l'assiette."
ITALIAN = "Oh! Oh no. Mamma mia, sta succedendo di nuovo! Mi guardano tutti, tutti quanti! Va bene. Va tutto benissimo, ve lo giuro!"
GERMAN = "Vierzig Jahre stehe ich nun auf diesem kleinen Podest! Vierzig! Und in all dieser Zeit, Posaune, haben Sie ein einziges Mal richtig gespielt. Aus Versehen!"
GERMAN_2 = "Halt! Stehen bleiben! Hier darf niemand durch, verstanden? Niemand! Ich habe eine Pfeife, und ich habe keine Angst, sie zu benutzen!"
POLISH = "Nie. Nie, i na wszystko, co powiesz dalej, też nie. Oni tam mają trąbkę. Trąbkę! A ja planowałem sobie drzemkę."
SPANISH = "Ah. Una moneda. Qué maravilla. Otra moneda. ¿Y en qué me la voy a gastar? ¡Soy un agujero! Nadie me tira nunca una carta."
SWEDISH = "Jag tittade upp, en enda gång. Där var en gren. Och ovanför den, en gren till! Den bara fortsatte! Jag var tvungen att sätta mig ner en liten stund."
ROMANIAN = "Stai pe loc. Ai fugit. Nimeni nu fuge de mine. V-am numărat, pe fiecare dintre voi. Înapoi la rând! Acum!"
GREEK = "Φίλοι μου! Ησυχία, παρακαλώ! Σαράντα χρόνια το λέω, και κανείς δεν με ακούει! Κανείς! Λοιπόν, ας το γράψουμε άλλη μια φορά."
RUSSIAN = "Это неправильно! Всё неправильно! Кто варил капусту возле моей норы? Уходите. Нет, подождите. Ладно. Идите осторожно."
DUTCH = "Zo. Eén pantoffel, links. De eigenaar hinkelt al sinds de herfst. Nee, meneer, dat is een pruik! Leg die maar terug, alstublieft."
PORTUGUESE = "Sete vezes! Sete! Há dezanove anos que ninguém faz melhor. Eu digo isto baixinho, à noite, para mim mesmo. Sete. Que maravilha."
TURKISH = "Kanatlarım var, biliyor musun? Ama hiç kullanmadım! Bir gün uçacağım! Herkes görecek! Tamam, belki yarın. Yarın kesin."
HUNGARIAN = "Jöjjön csak be, jöjjön! Már vártam magát. Nézzen a gömbbe! Látom, látom! Ó, drágám. Ez csak egy lámpa."
DANISH = "Mit komma! Mit komma er væk! Hvem har taget det? Jeg har siddet i den samme sætning siden marts. Nå. Så skriver vi det ned igen."
NORWEGIAN = "Førti trinn opp, og førti trinn ned! Jeg teller dem hver eneste dag. Det nederste har fått ideer. Jeg stoler ikke på det!"

voice("firefly", "French", "female", 150, 260, "A French actress in her fifties, warm chesty voice, bone dry, quick, funny and fierce", FRENCH)
voice("mistle", "Italian", "female", 190, 330, "A fretful older Italian lady, comic stage actress, fluttery, voice leaping up and down in alarm", ITALIAN, 1.06)
# birds are Germanic and Nordic
voice("fennick", "Austrian German", "male", 85, 190, "A grand old Viennese conductor in his sixties, theatrical, precise, tragic and disgusted", GERMAN)
voice("marshal", "German", "male", 90, 210, "A booming German sergeant major in his fifties, hearty, thrilled, always shouting orders", GERMAN_2)
voice("steward", "German", "female", 150, 270, "A highly strung German museum guard in her fifties, stern, strained, always about to crack", GERMAN_2)
voice("goose", "German", "female", 150, 270, "A breezy, luxurious German woman in her fifties, a mother on holiday from her children", GERMAN_2)
voice("teeterlow", "Swedish", "male", 90, 210, "A tall, thin, terribly nervous elderly Swedish gentleman, quavering, apologetic, trembling with dread", SWEDISH)
# squirrels are Greek
voice("nutley", "Greek", "male", 90, 200, "A pompous, booming Greek politician in his sixties, a great orator, sentimental and easily deflated", GREEK)
voice("pellicott", "Greek", "female", 150, 270, "A sharp, fast, triumphant Greek accountant in her fifties, relishing every number", GREEK)
voice("twitch", "Greek", "female", 150, 260, "A dry, precise, elderly Greek lady clerk, simmering with decades of resentment", GREEK)
voice("squirrel", "Greek", "female", 170, 300, "A gossipy Greek postwoman in her fifties, rattling along at top speed, scandalised and thrilled", GREEK, 1.05)
# frogs are minor royalty, and sound it. Bulratha is the reader the user picked.
voice("bulratha", "upper-class English", "female", 130, 260, "voice-zero/caro_davy.wav")
voice("frog", "upper-class English", "male", 85, 190, "A plummy, bored old English duke, haughty, droll, theatrical")
voice("frog2", "upper-class English", "male", 100, 210, "A twittering, posh English lord in his fifties, excitable, easily scandalised")
voice("tadpole", "upper-class English", "female", 160, 290, "A plummy English comic actress in her forties, cheeky and very pleased with herself", "", 1.28)
voice("toad", "Polish", "male", 60, 140, "A very deep, gravelly, furious old Polish farmer, slow, sour, magnificent in his bad temper", POLISH, 0.95)
voice("toad2", "Polish", "male", 75, 170, "A dreamy, delighted old Polish man, absent-minded, deep and croaky", POLISH)
voice("general", "Romanian", "male", 55, 130, "A monstrous, scarred old Romanian warlord, extremely deep, slow, merciless, gravel and iron", ROMANIAN, 0.86)
voice("mole", "Russian", "male", 70, 160, "A gruff, grumpy old Russian man, deep, muttering, secretly kind", RUSSIAN)
voice("badger", "Irish", "male", 80, 180, "A solemn, passionate old Irish man, a tragic storyteller about small things")
voice("badger2", "Irish", "female", 140, 250, "A no-nonsense Irish grandmother, dry, dark, quick, disapproving")
voice("newt", "Dutch", "male", 85, 190, "A deadpan Dutch clerk in his fifties, bored, exact, bone dry", DUTCH)
voice("villager", "Dutch", "female", 150, 270, "A cheerful, astonished Dutch woman in her fifties, big and hearty", DUTCH)
voice("beetle", "Turkish", "male", 90, 210, "An excitable Turkish showman in his fifties, proud, romantic, wildly optimistic", TURKISH)
voice("donkey", "Portuguese", "male", 80, 180, "A slow, melancholy old Portuguese fisherman, deep, poetic, wistful", PORTUGUESE)
voice("goat", "Norwegian", "male", 85, 200, "A stubborn, suspicious old Norwegian man, grave, sing-song", NORWEGIAN)
voice("moth", "Hungarian", "female", 140, 260, "A mystical old Hungarian fortune teller, theatrical, throaty, prone to losing the thread", HUNGARIAN)
voice("hedgehog", "Welsh", "female", 150, 260, "A slow, kindly old Welsh shopkeeper, patient, sing-song")
voice("snail", "Cockney", "male", 85, 190, "A self-important London delivery driver in his fifties, gruff, harassed, heroic")
voice("snail2", "Yorkshire", "male", 70, 160, "An extremely slow, deep, deadpan old Yorkshire man, every word an effort")
voice("stoop", "Yorkshire", "male", 80, 180, "A dignified old Yorkshire alderman, creaky, proud, fond of a sandwich")
voice("well", "Spanish", "male", 70, 160, "A cavernous, sulking, theatrical old Spanish actor, wounded, weary, fed up for a thousand years", SPANISH, 0.95, "well")
voice("dustin", "Birmingham", "male", 85, 190, "A cosy, houseproud Birmingham man in his fifties, gentle, solemn, slightly mysterious")
voice("bin", "Birmingham", "male", 85, 190, "=dustin", "", 1.0, "bin")
voice("gosling", "German", "female", 160, 290, "=goose", "", 1.4)
voice("owl", "Danish", "female", 140, 260, "A grand, exacting old Danish librarian, passionate about punctuation, theatrical", DANISH)
voice("ox", "Australian", "male", 70, 170, "An enormous, jolly, gentle old Australian man, booming and content", "", 0.93)
voice("otter", "West Country English", "male", 75, 180, "A jolly old Cornish sea captain, salty, booming, dreamy")
# travellers and traders come from all over
voice("tourist", "American Southern", "male", 85, 200, "A gushing Texan tourist in his sixties, loud, charming, bewildered")
voice("tourist2", "Australian", "female", 150, 270, "A blunt, cheerful Australian tourist in her fifties, loud and unembarrassed")
voice("tourist3", "French", "male", 90, 200, "A sulky, romantic French tourist in his fifties, dramatic, offended", FRENCH)
voice("berries", "Irish", "female", 150, 270, "A hearty Irish market woman in her fifties, loud, warm, unstoppable")
voice("cloth", "Turkish", "male", 85, 200, "A silky, expansive Turkish cloth merchant in his sixties, dramatic, forever with a secret", TURKISH)
voice("carver", "Norwegian", "male", 85, 200, "A hearty, tormented Norwegian craftsman in his fifties, artistic, honest", NORWEGIAN)
voice("pots", "Hungarian", "female", 140, 260, "A nervous, soulful Hungarian potter in her fifties, intense, haunted", HUNGARIAN)
voice("rope", "Scottish", "male", 85, 200, "A loud, blunt Scottish rope maker in his fifties, proud and practical")
voice("chef", "Italian", "male", 100, 220, "A wildly excited Italian chef in his fifties, inventor, voice exploding with passion", ITALIAN)
voice("stallholder", "Scottish", "female", 150, 270, "A loud, greedy, warm Scottish stallholder in her fifties, bossy, dramatic")
voice("outside", "Cockney", "male", 85, 190, "=snail", "", 1.0, "outside")

SPEAKERS = {
    "Firefly": "firefly", "Mistle": "mistle", "Fennick": "fennick", "Marshal": "marshal", "Steward": "steward",
    "Goose": "goose", "Dorrit": "goose", "Goslings": "gosling", "Teeterlow": "teeterlow", "Nutley": "nutley",
    "Pellicott": "pellicott", "Twitch": "twitch", "Squirrel": "squirrel", "Bulratha": "bulratha", "Drummer": "frog",
    "Tuppence": "frog2", "Tadpole": "tadpole", "Toad": "toad", "The general": "general", "Mole": "mole",
    "Badger": "badger", "Market badger": "badger2", "Tamsin": "badger2", "Newt": "newt", "Villager": "villager",
    "Otter": "otter", "Owl": "owl", "Ox": "ox", "Goat": "goat", "Beetle": "beetle", "Fenwick": "beetle", "Donkey": "donkey", "Barnaby": "donkey", "Wendle": "goat",
    "Gideon": "goat", "Moth": "moth", "Vesper": "moth", "Ottoline": "bulratha", "Hedgehog": "hedgehog", "Hobb": "snail2",
    "Snail": "snail2", "Express Snail": "snail", "Alderman Stoop": "stoop", "The well": "well", "Dustin": "dustin",
    "Voice from the bin": "bin", "Voice outside": "outside", "Pim": "frog2", "Stallholder": "stallholder",
    "Frog": "frog", "Seller": "berries", "Visitor": "tourist"}
# speaker, start of the conversation's name: a different voice there
ROOMS = [("Frog", "boiler", "frog2"), ("Frog", "tent", "frog2"), ("Frog", "mg_choir", "frog2"), ("Toad", "save_toad", "toad2"),
         ("Frog", "door", "frog2"), ("Squirrel", "count", "pellicott"), ("Seller", "lm_cloth", "cloth"), ("Seller", "lm_carver", "carver"), ("Seller", "lm_pots", "pots"),
         ("Seller", "lm_rope", "rope"), ("Seller", "lm_fruit", "chef"), ("Visitor", "baths", "tourist3"),
         ("Visitor", "wk_visitor_2", "tourist2"), ("Visitor", "wk_visitor_5", "tourist2"), ("Visitor", "wk_visitor_8", "tourist2"),
         ("Visitor", "wk_visitor_3", "tourist3"), ("Visitor", "wk_visitor_4", "tourist3"), ("Visitor", "wk_visitor_6", "tourist3"),
         ("Visitor", "wk_visitor_9", "tourist3")]


def voice_of(speaker: str, conv: str) -> str:
    for who, start, name in ROOMS:
        if who == speaker and conv.startswith(start):
            return name
    return SPEAKERS[speaker]
