class_name WildGrowth
extends Node3D
## What grows in the wild between the districts, so that it isn't bare from one to the next (THE-439): grass in clumps, bushes, thin scrub
## trees and rocks, thick in some places and none in others, and dark trees straggling out round the Swamp Wood so that it doesn't end in a
## straight line. Only looks: nothing here is solid. Kept off the roads, the water, the districts and the giant, and drawn only near him.

const STEP := 7.0            ## metres between the places something might grow
const SQUARE := 64.0         ## metres a side of one drawn square
const SEEN := 130.0          ## metres from its middle past which a square isn't drawn
const FRINGE := 30.0         ## how far the wood straggles past its own ground
const GATE := Vector2(634, 660)
const GIANT_CLEAR := 90.0
enum { TUFT, BUSH, SCRUB, ROCK, DARK }

var planted := 0


## Where everything goes, as {square -> [transforms of each kind]}. Touches nothing in the scene, so it can be worked out on another thread.
static func work_out(ground: WildGround, wood: Rect2, giant: Vector2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 439
	var thick := FastNoiseLite.new()
	thick.seed = 439
	thick.frequency = 0.02
	var road := {}   # cells of 4 m that a road runs over or beside
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		var wide := float(w["w"]) * 0.5 + 2.0
		for i in line.size() - 1:
			var long := line[i].distance_to(line[i + 1])
			for k in int(long / 2.0) + 2:
				var p := line[i].lerp(line[i + 1], minf(1.0, k * 2.0 / maxf(long, 0.1)))
				for x in range(floori((p.x - wide) / 4.0), floori((p.x + wide) / 4.0) + 1):
					for z in range(floori((p.y - wide) / 4.0), floori((p.y + wide) / 4.0) + 1):
						road[Vector2i(x, z)] = true
	var taken: Array[Rect2] = []
	for r: Rect2 in ground.spots.values():
		taken.append(r.grow(TownGround.MARGIN + 2.0))
	var out := {}
	var z := STEP
	while z < ground.size.y - STEP:
		var x := STEP
		while x < ground.size.x - STEP:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			x += STEP
			var thickness := thick.get_noise_2dv(p)
			var dice := rng.randf()
			var off := 0.0   # metres outside the wood's own square
			off = p.distance_to(p.clamp(wood.position, wood.end))
			var fringe := off > 0.0 and off < FRINGE and dice < 0.65 * (1.0 - off / FRINGE) + thickness * 0.5
			if off <= 0.0 or (not fringe and dice > 0.5 + thickness * 1.5):
				continue
			if road.has(Vector2i((p / 4.0).floor())) or p.distance_to(giant) < GIANT_CLEAR or p.distance_to(GATE) < 12.0 or SwampWood.off_the_way_out(p) < SwampWood.OUT_WIDE + 1.5:
				continue
			if taken.any(func(r: Rect2) -> bool: return r.has_point(p)):
				continue
			var y := ground.height(p)
			if y < TownGround.LEVELS["high"] + 0.25:
				continue
			var pick := rng.randf()
			var kind := DARK if fringe else TUFT if pick < 0.55 else BUSH if pick < 0.78 else SCRUB if pick < 0.93 else ROCK
			var size := rng.randf_range(0.7, 1.5)
			var tall := size * rng.randf_range(0.8, 1.3) * (1.1 - 0.5 * off / FRINGE if fringe else 1.0)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, tall, size)), Vector3(p.x, y - 0.1, p.y))
			var square: Array = out.get_or_add(Vector2i((p / SQUARE).floor()), [[], [], [], [], []])
			(square[kind] as Array).append(t)
			if kind == TUFT or kind == BUSH:   # they come in company
				for i in rng.randi_range(1, 3):
					var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, 2.6)
					if not road.has(Vector2i((q / 4.0).floor())):
						(square[kind] as Array).append(Transform3D(t.basis.scaled(Vector3.ONE * rng.randf_range(0.5, 0.9)), Vector3(q.x, ground.height(q) - 0.1, q.y)))
		z += STEP
	return out


func plant(squares: Dictionary) -> void:
	var meshes := [_tuft(), _blob(0.8, 0.9, Color(0.34, 0.42, 0.28)), _scrub(), _blob(0.7, 0.6, Color(0.55, 0.55, 0.52)), _dark()]
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	for at: Vector2i in squares:
		var kinds: Array = squares[at]
		var mid := Vector3((at.x + 0.5) * SQUARE, 0.0, (at.y + 0.5) * SQUARE)
		for k in kinds.size():
			var list: Array = kinds[k]
			if list.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[k]
			mm.instance_count = list.size()
			for i in list.size():
				var t: Transform3D = list[i]
				mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = paint
			mi.position = mid
			mi.visibility_range_end = SEEN
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			planted += list.size()


## Puts `part` into `into`, all one colour.
static func _add(into: SurfaceTool, part: Mesh, at: Transform3D, colour: Color) -> void:
	var a := part.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i: int in a[Mesh.ARRAY_INDEX]:
		into.set_color(colour)
		into.set_normal((at.basis * normals[i]).normalized())
		into.add_vertex(at * points[i])


static func _cone(bottom: float, top: float, high: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = high
	c.radial_segments = sides
	c.rings = 0
	return c


static func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade := _cone(0.13, 0.0, 1.1, 3)
	for i in 5:
		var turn := Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.RIGHT, 0.35 + 0.12 * (i % 3))
		_add(st, blade, Transform3D(turn, turn * Vector3(0, 0.55, 0)), Color(0.5, 0.55, 0.34))
	return st.commit()


static func _blob(r: float, high: float, colour: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = high * 1.4
	ball.radial_segments = 6
	ball.rings = 3
	_add(st, ball, Transform3D(Basis(), Vector3(0, high * 0.35, 0)), colour)
	return st.commit()


static func _scrub() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add(st, _cone(0.16, 0.08, 1.8, 5), Transform3D(Basis(), Vector3(0, 0.9, 0)), Color(0.42, 0.34, 0.26))
	_add(st, _cone(1.0, 0.0, 1.7, 6), Transform3D(Basis(), Vector3(0, 2.2, 0)), Color(0.36, 0.45, 0.3))
	_add(st, _cone(0.7, 0.0, 1.3, 6), Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 2.9, 0)), Color(0.42, 0.5, 0.33))
	return st.commit()


static func _dark() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add(st, _cone(0.22, 0.1, 2.4, 5), Transform3D(Basis(), Vector3(0, 1.2, 0)), Color(0.24, 0.2, 0.17))
	_add(st, _cone(1.0, 0.0, 2.8, 6), Transform3D(Basis(), Vector3(0, 3.4, 0)), Color(0.13, 0.21, 0.16))
	return st.commit()
