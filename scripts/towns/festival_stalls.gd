class_name FestivalStalls
extends Node3D
## Market stalls for a festival day in a town drawn on the map tool (the user, 28 Dec 2026: 400 to 500 villagers hanging round stalls). Rows of
## them on every square, clear of the streets, the lap and whatever stands there, each with fruit on its counter and flags over to the next.
## They are plots like the houses, so Pip bumps into them. TownCrowd.gather puts the customers there.

const STALLS: Array[String] = ["stall_a", "stall_b", "stall_a", "stall_b", "game_stall"]
const GOODS: Array[String] = ["apple_basket", "fruit_stack", "ice_cream_tub"]
const TINTS: Array[Color] = [Color.WHITE, Color(1.0, 0.90, 0.70), Color(0.80, 0.94, 1.0), Color(1.0, 0.84, 0.86), Color(0.88, 1.0, 0.84)]
const FLAGS: Array[Color] = [Color("d9563f"), Color("e8b23c"), Color("3f9d92"), Color("efe2bd"), Color("7c9b4a")]
const WIDE := 3.2
const APART := 7.4           ## from one stall to the next, with room for the people round both
const ROOM := 2.7            ## metres from its middle to the nearest wall or path
const COUNTER := 0.74        ## how high its top is (district_3d.gd, _market_stall)

var stalls: Array[Dictionary] = []   ## {at: Vector2, out: the way its counter looks, y}
var _ground: TownGround
var _paints := {}
var _rng := RandomNumberGenerator.new()


func _init(town: TownGround, dressing: TownDressing) -> void:
	name = "FestivalStalls"
	_ground = town
	_rng.seed = 450
	for s in town.spaces:
		_fill(s, dressing)
	for i in stalls.size():
		_stall(i)
	_flags()


func _fill(s: Dictionary, dressing: TownDressing) -> void:
	var box: Rect2 = s["box"]
	var mid := box.get_center()
	for z in floori(box.size.y / 2.0):
		for x in floori(box.size.x / 2.0):
			var p := box.position + Vector2(x + 0.5, z + 0.5) * 2.0
			if _ground.space_at(p) < 0 or _ground.house_at(p, ROOM) >= 0 or dressing.houses._off_paths(p) < ROOM or dressing.off_lap(p) < TownDressing.ROAD + 0.5:
				continue
			if stalls.any(func(o: Dictionary) -> bool: return (o["at"] as Vector2).distance_to(p) < APART):
				continue
			if [0, 1, 2, 3].any(func(i: int) -> bool: return _ground.space_at(p + Vector2.from_angle(i * PI * 0.5) * 2.0) < 0):
				continue
			var out := (mid - p).normalized() if mid.distance_to(p) > 5.0 else Vector2.from_angle(_rng.randf() * TAU)
			stalls.append({"at": p, "out": out, "y": _ground.stand(p, -INF)})


func _stall(i: int) -> void:
	var at: Vector2 = stalls[i]["at"]
	var out: Vector2 = stalls[i]["out"]
	var turn := atan2(out.x, out.y)
	var whole := Node3D.new()
	whole.position = Vector3(at.x, stalls[i]["y"], at.y)
	whole.rotation.y = turn
	add_child(whole)
	var kind := STALLS[i % STALLS.size()]
	_piece("res://assets/new_models/%s.glb" % kind, whole, Vector3.ZERO, WIDE if kind != "game_stall" else 2.4, TINTS[_rng.randi() % TINTS.size()])
	if kind != "game_stall":
		for k in 2:
			_piece("res://assets/creatures/props/%s.glb" % GOODS[(i + k) % GOODS.size()], whole, Vector3(-0.55 + 1.1 * k, COUNTER, 0.4), 0.5, Color.WHITE)
	_ground._add_house(at, WIDE - 0.3, WIDE - 0.4, -turn, 2.4, "")


## A model with its feet at `at`, `wide` metres across, in the town's toon light.
func _piece(file: String, on: Node3D, at: Vector3, wide: float, tint: Color) -> void:
	var made := (load(file) as PackedScene).instantiate() as Node3D
	for mi: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var box := mi.transform * mi.mesh.get_aabb()
		var big := wide / maxf(box.size.x, box.size.z)
		var one := MeshInstance3D.new()
		one.mesh = mi.mesh
		one.transform = Transform3D(Basis.from_scale(Vector3.ONE * big), at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * big) * mi.transform
		one.material_override = _paint(file, mi.mesh.surface_get_material(0) as BaseMaterial3D, tint)
		one.visibility_range_end = 140.0
		on.add_child(one)
	made.free()


func _paint(file: String, from: BaseMaterial3D, tint: Color) -> ShaderMaterial:
	var key := [file, tint]
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/m3d_toon.gdshader")
		m.set_shader_parameter("tex", from.albedo_texture)
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("colour", tint)
		_paints[key] = m
	return _paints[key]


## Strings of little flags from each stall to the nearest one or two after it.
func _flags() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in stalls.size():
		var hung := 0
		for k in range(i + 1, stalls.size()):
			var a: Vector2 = stalls[i]["at"]
			var b: Vector2 = stalls[k]["at"]
			var off := a.distance_to(b)
			if off > 11.0 or hung == 2:
				continue
			hung += 1
			var n := roundi(off / 0.5)
			var along := Vector3(b.x - a.x, 0, b.y - a.y) / off
			for f in n:
				var p := func(t: float) -> Vector3: return Vector3(lerpf(a.x, b.x, t), lerpf(stalls[i]["y"], stalls[k]["y"], t) + 3.1 - sin(t * PI) * 0.55, lerpf(a.y, b.y, t))
				var from: Vector3 = p.call(float(f) / n)
				var to: Vector3 = p.call((f + 1.0) / n)
				_bit(st, [from + Vector3.UP * 0.02, to + Vector3.UP * 0.02, to, from + Vector3.UP * 0.02, to, from], Color("5a4030"))
				var mid := (from + to) * 0.5
				_bit(st, [mid - along * 0.17, mid + along * 0.17, mid + Vector3.DOWN * 0.38], FLAGS[(f + i) % FLAGS.size()])
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _bit(st: SurfaceTool, corners: Array, c: Color) -> void:
	for p: Vector3 in corners:
		st.set_color(c)
		st.add_vertex(p)
