class_name ShyStatue
extends Node3D
## The statue in Hall Square (THE-308): Alderman Stoop, who stood for them all and would quite like to sit down. He never moves while
## Pip can see him. Every time Pip has had a look at him and then looks somewhere else, he does: he turns round, sits
## and nods off, goes out. At last Pip looks back too soon and finds him in the middle of his lunch. Once they have had a word about it he
## only rests, since Pip knows. Placed by "statue" in NewModels.EXTRAS. Words: lines/statue.txt; the remarks: lines/road_chat.txt.
## Flags: `statue_step` is how far he has got (STEPS), `statue_met` once he has spoken.

const ID := "shy_statue"
const FILE := "res://lines/statue.txt"
const TALL := 1.95
const TOP := 1.05               ## metres up to where he stands
const HALF := 0.62              ## of the plinth, across
const SEAT := 0.52              ## how high the sitting clips sit
const LOOKED := 0.7             ## seconds Pip must have had him in view for it to count
const AWAY := 0.9               ## and then not
const NEAR := 26.0              ## metres from which looking counts
const FAR := 48.0               ## and beyond which nobody could tell
const CHEWS := 1.5              ## seconds before he notices he is being watched
const LUNCH := 4
## Clip, how far through it (0 to 1), turned round by (degrees), sitting, in.
const STEPS: Array = [
	["victory", 0.5, 0.0, false, true],
	["victory", 0.5, 180.0, false, true],
	["sit_doze", 0.5, 0.0, true, true],
	["idle", 0.3, 0.0, false, false],
	["sit_drink", 0.26, 0.0, true, true],
]
## What he gets up to once Pip knows.
const RESTS: Array = [["wave", 0.4, 0.0, false, true], ["sit_drink", 0.5, 0.0, true, true], ["victory", 0.5, 0.0, false, true], ["dance_swing", 0.3, 0.0, false, true],
	["sit_doze", 0.5, 0.0, true, true], ["scratch", 0.5, 12.0, false, true]]
const REMARKS := {1: "statue_turned", 2: "statue_sat", 3: "statue_gone"}

var frozen := true
var _host: Node3D
var _him := KitCreature.new()
var _card: Node3D
var _lunch := Node3D.new()
var _seen_for := 0.0
var _unseen_for := 0.0
var _caught := false
var _talking := false


static func attach(host: Node3D, at: Vector3, yaw: float) -> ShyStatue:
	var s := ShyStatue.new()
	s.name = "ShyStatue"
	s._host = host
	s.position = at
	s.rotation.y = yaw
	host.add_child(s)
	return s


static func step() -> int:
	return int(GameState.get_flag("statue_step", 0))


static func met() -> bool:
	return GameState.get_flag("statue_met") == true


func _ready() -> void:
	var stone: Material = _host._mat(0, Color("a3a79b"))
	var dark: Material = _host._mat(0, Color("83887d"))
	_host._box(Vector3(HALF * 2.0 + 0.5, 0.2, HALF * 2.0 + 0.5), dark, Vector3.ZERO, 0.0, self)
	_host._box(Vector3(HALF * 2.0, TOP - 0.32, HALF * 2.0), stone, Vector3(0.0, 0.2, 0.0), 0.0, self)
	_host._box(Vector3(HALF * 2.0 + 0.2, 0.12, HALF * 2.0 + 0.2), dark, Vector3(0.0, TOP - 0.12, 0.0), 0.0, self)
	_host._box(Vector3(0.84, 0.36, 0.05), _host._mat(0, Color("c79a4b")), Vector3(0.0, 0.4, HALF + 0.01), 0.0, self)
	var name_ := Label3D.new()
	name_.text = "ALDERMAN STOOP\nHE STOOD FOR US ALL"
	name_.font_size = 48
	name_.pixel_size = 0.0013
	name_.outline_size = 0
	name_.modulate = Color("4a3216")
	name_.position = Vector3(0.0, 0.58, HALF + 0.04)
	add_child(name_)
	_him.creature = "frog_slim"
	_him.skin = "stone"
	_him.brightness = 1.2
	_him.height = TALL
	_him.walking = true
	add_child(_him)
	_card = Node3D.new()
	_card.position = Vector3(0.0, TOP, 0.1)
	_card.rotation = Vector3(-0.2, 0.15, 0.0)
	add_child(_card)
	_host._box(Vector3(0.62, 0.42, 0.03), _host._mat(0, Color("f2e8cc")), Vector3.ZERO, 0.0, _card)
	var note := Label3D.new()
	note.text = "BACK IN\nFIVE MINUTES"
	note.font_size = 48
	note.pixel_size = 0.0017
	note.outline_size = 0
	note.modulate = Color("3a2a20")
	note.position = Vector3(0.0, 0.21, 0.025)
	_card.add_child(note)
	_make_lunch()
	_pose.call_deferred()   # once the district has put him where he goes


## A sandwich, cut corner to corner, with something green in it.
func _make_lunch() -> void:
	add_child(_lunch)
	for layer: Array in [[0.0, 0.05, "b98a55"], [0.05, 0.03, "6fae4a"], [0.08, 0.05, "b98a55"]]:
		var half := PrismMesh.new()
		half.size = Vector3(0.4 if layer[2] != "6fae4a" else 0.48, 0.25, layer[1])
		_host._shape(half, _host._mat(0, Color(layer[2])), Vector3(0.0, 0.0, float(layer[0]) - 0.065), 0.0, _lunch, false, 0.012)


func _now() -> Array:
	return RESTS[step() % RESTS.size()] if met() else STEPS[mini(step(), LUNCH)]


func _pose() -> void:
	var p := _now()
	var sits: bool = p[3]
	_him.visible = p[4]
	_card.visible = not p[4]
	_him.position = Vector3(0.0, TOP - (SEAT if sits else 0.0), HALF + 0.12 if sits else 0.0)
	_him.rotation.y = deg_to_rad(p[2])
	_him.play_clip(p[0], 0.0, 0.0, 0.0)
	_him.play_clip(p[0], 0.0, _him.clip_length() * float(p[1]), 0.0)
	frozen = true
	_caught = false
	_lunch.visible = String(p[0]) == "sit_drink"
	if _lunch.visible and not met():   # in the middle of it, until he sees who's there
		frozen = false


## Whether any of him or his plinth is on the screen.
func in_view() -> bool:
	var cam: Camera3D = _host._cam
	if cam == null or not cam.is_inside_tree():
		return false
	var side := cam.global_basis.x * 0.9
	for up: float in [0.2, TOP, TOP + 1.0, TOP + TALL + 0.3]:
		for off: Vector3 in [Vector3.ZERO, side, -side]:
			if cam.is_position_in_frustum(global_position + Vector3.UP * up + off):
				return true
	return false


func _process(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	if _lunch.visible:
		_hold_lunch()
	if _talking or _host._interior_open or _host._int_busy:
		return
	var d := pip.global_position.distance_to(global_position)
	if d < FAR and in_view():
		_unseen_for = 0.0
		if d < NEAR:
			_seen_for += delta
			if not frozen:
				_him.clip_speed = 1.5
				if _seen_for > CHEWS:
					_freeze()
			if _seen_for > LOOKED and not met() and REMARKS.has(step()) and not _host._story.busy and _host.free_to_chat():
				if not GameState.get_flag(RoadChat.HEARD + REMARKS[step()]):
					_host._firefly.chat.call_chat(REMARKS[step()])
		return
	_unseen_for += delta
	if _unseen_for < AWAY:
		return
	if _seen_for >= LOOKED:
		_seen_for = 0.0
		if met() or step() < LUNCH:
			GameState.set_flag("statue_step", step() + 1)
			_pose()
		elif _caught:   # he can't believe he got away with it
			_pose()
	elif d > NEAR:
		_seen_for = 0.0


## Seen. He stops with it halfway to his mouth, and looks like a statue as hard as he can.
func _freeze() -> void:
	frozen = true
	_caught = true
	_him.clip_speed = 0.0


func _hold_lunch() -> void:
	var bone := _him._skeleton
	if bone == null:
		return
	var hand := bone.find_bone("RightHand")
	if hand < 0:
		return
	var at := bone.global_transform * bone.get_bone_global_pose(hand).origin
	var held := _him.to_local(at)   # his face is a good deal longer than the person's this was made for
	_lunch.position = _him.transform * Vector3(held.x, held.y - 0.05, 0.4)
	_lunch.rotation = Vector3(0.0, 0.35, PI + 0.3)


# --- Talking --------------------------------------------------------------------------------------------------

func prompt() -> String:
	return "Statue" if _now()[4] else "Plinth"


func conversation() -> String:
	if met():
		var n := int(GameState.get_flag("statue_after", 0))
		var meet := GagMeets.take("statue") if n > 0 else ""
		if meet != "":
			return meet
		GameState.set_flag("statue_after", n + 1)
		return "statue_after_%d" % (n % 3 + 1)
	return "statue_%d" % mini(step(), LUNCH)


func talk(box_top: bool) -> void:
	_talking = true
	if not frozen:
		_freeze()
	var conv := conversation()
	var pip: Node3D = _host.pip_node()
	var mid := global_position.lerp(pip.global_position, 0.4)
	var way := ((pip.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	var view := BinDweller.clear_view(_host, mid, way)
	_host.set("cam_scene", {"at": mid + Vector3(0.0, 1.35, 0.0), "yaw": view.x, "pitch": deg_to_rad(9.0), "dist": minf(view.y + 1.7, 4.0)})
	var box := DialogueBox.open(get_tree(), conv, box_top, GagMeets.file_of(conv, FILE))
	if box != null:
		box.line_shown.connect(func(i: int) -> void: _on_line(box.text_at(i)))
		await box.finished
	if conv == "statue_%d" % LUNCH:
		GameState.set_flag("statue_met")
		GameState.set_flag("statue_step", 0)
		_pose()   # up he gets
	_seen_for = LOOKED   # he has certainly been looked at
	_unseen_for = 0.0
	_host.set("cam_scene", {})
	_talking = false


## The one thing he can't help.
func _on_line(text: String) -> void:
	if text.contains("wipes his chin"):
		_him.play_clip("sit_drink", 1.0, _him.clip_length() * 0.6)
		_lunch.visible = false
