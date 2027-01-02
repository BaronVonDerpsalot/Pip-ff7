class_name BellLight
extends MeshInstance3D
## You can see the bell ring (docs/plans/quay-story.md, "The visual surprises"): a ring of gold runs out over the rooftops, and as it goes by each
## house its roof bell tinkles and its light jumps. `ring` sets it off. It costs nothing between rings: the card over the screen is hidden.

const LOOK := preload("res://scripts/towns/bell_light.gdshader")
const FAST := 26.0           ## metres a second
const FAR := 230.0
const TINKLES: Array[float] = [1.0, 1.12, 1.26, 1.5, 1.68, 2.0]   ## a scale that can't sound wrong
const HEARD := 70.0          ## a roof bell further from him than this only shines

signal passed(house: Dictionary)

var town: Node3D
var out := -1.0              ## how far it has got; under 0, none is out
var _paint := ShaderMaterial.new()
var _houses: Array[Dictionary] = []   ## {at, off, done, glow}
var _halo: QuadMesh


func _init(for_town: Node3D, bells: Array[Vector3]) -> void:
	town = for_town
	name = "BellLight"
	var card := QuadMesh.new()
	card.size = Vector2(2, 2)
	mesh = card
	_paint.shader = LOOK
	_paint.render_priority = 20
	material_override = _paint
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	_halo = PlankHouses.halo()
	for b in bells:
		_houses.append({"at": b, "off": 0.0, "done": true, "glow": null})


func ring(from: Vector3, strength := 1.0) -> void:
	out = 0.0
	visible = true
	_paint.set_shader_parameter("from", from)
	_paint.set_shader_parameter("strength", strength)
	_paint.set_shader_parameter("r", 0.0)
	for h in _houses:
		h["off"] = Vector2(h["at"].x - from.x, h["at"].z - from.z).length()
		h["done"] = false


func _process(delta: float) -> void:
	if out < 0.0:
		return
	out += FAST * delta * (1.0 + out / FAR)
	_paint.set_shader_parameter("r", out)
	for h in _houses:
		if not h["done"] and out > float(h["off"]):
			h["done"] = true
			_answer(h)
	if out > FAR:
		out = -1.0
		visible = false


## Its own little bell, and a light in the window that wasn't there a moment ago.
func _answer(h: Dictionary) -> void:
	passed.emit(h)
	var at: Vector3 = h["at"]
	var pip: Node3D = town.get("pip")
	var sounds := town.get("sounds") as PlaceSounds
	if sounds != null and at.distance_to(pip.position) < HEARD:
		sounds.call_out("res://assets/audio/pokes/ting.ogg", at, -13.0, TINKLES[posmod(roundi(at.x * 3.0 + at.z), TINKLES.size())])
	var glow := MeshInstance3D.new()
	glow.mesh = _halo
	glow.position = at
	glow.scale = Vector3.ONE * 0.2
	add_child(glow)
	glow.top_level = true
	glow.position = at
	var up := glow.create_tween()
	up.tween_property(glow, "scale", Vector3.ONE * 1.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(glow, "scale", Vector3.ONE * 1.1, 1.6)
	up.tween_property(glow, "scale", Vector3.ONE * 0.01, 1.4)
	up.tween_callback(glow.queue_free)
