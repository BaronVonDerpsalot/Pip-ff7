class_name CombatSpike
extends Node
## The combat spike's exploration side (side-track spike, throwaway): lives on scenes/combat/combat_spike.tscn,
## the marsh painting with Pip and a murk blob wandering about. Walk into the blob and the fight is handed to the
## module `mode` picks (Combat): an action fight in place, or the turn-based battle scene and back.
## Y (`combat_swap`, Tab) flips the mode between fights, so both can be played in one go.

## Which way the first fight goes. After that the Y button's choice holds until the game is closed.
@export var mode := Combat.Mode.ACTION
## How close Pip must get to the blob to start a fight, in Pip-heights along the ground.
@export var engage_range := 1.3
## Seconds after a fight before the blob can start another.
@export var grace := 2.5

static var _mode_set := false

var screen: Screen
var pip: Pip
var foe: CombatFoe
var fight: ActionFight
var _wait := 0.0
var _pip_start := Vector2.ZERO
var _handing_off := false
var _label: Label
var _result: Label


func _ready() -> void:
	Combat.ensure_actions()
	if not _mode_set:
		Combat.mode = mode
		_mode_set = true
	screen = get_parent() as Screen
	pip = screen.get_node("World/Pip") as Pip
	foe = screen.get_node("World/Foe") as CombatFoe
	_pip_start = pip.position
	_build_hud()
	if Combat.return_to == screen.scene_file_path:
		# Back from the battle scene: Pip where he was, the blob home again (beaten or not), a moment's peace.
		pip.position = Combat.return_at
		Combat.return_to = ""
		_wait = grace
		_show_result(Combat.last_result)
		if Combat.last_result == "lost":
			pip.position = _pip_start


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("combat_swap") and not event.is_echo() and fight == null and not _handing_off:
		get_viewport().set_input_as_handled()
		Combat.mode = Combat.Mode.TURN_BASED if Combat.mode == Combat.Mode.ACTION else Combat.Mode.ACTION
		_update_label()


func _process(delta: float) -> void:
	_wait -= delta
	if fight != null or _handing_off or _wait > 0.0 or ScreenChanger.busy or not foe.visible:
		return
	if Combat.ground_distance(screen, pip.position, foe.position, pip.vertical_factor) <= engage_range:
		start_fight()


## Hands the fight to the module the mode picks.
func start_fight() -> void:
	_label.visible = false
	if Combat.mode == Combat.Mode.ACTION:
		fight = ActionFight.new()
		fight.name = "ActionFight"
		fight.screen = screen
		fight.pip = pip
		fight.foe = foe
		fight.ended.connect(_on_action_ended)
		add_child(fight)
		return
	_handing_off = true
	foe.fighting = true
	pip.talking = true
	Combat.return_to = screen.scene_file_path
	# He comes back a step away from where the blob was, so the fight doesn't start again at once.
	var away := (pip.position - foe.position)
	Combat.return_at = pip.position + away.normalized() * screen.height_at(pip.position.y) * 1.0
	if not screen.is_walkable(Combat.return_at):
		Combat.return_at = pip.position
	foe.flash(Color(2.0, 0.55, 0.45), 0.4)
	Combat.rumble(0.3, 0.6, 0.2)
	ScreenChanger.go(Combat.TURN_SCENE, &"")


func _on_action_ended(result: String) -> void:
	fight = null
	_wait = grace
	if result == "lost":
		pip.position = _pip_start
	foe.reset()
	_show_result(result)
	_label.visible = true


func _show_result(result: String) -> void:
	if result == "":
		return
	_result.text = "Won! The blob comes back for another go." if result == "won" else "Lost. Pip's back at the start; the blob's waiting."
	_result.visible = true
	_result.modulate.a = 1.0
	var t := _result.create_tween()
	t.tween_interval(2.0)
	t.tween_property(_result, "modulate:a", 0.0, 0.8)


func _update_label() -> void:
	_label.text = "Combat spike: %s   (Y / Tab swaps)   Walk into the murk blob to fight" % Combat.mode_name()


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	_label = _make_label(hud, Vector2(0, 28), 34)
	_result = _make_label(hud, Vector2(0, 90), 34)
	_result.visible = false
	_update_label()


func _make_label(hud: CanvasLayer, at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = Vector2(1920, 50)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
	label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	label.add_theme_constant_override("outline_size", 12)
	hud.add_child(label)
	return label
