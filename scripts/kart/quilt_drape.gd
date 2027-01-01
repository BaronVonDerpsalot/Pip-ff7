class_name QuiltDrape
extends RefCounted
## The patchwork blanket as it lies over somebody on the floor: cloth that takes the shape of what is under it, with folds
## and a wavy hem, where the bed's own blanket is a stiff box cut to the bed (the user, 2027-01-01: "square and solid").

const ACROSS := 30
const ALONG := 36
const PATCH := 6                   ## cells to a patch
const HALF := 0.52                 ## metres either side of the middle
const LIFT := 0.028
const COLOURS := [Color("c8553d"), Color("5b8c5a"), Color("d9a441"), Color("3f7c85"), Color("eadfc4"), Color("8a5a83")]


## One over `skeleton`, whose body it takes its shape from: from just above his chest to past his feet. In world terms, so
## hang it on a node at the origin of the same world.
static func over(skeleton: Skeleton3D, floor_y: float) -> MeshInstance3D:
	var balls: Array = []                                                     # [middle, radius]
	var chest := _at(skeleton, "chest")
	var feet := (_at(skeleton, "foot.L") + _at(skeleton, "foot.R")) * 0.5
	for b: Array in [["chest", 0.19], ["hips", 0.2], ["thigh.L", 0.13], ["thigh.R", 0.13], ["shin.L", 0.1], ["shin.R", 0.1], ["foot.L", 0.1],
			["foot.R", 0.1], ["hand.L", 0.08], ["hand.R", 0.08]]:
		balls.append([_at(skeleton, b[0]), b[1]])
	var down := Vector3(feet.x - chest.x, 0.0, feet.z - chest.z).normalized()
	var side := down.cross(Vector3.UP)
	var top := Vector3(chest.x, floor_y, chest.z) - down * 0.04
	var length := Vector2(feet.x - chest.x, feet.z - chest.z).length() + 0.36

	var high: Array = []
	for j in ALONG + 1:
		var row := PackedFloat32Array()
		for i in ACROSS + 1:
			var p := _flat(top, side, down, length, i, j)
			var h := 0.012
			for ball: Array in balls:
				var c: Vector3 = ball[0]
				var r: float = ball[1]
				var d := Vector2(p.x - c.x, p.z - c.z).length()
				if d < r * 1.5:   # the cloth leans off a shape, it doesn't hug it
					h = maxf(h, (c.y - floor_y + r) * smoothstep(1.5, 0.35, d / r))
			row.append(h)
		high.append(row)
	for pass_ in 5:                                                           # stretched between what holds it up
		var was := high.duplicate(true)
		for j in range(1, ALONG):
			for i in range(1, ACROSS):
				var mean: float = (was[j - 1][i] + was[j + 1][i] + was[j][i - 1] + was[j][i + 1]) * 0.25
				high[j][i] = maxf(mean, high[j][i] * 0.9)

	var points: Array = []
	for j in ALONG + 1:
		var row := PackedVector3Array()
		for i in ACROSS + 1:
			var p := _flat(top, side, down, length, i, j)
			var u := float(i) / ACROSS - 0.5
			var v := float(j) / ALONG
			var loose := 1.0 - clampf(float(high[j][i]) * 3.0, 0.0, 1.0)
			var fold := 0.016 * loose * (sin(u * 31.0 + v * 7.0) + 0.6 * sin(v * 23.0 - u * 11.0))
			p.y = floor_y + LIFT + float(high[j][i]) + maxf(fold, -0.008)
			# the hem wanders, and the corners are soft
			if i == 0 or i == ACROSS:
				p += side * signf(u) * (0.035 * sin(v * 15.0 + u) - 0.07 * pow(absf(v - 0.5) * 2.0, 4.0))
			if j == ALONG:
				p += down * (0.03 * sin(u * 19.0) - 0.08 * pow(absf(u) * 2.0, 4.0))
			row.append(p)
		points.append(row)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 38
	var patches := {}
	for j in ALONG:
		for i in ACROSS:
			var key := Vector2i(i / PATCH, j / PATCH)
			if not patches.has(key):
				var free := COLOURS.filter(func(c: Color) -> bool: return c != patches.get(key - Vector2i(1, 0)) and c != patches.get(key - Vector2i(0, 1)))
				patches[key] = free[rng.randi() % free.size()]
			var colour: Color = Color("f1e8d2") if j < 3 else patches[key]   # the top turned down
			var up := Vector3.UP * (0.018 if j < 3 else 0.0)
			for at: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_color(colour)
				st.add_vertex(points[j + at.y][i + at.x] + up)
	st.generate_normals()
	var piece := MeshInstance3D.new()
	piece.name = "Quilt"
	piece.mesh = st.commit()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 1.0
	cloth.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	cloth.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.material_override = cloth
	return piece


static func _flat(top: Vector3, side: Vector3, down: Vector3, length: float, i: int, j: int) -> Vector3:
	return top + side * (float(i) / ACROSS - 0.5) * HALF * 2.0 + down * length * j / ALONG


static func _at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
