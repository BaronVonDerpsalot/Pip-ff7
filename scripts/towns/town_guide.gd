class_name TownGuide
extends Node3D
## Where to go in a town of Tidesend (29 Dec review): a gold mark over whoever or whatever the quest wants next, the same mark on the minimap and map, a
## small gold arrow ahead of Pip while that mark is out of the picture, and, for something he has to find, Firefly's glow running hotter and colder: the
## mark only gets him close. It also names the story's people on the map, so they can be found. The town says what is wanted (`quest.targets()`, the same
## steps as its strip); how-to: docs/recipes/divide-quest.md.

const NEAR_ENOUGH := 16.0     ## metres: from here the mark for a hidden thing goes, and Firefly takes over
const ON_IT := 2.0            ## where she is at her hottest
const ROUGH := 8.0            ## how far off the thing itself a hidden thing's mark stands
const ARROW_AHEAD := 2.4
const ARROW_LIFT := 0.3
const KINDS := {"give": 0, "step": 1, "item": 2, "talk": 3}
## Who the map names: the story's people, wherever they are just now.
const PEOPLE := {"tad": "Tad", "archduke": "The Archduke", "duchess": "The Duchess", "tolliver": "Mr Tolliver", "nettle": "Nettle",
		"dilly": "Dilly", "posy": "Posy", "biff": "Biff", "tuck": "Mrs Tuck", "cuthbert": "Cuthbert"}

var town: Node3D
var folk: DivideFolk
var quest: DivideQuest
var markers: Array[Dictionary] = []   ## for the map: {pos (Vector2), kind, quest, target, text, district}
var people: Array[Dictionary] = []    ## for the map: {pos (Vector2), name}
var heat := -1.0                      ## how close the hidden thing is, 0 to 1; under 0 when he isn't hunting

var _marks: Array[MeshInstance3D] = []
var _arrow: MeshInstance3D
var _goal := Vector3.INF
var _tick := 0.0
var _shown: Array[Dictionary] = []


func _init(for_town: Node3D, with_folk: DivideFolk, with_quest: DivideQuest) -> void:
	town = for_town
	folk = with_folk
	quest = with_quest
	name = "TownGuide"


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/quest_mark.gdshader")
	mat.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY
	var quad := QuadMesh.new()
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		mi.visible = false
		add_child(mi)
		_marks.append(mi)
	_arrow = MeshInstance3D.new()
	_arrow.mesh = QuestGuide._arrow_mesh()
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.vertex_color_use_as_albedo = true
	am.vertex_color_is_srgb = true
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arrow.material_override = am
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)


## A hidden thing's mark: near it but not on it, the same place every time.
static func rough(at: Vector3, id: String) -> Vector3:
	return at + Vector3(ROUGH, 0, 0).rotated(Vector3.UP, float(hash(id) % 628) / 100.0)


## What the strip adds while he hunts.
func words() -> String:
	if heat < 0.0:
		return ""
	return "Firefly glows " + ("cold" if heat < 0.3 else "warm" if heat < 0.6 else "hot" if heat < 0.85 else "white hot!")


func _busy() -> bool:
	return folk.talking or folk.away or bool(town.get("held")) or bool(town.get("asleep"))


## Looks again at what is wanted and where everybody is.
func refresh() -> void:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	_shown = []
	markers = []
	heat = -1.0
	_goal = Vector3.INF
	var best := INF
	for t: Dictionary in quest.targets():
		var at: Vector3 = t["at"]
		var d := pip.distance_to(at)
		var shown := t.duplicate()
		if t.get("hunt", false):
			if d < NEAR_ENOUGH:
				heat = maxf(heat, clampf((NEAR_ENOUGH - d) / (NEAR_ENOUGH - ON_IT), 0.0, 1.0))
				continue
			shown["at"] = rough(at, t["id"])
			d = pip.distance_to(shown["at"])
		_shown.append(shown)
		if d < best and not t.get("side", false):
			best = d
			_goal = shown["at"]
	var told := false
	_shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return not a.get("side", false) and b.get("side", false))
	for t in _shown:
		var at: Vector3 = t["at"]
		var side: bool = t.get("side", false)
		var text := "" if told and not side else "Posy's cart" if t["id"] == "posy" else "Tad's garage" if t["id"] == "garage" else quest.next_step()
		told = told or not side
		markers.append({"pos": Vector2(at.x, at.z), "kind": t["kind"], "quest": "divide", "target": t["id"], "text": text, "district": "divide"})
	people = []
	for id: String in PEOPLE:
		var n := folk.who(id)
		if n.is_empty() or n.has("gone"):
			continue
		var p: Vector3 = (n["body"] as Node3D).position
		people.append({"pos": Vector2(p.x, p.z), "name": PEOPLE[id]})


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		refresh()
	var hide := _busy()
	var cam := town.get("cam") as Camera3D
	for i in _marks.size():
		var mi := _marks[i]
		mi.visible = not hide and i < _shown.size()
		if not mi.visible:
			continue
		var t := _shown[i]
		var at: Vector3 = t["at"]
		mi.position = at + Vector3.UP * float(t.get("lift", 2.3))
		mi.set_instance_shader_parameter("kind", KINDS[t["kind"]])
		mi.set_instance_shader_parameter("world_size", 0.85 if t.get("side", false) else 1.25)
		mi.set_instance_shader_parameter("strength", 1.0)
	_glow(hide)
	_place_arrow(cam, hide)


## Cold and blue and slow far off, red and quick on top of it.
func _glow(hide: bool) -> void:
	var f := folk.firefly
	f.heat = -1.0 if hide else heat
	if f.heat >= 0.0:
		f.glow = lerpf(FireflyFollower.GLOW_REST * 0.7, FireflyFollower.GLOW_FLARE, heat)
	elif not hide:
		f.glow = FireflyFollower.GLOW_REST


func _place_arrow(cam: Camera3D, hide: bool) -> void:
	_arrow.visible = false
	var pip := town.get("pip") as Node3D
	if hide or cam == null or _goal == Vector3.INF:
		return
	var to := Vector2(_goal.x - pip.position.x, _goal.z - pip.position.z)
	if to.length() < 5.0 or (to.length() < 40.0 and cam.is_position_in_frustum(town.to_global(_goal + Vector3.UP * 2.0))):
		return
	var dir := to.normalized()
	_arrow.rotation.y = lerp_angle(_arrow.rotation.y, atan2(dir.x, dir.y), minf(1.0, get_process_delta_time() * 6.0))
	var ahead := Vector2(sin(_arrow.rotation.y), cos(_arrow.rotation.y)) * (ARROW_AHEAD + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	_arrow.position = Vector3(pip.position.x + ahead.x, pip.position.y + ARROW_LIFT, pip.position.z + ahead.y)
	_arrow.visible = true
