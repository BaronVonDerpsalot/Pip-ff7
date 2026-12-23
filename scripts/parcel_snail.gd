class_name ParcelSnail
extends Node3D
## A snail with a same-day parcel, crossing Wickwater for the whole game (THE-308). Each chapter of the story finds him a bit
## further on, always moving, never seen to move, with his trail behind him. He won't stop, won't be helped and won't say who it's
## for. In the last chapter he gets there first and hands it over. Words: lines/parcel_snail.txt.
## He is one of the people Pip can talk to (`standing_npcs` in district_3d.gd, so he needs no square of his own); Story3D asks
## `conversation()` what he says. Flags: `parcel_talks` counts the talks in different places, `parcel_seen` is the last place, and
## `parcel_delivered`.

const ID := "parcel_snail"
const FILE := "res://lines/parcel_snail.txt"
const MODEL := "res://assets/creatures/snail/snail_live.glb"
## Where a chapter finds him: [chapter, where (metres), which way he is off to]. He is at the last one that is open.
const PLACES: Array[Array] = [
	["", Vector2(-31.0, 206.5), Vector2(0.0, 190.0)],
	["wk_tutorial", Vector2(2.4, 160.0), Vector2(2.4, 130.0)],
	["wk_festival_prep", Vector2(2.4, 112.0), Vector2(2.4, 88.0)],
	["wk_festival", Vector2(2.4, 62.0), Vector2(2.4, 24.0)],
	["wk_visitors", Vector2(2.4, 26.0), Vector2(2.4, 0.0)],
	["wk_murk", Vector2(9.0, 13.0), Vector2(24.0, 5.0)],
	["wk_road", Vector2(285.5, 318.0), Vector2(302.0, 345.0)],
]
const MURK := 5
const LAST := 6
const TALKS := 4                 ## talks before the parcel, not counting the murk's
const AGAINS := 3
const TALL := 1.05
const PACE := 0.035              ## metres a second, flat out
const REACHES := 9.0             ## metres he gets from where a chapter finds him, however long she takes
const TRAIL := 4.0               ## metres of it already behind him
const SHOUT_FROM := 11.0
const SHOUT_TO := 3.4
const SHOUT_S := 3.2
const SHOUT_GAP := 7.0
const SHOUTS: Array[String] = ["Coming through!", "Mind your backs!", "Same-day delivery!", "Express!", "Excuse me! In a hurry!"]
const TURN := 0.005              ## radians a second: ten minutes to face the other way
const AWAKE_M := 60.0

var place := -1
var entry := {}
var _host: Node3D
var _snail := Node3D.new()
var _body: Node3D
var _parcel: Node3D
var _trail := MeshInstance3D.new()
var _slime := ImmediateMesh.new()
var _blocker := {"c": Vector2.ZERO, "r": 0.75}
var _t := 0.0
var _look := 0.0
var _home := false               ## delivered, and turning round
var _turned := 0.0
var _shout: Label3D
var _shout_t := 0.0
var _shouts := 0


static func attach(host: Node3D) -> ParcelSnail:
	var s := ParcelSnail.new()
	s.name = "ParcelSnail"
	s._host = host
	host.add_child(s)
	return s


## Which of PLACES the story has him at.
static func place_now() -> int:
	var at := 0
	for i in PLACES.size():
		if PLACES[i][0] == "" or StorySpine.is_open(PLACES[i][0]):
			at = i
	return at


## What he says next, and notes that he has said it.
static func conversation() -> String:
	var at := place_now()
	if GameState.get_flag("parcel_delivered"):
		var late := GagMeets.take("snail")
		return late if late != "" else "parcel_after"
	if at == LAST:
		GameState.set_flag("parcel_delivered", true)
		Inventory.ensure_started()
		GameState.add_item("late_letter")
		return "parcel_delivery"
	if int(GameState.get_flag("parcel_seen", -1)) == at:
		var meet := GagMeets.take("snail") if at != MURK else ""
		if meet != "":
			return meet
		var n := int(GameState.get_flag("parcel_agains", 0))
		GameState.set_flag("parcel_agains", n + 1)
		return "parcel_again_%d" % (n % AGAINS + 1)
	GameState.set_flag("parcel_seen", at)
	if at == MURK:
		return "parcel_murk"
	var talks := mini(int(GameState.get_flag("parcel_talks", 0)) + 1, TALKS)
	GameState.set_flag("parcel_talks", talks)
	return "parcel_%d" % talks


func _ready() -> void:
	add_child(_snail)
	_body = _host._creature(MODEL, Vector3.ZERO, 0.0, TALL)
	_body.reparent(_snail, false)
	var anim := _body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		SharedClips.dress(_body, anim)
		anim.play(String(anim.get_meta("walk_clip", anim.get_meta("idle_clip", ""))), -1.0, 0.45)
	_build_parcel()
	_trail.mesh = _slime
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.62, 0.86, 0.74, 0.85)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	wet.vertex_color_use_as_albedo = true
	wet.roughness = 0.12
	wet.metallic_specular = 0.9
	_trail.material_override = wet
	add_child(_trail)
	_shout = Label3D.new()
	_shout.add_to_group(&"speech")
	_shout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shout.no_depth_test = true
	_shout.font_size = 64
	_shout.pixel_size = 0.006
	_shout.outline_size = 18
	_shout.modulate = Color("fff1d0")
	_shout.outline_modulate = Color("2b2033")
	_shout.position.y = TALL + 1.15
	_shout.visible = false
	_snail.add_child(_shout)
	entry = {"pos": Vector3.ZERO, "story": ID, "who": "snail", "body": _body, "talker": self, "reach": 1.7, "stand": Vector3.ZERO}
	_host.standing_npcs.append(entry)
	_host.standing_blockers.append(_blocker)
	_move_to(place_now())


## Brown paper, string, a stamp, and a flag that says how fast he is.
func _build_parcel() -> void:
	_parcel = Node3D.new()
	_parcel.position = Vector3(0.0, TALL * 0.93, -0.16)
	_parcel.rotation_degrees = Vector3(-6.0, 8.0, 5.0)
	_snail.add_child(_parcel)
	var paper: Material = _host._mat(0, Color("a8713d"))
	var string_: Material = _host._mat(0, Color("f1e3c4"))
	_host._box(Vector3(0.56, 0.38, 0.48), paper, Vector3.ZERO, 0.0, _parcel)
	_host._box(Vector3(0.575, 0.395, 0.04), string_, Vector3(0.0, -0.005, 0.0), 0.0, _parcel, false)
	_host._box(Vector3(0.04, 0.395, 0.495), string_, Vector3(0.0, -0.005, 0.0), 0.0, _parcel, false)
	_host._box(Vector3(0.13, 0.14, 0.49), _host._mat(0, Color("c8483c")), Vector3(0.17, 0.2, 0.0), 0.0, _parcel, false)
	_host._box(Vector3(0.03, 0.75, 0.03), _host._mat(0, Color("7a5638")), Vector3(-0.17, 0.3, -0.12), 0.0, _parcel)
	_host._box(Vector3(0.62, 0.2, 0.02), _host._mat(0, Color("c8483c")), Vector3(-0.5, 0.82, -0.12), 0.0, _parcel)
	for side: float in [0.0, PI]:
		var words := Label3D.new()
		words.text = "EXPRESS"
		words.font = UIStyle.menu_font()
		words.font_size = 64
		words.outline_size = 0
		words.pixel_size = 0.0022
		words.modulate = Color("fff1d0")
		words.position = Vector3(-0.5, 0.92, -0.12 + 0.016 * cos(side))
		words.rotation.y = side
		_parcel.add_child(words)


func prompt() -> String:
	return "Express snail"


## Pip talks to him. He doesn't stop for it.
func talk(box_top: bool) -> void:
	var mid := (_snail.global_position + _host.pip_node().global_position) * 0.5 as Vector3
	var way: Vector3 = _snail.global_basis.z
	var view := BinDweller.clear_view(_host, mid, way)
	_host.set("cam_scene", {"at": mid + Vector3(0.0, 0.6, 0.0), "yaw": view.x, "pitch": deg_to_rad(14.0), "dist": view.y + 0.9})
	var conv := conversation()
	var box := DialogueBox.open(get_tree(), conv, box_top, GagMeets.file_of(conv, FILE))
	if box != null:
		box.line_shown.connect(func(i: int) -> void:
			if _parcel.visible and box.text_at(i).contains("There's a letter"):
				_hand_over())
		await box.finished
	_host.set("cam_scene", {})


func _hand_over() -> void:
	var to: Vector3 = _host.pip_node().global_position + Vector3(0.0, 0.5, 0.0)
	var from := _parcel.global_position
	var tween := create_tween()
	tween.tween_method(func(k: float) -> void:
		_parcel.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.5
		_parcel.scale = Vector3.ONE * lerpf(1.0, 0.25, k * k), 0.0, 1.0, 0.6)
	tween.tween_callback(_parcel.hide)


func _move_to(at: int) -> void:
	place = at
	_t = 0.0
	_look = 0.0
	_step(0.0)


func _step(delta: float) -> void:
	if _home:
		_turned = minf(_turned + delta * TURN, PI)
	else:
		_t += delta
	var from: Vector2 = PLACES[place][1]
	var way := ((PLACES[place][2] as Vector2) - from).normalized()
	var gone := REACHES * (1.0 - exp(-_t * PACE / REACHES))
	var p := from + way * gone
	var pos := Vector3(p.x, _host._ground_y(p.x, p.y), p.y)
	_snail.global_position = pos
	_snail.rotation.y = atan2(way.x, way.y) + _turned
	entry["pos"] = pos
	var side := way.orthogonal() * 1.7
	entry["stand"] = Vector3(p.x + side.x, 0.0, p.y + side.y)
	_blocker["c"] = p
	_draw_trail(p, way, gone + TRAIL)


## The wet stripe behind him, wandering a little and fading at its old end.
func _draw_trail(p: Vector2, way: Vector2, length: float) -> void:
	_slime.clear_surfaces()
	_slime.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := ceili(length / 0.35)
	for i in n + 1:
		var back := length * i / n
		var fixed := length - back   # so it stays where he left it
		var q := p - way * back + way.orthogonal() * sin(fixed * 1.3) * 0.07 * minf(back, 1.0)
		var half := 0.25 + 0.03 * sin(fixed * 4.0)
		var fade := clampf(1.0 - back / length, 0.0, 1.0)
		for s: float in [-1.0, 1.0]:
			var v := q + way.orthogonal() * half * s
			_slime.surface_set_normal(Vector3.UP)
			_slime.surface_set_color(Color(1.0, 1.0, 1.0, fade))
			_slime.surface_add_vertex(Vector3(v.x, _host._ground_y(v.x, v.y) + 0.05, v.y))
	_slime.surface_end()


func _process(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	var d := pip.global_position.distance_to(_snail.global_position)
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		_home = GameState.get_flag("parcel_delivered") == true and not _host._story.busy
		if _home:
			_parcel.hide()
		# he is never seen to skip ahead: only once she is well away from where he is and where he will be
		var next := place_now()
		var there: Vector2 = PLACES[next][1]
		if next != place and (d > AWAKE_M or place > next) and Vector2(pip.global_position.x, pip.global_position.z).distance_to(there) > 30.0:
			_move_to(next)
	_snail.visible = d < AWAKE_M * 1.5
	_trail.visible = _snail.visible
	if d > AWAKE_M:
		_shout.visible = false
		return
	_step(delta)
	_shout_t += delta
	var busy: bool = _host._story != null and _host._story.busy
	if _shout.visible and (_shout_t > SHOUT_S or busy or d < SHOUT_TO * 0.6):
		_shout.visible = false
		_shout_t = 0.0
	elif not _shout.visible and _shout_t > SHOUT_GAP and d < SHOUT_FROM and d > SHOUT_TO and not busy:
		_shout.text = "Parcel for Pip!" if place == LAST and not GameState.get_flag("parcel_delivered") else SHOUTS[_shouts % SHOUTS.size()]
		_shouts += 1
		_shout.visible = true
		_shout_t = 0.0

