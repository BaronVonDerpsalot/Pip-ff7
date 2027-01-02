class_name Fleet
extends Node3D
## The boats of a floating market (THE-486): every one goes up and down with the tide, sits on the mud when there is none, and rocks a little. Some carry
## sails like fans, shut until Pip comes by, when they open one after another down the line.

const SAIL := preload("res://scripts/towns/fan_sail.gdshader")
const DRAUGHT := 0.55
const AT_A_TIME := 6        ## boats moved in a frame: their windows have to go with them
const CLOTH: Array[Color] = [Color("f46a4e"), Color("ffc13b"), Color("2fa9a6"), Color("a9356f"), Color("649f4e"), Color("fff0d2"), Color("8f62b3")]

var town: Node3D
var boats: Array[Node3D] = []
var aboard: Array[Dictionary] = []      ## lamps and smoke that go up and down with them: {node, bed: how low they can go, dry: they never move}
var _paint := ShaderMaterial.new()
var _clock := 0.0
var _next := 0
var _windows: Object


## `masts`: for each model that has them, where in its own metres a fan goes, and how big.
func _init(for_town: Node3D, those: Array[Node3D], masts: Dictionary, windows: Object) -> void:
	town = for_town
	name = "Fleet"
	boats = those
	_windows = windows
	_paint.shader = SAIL
	var n := 0
	for b in boats:
		b.set_meta("at", Vector2(b.position.x, b.position.z))
		b.set_meta("turn", b.rotation.y)
		b.set_meta("bed", (town.get("ground") as TownGround).height(b.get_meta("at")) + DRAUGHT)
		for m: Vector4 in masts.get(b.get_meta("model"), []):
			var mi := MeshInstance3D.new()
			mi.mesh = _fan(n)
			mi.material_override = _paint
			mi.position = Vector3(m.x, m.y, m.z)
			mi.scale = Vector3.ONE * m.w
			mi.extra_cull_margin = 6.0
			b.add_child(mi)
			n += 1
	for i in boats.size():
		_ride(i)


static func _fan(seed_: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		for j in 4:
			var c := CLOTH[((i / 2) * 3 + j * (2 if seed_ % 2 == 0 else 5) + seed_) % CLOTH.size()]
			for k: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_color(c)
				st.set_uv(Vector2(0.02 + 0.98 * k[1] / 4.0, k[0] / 12.0))
				st.add_vertex(Vector3(0, 0, 0))
	var out := st.commit()
	out.custom_aabb = AABB(Vector3(-6, -1, -1), Vector3(7, 7, 2))
	return out


func _ride(i: int) -> void:
	var b := boats[i]
	var level: float = (town.get("ground") as TownGround).level
	var bed: float = b.get_meta("bed")
	var afloat := clampf((level - bed) / 0.4, 0.0, 1.0)
	b.position.y = maxf(level, bed) + 0.07 * sin(_clock * 0.9 + i * 1.7) * afloat
	b.rotation = Vector3(0.018 * sin(_clock * 0.7 + i) * afloat, float(b.get_meta("turn")) + 0.02 * sin(_clock * 0.31 + i * 2.1) * afloat, 0.024 * sin(_clock * 0.8 + i * 0.6) * afloat)
	if _windows != null:
		_windows.call("moved", b)


func tick(delta: float) -> void:
	_clock += delta
	for k in mini(AT_A_TIME, boats.size()):
		_next = (_next + 1) % boats.size()
		_ride(_next)
	var level: float = (town.get("ground") as TownGround).level
	for a in aboard:
		(a["node"] as Node3D).position.y = 0.0 if a["dry"] else maxf(level, a["bed"])
		if a["node"] is TownLights:
			(a["node"] as TownLights).tick(float(town.get("night")))
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
	_paint.set_shader_parameter("pip", (town.get("pip") as Node3D).position)
