class_name Weir
extends MeshInstance3D
## Water running down from one pond to the next over whatever ground lies between (THE-486), with a rainbow over its foot by day. One mesh.

const LOOK := preload("res://scripts/towns/weir.gdshader")
const DEEP := 0.14          ## metres of water over the ground
const ROWS := 28

var town: Node3D
var _paint := ShaderMaterial.new()
var _clock := 0.0


## Each run: {from, to (the middle of its sill and of its foot), half (its width), top, foot (how high the water stands at each)}.
func _init(for_town: Node3D, runs: Array[Dictionary]) -> void:
	town = for_town
	name = "Weir"
	var ground: TownGround = town.get("ground")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in runs:
		var a: Vector2 = r["from"]
		var b: Vector2 = r["to"]
		var side := (b - a).normalized().orthogonal() * float(r["half"])
		var y := PackedFloat32Array()
		for i in ROWS + 1:
			var p := a.lerp(b, float(i) / ROWS)
			var over := ground.height(p) + DEEP
			y.append(clampf(over, float(r["foot"]) + 0.04, float(r["top"]) + 0.04) if i > 0 else float(r["top"]) + 0.04)
			if i > 0:
				y[i] = minf(y[i], y[i - 1])
		var run := 0.0
		var step := a.distance_to(b) / ROWS
		for i in ROWS:
			var drop := y[i] - y[i + 1]
			var steep := clampf(drop / step * 0.9, 0.0, 1.0)
			var long := Vector2(step, drop).length()
			var q: Array[Vector2] = [a.lerp(b, float(i) / ROWS), a.lerp(b, float(i + 1) / ROWS)]
			for k: Array in [[0, -1], [0, 1], [1, 1], [0, -1], [1, 1], [1, -1]]:
				var p := q[k[0]] + side * float(k[1])
				st.set_uv(Vector2(0.5 + 0.5 * k[1], run + long * k[0]))
				st.set_uv2(Vector2(steep, 0))
				st.add_vertex(Vector3(p.x, y[i + int(k[0])], p.y))
			run += long
		for i in 20:   # the rainbow stands in the spray, across it
			for k: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var t := PI * (i + int(k[0])) / 20.0
				var far: float = float(r["half"]) * (0.74 + 0.2 * k[1])
				var at: Vector2 = b + side.normalized() * cos(t) * far
				st.set_uv(Vector2((i + int(k[0])) / 20.0, k[1]))
				st.set_uv2(Vector2(0, 1))
				st.add_vertex(Vector3(at.x, float(r["foot"]) + sin(t) * far * 0.85, at.y))
	mesh = st.commit()
	_paint.shader = LOOK
	_paint.render_priority = 1
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func tick(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
