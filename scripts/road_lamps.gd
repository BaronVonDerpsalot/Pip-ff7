class_name RoadLamps
extends Node3D
## The lamps along a road the story keeps dark (THE-240): unlit until their check passes (the street's `lamps_need` in the
## district data, e.g. "flag:wickwater_done"), then they catch one after another from the near end and stay lit. A lit lamp
## has to read by day as well as at dusk, so it is a bright bulb, a halo that faces the camera and a pool on the ground, plus one
## shadowless light. If the check already passes when the road loads (a saved game), they are simply lit.
##
## The district builds the posts and calls `add_lamp` for each, near end first, then `begin`. A cutscene can call
## `light_up` itself: `get_tree().call_group(RoadLamps.GROUP, "light_up")`.

const GROUP := &"road_lamps"
const GLOW := preload("res://scripts/kit_glow.gdshader")
const POOL := preload("res://scripts/fairy_pool.gdshader")
const WARM := Color("ffb868")
const DARK_BULB := Color("4a4540")
const LIT_BULB := Color("ffe2a8")
const BETWEEN := 0.32   # seconds from one lamp to the next
const HURRY := 0.94     # each wait is this much of the one before: they run away down the road
const CATCH := 0.45     # seconds a lamp takes to come up
const ENERGY := 2.4

var need := ""
var lit := false
var _lamps: Array[Dictionary] = []   # {"bulb": ShaderMaterial, "halo": ShaderMaterial, "pool": ShaderMaterial, "light": OmniLight3D, "level": float}
var _t := 0.0
var _poll := 0.0


func _init() -> void:
	name = "RoadLamps"
	add_to_group(GROUP)


## A lamp head at `at` (the bulb's middle) over ground at height `ground`. `bulb` is the toon material its bulb is drawn with;
## a lamp far off has none (null), and no light of its own, only its glow and its pool; `big` swells those, so it still reads.
func add_lamp(at: Vector3, ground: float, bulb: ShaderMaterial, big := 1.0) -> void:
	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = GLOW
	halo_mat.set_shader_parameter("colour", WARM)
	var quad := QuadMesh.new()
	quad.size = Vector2(3.6, 3.6) * big
	var halo := _mesh(quad, halo_mat, at)
	var pool_mat := ShaderMaterial.new()
	pool_mat.shader = POOL
	pool_mat.set_shader_parameter("colour", WARM)
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.0, 8.0) * big
	var pool := _mesh(plane, pool_mat, Vector3(at.x, ground + 0.14, at.z))
	var om: OmniLight3D = null
	if bulb != null:
		om = OmniLight3D.new()
		om.position = at
		om.omni_range = 9.0
		om.light_color = WARM
		om.shadow_enabled = false
		Quality.tune_lamp(om)
		add_child(om)
	_lamps.append({"bulb": bulb, "halo": halo_mat, "pool": pool_mat, "light": om, "nodes": [halo, pool]})
	_show(_lamps[-1], 0.0)


func _mesh(mesh: Mesh, mat: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## All lamps are in: watch for the check from now on.
func begin(check: String) -> void:
	need = check
	if QuestLog.passes(need):
		lit = true
		_t = 9999.0
		_step()


## The lamps catch, one by one from the near end.
func light_up() -> void:
	if lit:
		return
	lit = true
	_t = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if lit:
		_t += delta
		_step()
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.25
		if need != "" and QuestLog.passes(need):
			light_up()


func _step() -> void:
	var done := true
	var due := 0.0
	for i in _lamps.size():
		var k := clampf((_t - due) / CATCH, 0.0, 1.0)
		due += BETWEEN * pow(HURRY, i)
		done = done and k >= 1.0
		# a small overshoot as the flame takes
		_show(_lamps[i], k + 0.35 * sin(k * PI))
	set_process(not done)


func _show(l: Dictionary, level: float) -> void:
	var on := level > 0.001
	if l["bulb"] != null:
		(l["bulb"] as ShaderMaterial).set_shader_parameter("colour", DARK_BULB.lerp(LIT_BULB, minf(level, 1.0)))
		(l["bulb"] as ShaderMaterial).set_shader_parameter("emit", 0.9 * level)
	(l["halo"] as ShaderMaterial).set_shader_parameter("strength", 0.95 * level)
	(l["pool"] as ShaderMaterial).set_shader_parameter("strength", 0.42)
	(l["pool"] as ShaderMaterial).set_shader_parameter("level", level)
	if l["light"] != null:
		(l["light"] as OmniLight3D).light_energy = ENERGY * level
		(l["light"] as OmniLight3D).visible = on
	for n: MeshInstance3D in l["nodes"]:
		n.visible = on
