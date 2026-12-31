class_name FightTalk
extends PanelContainer
## What Pip, Firefly and the foes say in a road fight, in a bubble over whoever it is, babbled like the rest of the talk
## (docs/recipes/road-fights.md, "What they say"). Words: lines/fights.txt. Nothing waits for it. TurnFight and the shows ask by cue
## (`say`); one bubble at a time, and a fart's words go ahead of anybody's else.

const FILE := "res://lines/fights.txt"
const TINT := {"Pip": Color("ffe9b8"), "Firefly": Color("fff07a"), "Foe": Color("dcc4ff")}
const QUIET := 3.5       ## seconds after anybody's words before anything but a fart gets some
const DITHER := 9.0      ## seconds at the menu before somebody mentions it,
const DITHER_MORE := 26.0  ## and again
const WIDE := 620.0      ## pixels a line can be before it is made two
const PLATE := Color(0.06, 0.04, 0.12, 0.86)
const TAIL := 30.0       ## pixels from the bubble down to whoever is talking, at least
const SPELL_VOICE := "mole"   ## the babble of a villager with swirls for eyes
const FLOATS := &"fight_floats"   ## the numbers and words that pop up, which it keeps clear of
## Who a foe is in the lines, and whose babble it has. One that isn't here says nothing.
const FOES := {"murk_blob_small": ["Blobling", "tadpole"], "murk_blob": ["Blob", "toad"], "murk_brute": ["Brute", "hobb"],
	"hypno_frog": ["Frog", "drummer"], "hypno_mole": ["Mole", "mole"]}

static var _lines := {}      ## cue -> [[{"who", "text"}, ...], ...]
static var _said := {}       ## a cue's entry -> times said

var last := ""               ## the cue that spoke last, for tests and probes
var _f: TurnFight
var _babble := Babble.new()
var _label := Label.new()
var _queue: Array[Dictionary] = []   ## {"who", "text", "foe"}, still to say
var _now := {}
var _left := 0.0
var _tip := Vector2.ZERO     ## where its tail points, on the screen
var _up := 0.0               ## pixels it has moved up out of the way
var _still := QUIET          ## seconds since the last word
var _dither := 0.0
var _next_dither := DITHER


func _init(fight: TurnFight) -> void:
	_f = fight
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var plate := StyleBoxFlat.new()
	plate.bg_color = PLATE
	plate.set_corner_radius_all(26)
	plate.content_margin_left = 26.0
	plate.content_margin_right = 26.0
	plate.content_margin_top = 8.0
	plate.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", plate)
	_label.add_theme_font_size_override("font_size", 42)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	_babble.rank = SoundMix.Rank.REPLY
	add_child(_babble)


# --- The words -----------------------------------------------------------------------------------------------------------

static func lines() -> Dictionary:
	if not _lines.is_empty():
		return _lines
	var cue := ""
	for raw in FileAccess.get_file_as_string(FILE).split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			cue = line.trim_prefix("== ")
			_lines[cue] = []
			continue
		var entry: Array[Dictionary] = []
		for part in line.split(" | "):
			entry.append({"who": part.get_slice(": ", 0), "text": part.substr(part.find(": ") + 2)})
		(_lines[cue] as Array).append(entry)
	return _lines


## Who `foe` is in the lines, or "".
static func kind_of(foe: BattleFoe) -> String:
	if foe.spell:
		return "Swirly"
	return _row(foe)[0]


static func _row(foe: BattleFoe) -> Array:
	for id: String in FOES:   # the small ones come first, as their name starts the same
		if foe.id.begins_with(id):
			return FOES[id]
	return ["", ""]


# --- Saying it -----------------------------------------------------------------------------------------------------------

## Somebody says something for the first of `cues` that has anything for whoever is here. `foe`: the one it is about, or null for any.
## `chance`: how often. `now`: a fart's, which nothing else holds up; the rest wait their turn or are let go.
func say(cues: Array[String], foe: BattleFoe = null, chance := 1.0, now := false) -> bool:
	if _f._stage == null or randf() > chance or (not now and (busy() or _still < QUIET)):
		return false
	for cue in cues:
		var can: Array = []
		for entry: Array in lines().get(cue, []):
			var by := _speaker(entry[0]["who"], foe)
			if not by.is_empty() and entry.all(func(l: Dictionary) -> bool: return l == entry[0] or not _speaker(l["who"], foe).is_empty()):
				can.append([entry, by])
		if can.is_empty():
			continue
		can.shuffle()
		var pick: Array = can[0]
		for c: Array in can:
			if int(_said.get(c[0], 0)) < int(_said.get(pick[0], 0)):
				pick = c
		_said[pick[0]] = int(_said.get(pick[0], 0)) + 1
		for l: Dictionary in pick[0]:
			var by: Dictionary = pick[1] if l == pick[0][0] else _speaker(l["who"], foe)
			_queue.append({"who": l["who"], "text": l["text"], "foe": by.get("foe")})
		last = cue
		return true
	return false


func busy() -> bool:
	return not _now.is_empty() or not _queue.is_empty()


## Everybody stops talking: the ring is up, or it is somebody's turn to be looked at.
func hush() -> void:
	_queue.clear()
	_end()


## {"foe"} for a foe who can say `who`'s lines, {"pip": true} or {"firefly": true}, or nothing if they aren't here to.
func _speaker(who: String, foe: BattleFoe) -> Dictionary:
	if who == "Pip":
		return {} if _f.pip_down else {"pip": true}
	if who == "Firefly":
		return {"firefly": true} if _f.firefly and _f.light > 0 else {}
	var them := _f._alive().duplicate()
	if foe != null:
		them = [foe]
	them.shuffle()
	for f in them:
		var kind := kind_of(f)
		if f.sprite.visible and (foe != null or f.sleepy <= 0.0) and (kind == who or (who == "Foe" and kind not in ["", "Swirly"])):
			return {"foe": f}
	return {}


func _start(line: Dictionary) -> void:
	_now = line
	var text := String(line["text"])
	_left = clampf(0.9 + text.length() * 0.045, 1.3, 3.6)
	var foe: BattleFoe = line["foe"]
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = 0.0
	_label.text = text
	var font := _label.get_theme_font("font")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	if wide > WIDE:
		wide *= 0.5   # two lines as near the same length as the words allow
		while font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, 42).y > font.get_height(42) * 2.5:
			wide += 12.0
		_label.custom_minimum_size.x = wide + 4.0
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", TINT["Foe" if foe != null else line["who"]])
	reset_size()
	_up = 0.0
	visible = true
	scale = Vector2.ONE * 0.6
	create_tween().set_ignore_time_scale().tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var voice := String(line["who"]).to_lower()
	if foe != null:
		voice = String(_row(foe)[1])
		if voice == "":   # a villager under the spell has lines (Swirly) and no row in FOES: not a silent one
			voice = SPELL_VOICE
	_babble.say(voice, text)


func _end() -> void:
	if not _now.is_empty():
		_babble.stop()
	_now = {}
	visible = false
	_still = 0.0


func _process(delta: float) -> void:
	delta = Feel.real(delta)
	if _now.is_empty():
		_still += delta
		if not _queue.is_empty():
			_start(_queue.pop_front())
	else:
		_left -= delta
		if _left <= 0.0 or (_now["who"] == "Pip" and _f.pip_down):   # one that has gone off gets to finish its sentence
			_end()
	if not _now.is_empty():
		reset_size()   # a label that turns its lines only knows how tall it is a frame later
		_follow()
	_mind_the_time(delta)


## Over the head of whoever it is, and never off the screen or under what is at the top of it.
func _follow() -> void:
	var stage := _f._stage
	var at: Vector3
	if _now["foe"] != null:
		var foe: BattleFoe = _now["foe"]
		at = stage.on_ground(foe.sprite.position) + Vector3.UP * (_f._tall(foe) + 0.12 + float(stage._lifts.get(foe.sprite, 0.0)))
	elif _now["who"] == "Firefly":
		at = stage.level_with_pip(_f._ff_sprite.position) + Vector3.UP * 0.32
	else:
		at = stage.on_ground(_f._pip_sprite.position) + Vector3.UP * (RoadFoes.PIP_TALL + 0.1 + float(stage._lifts.get(_f._pip_sprite, 0.0)))
	var px := Vector2(960, 300) if stage.cam.is_position_behind(at) else stage.cam.unproject_position(at)
	_tip = px
	var low := px.y - TAIL
	var ears := stage.on_ground(_f._pip_sprite.position) + Vector3.UP * RoadFoes.PIP_TALL
	if _now["who"] == "Firefly" and not _f.pip_down and not stage.cam.is_position_behind(ears):   # not over his face
		low = minf(low, stage.cam.unproject_position(ears).y - 6.0)
	var left := clampf(px.x - size.x * 0.5, 40.0, 1880.0 - size.x)
	var want := 0.0
	for label: Label in get_tree().get_nodes_in_group(FLOATS):
		var half := label.get_minimum_size() * 0.5
		var middle := label.position.x + label.size.x * 0.5
		if middle + half.x > left and middle - half.x < left + size.x and label.position.y < low + 10.0 and label.position.y + half.y * 2.0 > low - size.y - 20.0:
			want = maxf(want, low + 10.0 - label.position.y)
	_up = maxf(_up, want)   # once it has moved it stays there
	z_index = 1 if want > 0.0 and low - _up < 130.0 + size.y else 0   # no room to get clear: over the number, then
	pivot_offset = Vector2(size.x * 0.5, size.y)
	position = Vector2(left, clampf(low - _up, 130.0 + size.y, 940.0) - size.y)
	queue_redraw()


func _draw() -> void:
	var tip := _tip - position
	tip.y = clampf(tip.y, size.y + 12.0, size.y + 110.0)
	var x := clampf(tip.x, 50.0, size.x - 50.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 18, size.y), Vector2(x + 18, size.y), Vector2(clampf(tip.x, x - 60.0, x + 60.0), tip.y)]), PLATE)


## A long look at the menu gets a remark.
func _mind_the_time(delta: float) -> void:
	if not _f._choosing() or _f._notes != null or Combat.autopilot:
		_dither = 0.0
		_next_dither = DITHER
		return
	_dither += delta
	if _dither >= _next_dither:
		say(["waiting"])
		_next_dither = _dither + DITHER_MORE
