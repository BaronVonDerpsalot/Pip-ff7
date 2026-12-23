extends SceneTree
## Works out where the lit panes of each house model go, for scripts/night_look.gd (docs/recipes/night-look.md). The windows are
## marked by hand on the pictures from sides.tscn; how far out the wall is, and which way it faces there, is measured on the model.
## `godot --headless --path . -s res://tools/night_windows/bake.gd` writes data/night_windows.json.

const W := "res://assets/houses/wickwater/"
const T := "res://assets/town3d/"
const PX := 350.0      ## the pictures as marked: this many pixels across...
const SPAN := 1.5      ## ...for this many house widths
const PROUD := 0.006   ## how far in front of the wall a pane stands, in house widths

## Model -> [side (0 front, 1 from +x, 2 back, 3 from -x), left, right, top, bottom, kind], in pixels. See KINDS in night_look.gdshader:
## 0 four panes, 1 light between slats, 2 an open shop front, 3 a paper screen.
const MARKS := {
	W + "bandstand.glb": [[0, 116, 143, 304, 328, 0], [0, 207, 235, 304, 328, 0], [1, 119, 142, 304, 328, 0], [1, 206, 236, 304, 328, 0],
		[2, 116, 143, 304, 328, 0], [2, 207, 235, 304, 328, 0], [3, 117, 140, 304, 328, 0], [3, 206, 235, 304, 328, 0]],
	W + "hall.glb": [[0, 162, 179, 317, 331, 0], [1, 124, 141, 307, 321, 0], [1, 210, 226, 308, 321, 0], [1, 128, 141, 279, 290, 0], [1, 208, 226, 279, 290, 0],
		[2, 172, 189, 317, 331, 0], [3, 122, 140, 307, 322, 0], [3, 206, 224, 307, 322, 0], [3, 122, 140, 279, 290, 0], [3, 206, 224, 279, 290, 0]],
	W + "hut.glb": [[0, 136, 153, 300, 316, 0], [0, 204, 220, 299, 315, 0], [0, 102, 113, 299, 315, 0], [0, 242, 254, 298, 314, 0],
		[1, 139, 156, 300, 316, 0], [3, 193, 210, 299, 316, 0]],
	W + "inn.glb": [[0, 183, 208, 229, 268, 0], [0, 222, 247, 229, 268, 0], [0, 100, 125, 254, 274, 0], [0, 187, 212, 296, 328, 0], [0, 220, 247, 297, 325, 0],
		[2, 105, 131, 248, 288, 0], [2, 209, 231, 230, 268, 0], [2, 102, 130, 297, 326, 0], [2, 155, 181, 297, 326, 0], [2, 207, 235, 297, 326, 0],
		[3, 148, 171, 187, 203, 0], [3, 153, 173, 213, 245, 0], [3, 134, 166, 252, 274, 0], [3, 213, 243, 252, 274, 0], [3, 135, 165, 297, 326, 0], [3, 212, 252, 297, 326, 0]],
	W + "lily.glb": [[0, 126, 146, 295, 313, 0], [0, 202, 223, 295, 313, 0], [1, 144, 168, 300, 319, 0], [3, 181, 204, 300, 318, 0]],
	W + "shed.glb": [[0, 135, 154, 307, 325, 0], [0, 211, 227, 307, 321, 0], [0, 170, 194, 308, 326, 0], [1, 147, 164, 306, 326, 0], [1, 167, 184, 306, 326, 0],
		[1, 187, 204, 306, 326, 0], [3, 185, 201, 307, 322, 0]],
	W + "shop.glb": [[0, 109, 126, 220, 248, 0], [0, 167, 188, 220, 247, 0], [0, 229, 247, 220, 246, 0], [0, 161, 222, 283, 323, 2], [0, 240, 262, 290, 317, 0]],
	W + "single.glb": [[0, 101, 131, 290, 324, 1], [0, 217, 247, 290, 324, 1], [0, 148, 207, 177, 194, 1], [1, 138, 160, 300, 322, 0], [1, 186, 205, 300, 322, 0],
		[2, 122, 142, 299, 320, 0], [2, 168, 181, 300, 319, 0], [2, 206, 226, 299, 320, 0], [2, 145, 210, 178, 194, 1], [3, 138, 162, 300, 322, 0], [3, 183, 205, 303, 322, 0]],
	W + "stilt.glb": [[0, 131, 174, 227, 250, 0], [0, 208, 220, 226, 248, 0], [0, 137, 170, 272, 291, 0], [1, 148, 161, 227, 248, 0], [1, 221, 236, 227, 248, 0],
		[1, 138, 159, 270, 291, 0], [1, 223, 240, 270, 292, 0], [2, 136, 167, 227, 249, 0], [2, 186, 218, 227, 249, 0], [2, 136, 167, 270, 292, 0], [2, 186, 218, 270, 292, 0],
		[3, 114, 128, 227, 248, 0], [3, 190, 205, 227, 248, 0], [3, 111, 130, 270, 291, 0], [3, 190, 208, 270, 291, 0]],
	W + "toad.glb": [[0, 124, 156, 289, 310, 0], [1, 169, 180, 243, 259, 0], [2, 193, 224, 289, 311, 0], [3, 171, 181, 243, 258, 0]],
	T + "house_a.glb": [[0, 94, 130, 256, 294, 1], [0, 221, 257, 256, 294, 1]],
	T + "house_b.glb": [[0, 128, 160, 138, 176, 0], [0, 179, 202, 52, 82, 0], [0, 200, 224, 266, 292, 0], [1, 161, 191, 259, 295, 0], [3, 156, 184, 142, 173, 0],
		[3, 200, 225, 142, 173, 0], [3, 159, 189, 259, 295, 0]],
	T + "shop.glb": [[0, 167, 198, 180, 203, 0], [0, 145, 250, 263, 305, 2], [0, 106, 127, 266, 294, 0], [1, 173, 201, 180, 203, 0], [1, 191, 217, 263, 289, 0]],
}
## The bathhouse is open galleries: paper screens stand inside each floor instead, [half its width, bottom, top] in house widths.
const SCREENS := {W + "bath.glb": [[0.29, 0.05, 0.16], [0.27, 0.26, 0.37], [0.2, 0.69, 0.75]]}


func _init() -> void:
	var out := {}
	for path: String in MARKS:
		out[path] = _panes(path, MARKS[path])
	for path: String in SCREENS:
		var panes := []
		for f: Array in SCREENS[path]:
			for side in 4:
				var dir := Vector3(sin(side * PI / 2.0), 0, cos(side * PI / 2.0)) * float(f[0])
				panes.append(_row(Vector3(dir.x, (float(f[1]) + float(f[2])) / 2.0, dir.z), side * 90.0, float(f[0]) * 2.0, float(f[2]) - float(f[1]), 3))
		out[path] = panes
	var f := FileAccess.open("res://data/night_windows.json", FileAccess.WRITE)
	f.store_string("{\n" + ",\n".join(out.keys().map(func(k: String) -> String: return "\t\"%s\": %s" % [k, JSON.stringify(out[k])])) + "\n}\n")
	quit()


func _row(at: Vector3, yaw: float, w: float, h: float, kind: int) -> Array:
	return [snappedf(at.x, 0.0001), snappedf(at.y, 0.0001), snappedf(at.z, 0.0001), snappedf(yaw, 0.1), snappedf(w, 0.0001), snappedf(h, 0.0001), kind]


func _panes(path: String, marks: Array) -> Array:
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	var tris := PackedVector3Array()
	var box := AABB()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var up := mi.get_parent()
		while up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		box = xf * mi.get_aabb() if tris.is_empty() else box.merge(xf * mi.get_aabb())
		tris.append_array(xf * mi.mesh.get_faces())
	inst.free()
	var wide := maxf(box.size.x, box.size.z)
	var mid := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i in tris.size():
		tris[i] = (tris[i] - mid) / wide
	var solid := TriangleMesh.new()
	solid.create_from_faces(tris)
	var panes := []
	for m: Array in marks:
		var yaw := int(m[0]) * PI / 2.0
		var across := Vector3(cos(yaw), 0, -sin(yaw))
		var toward := Vector3(sin(yaw), 0, cos(yaw))
		var u0 := (float(m[1]) - PX / 2.0) / PX * SPAN
		var u1 := (float(m[2]) - PX / 2.0) / PX * SPAN
		var v0 := (PX - float(m[4])) / PX * SPAN
		var v1 := (PX - float(m[3])) / PX * SPAN
		# how far out the wall is, column by column: the middle of what is hit, so a sill or a stalk in front doesn't count
		var cols: Array[Vector2] = []
		for i in 9:
			var u := lerpf(u0, u1, (i + 0.5) / 9.0)
			var hits: Array[float] = []
			for k in 9:
				var from := across * u + Vector3.UP * lerpf(v0, v1, (k + 0.5) / 9.0) + toward * 2.0
				var hit := solid.intersect_segment(from, from - toward * 4.0)
				if not hit.is_empty():
					hits.append((hit["position"] as Vector3).dot(toward))
			if not hits.is_empty():
				hits.sort()
				cols.append(Vector2(u, hits[int(hits.size() * 0.6)]))
		if cols.is_empty():
			push_error("nothing behind %s %s" % [path, m])
			continue
		var um := (u0 + u1) / 2.0
		var tilt := 0.0
		if path.ends_with("hut.glb") or path.ends_with("lily.glb"):   # round walls: the pane faces straight out from the middle
			var deep: Array = cols.map(func(c: Vector2) -> float: return c.y)
			deep.sort()
			tilt = atan2(um, deep[deep.size() / 2])
		var slope := -tan(tilt)
		var over: Array[float] = []   # far enough out that no column of the wall comes through it, bar the odd one
		for c in cols:
			over.append(c.y - slope * (c.x - um))
		over.sort()
		var out := over[int(over.size() * 0.8)]
		panes.append(_row(across * um + Vector3.UP * (v0 + v1) / 2.0 + toward * (out + PROUD), rad_to_deg(yaw + tilt), (u1 - u0) / cos(tilt), v1 - v0, int(m[5])))
	return panes
