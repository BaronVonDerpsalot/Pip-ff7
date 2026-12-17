extends SceneTree
## Builds a scene blockout from a spec made by layout.js (the Map planning board's "Scene specs" export)
## and renders it from the spec's fixed camera: shaded colour, depth (nearer = whiter, the game's convention),
## world normals and per-piece ids. edges.py turns normals + ids + depth into the edge image.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path <repo> -s res://tools/blockout/render.gd -- \
##       <spec.json> <out_dir> [--size 1920x1080] [--only <spec id>] [--kenney]
##
## --kenney swaps the stall, tree and fountain boxes for the Kenney pieces in assets/fancy_world (same footprint).
## Writes <out_dir>/<spec id>/{color,depth,normal,id}.png. Needs a window (xvfb), so no --headless.

const KENNEY := {
	"stall": "res://assets/fancy_world/town/stall-red.glb",
	"tree": "res://assets/fancy_world/town/tree-high-round.glb",
	"fountain": "res://assets/fancy_world/town/fountain-round.glb",
}
const ROADPAT := {"lantern": "cobble", "garden": "flagstone", "bayou": "planks", "drowned": "pebble"}
## Seams in the object's own frame (metres), only on up-facing faces. kind 0 cobble, 1 flagstone, 2 planks, 3 pebble.
const ROAD_SHADER := """shader_type spatial;
uniform vec4 base : source_color;
uniform int kind = 0;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), 1.0, length(MODEL_MATRIX[2].xyz)); ln = NORMAL; }
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 c = base.rgb;
	if (ln.y > 0.5 && kind >= 0) {
		vec2 uv = lp.xz;
		if (kind == 3) {
			vec2 cell = floor(uv / 0.55); vec2 f = fract(uv / 0.55);
			float r = h21(cell); vec2 ctr = vec2(0.25 + 0.5 * r, 0.25 + 0.5 * h21(cell + 7.0));
			float fade = clamp((0.55 / max(fwidth(uv.y), 1e-4) - 2.0) / 6.0, 0.0, 1.0);
			if (r > 0.45 && length((f - ctr) * vec2(1.0, 1.8)) < 0.16) c *= mix(1.0, 0.62, fade);
		} else {
			float row = kind == 1 ? 0.9 : (kind == 2 ? 0.3 : 0.4);
			float len = kind == 1 ? 1.1 : (kind == 2 ? 2.1 : 0.5);
			float ri = floor(uv.y / row);
			float u = uv.x + (mod(ri, 2.0) > 0.5 ? len * 0.5 : 0.0) + (kind == 2 ? ri * 0.7 : 0.0);
			float ci = floor(u / len);
			float ev = min(fract(uv.y / row), 1.0 - fract(uv.y / row)) * row;
			float eu = min(fract(u / len), 1.0 - fract(u / len)) * len;
			float seam = kind == 2 ? (kind == 2 && eu < 0.02 ? 1.0 : 0.0) : 0.0;
			// fade the pattern out as a row shrinks on screen (fwidth), so distance blends it into the base colour, never a hard edge
			float fade = clamp((row / max(fwidth(uv.y), 1e-4) - 2.0) / 6.0, 0.0, 1.0);
			if (ev < 0.025 || seam > 0.5 || (kind != 2 && eu < 0.025)) c *= mix(1.0, 0.72, fade);
			else c *= mix(1.0, 0.92 + 0.12 * h21(vec2(ci, ri)), fade);
		}
	}
	ALBEDO = c;
}
"""
const PALETTE := {
	"outer": "a9c18d", "ground": "d8d2a2", "paving": "cdc5b0", "path": "e8dcab", "kerb": "b9aa82", "wall": "f0e4cb", "roof": "b9634b",
	"fence": "8d7350", "stall": "c44d3c", "awning": "f3efe4", "post": "7a5a3a", "trunk": "7a5a3a", "canopy": "5f9a4a",
	"bush": "4f8a3f", "barrel": "8a6240", "crate": "b48f58", "rock": "8d8d8d", "stone": "a3adb3", "water": "7fb4c9", "lamp": "4a4a4a",
	"heap": "7d705c", "block": "c9b99a", "door": "5a3d28", "bank": "9a8a5e", "log": "8a6a44", "stalk": "f0e8d8", "cap": "c4503c", "stump": "8a6a44", "deck": "a98558",
}

var _size := Vector2i(1920, 1080)
var _kenney := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -s render.gd -- spec.json out_dir [--size WxH] [--only id] [--kenney]")
		quit(2)
		return
	var only := ""
	var i := 2
	while i < args.size():
		match args[i]:
			"--size":
				var p := String(args[i + 1]).split("x")
				_size = Vector2i(int(p[0]), int(p[1]))
				i += 1
			"--only":
				only = args[i + 1]
				i += 1
			"--kenney":
				_kenney = true
		i += 1
	var data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if data == null:
		push_error("cannot read " + args[0])
		quit(2)
		return
	var specs: Array = data["specs"] if data is Dictionary and data.has("specs") else [data]
	for spec in specs:
		if only != "" and spec["id"] != only:
			continue
		await _render_spec(spec, String(args[1]).path_join(spec["id"]))
	quit(0)

func _render_spec(spec: Dictionary, out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var sv := SubViewport.new()
	sv.size = _size
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var cam_spec: Dictionary = spec["camera"]
	var cam := Camera3D.new()
	cam.fov = cam_spec["fov"]
	# clip planes follow the spec's camera (board presets: wide, mid, low) so close, low shots are not cut off
	cam.near = clampf(float(cam_spec.get("near", 1.0)) * 0.5, 0.05, 1.0)
	cam.far = maxf(250.0, float(cam_spec.get("far", 250.0)) + 50.0)
	sv.add_child(cam)
	var t: Array = cam_spec["target"]
	var target := Vector3(t[0], t[1], t[2])
	var p: float = deg_to_rad(cam_spec["pitch"])
	# orbit: yaw (degrees, default 0 = the camera south of the target) turns the camera around the scene.
	# pos = target + dist * (cos p * sin yaw, sin p, cos p * cos yaw), same as the board's camera()
	var yaw: float = deg_to_rad(float(cam_spec.get("yaw", 0.0)))
	var offset := Vector3(cos(p) * sin(yaw), sin(p), cos(p) * cos(yaw)) * float(cam_spec["dist"])
	# straight-down shots: UP is parallel to the view, so use the horizontal direction away from the camera as screen-up
	var up := Vector3.UP if p < deg_to_rad(85.0) else Vector3(-sin(yaw), 0, -cos(yaw))
	cam.look_at_from_position(target + offset, target, up)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sv.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -Vector3(-0.45, 0.8, 0.4))

	var holder := Node3D.new()
	sv.add_child(holder)
	var meshes: Array[MeshInstance3D] = []
	var roles: Array[String] = []
	var piece_oids: Array[String] = []
	for b in spec["boxes"]:
		if _kenney and b.get("kskip", false):
			continue
		var n := _build(b)
		holder.add_child(n)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			meshes.append(m)
			roles.append(String(b["role"]))
			piece_oids.append(String(b.get("oid", "")))
		if n is MeshInstance3D:
			meshes.append(n)
			roles.append(String(b["role"]))
			piece_oids.append(String(b.get("oid", "")))

	var shader_depth := Shader.new()
	shader_depth.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled;\nuniform float near;\nuniform float far;\nvoid fragment() {\n\tfloat v = clamp(1.0 - (-VERTEX.z - near) / (far - near), 0.0, 1.0);\n\tALBEDO = vec3(v);\n}\n"
	var shader_normal := Shader.new()
	shader_normal.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled;\nvoid fragment() {\n\tvec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);\n\tALBEDO = n * 0.5 + 0.5;\n}\n"

	# colour
	env.background_color = Color("dfe9ee")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.7)
	env.ambient_light_energy = 0.8
	sun.light_energy = 1.0
	sv.msaa_3d = Viewport.MSAA_4X
	# a region flavour's palette (map board, THE-140) overrides the default colours by role
	var palette: Dictionary = PALETTE.duplicate()
	var spec_palette: Variant = spec.get("palette", {})
	if spec_palette is Dictionary:
		for role in spec_palette:
			palette[role] = String(spec_palette[role]).trim_prefix("#")
	# road surface pattern (colour only, never depth): cobbles, flagstones, planks or pebbles by region flavour
	var pat_kind: String = String(spec.get("roadPattern", ROADPAT.get(String(spec.get("flavour", "")), "cobble")))
	var shader_road := Shader.new()
	shader_road.code = ROAD_SHADER
	for k in meshes.size():
		if roles[k] == "path" or roles[k] == "paving":
			var rm := ShaderMaterial.new()
			rm.shader = shader_road
			rm.set_shader_parameter("base", Color(palette.get(roles[k], "cccccc")))
			rm.set_shader_parameter("kind", ["cobble", "flagstone", "planks", "pebble"].find(pat_kind))
			meshes[k].material_override = rm
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(palette.get(roles[k], "cccccc"))
		meshes[k].material_override = mat
	await _grab(sv, out_dir.path_join("color.png"))

	# depth / normal / id on black, no light, no antialiasing
	sv.msaa_3d = Viewport.MSAA_DISABLED
	env.background_color = Color.BLACK
	env.ambient_light_energy = 0.0
	sun.visible = false
	for k in meshes.size():
		var sm := ShaderMaterial.new()
		sm.shader = shader_depth
		sm.set_shader_parameter("near", float(cam_spec["near"]))
		sm.set_shader_parameter("far", float(cam_spec["far"]))
		meshes[k].material_override = sm
	await _grab(sv, out_dir.path_join("depth.png"))
	for k in meshes.size():
		var sm := ShaderMaterial.new()
		sm.shader = shader_normal
		meshes[k].material_override = sm
	await _grab(sv, out_dir.path_join("normal.png"))
	for k in meshes.size():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var h := hash(str(k) + roles[k])
		m.albedo_color = Color.from_hsv(float(h % 997) / 997.0, 0.6, 0.5 + float((h >> 10) % 5) / 10.0)
		meshes[k].material_override = m
	await _grab(sv, out_dir.path_join("id.png"))
	# index.png: piece k (1-based, in spec order) drawn as an unshaded colour, for per-object silhouettes. Dark colours do not survive the
	# compatibility renderer's 8-bit linear buffer (pieces 1-12 merged, 2026-12-16), so the colours are kept above 128 and index.json lists
	# the exact colour of every k with its oid and role; decode by nearest colour (tools/blockout/pilot/groups.py).
	var index_list: Array = []
	for k in meshes.size():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var cr := 128 + 3 * (k % 40)
		var cg := 128 + 3 * (k / 40)
		m.albedo_color = Color8(cr, cg, 128)
		meshes[k].material_override = m
		index_list.append({"k": k + 1, "role": roles[k], "oid": piece_oids[k], "color": [cr, cg, 128]})
	await _grab(sv, out_dir.path_join("index.png"))
	var jf := FileAccess.open(out_dir.path_join("index.json"), FileAccess.WRITE)
	jf.store_string(JSON.stringify(index_list))
	jf.close()
	print("blockout: ", out_dir, " (", meshes.size(), " meshes)")
	sv.queue_free()

func _grab(sv: SubViewport, path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)

func _build(b: Dictionary) -> Node3D:
	var shape: String = b["shape"]
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var node := MeshInstance3D.new()
	node.position = Vector3(b["x"], float(b["y"]) + h / 2.0, b["z"])
	node.rotation_degrees.y = b["yaw"]
	if _kenney and b.has("kenney") and ResourceLoader.exists(KENNEY[b["kenney"]]):
		return _kenney_piece(b)
	if b.has("tris"):
		return _tri_mesh(b)
	match shape:
		"box":
			var m := BoxMesh.new()
			m.size = Vector3(w, h, d)
			node.mesh = m
		"cyl", "ellipse":
			if b.has("jag") and float(b["jag"]) > 0.0:
				node.mesh = _jag_mesh(w, d, h, float(b["jag"]), hash(str(b["x"]) + ":" + str(b["z"])))
				return node
			var m := CylinderMesh.new()
			m.top_radius = w / 2.0
			m.bottom_radius = w / 2.0
			m.height = h
			m.radial_segments = 48 if shape == "ellipse" else 12
			m.rings = 1
			node.mesh = m
			node.scale.z = d / w
		"gable":
			var m := PrismMesh.new()
			m.size = Vector3(d, h, w)
			node.mesh = m
			var holder := Node3D.new()
			holder.position = node.position
			holder.rotation_degrees.y = b["yaw"]
			node.position = Vector3.ZERO
			node.rotation_degrees = Vector3(0, 90, 0)
			holder.add_child(node)
			return holder
	return node

## A rough "cylinder": three rings (foot, middle, top) whose radii jump around, with every other point on a ring
## pushed out, so the silhouette is jagged or spiky instead of smooth. jag is 0 (smooth) to about 0.6 (very spiky).
func _jag_mesh(w: float, d: float, h: float, jag: float, seed_s: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_s
	var n := 20
	var ring_y := [-h / 2.0, 0.0, h / 2.0]
	var ring_r := [0.78, 1.0, 0.55]
	var rings: Array = []
	for r in 3:
		var pts: Array[Vector3] = []
		for i in n:
			var a := TAU * float(i) / float(n)
			var f: float = 1.0 + jag * (1.0 if i % 2 == 0 else -0.55) * rng.randf_range(0.5, 1.3)
			f *= ring_r[r] * rng.randf_range(0.92, 1.08)
			pts.append(Vector3(cos(a) * w * 0.5 * f, ring_y[r], sin(a) * d * 0.5 * f))
		rings.append(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for r in 2:
		for i in n:
			var j := (i + 1) % n
			var a0: Vector3 = rings[r][i]
			var a1: Vector3 = rings[r][j]
			var b0: Vector3 = rings[r + 1][i]
			var b1: Vector3 = rings[r + 1][j]
			for v in [a0, b1, b0, a0, a1, b1]:
				st.add_vertex(v)
	var top_c := Vector3(0, h / 2.0, 0)
	for i in n:
		var j := (i + 1) % n
		for v in [top_c, rings[2][i], rings[2][j]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## A Kenney model standing on the box's spot, scaled so its widest footprint side is b.kw, base on y.
func _kenney_piece(b: Dictionary) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(b["x"], b["y"], b["z"])
	holder.rotation_degrees.y = b["yaw"]
	var inst := (load(KENNEY[b["kenney"]]) as PackedScene).instantiate() as Node3D
	var box := _aabb(inst, Transform3D.IDENTITY)
	var s := float(b["kw"]) / maxf(box.size.x, box.size.z)
	inst.scale = Vector3.ONE * s
	var c := box.get_center()
	inst.position = Vector3(-c.x, -box.position.y, -c.z) * s
	holder.add_child(inst)
	return holder

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var have := false
	if n is MeshInstance3D:
		out = xf * (n as MeshInstance3D).get_aabb()
		have = true
	for c in n.get_children():
		if c is Node3D:
			var sub := _aabb(c, xf * (c as Node3D).transform)
			if sub.size != Vector3.ZERO:
				out = sub if not have else out.merge(sub)
				have = true
	return out


## Ready-made world-space triangles from the board's 3D editor (cones, domes, clumps, stairs, anything deformed).
## Flat array of x,y,z per vertex, three vertices per triangle, counter-clockwise seen from outside; Godot wants clockwise.
func _tri_mesh(b: Dictionary) -> Node3D:
	var t: Array = b["tris"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := 0
	while i + 8 < t.size():
		var v0 := Vector3(t[i], t[i + 1], t[i + 2])
		var v1 := Vector3(t[i + 3], t[i + 4], t[i + 5])
		var v2 := Vector3(t[i + 6], t[i + 7], t[i + 8])
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v1)
		i += 9
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	return node
