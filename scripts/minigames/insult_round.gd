class_name InsultRound
extends RefCounted
## One round of the Floating Market's insult game, without the picture (docs/plans/floating-market-insults.md, section 1): which boast
## comes next, which four comebacks are offered, and what the one picked is worth. The words are in data/minigames/insult_bank.json:
##   lines   id: text, by (whose they are, "" for a line that would do for anybody), at (the stall he hears it by)
##   stalls  boasts: says, win (the line that answers it), also (others that would count), never (lines that would look right and aren't,
##           so they are never offered beside it), does (what the stallholder does while saying it)

const BANK := "res://data/minigames/insult_bank.json"
const OFFERED := 4
const NEED := 3          ## winners that beat a stall
const STRIKES := 3       ## misses that lose it
const OLD_LINE := 0.3    ## how often one he has already used here is among the four

static var _bank := {}

var stall: Dictionary
var owned: Array[String]          ## the market's own list, so a line taught here is his everywhere
var used: Array[String] = []      ## said here this round, and won or wasted
var points := 0
var misses := 0
var need := NEED
var strikes := STRIKES
var hard := false                 ## Mortlake: a line for anybody is a miss too
var _queue: Array[Dictionary] = []
var _rng: RandomNumberGenerator


static func bank() -> Dictionary:
	if _bank.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(BANK))
		if read is Dictionary:
			_bank = read
		else:
			push_error("Can't read %s" % BANK)
			_bank = {"lines": {}, "stalls": []}
	return _bank


static func text_of(id: String, at: Dictionary = {}) -> String:
	var own: Dictionary = at.get("reword", {})
	return String(own.get(id, bank().lines[id].text))


static func by(id: String) -> String:
	return String(bank().lines[id].by)


## What is heard by a stall, in the order it is shouted: what Mortlake needs comes first.
static func heard_at(stall_id: String) -> Array[String]:
	var first: Array[String] = []
	var rest: Array[String] = []
	var wanted: Array = (bank().stalls[-1].boasts as Array).map(func(b: Dictionary) -> String: return b.win)
	for id: String in bank().lines:
		if bank().lines[id].at == stall_id:
			(first if wanted.has(id) else rest).append(id)
	first.append_array(rest)
	return first


func _init(p_stall: Dictionary, p_owned: Array[String], rng: RandomNumberGenerator, opening := "") -> void:
	stall = p_stall
	owned = p_owned
	_rng = rng
	hard = stall.id == "mortlake"
	var can: Array[Dictionary] = []
	var cannot: Array[Dictionary] = []
	for b: Dictionary in stall.boasts:
		(can if fit(b) != "" else cannot).append(b)
	_shuffle(can)
	_shuffle(cannot)
	if can.size() >= 3 and not cannot.is_empty():
		can.insert(1, cannot.pop_back())   # something new to learn, early on
	_queue.assign(can + cannot)
	if hard:
		need = _queue.size()
		strikes = 2
		opening = stall.boasts[0].win
	for b in _queue:
		if b.win == opening:
			_queue.erase(b)
			_queue.push_front(b)
			break


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[k]
		list[k] = kept


## Every line that answers a boast.
static func answers(boast: Dictionary) -> Array:
	return [boast.win] + (boast.get("also", []) as Array)


## The line he has that answers it: "" for none.
func fit(boast: Dictionary) -> String:
	for id: String in answers(boast):
		if owned.has(id) and not used.has(id):
			return id
	return ""


## The next thing they say, {} when there is nothing left he could answer.
func next() -> Dictionary:
	while not _queue.is_empty():
		var b: Dictionary = _queue.pop_front()
		if fit(b) != "" or not owned.has(b.win):
			return b
	return {}


## Up to four of his own lines, exactly one of which answers it (none, if he hasn't got it yet).
func offer(boast: Dictionary) -> Array[String]:
	var right := fit(boast)
	var out: Array[String] = []
	if right != "":
		out.append(right)
	var theirs: Array[String] = []
	var anybody: Array[String] = []
	var others: Array[String] = []
	var old: Array[String] = []
	for id in owned:
		if answers(boast).has(id) or (boast.get("never", []) as Array).has(id):
			continue
		if used.has(id):
			old.append(id)
		elif by(id) == stall.id or (hard and _wanted(id)):
			theirs.append(id)
		elif by(id) == "":
			anybody.append(id)
		else:
			others.append(id)
	for list: Array[String] in [theirs, anybody, others, old]:
		_shuffle(list)
	# About them but not what they said is the one worth thinking about, so there are two when he has them.
	# Against Mortlake it is the lines that will answer something else she says.
	out.append_array(theirs.slice(0, 2))
	out.append_array(anybody.slice(0, 1))
	if not old.is_empty() and _rng.randf() < OLD_LINE and out.size() >= OFFERED:
		out[-1] = old.pop_back()
	for id: String in others + theirs.slice(2) + anybody.slice(1) + old:
		if out.size() >= OFFERED:
			break
		out.append(id)
	_shuffle(out)
	return out


func _wanted(id: String) -> bool:
	return (stall.boasts as Array).any(func(b: Dictionary) -> bool: return b.win == id)


## Says it, and what came of it: "win", "taught" (he had nothing for it, and now he does), "heard", "spare", "one" (the Haddows: only about
## one of them), "not_said" (about them, but not what they said) or "not_me" (about somebody else).
func say(boast: Dictionary, id: String) -> String:
	var had := fit(boast)
	if answers(boast).has(id) and not used.has(id):
		used.append(id)
		points += 1
		return "win"
	_queue.append(boast)
	if had == "":
		owned.append(boast.win)
		return "taught"
	if used.has(id):
		misses += 1
		return "heard"
	if by(id) == "" and not hard:
		used.append(id)
		return "spare"
	misses += 1
	if by(id) == stall.id:
		return "not_said"
	if by(id) != "":
		used.append(id)
	if stall.get("both", false):
		points = maxi(0, points - 1)
		return "one"
	return "not_me"


func be_polite(boast: Dictionary) -> void:
	misses += 1
	_queue.append(boast)


func won() -> bool:
	return points >= need


func lost() -> bool:
	return misses >= strikes
