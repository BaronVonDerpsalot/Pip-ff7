class_name InsultRound
extends RefCounted
## One round of the Floating Market's insult game, without the picture (docs/recipes/insult-market.md). The stallholder says something
## about themselves (a cue), and the player builds Pip's insult out of three bits: "You walk like" + "someone's told you there's a step" +
## "and won't say where". Any three make a sentence; how good a one is worth 0 to 3 laughs, one for each bit that is right:
##   look   the opening is about what they just said
##   like   the picture suits that opening
##   land   the ending belongs to the picture
## The bits and the stalls are in data/minigames/insult_bank.json: pictures have `suits` (openings), `tail` (their own ending), `thing`
## (what a baffled stallholder asks about) and `one` (not for two people); tails have `also`, other pictures they end well.

const BANK := "res://data/minigames/insult_bank.json"
const OFFERED := 3
const NEED := 6          ## laughs that beat a stall: two perfect insults, or three good ones
const STRIKES := 3       ## duds that lose it
const HARD_NEED := 10    ## Mortlake
const HARD_STRIKES := 2
const DUD := 1           ## this many laughs or fewer is a dud

static var _bank := {}
static var _tired: Array[String] = []   ## pictures offered as the right one lately, here or at another stall

var stall: Dictionary
var laughs := 0
var duds := 0
var need := NEED
var strikes := STRIKES
var hard := false
var _queue: Array[Dictionary] = []
var _rng: RandomNumberGenerator


static func bank() -> Dictionary:
	if _bank.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(BANK))
		if read is Dictionary:
			_bank = read
		else:
			push_error("Can't read %s" % BANK)
			_bank = {"openings": {}, "pictures": {}, "tails": {}, "stalls": []}
	return _bank


func _init(p_stall: Dictionary, rng: RandomNumberGenerator) -> void:
	stall = p_stall
	_rng = rng
	hard = stall.id == "mortlake"
	if hard:
		need = HARD_NEED
		strikes = HARD_STRIKES


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[k]
		list[k] = kept


## The next thing they say about themselves. Every one is heard before any comes round again.
func next() -> Dictionary:
	if _queue.is_empty():
		_queue.assign(stall.cues)
		_shuffle(_queue)
	return _queue.pop_front()


# --- The three bits offered: one right, and two that are wrong in a way worth hearing ---------------------------------------------

func openings(cue: Dictionary) -> Array[String]:
	var others: Array[String] = []
	for c: Dictionary in stall.cues:
		if c.about != cue.about and not others.has(c.about):
			others.append(c.about)
	return _offer([cue.about] as Array[String], others)


func pictures(about: String) -> Array[String]:
	var right: Array[String] = []
	var wrong: Array[String] = []
	var two: bool = stall.get("both", false)
	for id: String in bank().pictures:
		var p: Dictionary = bank().pictures[id]
		if two and p.get("one", false):
			continue
		(right if (p.suits as Array).has(about) else wrong).append(id)
	_shuffle(right)
	right.sort_custom(func(a: String, b: String) -> bool: return _tired.find(a) < _tired.find(b))   # -1 is fresh, then the longest ago
	_tired.erase(right[0])
	_tired.append(right[0])
	return _offer(right.slice(0, 1), wrong)


func tails(picture: String) -> Array[String]:
	var own: String = bank().pictures[picture].tail
	var wrong: Array[String] = []
	for id: String in bank().tails:
		if id != own:
			wrong.append(id)
	return _offer([own] as Array[String], wrong)


func _offer(right: Array[String], wrong: Array[String]) -> Array[String]:
	_shuffle(wrong)
	var out: Array[String] = right + wrong.slice(0, OFFERED - right.size())
	_shuffle(out)
	return out


# --- What he has built ------------------------------------------------------------------------------------------------------------

func opening_text(about: String) -> String:
	var t: String = bank().openings[about]
	return t.replace("You ", "You two ") if stall.get("both", false) else t


static func picture_text(id: String) -> String:
	return bank().pictures[id].text


static func tail_text(id: String) -> String:
	return bank().tails[id].text


## The whole thing, as he says it.
func said(about: String, picture: String, tail: String) -> String:
	var end := "" if tail == "stop" else " " + tail_text(tail)
	return "%s %s%s." % [opening_text(about), picture_text(picture), end]


## {look, like, land, laughs}, and counts it.
func judge(cue: Dictionary, about: String, picture: String, tail: String) -> Dictionary:
	var p: Dictionary = bank().pictures[picture]
	var out := {
		"look": about == cue.about,
		"like": (p.suits as Array).has(about),
		"land": tail == p.tail or (bank().tails[tail].also as Array).has(picture),
	}
	out.laughs = int(out.look) + int(out.like) + int(out.land)
	laughs = mini(need, laughs + int(out.laughs))
	if out.laughs <= DUD:
		duds += 1
	return out


func be_polite() -> void:
	duds += 1


func won() -> bool:
	return laughs >= need


func lost() -> bool:
	return not won() and duds >= strikes


## When they give in he goes off on one: things they say, each answered before anybody has picked anything.
func run_of(many: int) -> Array[Dictionary]:
	var must: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for r: Dictionary in stall.run:
		(must if r.get("gull", false) else rest).append(r)
	_shuffle(rest)
	return (must + rest).slice(0, many)
