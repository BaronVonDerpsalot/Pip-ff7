class_name ReviewList
extends CanvasLayer
## The in-game review list: what is waiting for the user's eye or ear, one press from the place to judge it.
## V, or R3 (click the right stick, once L3 + R3 has unlocked the debug things), opens the list; picking a row jumps there with the story set up and says what
## to look for; V / R3 again takes the verdict (good, needs work, skip) with a screenshot. Items are one file each
## in data/review/, so every job adds its own. Verdicts go to `review-results/` in the Pip FF7 folder, beside the
## repo. Jumping runs on a scratch game: the real run is put back afterwards and the real save slots are never
## written. Off in Christine's copy (DebugMenu.enabled). Recipe: docs/recipes/review-list.md.

const DIR := "res://data/review/"
const ACTION := &"review_list"
const PAD_BUTTON := JOY_BUTTON_RIGHT_STICK
const SANDBOX := "user://review/saves/"
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const WORLD := "res://scenes/wickwater_3d.tscn"
const PROMPT_SECONDS := 16.0
const ROWS_SHOWN := 10
## Who has to judge an item, its "who", in list order. One without it counts as "benefit".
const GROUPS: Array[String] = ["me", "benefit", "probably", "claude"]
const GROUP_NAMES := {"first": "Most pressing, then your first hour", "me": "Needs you, 100%", "benefit": "Would benefit from you",
		"probably": "Claude can probably do alone", "claude": "Claude can 100% do alone"}
const REASONS: Array[String] = ["Looks wrong", "Sounds wrong", "Feels wrong", "It's broken", "Just needs work"]
const WORDS := {"good": "Good", "work": "Needs work", "skip": "Skipped"}

enum Page { CLOSED, LIST, VERDICT, REASON, NOTE }

## Tests point this somewhere else; "" finds the Pip FF7 folder (results_dir).
static var store := ""
static var _current: ReviewList

var page := Page.CLOSED
## The item being looked at, waiting for its verdict ({}: none).
var item := {}
var _kept := {}  # the real run while a scratch one is on
var _rows: Array[Dictionary] = []  # {"text", "note", "do": Callable}
var _sel := 0
var _was_paused := false
var _shot: Image
var _prompt_left := 0.0
var _hold := 0.0  # seconds before the prompt shows
var _followed := false  # the item's quest is still under way, so say when it's over

var _window: PanelContainer
var _list: VBoxContainer
var _prompt: PanelContainer
var _prompt_text: Label
var _strip: Label
var _badge: Label
var _nav: MenuNav
var _edit: LineEdit


static func install(tree: SceneTree) -> void:
	if not DebugMenu.enabled() or is_instance_valid(_current):
		return
	LookTrial.add_key(ACTION, KEY_V)
	_current = ReviewList.new()
	_current.name = "ReviewList"
	tree.root.add_child(_current)


static func current() -> ReviewList:
	return _current if is_instance_valid(_current) else null


## The title screen calls this as it loads: whatever the scratch run did, the real one is back before Continue.
static func on_title() -> void:
	if current() != null:
		current()._restore()


# --- The items and the verdicts ---

static func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for file in dir.get_files():
		var name_ := file.trim_suffix(".remap")
		if not name_.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name_))
		if parsed is Dictionary:
			var it: Dictionary = parsed
			it["id"] = name_.trim_suffix(".json")
			out.append(it)
		else:
			push_warning("ReviewList: %s isn't valid JSON" % name_)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := int(a.get("order", 1000))
		var y := int(b.get("order", 1000))
		return String(a["id"]) < String(b["id"]) if x == y else x < y)
	return out


## The title with its number in front, which the user reads out on a call: "#12 Stone skimming".
static func named(it: Dictionary) -> String:
	var title := String(it.get("title", it.get("id", "")))
	return "#%d %s" % [int(it["no"]), title] if it.has("no") else title


## Where results.md, results.json and the screenshots go: `review-results/` in the folder that holds the repo, which
## is where the editor runs from and two folders up from builds/windows/. Anywhere else, user://review/.
static func results_dir() -> String:
	if store != "":
		return store
	var at := ProjectSettings.globalize_path("res://").trim_suffix("/") if OS.has_feature("editor") \
			else OS.get_executable_path().get_base_dir()
	for i in 4:
		if FileAccess.file_exists(at.path_join("Pip-ff7/project.godot")):
			return at.path_join("review-results")
		at = at.get_base_dir()
	return "user://review"


static func results() -> Dictionary:
	var path := results_dir().path_join("results.json")
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## The verdict on this version of an item ("" for none yet). A fix bumps the item's "rev", which asks again.
static func verdict_of(it: Dictionary, all: Dictionary) -> String:
	var r: Dictionary = all.get(it["id"], {})
	return String(r.get("verdict", "")) if int(r.get("rev", 1)) == int(it.get("rev", 1)) else ""


static func who_of(it: Dictionary) -> String:
	var who := String(it.get("who", ""))
	return who if who in GROUPS else "benefit"


## The list's heading for an unseen item: "first" (it has a "first", its place in the opening hour) or who judges it.
static func group_of(it: Dictionary) -> String:
	return "first" if it.has("first") else who_of(it)


## What still wants a verdict: the unseen first (the opening hour in play order, then a group at a time), then the
## skipped.
static func pending() -> Array[Dictionary]:
	var all := results()
	var fresh: Array[Dictionary] = []
	var skipped: Array[Dictionary] = []
	for it in items():
		match verdict_of(it, all):
			"":
				fresh.append(it)
			"skip":
				skipped.append(it)
	var out: Array[Dictionary] = fresh.filter(func(it: Dictionary) -> bool: return group_of(it) == "first")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["first"]) < int(b["first"]))
	for who in GROUPS:
		out.append_array(fresh.filter(func(it: Dictionary) -> bool: return group_of(it) == who))
	return out + skipped


static func record(it: Dictionary, verdict: String, reason := "", note := "", shot: Image = null, scene := "", spot := "") -> void:
	var folder := results_dir()
	DirAccess.make_dir_recursive_absolute(folder)
	var all := results()
	var entry := {"rev": int(it.get("rev", 1)), "no": int(it.get("no", 0)), "title": it.get("title", it["id"]), "verdict": verdict, "reason": reason,
			"note": note, "at": Time.get_datetime_string_from_system(false, true), "pr": it.get("pr", ""),
			"card": it.get("card", ""), "scene": scene, "spot": spot, "shot": ""}
	if shot != null and verdict == "work":
		var file := "%s_%s.png" % [it["id"], Time.get_datetime_string_from_system().replace(":", "-")]
		if shot.save_png(folder.path_join(file)) == OK:
			entry["shot"] = file
	all[it["id"]] = entry
	var f := FileAccess.open(folder.path_join("results.json"), FileAccess.WRITE)
	if f == null:
		push_error("ReviewList: can't write %s" % folder)
		return
	f.store_string(JSON.stringify(all, "  "))
	f.close()
	var lines := PackedStringArray(["# Review verdicts", "", "Written by the game (docs/recipes/review-list.md).", ""])
	for id: String in all:
		var e: Dictionary = all[id]
		lines.append("- **%s%s** `%s` rev %d: %s%s%s (%s, PR %s %s)%s%s" % ["#%d " % int(e["no"]) if int(e.get("no", 0)) > 0 else "", e["title"], id, int(e["rev"]),
				WORDS.get(e["verdict"], e["verdict"]), (", " + String(e["reason"])) if e["reason"] != "" else "",
				(': "%s"' % e["note"]) if e["note"] != "" else "", e["at"], str(e["pr"]).trim_suffix(".0"), e["card"],
				(" shot: " + String(e["shot"])) if e["shot"] != "" else "",
				(" at %s %s" % [e["scene"], e["spot"]]) if e["verdict"] == "work" else ""])
	var md := FileAccess.open(folder.path_join("results.md"), FileAccess.WRITE)
	if md != null:
		md.store_string("\n".join(lines) + "\n")


# --- Jumping ---

## Sets the story up and goes to the item's place, on a scratch run.
func jump(it: Dictionary) -> void:
	if ScreenChanger.busy:
		return
	_close()
	_prompt.visible = false
	if PauseMenu.is_open:
		PauseMenu.close()
	if MinigameLink.active():
		MinigameLink.drop()
	_keep()
	item = it
	var j: Dictionary = it.get("jump", {})
	SaveGame.new_game()
	_set_up(j)
	_show_prompt()
	var at: Array = j.get("at", [])
	if j.has("game"):
		var spot := _spot_of_game(String(j["game"]))
		await MinigameLink.start_game(get_tree(), j["game"], WORLD, Vector3(spot.x, 0.0, spot.y), 0.0)
		return
	var scene := String(j.get("scene", WORLD))
	if j.has("district"):   # Tidesend: which district `at` is in
		load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	if at.size() == 2:
		SaveGame.place_at(scene, Vector3(at[0], 0.0, at[1]), float(j.get("heading", 0.0)))
	await ScreenChanger.go(scene, StringName(j.get("entry", "")))
	if at.size() == 2:
		_onto_open_ground(Vector2(at[0], at[1]))


static func _set_up(j: Dictionary) -> void:
	ViewPrefs.marsh_for_now = j.get("marsh_3d", false)
	QuestNudge.focus.assign(_quests_of(j))
	QuestNudge.people = j.get("people", {})
	QuestNudge.look_at(_sights_of(j))
	if j.has("chapter"):
		_finish_earlier(j["chapter"])
		StorySpine.jump(j["chapter"])
		for c in StorySpine.chapters():
			GameState.flags["linked:" + String(c["id"])] = true  # no catch-up talk on arrival
	for chk: String in j.get("checks", []):   # what has to be true besides flags, such as who is awake
		_pass_check(chk)
	var flags: Dictionary = j.get("flags", {})
	for flag: String in flags:
		GameState.flags[flag] = flags[flag]
	QuestLog.refresh(true)


## The quests an item is about, `jump.quest`: one id or a list, in the order to do them.
static func _quests_of(j: Dictionary) -> Array:
	var q: Variant = j.get("quest", [])
	return q if q is Array else [q]


## The places an item is about, `jump.see`. An item in the town with no quest, people or places points at the spot it
## starts from, never at whatever the chapter wants next.
static func _sights_of(j: Dictionary) -> Array:
	if j.has("see") or j.has("quest") or j.has("people"):
		return j.get("see", [])
	if j.has("game"):
		var spot := _spot_of_game(String(j["game"]))
		return [{"at": [spot.x, spot.y], "say": "The minigame starts here."}] if spot != Vector2.ZERO else []
	return [{"at": j["at"]}] if j.has("at") and String(j.get("scene", WORLD)) == WORLD else []


## The chapters before `chapter` as if played: their main quests done, what they set set, and what they had Pip find found.
## Without it the first chapter's letter stays the thing to do, whichever chapter an item is in.
static func _finish_earlier(chapter: String) -> void:
	var targets: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater_map.json"))
	if parsed is Dictionary:
		targets = (parsed as Dictionary).get("quests", {})
	for c in StorySpine.chapters():
		if c["id"] == chapter:
			return
		for chk: String in c["done"]:
			_pass_check(chk)
		for q: String in c["main"]:
			for step: Dictionary in QuestLog.quest(q).get("steps", []):
				_pass_check(step["check"])
			for list: Array in (targets.get(q, {}) as Dictionary).values():
				for t: String in list:
					if t.begins_with("item:") or t.begins_with("hunt:"):
						GameState.flags[t.get_slice(":", 1) + "_found"] = true
			QuestLog.settle(q)


## Makes one quest check true. Straight into the run, so nothing toasts.
static func _pass_check(chk: String) -> void:
	var p := chk.split(":")
	match p[0]:
		"flag":
			GameState.flags[p[1]] = int(p[2]) if p.size() > 2 else true
		"woken":
			_set_woken(p[1])
		"wake_all":
			for v in QuestLog.villager_roster():
				if p[1] == "*" or v["area"] == p[1]:
					_set_woken(v["npc"])


static func _set_woken(npc: String) -> void:
	var flags: Dictionary = GameState.npcs.get_or_add(npc, {})
	flags["woken"] = true


static func _spot_of_game(game: String) -> Vector2:
	for s: Dictionary in MinigameSpots.spots():
		if s.get("minigame", "") == game:
			var at: Array = s.get("lantern_market", [0, 0])
			return Vector2(at[0], at[1])
	return Vector2.ZERO


## A spot written by hand may be inside a stall: step to the nearest open ground.
func _onto_open_ground(p: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("_free") or not (scene.get("_pip") is Node3D):
		return
	var pip := scene.get("_pip") as Node3D
	var put := p
	# The town is still being built round him as it opens, so a house may go up on the spot after he is stood there: look
	# again for a few seconds, for as long as he hasn't walked off.
	for i in 16:
		if Vector2(pip.position.x, pip.position.z).distance_to(put) > 0.6:
			return
		if not bool(scene.call("_free", put)):
			put = _nearest_free(scene, p)
			pip.position = Vector3(put.x, pip.position.y, put.y)
		await scene.get_tree().create_timer(0.3).timeout
		if not is_instance_valid(scene) or not is_instance_valid(pip):
			return


static func _nearest_free(scene: Node, p: Vector2) -> Vector2:
	for ring in range(1, 16):
		for k in 16:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * ring
			if bool(scene.call("_free", q)):
				return q
	return p


## Puts the real run aside and sends every save to the sandbox.
func _keep() -> void:
	if not _kept.is_empty():
		return
	var scene := get_tree().current_scene
	_kept = {"run": GameState.to_dict(), "folder": SaveGame.folder, "slot": SaveGame.last_slot,
			"scene": scene.scene_file_path if scene != null else TITLE_SCENE, "spot": SaveGame.spot_of(scene)}
	SaveGame.folder = SANDBOX
	SaveGame.clear_all()


func _restore() -> void:
	if _kept.is_empty():
		return
	GameState.from_dict(_kept["run"])
	SaveGame.folder = _kept["folder"]
	SaveGame.last_slot = _kept["slot"]
	ViewPrefs.marsh_for_now = false
	QuestNudge.focus.clear()
	QuestNudge.people = {}
	QuestNudge.look_at([])
	_kept = {}


## Ends reviewing: the real run comes back, and Pip goes where he was when it began.
func finish() -> void:
	if ScreenChanger.busy:
		return
	_close()
	item = {}
	_prompt.visible = false
	if _kept.is_empty():
		return
	var scene: String = _kept["scene"]
	var spot: Dictionary = _kept["spot"]
	if MinigameLink.active():
		MinigameLink.drop()
	_restore()
	if not spot.is_empty():
		SaveGame.place_at(scene, spot["position"], spot["heading"])
	ScreenChanger.go(scene, &"")


# --- Pages ---

func _open(which: Page) -> void:
	if page == Page.CLOSED:
		_was_paused = get_tree().paused
		get_tree().paused = true
		_nav.rest()
	page = which
	_prompt.visible = false
	_window.visible = true
	_sel = 0
	_rows = []
	var title := ""
	match which:
		Page.LIST:
			var waiting := pending()
			title = "To review: %d" % waiting.size() if not waiting.is_empty() else "Nothing left to review"
			var all := results()
			var counts := {}
			for it in waiting:
				var head := "Skipped" if verdict_of(it, all) == "skip" else group_of(it)
				counts[head] = int(counts.get(head, 0)) + 1
			for it in waiting:
				var head := "Skipped" if verdict_of(it, all) == "skip" else group_of(it)
				var mark := "  (skipped)" if verdict_of(it, all) == "skip" else ""
				_rows.append({"text": named(it) + mark, "note": "\n".join(PackedStringArray(it.get("look", []))),
						"do": jump.bind(it), "head": "%s (%d)" % [GROUP_NAMES.get(head, head), counts[head]]})
			if not _kept.is_empty():
				_rows.append({"text": "Finish reviewing", "note": "Back to where you were. Your save hasn't been touched.", "do": finish})
			_rows.append({"text": "Close", "note": "", "do": _close})
		Page.VERDICT:
			title = named(item)
			var look := "\n".join(PackedStringArray(item.get("look", [])))
			_rows.append({"text": "Good", "note": look, "do": _decide.bind("good")})
			_rows.append({"text": "Needs work", "note": look, "do": _open.bind(Page.REASON)})
			_rows.append({"text": "Skip for now", "note": look, "do": _decide.bind("skip")})
			_rows.append({"text": "Keep looking", "note": look, "do": _close})
			_rows.append({"text": "Start it again", "note": "Back to the start of this one.", "do": jump.bind(item)})
			_rows.append({"text": "Back to the list", "note": "", "do": _open.bind(Page.LIST)})
		Page.REASON:
			title = "What's wrong?"
			for reason in REASONS:
				_rows.append({"text": reason, "note": "Saved with a screenshot of what you just saw.", "do": _decide.bind("work", reason)})
			_rows.append({"text": "Type a note...", "note": "Enter saves it.", "do": _open.bind(Page.NOTE)})
		Page.NOTE:
			title = "Note, then Enter"
	_draw(title)


func _draw(title: String) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_list.add_child(_text(title, 52, Color(1.0, 0.87, 0.45)))
	if page == Page.NOTE:
		_edit = LineEdit.new()
		_edit.add_theme_font_size_override("font_size", 40)
		_edit.text_submitted.connect(func(note: String) -> void: _decide("work", "", note))
		_list.add_child(_edit)
		_edit.grab_focus()
		return
	var first := clampi(_sel - ROWS_SHOWN + 1, 0, maxi(0, _rows.size() - ROWS_SHOWN))
	var head := ""
	for i in range(first, mini(first + ROWS_SHOWN, _rows.size())):
		var its := String(_rows[i].get("head", ""))
		if its != head and its != "":
			_list.add_child(_text(its, 30, Color(0.55, 0.85, 0.65)))
		head = its
		_list.add_child(_text(("►  " if i == _sel else "     ") + String(_rows[i]["text"]), 40,
				Color(1.0, 0.87, 0.45) if i == _sel else Color.WHITE))
	var note := String(_rows[_sel]["note"]) if _sel < _rows.size() else ""
	if note != "":
		_list.add_child(HSeparator.new())
		_list.add_child(_text(note, 32, Color(0.82, 0.9, 1.0)))
	var jumps := "Left / right jumps a group.   " if page == Page.LIST else ""
	_list.add_child(_text("Talk / Enter / A picks.   " + jumps + "Esc / B closes.", 24, Color(0.65, 0.7, 0.8)))


func _close() -> void:
	if page == Page.CLOSED:
		return
	page = Page.CLOSED
	_window.visible = false
	get_tree().paused = _was_paused


func _decide(verdict: String, reason := "", note := "") -> void:
	var scene := get_tree().current_scene
	record(item, verdict, reason, note, _shot, scene.scene_file_path if scene != null else "",
			str(SaveGame.spot_of(scene).get("position", "")))
	item = {}
	_open(Page.LIST)


## V / R3: the verdict on what's being looked at, or else the list.
func _toggle() -> void:
	if page != Page.CLOSED:
		_close()
		return
	if ScreenChanger.busy or OptionsMenu.is_open() or DebugMenu.is_showing():
		return
	if item.is_empty():
		if PauseMenu.is_open:
			PauseMenu.close()
		_open(Page.LIST)
		return
	_prompt_left = 0.0
	_prompt.visible = false
	_strip.visible = false
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw  # the picture is of the game, without this list's own words
		await RenderingServer.frame_post_draw
		_shot = get_viewport().get_texture().get_image()
	if PauseMenu.is_open:  # after the picture, or it shows the menu half faded out
		PauseMenu.close()
	if page == Page.CLOSED:
		_open(Page.VERDICT)


func _show_prompt() -> void:
	var lines := PackedStringArray([named(item)])
	for l: String in item.get("look", []):
		lines.append(l)
	_followed = QuestNudge.following()
	_prompt_says(lines)


func _prompt_says(lines: PackedStringArray) -> void:
	lines.append("Press V or click the right stick (R3) when you've seen it.")
	_prompt_text.text = "\n".join(lines)
	_prompt_left = PROMPT_SECONDS
	_hold = float(item.get("hold", 0.0))


# --- The node ---

func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	_prompt = _panel()
	_prompt.position = Vector2(360, 30)
	_prompt.custom_minimum_size = Vector2(1200, 0)
	_prompt_text = _text("", 34, Color.WHITE)
	_prompt_text.custom_minimum_size = Vector2(1150, 0)
	_prompt.add_child(_prompt_text)
	_window = _panel()
	_window.position = Vector2(410, 60)
	_window.custom_minimum_size = Vector2(1100, 0)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(1050, 0)
	_window.add_child(_list)
	_strip = _outlined(28)
	_strip.position = Vector2(30, 950)
	_badge = _outlined(36)
	_badge.position = Vector2(30, 1010)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.13, 0.93)
	style.border_color = Color(1.0, 0.85, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	add_child(panel)
	return panel


func _text(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UIStyle.menu_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


func _outlined(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UIStyle.menu_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.visible = false
	add_child(l)
	return l


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	var on_title := scene != null and scene.scene_file_path == TITLE_SCENE
	var talking := DialogueBox.is_open(get_tree())  # it can sit where the prompt would
	var shows := not item.is_empty() and page == Page.CLOSED and not talking and not ScreenChanger.busy
	if shows:
		if _hold > 0.0:
			_hold -= delta
		else:
			_prompt_left -= delta
	if shows and _followed and not QuestNudge.following():
		_followed = false
		_prompt_says(PackedStringArray([named(item), "That's the end of this one."]))
		_hold = 0.0
	_prompt.visible = shows and _hold <= 0.0 and _prompt_left > 0.0
	_strip.visible = page == Page.CLOSED and not item.is_empty() and not _prompt.visible and not ScreenChanger.busy and _hold <= 0.0
	if _strip.visible:
		_strip.text = "Reviewing: %s.   V / R3 to judge it" % named(item)
	var was := _badge.visible
	_badge.visible = on_title and page == Page.CLOSED and item.is_empty() and DebugMenu.unlocked
	if _badge.visible and not was:
		var n := pending().size()
		_badge.text = "V / R3: %d thing%s to review" % [n, "" if n == 1 else "s"]
		_badge.visible = n > 0


## The first row of the next group (step 1) or of this or the last one (step -1), round and round.
func _group_row(step: int) -> int:
	var starts: Array[int] = []
	for i in _rows.size():
		if i == 0 or _rows[i].get("head", "") != _rows[i - 1].get("head", ""):
			starts.append(i)
	var on := starts.filter(func(i: int) -> bool: return i > _sel if step > 0 else i < _sel)
	if on.is_empty():
		return starts[0] if step > 0 else starts[-1]
	return on[0] if step > 0 else on[-1]


func _on_moved(dir: Vector2i, _repeated: bool) -> void:
	if page == Page.CLOSED or page == Page.NOTE or _rows.is_empty():
		return
	if dir.y != 0:
		_sel = wrapi(_sel + dir.y, 0, _rows.size())
	elif page == Page.LIST:
		_sel = _group_row(dir.x)
	else:
		return
	MenuSound.play(MenuSound.Kind.MOVE)
	var title := (_list.get_child(0) as Label).text
	_draw(title)


func _input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	var asked := (event.is_action_pressed(ACTION) and not event.is_echo()) \
			or (pad != null and pad.pressed and pad.button_index == PAD_BUTTON \
			and DebugMenu.unlocked and not DebugMenu.is_open())
	if asked and page != Page.NOTE:
		get_viewport().set_input_as_handled()
		_toggle()
		return
	if page == Page.CLOSED:
		return
	if page == Page.NOTE:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_open(Page.REASON)
		return
	get_viewport().set_input_as_handled()
	if _nav.feed(event) or event.is_echo():
		return
	if MenuNav.is_pick(event) and _sel < _rows.size():
		MenuSound.play(MenuSound.Kind.PICK)
		(_rows[_sel]["do"] as Callable).call()
	elif MenuNav.is_back(event):
		MenuSound.play(MenuSound.Kind.BACK)
		_close()
