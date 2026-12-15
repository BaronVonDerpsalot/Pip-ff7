extends SceneTree
## Writes the UV-space island mask of a creature model (white where any triangle covers the texture), so a texture
## pass knows real dark paint from unused space. godot -s tools/npc_look/uvmask.gd -- <model.glb> <out.png> [size]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var size := int(args[2]) if args.size() > 2 else 1024
	var scene := (load(args[0]) as PackedScene).instantiate()
	var img := Image.create(size, size, false, Image.FORMAT_L8)
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if idx.size() > 0 else uvs.size()
			for t in range(0, n, 3):
				var p: Array[Vector2] = []
				for k in 3:
					var vi := idx[t + k] if idx.size() > 0 else t + k
					p.append(uvs[vi] * size)
				_fill(img, p[0], p[1], p[2], size)
	img.save_png(args[1])
	quit()

func _fill(img: Image, a: Vector2, b: Vector2, c: Vector2, size: int) -> void:
	var x0 := maxi(0, floori(minf(a.x, minf(b.x, c.x))) - 1)
	var x1 := mini(size - 1, ceili(maxf(a.x, maxf(b.x, c.x))) + 1)
	var y0 := maxi(0, floori(minf(a.y, minf(b.y, c.y))) - 1)
	var y1 := mini(size - 1, ceili(maxf(a.y, maxf(b.y, c.y))) + 1)
	var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	if absf(den) < 1e-6:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var w1 := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / den
			var w2 := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / den
			var w3 := 1.0 - w1 - w2
			var e := 1.5 / maxf(absf(den) * 0.0 + 1.0, 1.0) * 0.0
			if w1 >= -0.02 and w2 >= -0.02 and w3 >= -0.02:
				img.set_pixel(x, y, Color.WHITE)
