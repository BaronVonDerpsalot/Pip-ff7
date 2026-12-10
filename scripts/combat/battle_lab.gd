class_name BattleLab
extends Node2D
## The battle lab (scenes/combat/battle_lab.tscn), a trial in Later: Combat: the one place battle depth is on.
## Pick a foe and the screen swirls into the spike's battle (TurnFight) against it, with the extra fart (Snoozer),
## the extra item (Pond mint), Sleepy, Stinky and Hypnotised on both sides, and the victory screen. It comes back
## here afterwards, where Pip's level, EXP, pebbles, bag and keepsakes carry over for the run (nothing is saved).
## The combat spike screen and the battle run on their own (F6) are untouched: battle depth is off there.
##
## Pad first: up and down pick, A (`talk`) fights or resets, B (`combat_back`, Esc) does nothing here.

const BG := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
const WHITE := Color(0.97, 0.97, 1.0)
const GREY := Color(0.55, 0.57, 0.68)
const GOLD := Color(1.0, 0.86, 0.35)
const PALE := Color(0.6, 0.8, 1.0)
const ROW := 74.0

var cursor := 0
var _rows: Array[Label] = []
var _blurb: Label
var _cursor: Label
var _stats: Label
var _bar: BattleBar
var _bag: Label
var _last: Label
var _going := false


func _ready() -> void:
	Combat.ensure_actions()
	Combat.fill_bag()
	# Coming back from a lab fight: it's over, so the spike screen won't think it's owed a result.
	Combat.return_to = ""
	_build()
	_show()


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
		cursor = wrapi(cursor + step, 0, Combat.FOE_ORDER.size() + 1)
		_show()
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		if cursor < Combat.FOE_ORDER.size():
			fight(Combat.FOE_ORDER[cursor])
		else:
			Combat.reset_progress()
			_show()


## Swirls into a battle with battle depth on, against `id` (a key of Combat.FOES), and back here after.
func fight(id: String) -> void:
	_going = true
	Combat.depth = true
	Combat.encounter = id
	Combat.return_to = scene_file_path
	Combat.rumble(0.3, 0.6, 0.2)
	ScreenChanger.go(Combat.TURN_SCENE, &"", ScreenChanger.Style.MURK_SWIRL)


func _show() -> void:
	for i in _rows.size():
		_rows[i].add_theme_color_override("font_color", GOLD if i == cursor else WHITE)
	_cursor.position = Vector2(18, 22 + cursor * ROW)
	if cursor < Combat.FOE_ORDER.size():
		var f: Dictionary = Combat.FOES[Combat.FOE_ORDER[cursor]]
		_blurb.text = "%s\nHP %d   EXP %d   Pebbles %d" % [f["blurb"], f["hp"], f["exp"], f["pebbles"]]
	else:
		_blurb.text = "Back to level 1, an empty purse and the starting bag."
	var into := Combat.exp_into_level()
	var need := Combat.exp_for(Combat.level)
	_stats.text = "Lv %d\nHP %d   GP %d\nEXP %d   (%d to next)\nPebbles %d" % [Combat.level, Combat.max_hp(),
			Combat.max_gp(), Combat.exp_total, need - into, Combat.pebbles]
	_bar.fraction = float(into) / need
	var bag: PackedStringArray = []
	for id: String in Combat.bag:
		bag.append("%s ×%d" % [Combat.item_name(id), Combat.bag[id]])
	var keep: PackedStringArray = []
	for k: String in Combat.keepsakes:
		keep.append("%s ×%d" % [k, Combat.keepsakes[k]])
	_bag.text = "Bag\n" + "\n".join(bag) + ("\n\nKeepsakes\n" + "\n".join(keep) if not keep.is_empty() else "")
	var r := Combat.last_rewards
	if r.is_empty():
		_last.text = "Battle lab: pick a foe. Battle depth is on only for fights started here."
	else:
		match String(r.get("result", "")):
			"lost":
				_last.text = "Last fight: the %s won. Pip's fine, just pooped." % String(r["foe"]).to_lower()
			"freed":
				_last.text = "Last fight: freed the %s! +%d EXP" % [String(r["foe"]).to_lower(), r["exp"]]
			_:
				_last.text = "Last fight: beat the %s. +%d EXP, +%d pebbles%s" % [String(r["foe"]).to_lower(),
						r["exp"], r["pebbles"], ", level up!" if int(r.get("levels", 0)) > 0 else ""]


func _build() -> void:
	var bg := Sprite2D.new()
	bg.texture = BG
	bg.position = Vector2(960, 540)
	bg.scale = Vector2.ONE * 1.04
	bg.modulate = Color(0.45, 0.48, 0.5)
	add_child(bg)
	var ui := CanvasLayer.new()
	add_child(ui)

	var head := BattleWindow.make(Vector2(60, 40), Vector2(1800, 90))
	ui.add_child(head)
	_last = BattleWindow.text(head, Vector2(36, 20), "", 38)

	var list := BattleWindow.make(Vector2(60, 160), Vector2(620, 40 + (Combat.FOE_ORDER.size() + 1) * ROW))
	ui.add_child(list)
	for i in Combat.FOE_ORDER.size():
		var f: Dictionary = Combat.FOES[Combat.FOE_ORDER[i]]
		_rows.append(BattleWindow.text(list, Vector2(70, 18 + i * ROW), f["name"], 44))
	_rows.append(BattleWindow.text(list, Vector2(70, 18 + Combat.FOE_ORDER.size() * ROW), "Start the run over", 40))
	_cursor = BattleWindow.text(list, Vector2.ZERO, "▶", 42)
	_cursor.add_theme_color_override("font_color", GOLD)

	var about := BattleWindow.make(Vector2(60, 640), Vector2(1100, 150))
	ui.add_child(about)
	_blurb = BattleWindow.text(about, Vector2(36, 24), "", 34)

	var pip := BattleWindow.make(Vector2(720, 160), Vector2(440, 450))
	ui.add_child(pip)
	BattleWindow.text(pip, Vector2(36, 24), "Pip", 48)
	_stats = BattleWindow.text(pip, Vector2(36, 100), "", 34)
	_bar = BattleBar.make(pip, Vector2(40, 330), 360, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15), 12)
	_bar.snap = true
	var hint := BattleWindow.text(pip, Vector2(36, 370), "Rewards carry over\nfor this run only.", 28)
	hint.add_theme_color_override("font_color", PALE)

	var bag := BattleWindow.make(Vector2(1200, 160), Vector2(660, 630))
	ui.add_child(bag)
	_bag = BattleWindow.text(bag, Vector2(36, 24), "", 34)

	var keys := BattleWindow.make(Vector2(60, 830), Vector2(1800, 80))
	ui.add_child(keys)
	var help := BattleWindow.text(keys, Vector2(36, 16), "Up / down to pick   ·   A to fight   ·   In battle: Fart → Snoozer, Item → Pond mint", 32)
	help.add_theme_color_override("font_color", PALE)
