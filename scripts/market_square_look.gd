extends "res://scripts/market_square_3d.gd"
## THE-177 look spike: the Market Square probe taken toward the target look. Same layout and camera as the probe, but
## with Meshy buildings (assets/town3d), a painted cobble ground texture and a painted skybox. Run
## scenes/market_square_look.tscn. Flags after --: the probe's (--shot=, --cam=, --light=, --paint, --fps) plus
## --kenney (old Kenney houses and stalls, for a side by side).

const B := "res://assets/town3d/"
const COBBLE_PAINT := preload("res://assets/generated/the177_tile_cobble.png")
const SKY_PAINT := preload("res://assets/generated/the177_sky.png")
const BUILDINGS := ["house_a", "house_b", "shop", "inn", "house_a", "house_b"]
var _use_kenney := false


func _ready() -> void:
	_use_kenney = OS.get_cmdline_user_args().has("--kenney")
	super._ready()
	if not _use_kenney:
		var psky := PanoramaSkyMaterial.new()
		psky.panorama = SKY_PAINT
		_env.sky.sky_material = psky
		_env.fog_enabled = false
		_apply_light(_light_name)


func _apply_light(name_: String) -> void:
	super._apply_light(name_)
	if not _use_kenney and _env != null:
		# the painted sky carries its own colours; dim it toward dusk and keep the fog off
		var k: float = {"day": 1.0, "golden": 0.85, "dusk": 0.45}[name_]
		if _env.sky.sky_material is PanoramaSkyMaterial:
			(_env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = k


func _spec_paving_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("kind", 8)
	m.set_shader_parameter("ground_tex", COBBLE_PAINT)
	m.set_shader_parameter("colour", Color(1.05, 1.0, 0.95))
	m.set_shader_parameter("pattern", 5.0)
	return m


func _build_spec_pieces() -> void:
	super._build_spec_pieces()
	if _use_kenney:
		return
	# repave the plaza and the roads with the painted cobble (the probe's pieces sit just under these)
	for b: Dictionary in _spec["boxes"]:
		if b["role"] == "paving":
			var p := _cyl(float(b["w"]) + 1.0, 0.12, _spec_paving_mat(), Vector3(0, 0.0, 0), null, false, 48)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif b["role"] == "path":
			var r := _box(Vector3(float(b["w"]), 0.12, float(b["d"])), _spec_paving_mat(), Vector3(b["x"], 0.0, b["z"]), b["yaw"], null, false)
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _face_centre_yaw(pos: Vector3) -> float:
	# the model's front is +Z; turn it to look at the square's centre
	return rad_to_deg(atan2(-pos.x, -pos.z))


var _house_n := 0


func _house(b: Dictionary) -> void:
	if _use_kenney:
		super._house(b)
		return
	var pos := Vector3(b["x"], 0.0, b["z"])
	var w: float = b["w"]
	var name_: String = BUILDINGS[_house_n % BUILDINGS.size()]
	_house_n += 1
	var width := clampf(w * 1.35, 5.5, 8.5)
	var holder := _piece(B + name_ + ".glb", pos, _face_centre_yaw(pos), width, 0.0, Color.WHITE, 0.035)
	holder.name = "Building_" + name_
	_blockers.append({"c": Vector2(pos.x, pos.z), "hx": width / 2.0 + 0.4, "hz": width / 2.0 * 0.8 + 0.4, "yaw": _face_centre_yaw(pos)})


func _stall(b: Dictionary) -> void:
	if _use_kenney:
		super._stall(b)
		return
	var pos := Vector3(b["x"], 0.0, b["z"])
	_piece(B + "stall.glb", pos, _face_centre_yaw(pos), 3.1, 0.0, Color.WHITE, 0.03)
	_blockers.append({"c": Vector2(pos.x, pos.z), "r": 1.6})
	_people.append({"stall_at": pos, "yaw": _face_centre_yaw(pos)})
