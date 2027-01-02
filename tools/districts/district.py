"""Is a dressed district of Tidesend written into every list that needs to know about it? (docs/recipes/build-a-part.md, "The lists")

  python3 tools/districts/district.py quay            what is in order and what is missing
  python3 tools/districts/district.py quay --fix      the same, after filling in what needs nobody's taste
  python3 tools/districts/district.py --all           every dressed district, missing things only; fails if there are any (tests/test_districts.gd)

`quay` is the id in data/town_maps/joins.json. A district counts as dressed once lines/<id>.txt exists. What --fix can't do it says how to do:
somebody has to choose a voice, a song, or what a quest is called. Everything here is a list that fails silently: nothing crashes, a thing is only
not there. Found a new one? Add a check below, never a line to a recipe."""
import json, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOWNS, REVIEW = "scripts/towns/tidesend.gd", "scripts/review/review_list.gd"
PANES, PANES_TEST = "tools/plank_kit/panes.py", "tests/test_window_rooms.gd"
LINES_CHECK, FACES = "tools/lines_check/divide.gd", "tools/portraits/divide_folk.gd"
VOICES, PRESETS = "tools/voice/pack_voices.py", "assets/voice/presets.json"
CHAT, CHATS_LEAST = "lines/tide_chat", 20                            # Pip and Firefly as they walk, and how many a place wants of its own
MUSIC, QUESTS, DAYS = "assets/music/screen_music.json", "lines/quests.txt", "lines/days.txt"
SPOTS = {"market": "floating_market", "divide": "divide_town"}       # what the review list calls them
KITS = {"divide": "tidesend"}                                        # whose houses are in another folder
DEFAULT_SONGS = "uppbeat_road"                                       # Tidesend's own pool, until somebody picks better
CROWD = re.compile(r"^(behind |.*\bneighbour$|(second|third|another) )")     # nobody in particular: a voice, but no face
## Checks a district goes without, and why.
SPARED = {"divide": {
    "songs": "its two banks have songs of their own (divide_music.gd)",
    "faces": ("splasher", "smallest splasher", "nobody", "nobody else")}}     # said by whichever child or bribed frog he meets


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8", newline="") as f:
        return f.read()


def write(path, text):
    with open(os.path.join(ROOT, path), "w", encoding="utf-8", newline="") as f:
        f.write(text)


def there(path):
    return os.path.exists(os.path.join(ROOT, path))


def block(path, name):
    """Where `name`'s list or dictionary is in a script: (start, end) of what is between its brackets."""
    text = read(path)
    m = re.search(rf"^(?:const |\s*for \w+: String in )?{name}\b[^=\n]*=\s*[\[{{]", text, re.M)
    if not m:
        sys.exit(f"district.py: {name} is no longer in {path}. Put this right in tools/districts/district.py")
    depth, i = 1, m.end()
    quoted = False
    while depth:
        c = text[i]
        if c == '"':
            quoted = not quoted
        elif c == "#" and not quoted:
            i = text.index("\n", i)
        elif not quoted:
            depth += (c in "[{") - (c in "]}")
        i += 1
    return m.end(), i - 1


def holds(path, name, word):
    a, b = block(path, name)
    return f'"{word}"' in read(path)[a:b]


def add(path, name, bit):
    """Puts `bit` at the end of a list or dictionary."""
    a, b = block(path, name)
    text = read(path)
    body = text[a:b].rstrip()
    after = text[a + len(body):b]
    write(path, text[:a] + body + ("" if body.endswith(",") else ",") + (" " if "\n" not in after else "\n\t") + bit + ("," if "\n" in after else "") + after + text[b:])


def speakers(files):
    out = []
    for f in files:
        for line in read(f).splitlines():
            m = re.match(r"([A-Z][A-Za-z' ]*): ", line)
            if m and m[1].lower() not in out:
                out.append(m[1].lower())
    return out


class District:
    def __init__(self, who, fix):
        self.id, self.fix, self.said = who, fix, []
        self.spot = SPOTS.get(who, who)
        self.lines = sorted(f"lines/{f}" for f in os.listdir(os.path.join(ROOT, "lines")) if re.fullmatch(rf"{who}(_street|_doors|_passing)?\.txt", f))

    def say(self, what, good, how="", mend=None):
        """One check. `mend` fills it in, if that needs nobody's taste."""
        mended = False
        if not good and mend and self.fix:
            mend()
            good = mended = True
        self.said.append((what, good, mended, how + (" (--fix does it)" if mend and how else "")))

    def check(self):
        d, spot = self.id, self.spot
        if not self.lines:
            self.say("lines", False, f"write lines/{d}.txt: nobody here says anything, so it isn't a dressed district yet")
            return
        joins = json.loads(read("data/town_maps/joins.json"))["districts"]
        scene = joins[d]["scene"].removeprefix("res://")
        self.say("scene", there(scene), f"joins.json says {scene}, which isn't there")
        self.houses()
        for f in self.lines:
            self.say(f"{f} is checked", holds(LINES_CHECK, "FILES", "res://" + f), f"FILES in {LINES_CHECK}", lambda f=f: add(LINES_CHECK, "FILES", f'"res://{f}"'))
        self.people()
        if "songs" not in SPARED.get(d, {}):
            self.songs(os.path.basename(scene).removesuffix(".tscn"))
        self.say("a quest in the log", re.search(rf"^town: {d}$", read(QUESTS), re.M) is not None, f"write its quests in {QUESTS}, with `town: {d}`")
        self.logic()
        self.chats()
        self.review()
        index = read("docs/recipes/INDEX.md")
        recipe = f"{d}.md" if there(f"docs/recipes/{d}.md") else f"{d}-quest.md"
        self.say("a recipe", there(f"docs/recipes/{recipe}") and f"`{recipe}`" in index, f"write docs/recipes/{d}.md, and give it a row in INDEX.md")

    def logic(self):
        """What keeps its story straight with the others' (docs/recipes/tidesend-days.md)."""
        quest = f"scripts/towns/{self.id}_quest.gd"
        if self.id != "divide":                                      # Day 1 has its own code
            self.say("its day ends, and Tad knows", re.search(rf"^== day {self.id}$", read(DAYS), re.M) is not None, f"`== day {self.id}` in {DAYS}, and a talk for Tad's door in lines/tad.txt")
        self.say("the wandering test player can play it", there(quest) and "func acts()" in read(quest) and "func act(" in read(quest), f"acts() and act() in {quest} (TownQuest)")

    def chats(self):
        """Pip and Firefly have something to say about the place, and about every story event in it (docs/recipes/npc-routines.md, "Chat on the road")."""
        d = self.id
        own = f"{CHAT}/{d}.txt"
        have = len(re.findall(r"^== ", read(own), re.M)) if there(own) else 0
        self.say("Pip and Firefly chat about it", have >= CHATS_LEAST, f"{have} chats in {own}, and a place wants {CHATS_LEAST} or more")
        asked = set()
        for f in os.listdir(os.path.join(ROOT, CHAT)):
            for when in re.findall(r"^when: (.*)$", read(f"{CHAT}/{f}"), re.M):
                for c in when.split(" + "):                          # "!" is until when, not since when
                    if c.startswith(f"town:{d}:"):
                        asked.update(c.split(":")[2].split("/"))
        quiet = []
        for quest in re.split(r"^== ", read(QUESTS), flags=re.M)[1:]:
            if not re.search(rf"^town: {d}$", quest, re.M):
                continue
            steps = [(m[1], set(re.findall(rf"town:{d}:([a-z_0-9]+)", m[2])) | set(re.findall(r"\+([a-z_0-9]+)", m[2]))) for m in re.finditer(r"^step (\w+) \| ([^|]+)", quest, re.M)]
            name = quest.split("\n")[0].strip()
            if re.search(r"^kind: main$", quest, re.M):
                quiet += [f"{name}, {step}" for step, keys in steps if not keys & asked]
            elif not any(keys & asked for _, keys in steps):
                quiet.append(name)
        self.say("story events set their chats off", not quiet, f"no chat in {CHAT}/story.txt for: {'; '.join(quiet)}")

    def houses(self):
        kit = KITS.get(self.id, self.id)
        if not there(f"assets/houses/{kit}/kit.json"):
            return                                                   # it uses the shared kit
        def mend():
            a, b = block(PANES, "FOLDERS")
            write(PANES, read(PANES)[:a] + f'"{kit}", ' + read(PANES)[a:])
            subprocess.run([sys.executable, os.path.join(ROOT, PANES)], check=True, stdout=subprocess.DEVNULL)
        self.say("its windows have rooms, and lights at night", holds(PANES, "FOLDERS", kit) and there(f"assets/houses/{kit}/panes.json"), f"FOLDERS in {PANES}, then run it", mend)
        test = re.search(r"for folder: String in \[(.*?)\]", read(PANES_TEST))
        self.say("its windows are tested", f'"{kit}"' in test[1], f"the folders in {PANES_TEST}",
                 lambda: write(PANES_TEST, read(PANES_TEST).replace(test[0], test[0][:-1] + f', "{kit}"]')))

    def people(self):
        presets = json.loads(read(PRESETS))
        voices = {**presets["characters"], **presets["aliases"], "pip": ""}     # he has no babble: his own sounds
        folk = speakers(self.lines)
        mute = [w for w in folk if w not in voices]
        self.say("everybody has a voice", not mute, f"{', '.join(mute)}: choose one each, in ALIASES in {VOICES} and \"aliases\" in {PRESETS}")
        faceless = [w for w in folk if not CROWD.match(w) and w not in SPARED.get(self.id, {}).get("faces", ()) and not there(f"assets/portraits/{w.replace(' ', '_')}.png")]
        self.say("everybody has a face in the talk box", not faceless, f"{', '.join(faceless)}: a row in FACES in {FACES}, then run it with the name")

    def songs(self, scene):
        def mend():
            text = read(MUSIC)
            m = re.search(r'"screens": \{\r?\n(\s*)', text)
            write(MUSIC, text[:m.end()] + f'"{scene}": "{DEFAULT_SONGS}",\n{m[1]}' + text[m.end():])
        self.say("it has songs", scene in json.loads(read(MUSIC))["screens"], f"\"screens\" in {MUSIC}", mend)

    def review(self):
        d, spot = self.id, self.spot
        for name in ["STOPS", "SPOT_NO", "WHERE"]:
            self.say(f"review list, {name}", holds(REVIEW, name, spot), f'"{spot}" in {name} in {REVIEW}')
        a, b = block(REVIEW, "STOPS")
        grey = re.search(rf'"{spot}": "[^"]*plain grey', read(REVIEW)[a:b])
        self.say("review list doesn't call it plain grey", not grey, f"its name in STOPS in {REVIEW}")
        name = json.loads(read("data/town_maps/joins.json"))["districts"][d]["name"]
        def mend():
            if not holds(REVIEW, "PARTS", d):
                a, _ = block(REVIEW, "PARTS")                        # first: its parts are served in order, and "everything else" is last
                write(REVIEW, read(REVIEW)[:a] + f'\n\t"{d}": "{name}",' + read(REVIEW)[a:])
            add(REVIEW, "SPOT_PART", f'"{spot}": "{d}"')
        self.say("a part of its own in the review list", holds(REVIEW, "SPOT_PART", spot), f"PARTS and SPOT_PART in {REVIEW}", mend)
        folder = os.path.join(ROOT, "data/review")
        items = [f for f in os.listdir(folder) if f.endswith(".json") and json.loads(read(f"data/review/{f}")).get("stop") == spot]
        self.say("something for the user to judge", bool(items), "a review item (docs/recipes/review-list.md)")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    everybody, fix = "--all" in sys.argv, "--fix" in sys.argv
    known = json.loads(read("data/town_maps/joins.json"))["districts"]
    if not everybody and (len(args) != 1 or args[0] not in known):
        sys.exit(__doc__ + "\n\nDistricts: " + ", ".join(known))
    bad = 0
    for who in [d for d in known if there(f"lines/{d}.txt")] if everybody else args:
        town = District(who, fix)
        town.check()
        missing = [s for s in town.said if not s[1]]
        bad += len(missing)
        print(f"{known[who]['name']}: {len(town.said) - len(missing)} of {len(town.said)} in order")
        for what, good, mended, how in town.said:
            if not good:
                print(f"  MISSING  {what}: {how}")
            elif mended:
                print(f"  FILLED   {what}")
            elif not everybody:
                print(f"  ok       {what}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
