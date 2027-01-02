class_name SeaLight
extends MeshInstance3D
## Sunlight through water, moving over the ground of streets that have no water in them any more (THE-486). One mesh that lies on the ground, in one draw call.

const LOOK := preload("res://scripts/towns/sea_light.gdshader")
const CELL := 2.5

var town: Node3D
var _paint := ShaderMaterial.new()
var _clock := 0.0


## Over the ways named and `wide` metres either side of them, and round each of `also` (x, z, radius).
func _init(for_town: Node3D, ways: Array[String], wide: float, also: Array[Vector3]) -> void:
	town = for_town
	name = "SeaLight"
	var ground: TownGround = town.get("ground")
	var at := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines: Array[Dictionary] = []
	for id in ways:
		lines.append(ground.way(id))
	var share := func(p: Vector2) -> float:
		var best := 0.0
		for w in lines:
			if not (w["box"] as Rect2).grow(wide).has_point(p):
				continue
			var line: PackedVector2Array = w["line"]
			for i in line.size() - 1:
				var far := p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) - float(w["w"]) * 0.5
				best = maxf(best, 1.0 - clampf(far / wide, 0.0, 1.0))
		for a in also:
			best = maxf(best, clampf((a.z - p.distance_to(Vector2(a.x, a.y))) / 5.0, 0.0, 1.0))
		return best
	for x in int(ground.size.x / CELL) + 1:
		for z in int(ground.size.y / CELL) + 1:
			var p := Vector2(x, z) * CELL
			at[Vector2i(x, z)] = [share.call(p), ground.height(p) + 0.07]
	for x in int(ground.size.x / CELL):
		for z in int(ground.size.y / CELL):
			var c: Array[Vector2i] = [Vector2i(x, z), Vector2i(x + 1, z), Vector2i(x + 1, z + 1), Vector2i(x, z + 1)]
			if c.all(func(k: Vector2i) -> bool: return float(at[k][0]) < 0.02) or ground.house_at(Vector2(x + 0.5, z + 0.5) * CELL, -1.6) >= 0:
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := Vector2(c[k]) * CELL
				st.set_color(Color(at[c[k]][0], 0, 0))
				st.set_uv(p)
				st.add_vertex(Vector3(p.x, at[c[k]][1], p.y))
	mesh = st.commit()
	_paint.shader = LOOK
	_paint.render_priority = 1
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func tick(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
