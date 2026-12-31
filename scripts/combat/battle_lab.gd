class_name BattleLab
extends Node2D
## The battle lab (scenes/combat/battle_lab.tscn): the test scene for the real battle system. Pick a group of foes
## (every file in data/battle/groups/) and the screen swirls into the battle against it, with Pip, and Firefly if
## she's switched in. It comes back here afterwards, where Pip's level, EXP, pebbles, bag and keepsakes carry over
## for the lab's own run (Combat.lab_*): nothing here touches a real save, and losing says what the game would do
## (go back to the last save) instead of doing it. The lab knows every fart and Firefly move, so new ones in the
## data files can be tried here at once.
##
## Pad first: up and down pick, A (`talk`) fights, toggles or resets.

const BG := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
const WHITE := Color(0.97, 0.97, 1.0)
const GREY := Color(0.55, 0.57, 0.68)
const GOLD := Color(1.0, 0.86, 0.35)
const PALE := Color(0.6, 0.8, 1.0)
const ROW := 58.0
## How many rows of the list show at once.
const VISIBLE := 11

var cursor := 0
var top := 0
## The group ids, in the list's order: one foe first, then crowds, then the rest by name.
var groups: Array[String] = []
var _rows: Array[Label] = []
var _blurb: Label
var _cursor: LitArm
var _stats: Label
var _bar: BattleBar
var _bag: Label
var _last: Label
var _list: BattleWindow
var _going := false


func _ready() -> void:
	Combat.lab = true
	if Combat.lab_bag.is_empty():
		Combat.reset_lab()
	# Coming back from a lab fight: it's over, so the spike screen won't think it's owed a result.
	Combat.return_to = ""
	groups = _ordered_groups()
	_build()
	_show()


## Single foes first (in the order of their names), then groups of two and three.
static func _ordered_groups() -> Array[String]:
	var ids: Array = BattleData.group_ids()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ga := BattleData.group(a)
		var gb := BattleData.group(b)
		var na := (ga["foes"] as Array).size()
		var nb := (gb["foes"] as Array).size()
		if na != nb:
			return na < nb
		return String(ga["name"]) < String(gb["name"]))
	var out: Array[String] = []
	out.assign(ids)
	return out


## Left for anywhere but one of its own fights: the run is the real one again (a lab left on froze gear and experience).
func _exit_tree() -> void:
	if not _going:
		Combat.lab = false


## The list's rows: the groups, then the Firefly toggle and the reset.
func _row_count() -> int:
	return groups.size() + 2


func _unhandled_input(event: InputEvent) -> void:
	if _going or event.is_echo():
		return
	var step := 0
	if event.is_action_pressed("move_up"):
		step = -1
	elif event.is_action_pressed("move_down"):
		step = 1
	if step != 0:
		get_viewport().set_input_as_handled()
		cursor = wrapi(cursor + step, 0, _row_count())
		top = clampi(top, maxi(cursor - VISIBLE + 1, 0), cursor)
		_show()
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		if cursor < groups.size():
			fight(groups[cursor])
		elif cursor == groups.size():
			Combat.lab_firefly = not Combat.lab_firefly
			_show()
		else:
			Combat.reset_lab()
			_show()


## Swirls into a battle against `id` (a key of BattleData's groups), and back here after.
func fight(id: String) -> void:
	_going = true
	Combat.lab = true
	Combat.begin(id, scene_file_path)


func _show() -> void:
	for i in _rows.size():
		var idx := top + i
		var on := idx < _row_count()
		_rows[i].visible = on
		if not on:
			continue
		if idx < groups.size():
			var g := BattleData.group(groups[idx])
			_rows[i].text = String(g["name"])
		elif idx == groups.size():
			_rows[i].text = "Firefly: %s" % ("with Pip" if Combat.lab_firefly else "not here")
		else:
			_rows[i].text = "Start the run over"
		_rows[i].add_theme_color_override("font_color", GOLD if idx == cursor else WHITE)
	_cursor.lay(Rect2(28, 11 + (cursor - top) * ROW, 574, ROW - 3.0))
	if cursor < groups.size():
		_blurb.text = _group_blurb(groups[cursor])
	elif cursor == groups.size():
		_blurb.text = "Whether Firefly fights beside Pip in the lab. In the game she joins at Wickwater."
	else:
		_blurb.text = "Back to level 1, an empty purse and the starting bag."
	var into := Combat.exp_into_level()
	var need := Combat.exp_for(Combat.level())
	_stats.text = "Lv %d\nHP %d   FP %d   Light %d\nEXP %d   (%d to next)\nPebbles %d" % [Combat.level(),
			Combat.max_hp(), Combat.max_fp(), Combat.light_max(), Combat.exp_total(), need - into, Combat.pebbles()]
	_bar.fraction = float(into) / need
	var bag: PackedStringArray = []
	for it: Dictionary in BattleData.items():
		bag.append("%s ×%d" % [it["name"], Combat.item_count(it["id"])])
	var keep: PackedStringArray = []
	var kept := Combat.keepsakes()
	for k: String in kept:
		keep.append("%s ×%d" % [k, kept[k]])
	_bag.text = "Bag\n" + "\n".join(bag) + ("\n\nKeepsakes\n" + "\n".join(keep) if not keep.is_empty() else "")
	_bag.text += "\n\nFarts: %d   Firefly moves: %d" % [Combat.farts().size(), Combat.firefly_moves().size()]
	var r := Combat.last_rewards
	match Combat.last_result:
		"lost":
			_last.text = "Last fight: lost. In the game that is a game over, back to the last save."
		"ran":
			_last.text = "Last fight: got away."
		"won", "freed":
			if r.is_empty():
				_last.text = "Last fight: won."
			else:
				_last.text = "Last fight: %s the %s. +%d EXP, +%d pebbles%s" % ["freed" if r["result"] == "freed" else "beat",
						String(r["foe"]).to_lower(), r["exp"], r["pebbles"], ", level up!" if int(r["levels"]) > 0 else ""]
		_:
			_last.text = "Battle lab: pick a group of foes. Progress here is the lab's own."


## A group's lines for the blurb window: its foes (name and health) and whether it can be run from.
func _group_blurb(id: String) -> String:
	var g := BattleData.group(id)
	var lines: PackedStringArray = []
	var total_exp := 0
	for fid: String in g["foes"]:
		var f := BattleData.foe(fid)
		lines.append("%s (HP %d)" % [f["name"], f["hp"]])
		total_exp += int(f["rewards"]["exp"])
	var first := BattleData.foe(g["foes"][0])
	var about := String(first["blurb"]) if (g["foes"] as Array).size() == 1 else String(g.get("intro", ""))
	return "%s\n%s   EXP %d%s" % [about, ", ".join(lines), total_exp,
			"" if g.get("can_run", true) else "   (no running)"]


func _build() -> void:
	var bg := Sprite2D.new()
	bg.texture = BG
	bg.position = Vector2(960, 540)
	bg.scale = Vector2.ONE * 1.04
	bg.modulate = Color(0.45, 0.48, 0.5)
	add_child(bg)
	var ui := CanvasLayer.new()
	add_child(ui)

	var head := BattleWindow.make(Vector2(60, 30), Vector2(1800, 90))
	ui.add_child(head)
	_last = BattleWindow.text(head, Vector2(36, 20), "", 38)

	var rows := mini(_row_count(), VISIBLE)
	_list = BattleWindow.make(Vector2(60, 150), Vector2(620, 40 + rows * ROW))
	ui.add_child(_list)
	for i in rows:
		_rows.append(BattleWindow.text(_list, Vector2(70, 14 + i * ROW), "", 38))
	_cursor = LitArm.new()
	_list.add_child(_cursor)

	var about := BattleWindow.make(Vector2(60, 810), Vector2(1800, 130))
	ui.add_child(about)
	_blurb = BattleWindow.text(about, Vector2(36, 18), "", 34)

	var pip := BattleWindow.make(Vector2(720, 150), Vector2(560, 400))
	ui.add_child(pip)
	BattleWindow.text(pip, Vector2(36, 24), "Pip", 48)
	_stats = BattleWindow.text(pip, Vector2(36, 96), "", 34)
	_bar = BattleBar.make(pip, Vector2(40, 290), 360, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15), 12)
	_bar.snap = true
	var hint := BattleWindow.text(pip, Vector2(36, 320), "Progress here is the lab's own.", 28)
	hint.add_theme_color_override("font_color", PALE)

	var bag := BattleWindow.make(Vector2(1320, 150), Vector2(540, 400))
	ui.add_child(bag)
	_bag = BattleWindow.text(bag, Vector2(36, 24), "", 32)

	var keys := BattleWindow.make(Vector2(60, 960), Vector2(1800, 80))
	ui.add_child(keys)
	var help := BattleWindow.text(keys, Vector2(36, 16), "Up / down to pick   ·   A to fight   ·   In battle: R1 feeds Firefly, L1 runs", 32)
	help.add_theme_color_override("font_color", PALE)
