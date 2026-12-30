class_name StorySpine
extends RefCounted
## The story spine: one file, `lines/story.txt`, that sets the order of the story. Chapters open in file order and set
## the flags `ch:<id>` (open) and `ch:<id>_done` (finished). Quests (`chapter:` in lines/quests.txt), talks and
## cutscene triggers (`ch:` checks, `!` to negate), and routines (`when:`) read those flags; nothing else holds order.
## How to add a chapter: docs/recipes/story-spine.md. Static like QuestLog, which calls `refresh()` from its own.

## Where the chapters are read from. Tests point it at their own file, then call `reread()`.
static var file := "res://lines/story.txt"

static var _chapters: Array[Dictionary] = []
static var _by_id := {}
static var _loaded := false


# --- Reading lines/story.txt ----------------------------------------------------------------------------------

## Every chapter in file order: {"id", "title", "opens": [checks], "main": [quest ids], "planned": [quest ids not built
## yet], "side": [quest ids], "finish": "all" | "any", "done": [checks], "cutscene", "time", "link", "note"}.
static func chapters() -> Array[Dictionary]:
	_load()
	return _chapters


static func chapter(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


static func reread() -> void:
	_loaded = false
	_load()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_chapters = []
	_by_id = {}
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		push_error("StorySpine: can't read %s" % file)
		return
	var cur: Dictionary = {}
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			cur = {"id": line.trim_prefix("==").strip_edges(), "title": "", "opens": [], "main": [], "planned": [],
					"side": [], "finish": "all", "done": [], "cutscene": "", "time": "", "hold": "", "link": "", "note": ""}
			_chapters.append(cur)
			_by_id[cur["id"]] = cur
			continue
		var at := line.find(":")
		if cur.is_empty() or at < 1:
			continue
		var key := line.left(at).strip_edges()
		var val := line.substr(at + 1).strip_edges()
		match key:
			"opens", "done":
				cur[key] = _split(val, "+")
			"main", "planned", "side":
				cur[key] = _split(val, ",")
			"title", "finish", "cutscene", "time", "hold", "link", "note":
				cur[key] = val
			_:
				push_warning("StorySpine: unknown key '%s' in chapter %s" % [key, cur["id"]])


static func _split(text: String, sep: String) -> Array:
	var out := []
	for part in text.split(sep, false):
		out.append(part.strip_edges())
	return out


# --- Progress -------------------------------------------------------------------------------------------------

static func is_open(id: String) -> bool:
	return GameState.get_flag("ch:" + id) == true


static func is_done(id: String) -> bool:
	return GameState.get_flag("ch:%s_done" % id) == true


## The chapter that is open and not finished (the first, if the file lets two run), or {}.
static func current() -> Dictionary:
	for c in chapters():
		if is_open(c["id"]) and not is_done(c["id"]):
			return c
	return {}


## A day-clock hold (`time:` on the current chapter, such as "dusk"), or "" when nothing holds the clock. A chapter's
## `hold:` (a night that one of its quests needs) goes first, and lasts for as long as its checks pass.
static func held_time() -> String:
	for c in chapters():
		var hold := String(c["hold"]).split("|")
		if hold.size() == 2 and _split(hold[1], "+").all(func(chk: String) -> bool: return QuestLog.passes(chk)):
			return hold[0].strip_edges()
	return String(current().get("time", ""))


## How far the day has got, 0 (morning) to 1 (golden), from the quests done in the chapters before the first one that holds
## the clock (THE-289). Each main quest those chapters need is a big step and each other quest a small one. Golden comes
## with one main quest still to do, so there is time to see it before the hold (dusk). Midday when nothing holds the
## clock, or once that hold is over.
static func day_progress() -> float:
	var need := 0
	var got := 0
	var extra := 0
	var extra_got := 0
	var held := false
	for c in chapters():
		if c["time"] != "":
			held = not is_done(c["id"])
			break
		var mains: Array = c["main"]
		var n: int = mini(1, mains.size()) if c["finish"] == "any" else mains.size()
		var k := mains.filter(func(q: String) -> bool: return QuestLog.is_done(q)).size()
		need += n
		got += n if is_done(c["id"]) else mini(k, n)   # a debug jump finishes chapters without their quests
		extra += mains.size() - n
		extra_got += maxi(k - n, 0)
		for q: String in c["side"]:
			extra += 1
			extra_got += int(QuestLog.is_done(q))
	if not held:
		return DayClock.NOON
	# all the small steps together stop just short of one big one
	return clampf((got + 0.9 * extra_got / maxi(extra, 1)) / maxi(need - 1, 1), 0.0, 1.0)


## The current chapter's `link:` talk ("<conversation> [file]", why this chapter follows from the last) if Pip hasn't heard
## it yet, else "". `mark_linked()` notes that he has.
static func pending_link() -> String:
	var c := current()
	if c.is_empty() or GameState.get_flag("linked:" + String(c["id"])) == true:
		return ""
	return String(c["link"])


static func mark_linked() -> void:
	var c := current()
	if not c.is_empty():
		GameState.set_flag("linked:" + String(c["id"]))


## Whether a quest may start: it names no chapter, or its chapter is open.
static func allows(quest_def: Dictionary) -> bool:
	var ch: String = quest_def.get("chapter", "")
	return ch == "" or is_open(ch)


## "main" or "side". A main quest of a finished chapter drops to side (so at most the current pair is live as main).
static func kind_of(quest_def: Dictionary) -> String:
	if quest_def.get("kind", "side") != "main":
		return "side"
	var ch: String = quest_def.get("chapter", "")
	if ch != "" and is_done(ch):
		return "side"
	return "main"


## A chapter with no built main quest and no `done:` check waits on nothing: it is an empty slot and counts as done as
## soon as it opens, so the story keeps moving until its content is built.
static func is_slot(c: Dictionary) -> bool:
	return (c["main"] as Array).is_empty() and (c["done"] as Array).is_empty()


## Opens chapters whose turn it is and finishes the ones whose work is done. Returns true when a flag changed
## (QuestLog.refresh loops until nothing moves). Chapters only ever move forward here.
static func refresh() -> bool:
	var changed := false
	var prev_done := true
	for c in chapters():
		var id: String = c["id"]
		if not is_open(id) and prev_done and _all_pass(c["opens"]):
			GameState.flags["ch:" + id] = true
			changed = true
		if is_open(id) and not is_done(id) and _finished(c):
			GameState.flags["ch:%s_done" % id] = true
			changed = true
		prev_done = is_done(id)
	return changed


static func _finished(c: Dictionary) -> bool:
	if is_slot(c):
		return true
	var mains: Array = c["main"]
	if not mains.is_empty():
		var n := 0
		for q: String in mains:
			if QuestLog.is_done(q):
				n += 1
		if (c["finish"] == "any" and n == 0) or (c["finish"] != "any" and n < mains.size()):
			return false
	return _all_pass(c["done"])


static func _all_pass(checks: Array) -> bool:
	for chk: String in checks:
		if not QuestLog.passes(chk):
			return false
	return true


## Debug jump: every chapter before `id` open and done, `id` open, every later chapter closed. Quests are not touched.
static func jump(id: String) -> void:
	var seen := false
	for c in chapters():
		var cid: String = c["id"]
		if cid == id:
			seen = true
			GameState.flags["ch:" + cid] = true
			GameState.flags.erase("ch:%s_done" % cid)
		elif seen:
			GameState.flags.erase("ch:" + cid)
			GameState.flags.erase("ch:%s_done" % cid)
		else:
			GameState.flags["ch:" + cid] = true
			GameState.flags["ch:%s_done" % cid] = true
	QuestLog.refresh()


# --- The `--spine` probe --------------------------------------------------------------------------------------

## Checks the file against the rest of the game and plays the story through on a scratch run. Returns the failure
## lines (empty is a pass). `talk_exists` is handed in so the probe can ask the story file readers without a scene.
static func probe() -> PackedStringArray:
	var bad := PackedStringArray()
	reread()
	var ids := {}
	for c in chapters():
		var id: String = c["id"]
		if ids.has(id):
			bad.append("chapter %s is listed twice" % id)
		ids[id] = true
		for key in ["main", "side"]:
			for q: String in c[key]:
				if QuestLog.quest(q).is_empty():
					bad.append("chapter %s names %s quest '%s', which isn't in lines/quests.txt" % [id, key, q])
		for q: String in c["main"]:
			var qd := QuestLog.quest(q)
			if not qd.is_empty() and (qd.get("kind", "") != "main" or qd.get("chapter", "") != id):
				bad.append("quest %s is main in chapter %s, so quests.txt needs 'kind: main' and 'chapter: %s'" % [q, id, id])
		if (c["main"] as Array).size() > 2:
			bad.append("chapter %s has %d main quests; the rule is at most two" % [id, (c["main"] as Array).size()])
		if c["cutscene"] != "" and Cutscene.load_script(c["cutscene"]).is_empty():
			bad.append("chapter %s names cutscene '%s', which isn't in lines/cutscenes.txt" % [id, c["cutscene"]])
		var link := String(c["link"])
		if link != "" and DialogueBox.load_conversation(link.get_slice(" ", 0),
				link.get_slice(" ", 1) if link.contains(" ") else DialogueBox.LINES_FILE).is_empty():
			bad.append("chapter %s links with '%s', which isn't in its lines file" % [id, link])
		for chk: String in (c["opens"] as Array) + (c["done"] as Array):
			if not _check_known(chk):
				bad.append("chapter %s has a check I don't know: %s" % [id, chk])
	for q in QuestLog.quests():
		var ch: String = q.get("chapter", "")
		if ch != "" and chapter(ch).is_empty():
			bad.append("quest %s sits in chapter '%s', which isn't in lines/story.txt" % [q["id"], ch])
		if q.get("kind", "side") == "main" and ch == "" and q.get("town", "") == "":
			bad.append("quest %s is main but names no chapter" % q["id"])
	if not bad.is_empty():
		return bad
	bad.append_array(_play_through())
	return bad


static func _check_known(chk: String) -> bool:
	var c := chk.trim_prefix("!")
	return c.split(":")[0] in ["flag", "item", "met", "talked", "woken", "npc", "visited", "quest", "wake_all", "ch", "canon", "town"]


## Plays the chapters in order on a fresh run: opens the first, finishes each chapter's quests (and sets its `done:`
## flags), and checks the next one opens, that a chapter doesn't open early, that no more than two main quests are ever
## live, and that save and load keep chapters.
static func _play_through() -> PackedStringArray:
	var bad := PackedStringArray()
	GameState.reset()
	var cs := chapters()
	if cs.is_empty():
		return PackedStringArray(["lines/story.txt has no chapters"])
	var max_live := 0
	for i in cs.size():
		var c: Dictionary = cs[i]
		var id: String = c["id"]
		if i > 0 and is_open(id) and not is_done(String(cs[i - 1]["id"])):
			bad.append("chapter %s opened before %s was done" % [id, cs[i - 1]["id"]])
		if not is_open(id):
			for chk: String in c["opens"]:
				_satisfy(chk)
			if not is_open(id):
				bad.append("chapter %s never opened after the one before it finished" % id)
				break
		# a main quest can't start before its chapter opens, but can once it has
		for q: String in c["main"]:
			QuestLog.start(q)
			if not QuestLog.is_active(q):
				bad.append("quest %s didn't start in its open chapter %s" % [q, id])
		max_live = maxi(max_live, _live_main())
		var mains: Array = c["main"]
		var need: int = mains.size() if c["finish"] != "any" else mini(1, mains.size())
		for k in need:
			QuestLog.complete(mains[k])
			max_live = maxi(max_live, _live_main())
		for chk: String in c["done"]:
			_satisfy(chk)
		if not is_done(id):
			bad.append("chapter %s never finished when its quests and checks were done" % id)
			break
		if (c["finish"] == "any") and mains.size() > 1:
			if _live_main() > 0 and kind_of(QuestLog.quest(mains[1])) != "side":
				bad.append("after chapter %s the leftover quest %s still counts as main" % [id, mains[1]])
	if max_live > 2:
		bad.append("%d main quests were live at once; the rule is at most two" % max_live)
	var open_ids := []
	for c in cs:
		if is_open(c["id"]):
			open_ids.append(c["id"])
	var saved := GameState.to_dict()
	GameState.reset()
	if not open_ids.is_empty() and is_open(open_ids[0]):
		bad.append("a new game kept the chapters")
	GameState.from_dict(saved)
	for id: String in open_ids:
		if not is_open(id):
			bad.append("chapter %s was lost on save and load" % id)
	GameState.reset()
	return bad


static func _live_main() -> int:
	var n := 0
	for id in QuestLog.active_quests():
		if kind_of(QuestLog.quest(id)) == "main":
			n += 1
	return n


## Makes a check pass on the scratch run: sets the flag, ticks the counter, finishes the quest.
static func _satisfy(chk: String) -> void:
	var c := chk.trim_prefix("!")
	if c.begins_with("!"):
		return
	var p := c.split(":")
	var arg := p[1] if p.size() > 1 else ""
	match p[0]:
		"flag":
			GameState.set_flag(arg, int(p[2]) if p.size() > 2 else true)
		"quest":
			QuestLog.complete(arg)
		"met", "talked", "woken":
			GameState.set_npc_flag(arg, p[0])
		"npc":
			GameState.set_npc_flag(arg, p[2] if p.size() > 2 else "")
		"item":
			GameState.add_item(arg, int(p[2]) if p.size() > 2 else 1)
		_:
			pass
