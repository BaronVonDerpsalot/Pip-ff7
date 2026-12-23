extends "res://scripts/market_square_3d.gd"
## THE-177 look spike: the Market Square probe taken toward the target look. Same layout and camera as the probe, but
## with Meshy buildings (assets/town3d), a painted cobble ground texture and a painted skybox. Run
## scenes/market_square_look.tscn. Flags after --: the probe's (--shot=, --cam=, --light=, --paint, --fps) plus
## --kenney (old Kenney houses and stalls, for a side by side).

const B := "res://assets/town3d/"
const COBBLE_PAINT := preload("res://assets/generated/the177_tile_cobble.png")
const SKY_PAINT := preload("res://assets/generated/the177_sky.png")
const GRASS_TILE := preload("res://assets/look3d/ground/grass_tile.png")
const DIRT_TILE := preload("res://assets/look3d/ground/dirt_tile.png")
const FOLIAGE_SHADER := preload("res://scripts/foliage_card.gdshader")
const F := "res://assets/look3d/foliage/"
const BUILDINGS := ["house_a", "house_b", "shop", "inn", "house_a", "house_b"]
## Which way each model's door faces, in degrees added to "face the square's centre" (THE-184). Read off
## tools/town3d/facing_sheet.tscn: every Meshy building here has its door on +Z, so the offsets are 0. A future model
## whose front is on another side gets its offset here instead of a guess in the placing code.
const FRONT_YAW := {"house_a": 0.0, "house_b": 0.0, "shop": 0.0, "inn": 0.0, "stall": 0.0, "tower": 0.0}
## The clock tower: a landmark behind the north-east houses, seen above their roofs from the default view.
const TOWER_POS := Vector3(13.0, 0.0, -23.0)
const TOWER_HEIGHT := 17.0
var _use_kenney := false


func _apply_light(name_: String) -> void:
	super._apply_light(name_)
	if not _use_kenney and _env != null:
		# the painted sky carries its own colours; dim it toward dusk and keep the fog off
		var k: float = {"morning": 0.95, "day": 1.0, "afternoon": 0.95, "golden": 0.85, "dusk": 0.45, "night": 0.15}[name_]
		if _env.sky.sky_material is PanoramaSkyMaterial:
			(_env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = k


func _painted_ground_mat(tex: Texture2D, metres: float, col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("kind", 9)
	m.set_shader_parameter("ground_tex", tex)
	m.set_shader_parameter("colour", col)
	m.set_shader_parameter("pattern", metres)
	return m


## THE-181: painted grass outside and painted dirt under the square, in place of the shader's flat green and tan.
func _build_ground() -> void:
	if _use_kenney or OS.get_cmdline_user_args().has("--flat-ground"):
		super._build_ground()
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420)
	var outer := _shape(plane, _painted_ground_mat(GRASS_TILE, 7.0, Color(0.52, 0.78, 0.5)), Vector3(0, -0.04, -40), 0.0, null, false)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dirt := _cyl(30.0, 0.06, _painted_ground_mat(DIRT_TILE, 6.0, Color(0.95, 0.9, 0.85)), Vector3(0, -0.02, 0), null, false, 48)
	dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	_build_tower()
	# repave the plaza and the roads with the painted cobble (the probe's pieces sit just under these)
	for b: Dictionary in _spec["boxes"]:
		if b["role"] == "paving":
			var p := _cyl(float(b["w"]) + 1.0, 0.12, _spec_paving_mat(), Vector3(0, 0.0, 0), null, false, 48)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif b["role"] == "path":
			var r := _box(Vector3(float(b["w"]), 0.12, float(b["d"])), _spec_paving_mat(), Vector3(b["x"], 0.0, b["z"]), b["yaw"], null, false)
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _face_centre_yaw(pos: Vector3, model := "") -> float:
	# the model's front is +Z (FRONT_YAW says otherwise); turn it to look at the square's centre
	return rad_to_deg(atan2(-pos.x, -pos.z)) + float(FRONT_YAW.get(model, 0.0))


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
	var holder := _piece(B + name_ + ".glb", pos, _face_centre_yaw(pos, name_), width, 0.0, Color.WHITE, 0.035)
	holder.name = "Building_" + name_
	_blockers.append({"c": Vector2(pos.x, pos.z), "hx": width / 2.0 + 0.4, "hz": width / 2.0 * 0.8 + 0.4, "yaw": _face_centre_yaw(pos, name_)})


func _stall(b: Dictionary) -> void:
	if _use_kenney:
		super._stall(b)
		return
	var pos := Vector3(b["x"], 0.0, b["z"])
	_piece(B + "stall.glb", pos, _face_centre_yaw(pos, "stall"), 3.1, 0.0, Color.WHITE, 0.03)
	_blockers.append({"c": Vector2(pos.x, pos.z), "r": 1.6})
	_people.append({"stall_at": pos, "yaw": _face_centre_yaw(pos)})


# --- THE-182: painted foliage in place of the Kenney trees and the sphere bushes ------------------------------------------

var _card_mats := {}


func _card(name_: String, pos: Vector3, height: float, yaw := 0.0, billboard := true, tint := Color.WHITE, width_scale := 1.0) -> MeshInstance3D:
	var tex: Texture2D = load(F + name_ + ".png")
	var key := "%s|%s|%s" % [name_, billboard, tint.to_html()]
	if not _card_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = FOLIAGE_SHADER
		m.set_shader_parameter("card", tex)
		m.set_shader_parameter("billboard", billboard)
		m.set_shader_parameter("tint", tint)
		_card_mats[key] = m
	var q := QuadMesh.new()
	q.size = Vector2(height * float(tex.get_width()) / float(tex.get_height()) * width_scale, height)
	q.center_offset = Vector3(0, height / 2.0, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _card_mats[key]
	mi.position = pos
	mi.rotation_degrees.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _near_road(p: Vector2, across_max: float) -> bool:
	for ang in [0, 58, 100, 152, 212, 258, 305]:
		var dir := Vector2(sin(deg_to_rad(ang)), -cos(deg_to_rad(ang)))
		if p.dot(dir) > 0.0 and absf(p.cross(dir)) < across_max:
			return true
	return false


func _build_scenery() -> void:
	if _use_kenney:
		super._build_scenery()
		return
	var trees := ["tree_round", "tree_tall", "tree_crooked"]
	for i in 90:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(26.0, 70.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.8 - 8.0)
		if p.z > 8.0 or _near_road(Vector2(p.x, p.z), 4.0):
			continue
		var tint := Color.WHITE.lerp(Color(0.92, 1.0, 0.8), _rng.randf())
		_card(trees[_rng.randi() % trees.size()], p, _rng.randf_range(7.0, 11.0), 0.0, true, tint)
	for i in 36:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(17.5, 40.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if _near_road(Vector2(p.x, p.z), 3.4):
			continue
		_card("bush_round", p, _rng.randf_range(1.1, 2.0), 0.0, true, Color.WHITE.lerp(Color(0.9, 1.0, 0.85), _rng.randf()))
	for i in 70:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(11.0, 42.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if _near_road(Vector2(p.x, p.z), 2.6) or not _free(Vector2(p.x, p.z)):
			continue
		_card("tuft" if i % 3 != 0 else "reeds", p, _rng.randf_range(0.7, 1.4), 0.0, true)
	# the rocks and far hills stay as the probe has them
	var rocks := [T.replace("town", "models") + "rock_smallA.glb", T.replace("town", "models") + "rock_largeA.glb", T.replace("town", "models") + "rock_smallC.glb"]
	for i in 14:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(18.0, 36.0)
		_piece(rocks[i % rocks.size()], Vector3(cos(a) * r, 0, sin(a) * r), _rng.randf() * 360.0, _rng.randf_range(0.7, 1.6), 0.0, Color(0.85, 0.85, 0.9), 0.035)
	for i in 9:
		var cone := CylinderMesh.new()
		cone.top_radius = 6.0
		cone.bottom_radius = 38.0
		cone.height = _rng.randf_range(16.0, 30.0)
		cone.radial_segments = 14
		var hill := _shape(cone, _mat(0, Color("5f8f9a"), Color.WHITE, 1.0, 0.1), Vector3(-130 + i * 32.0, cone.height / 2.0 - 2.0, -165 - _rng.randf() * 30.0), 0.0, null, false)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Hedges along the roads as painted hedge cards laid along the verge, in place of the green slabs.
func _build_hedges() -> void:
	if _use_kenney:
		super._build_hedges()
		return
	for b: Dictionary in _spec["boxes"]:
		if b["role"] != "path":
			continue
		var centre := Vector2(b["x"], b["z"])
		var u := centre.normalized()
		var perp := Vector2(-u.y, u.x)
		var r := 9.5
		while r < 30.0:
			for side in [-1.0, 1.0]:
				var p: Vector2 = u * (r + 2.1) + perp * side * (float(b["w"]) * 0.5 + 0.45)
				if _free(p) and p.length() < 33.0:
					_card("hedge", Vector3(p.x, 0, p.y), 1.65, rad_to_deg(atan2(-u.y, u.x)) + 180.0, false, Color.WHITE, 1.0)
			r += 4.2


# --- THE-184: the clock tower and the facing check -------------------------------------------------------------------

func _build_tower() -> void:
	var holder := _piece(B + "tower.glb", TOWER_POS, _face_centre_yaw(TOWER_POS, "tower"), 0.0, TOWER_HEIGHT, Color.WHITE, 0.035)
	holder.name = "Building_tower"
	_blockers.append({"c": Vector2(TOWER_POS.x, TOWER_POS.z), "r": 2.6})


func _ready() -> void:
	_use_kenney = OS.get_cmdline_user_args().has("--kenney")
	super._ready()
	if not _use_kenney:
		var psky := PanoramaSkyMaterial.new()
		psky.panorama = SKY_PAINT
		_env.sky.sky_material = psky
		_env.fog_enabled = false
		_apply_light(_light_name)
	if OS.get_cmdline_user_args().has("--probe-facing"):
		_probe_facing.call_deferred()


## Headless check: every placed building's front (its local +Z) must point at the square's centre, and the tower must
## stand clear of the houses. Prints PASS or FAIL lines with the numbers, then quits.
func _probe_facing() -> void:
	var fails := 0
	var n := 0
	var tower_seen := false
	for h: Node3D in find_children("Building_*", "Node3D", false, false):
		var front := h.global_transform.basis.z
		var to_c := (Vector3.ZERO - h.global_position)
		to_c.y = 0.0
		var ang := rad_to_deg(front.angle_to(to_c.normalized()))
		var ok := ang < 1.0
		n += 1
		fails += 0 if ok else 1
		print("%s %s front %.2f deg off the centre" % ["PASS" if ok else "FAIL", h.name, ang])
		if h.name == "Building_tower":
			tower_seen = true
	for h: Node3D in find_children("Building_*", "Node3D", false, false):
		if h.name == "Building_tower":
			continue
		var d := Vector2(h.global_position.x - TOWER_POS.x, h.global_position.z - TOWER_POS.z).length()
		var ok2 := d > 8.0
		fails += 0 if ok2 else 1
		print("%s tower to %s %.1f m" % ["PASS" if ok2 else "FAIL", h.name, d])
	if not tower_seen:
		fails += 1
		print("FAIL tower not placed")
	print("FACING_PROBE %d buildings, %d fails" % [n, fails])
	get_tree().quit(1 if fails > 0 else 0)
