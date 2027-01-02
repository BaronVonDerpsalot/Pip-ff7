class_name KitOutfit
extends RefCounted
## Clothes made by script for a kit creature with Meshy's biped bones (THE-356, docs/recipes/npc-look.md, "Clothes made by script"): no
## model is bought. Three ways to make a piece: `_shell` takes the creature's own skin where some bones move it and lifts it off the body (sleeves,
## an apron), `_wrap` is a coat or a cape turned round the body and moved by the nearest bit of it, and `_rigid` rides on one bone (hats, collars).
## Everything is worked out in the model's own upright space, in shares of the creature's height, so an outfit fits any biped. The pieces
## are made once for a creature and outfit, and shared.

const MUSTARD := Color("d9a02b")
const MUSTARD_DARK := Color("8a5a1c")
const BLUE := Color("2f4fa8")
const BLUE_DARK := Color("1d2f6b")
const CREAM := Color("f3e6c4")
const BRASS := Color("e0b64a")
const REED := Color("9fae55")
const TORSO: Array[String] = ["Hips", "Spine", "Spine01", "Spine02", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg",
	"LeftShoulder", "RightShoulder"]
const AROUND := 20

static var _made := {}        ## "creature/outfit" -> Array of {bone, mesh, colours}

var _arrays: Array
var _bones: PackedInt32Array
var _weights: PackedFloat32Array
var _verts: PackedVector3Array
var _per := 4
var _main := PackedStringArray()   ## the bone that moves each corner most
var _skin: Skin
var _tall := 1.0
var _low := 0.0
var _pieces: Array[Dictionary] = []


## Puts `outfit` on a creature that is already built. Call again if it is ever built anew.
## Returns the pieces, for whoever may want to take them off again.
static func wear(body: KitCreature, outfit: String) -> Array[Node3D]:
	if outfit == "critic":
		return _critic_on(body)
	var put_on: Array[Node3D] = []
	var skel := body._skeleton
	var found := body._body.find_children("*", "MeshInstance3D", true, false)
	if skel == null or found.is_empty() or skel.find_bone("Head") < 0:
		return put_on
	var mi := found[0] as MeshInstance3D
	var key := body.creature + "/" + outfit
	if not _made.has(key):
		var o := KitOutfit.new()
		o._read(mi, skel)
		o.call("_" + outfit)
		_made[key] = o._pieces
	var line := body._body_mats[0].next_pass as ShaderMaterial
	for p: Dictionary in _made[key]:
		if p.has("body"):
			mi.mesh = p["body"]
			continue
		var piece := MeshInstance3D.new()
		piece.mesh = p["mesh"]
		piece.set_meta("outfit", true)
		if p["bone"] == "":
			skel.add_child(piece)
			piece.skin = mi.skin
			piece.skeleton = NodePath("..")
			piece.transform = mi.transform
		else:
			var on := BoneAttachment3D.new()
			on.bone_name = p["bone"]
			skel.add_child(on)
			on.add_child(piece)
			piece.transform = p["at"]
		put_on.append(piece if p["bone"] == "" else piece.get_parent())
		if p.has("spotted"):
			var cloth := ShaderMaterial.new()
			cloth.shader = preload("res://scripts/towns/hanky.gdshader")
			cloth.set_shader_parameter("worn", true)
			cloth.set_shader_parameter("spots", p["spotted"])
			cloth.next_pass = line
			piece.material_override = cloth
			continue
		for i in (p["colours"] as Array).size():
			var m := ShaderMaterial.new()
			m.shader = KitCreature.TOON
			m.set_shader_parameter("use_texture", p.has("striped"))
			m.set_shader_parameter("base_colour", p["colours"][i])
			if p.has("striped"):
				m.set_shader_parameter("base_tex", _stripes())
			m.next_pass = line
			piece.set_surface_override_material(i, m)
			body._body_mats.append(m)
	return put_on


static var _striped: ImageTexture

## Dark and light all the way down, for a mime's top.
static func _stripes() -> ImageTexture:
	if _striped == null:
		const BANDS := 20.0
		var img := Image.create_empty(4, 512, true, Image.FORMAT_RGBA8)
		for y in 512:
			img.fill_rect(Rect2i(0, y, 4, 1), Color("26304f") if fmod(y / 512.0 * BANDS, 1.0) < 0.42 else CREAM)
		img.generate_mipmaps()
		_striped = ImageTexture.create_from_image(img)
	return _striped


# --- What the body is like ------------------------------------------------------------------------------------------------------

func _read(mi: MeshInstance3D, skel: Skeleton3D) -> void:
	_arrays = mi.mesh.surface_get_arrays(0)
	_verts = _arrays[Mesh.ARRAY_VERTEX]
	_bones = _arrays[Mesh.ARRAY_BONES]
	_weights = _arrays[Mesh.ARRAY_WEIGHTS]
	_skin = mi.skin
	_per = _bones.size() / _verts.size()
	var box := mi.mesh.get_aabb()
	_tall = box.size.y
	_low = box.position.y
	var names := PackedStringArray()
	for b in _skin.get_bind_count():
		names.append(String(_skin.get_bind_name(b)) if _skin.get_bind_name(b) != &"" else skel.get_bone_name(_skin.get_bind_bone(b)))
	for v in _verts.size():
		var best := v * _per
		for j in _per:
			if _weights[v * _per + j] > _weights[best]:
				best = v * _per + j
		_main.append(names[_bones[best]])


func _bind(bone: String) -> int:
	for b in _skin.get_bind_count():
		if String(_skin.get_bind_name(b)) == bone:
			return b
	return 0


## How far the body reaches at a height (0 to 1): [half its width, how far back, how far front], arms and head left out.
func _girth(y: float, band := 0.04) -> Array[float]:
	var out: Array[float] = [0.0, 0.0, 0.0]
	for v in range(0, _verts.size(), 2):
		var p := (_verts[v] - Vector3(0, _low, 0)) / _tall
		if absf(p.y - y) < band and TORSO.has(_main[v]):
			out[0] = maxf(out[0], absf(p.x))
			out[1] = minf(out[1], p.z)
			out[2] = maxf(out[2], p.z)
	return out


## The box round what one bone moves, in shares of the height.
func _round(bone: String) -> AABB:
	var box := AABB()
	var first := true
	for v in _verts.size():
		if _main[v] == bone:
			var p := (_verts[v] - Vector3(0, _low, 0)) / _tall
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
	return box


## The top of the eyes, for a hat that has to leave them showing.
func _over_eyes() -> float:
	var d: Dictionary = KitCreature.KIT["frog"]
	return ((d["eyes"][0] as Vector3).y + float(d["eye_size"]) * 0.45 - _low) / _tall


func _place(p: Vector3) -> Vector3:
	return p * _tall + Vector3(0, _low, 0)


# --- The three ways to make a piece ----------------------------------------------------------------------------------------------

## The body's own skin over `bones`, `off` it, wherever `where` (share of the height) says yes. `cuffs` are bones it stops at with a clean
## edge: the hands for a long sleeve, the forearms for a short one.
func _shell(bones: Array[String], off: float, colour: Color, where := Callable(), cuffs: Array[String] = []) -> void:
	var idx: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = _arrays[Mesh.ARRAY_NORMAL]
	var ends: Array[Plane] = []
	for c in cuffs:
		var here := _joint(c)
		var arm := here - _joint(c.replace("Hand", "ForeArm") if c.ends_with("Hand") else c.replace("Fore", ""))
		ends.append(Plane(arm.normalized(), here))
	var smooth := {}   # the skin is cut into islands for its texture: one normal for each place, or the cloth splits along the cuts
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var out := PackedInt32Array()
	var at := {}
	for v in _verts.size():
		var spot := Vector3i(_verts[v] / _tall * 4000.0)
		smooth[spot] = (smooth.get(spot, Vector3.ZERO) as Vector3) + normals[v]
	for t in range(0, idx.size(), 3):
		var yes := true
		var short := cuffs.is_empty()   # one corner at least is on this side of the cuff
		for k in 3:
			var v := idx[t + k]
			var cuff := cuffs.find(_main[v])
			yes = yes and (bones.has(_main[v]) or cuff >= 0) and (not where.is_valid() or bool(where.call((_verts[v] - Vector3(0, _low, 0)) / _tall)))
			short = short or cuff < 0 or not ends[cuff].is_point_over(_verts[v])
		if not yes or not short:
			continue
		for k in 3:
			var v := idx[t + k]
			if not at.has(v):
				at[v] = verts.size()
				var p := _verts[v]
				var n := (smooth[Vector3i(_verts[v] / _tall * 4000.0)] as Vector3).normalized()
				var cuff := cuffs.find(_main[v])
				if cuff >= 0 and ends[cuff].is_point_over(p):
					p = ends[cuff].project(p)
				verts.append(p + n * off * _tall)
				norms.append(n)
				b.append_array(_bones.slice(v * _per, v * _per + _per))
				w.append_array(_weights.slice(v * _per, v * _per + _per))
			out.append(at[v])
	if not out.is_empty():
		_skinned(verts, norms, b, w, out, colour)


func _joint(bone: String) -> Vector3:
	return _skin.get_bind_pose(_bind(bone)).affine_inverse().origin


func _skinned(verts: PackedVector3Array, norms: PackedVector3Array, b: PackedInt32Array, w: PackedFloat32Array, idx: PackedInt32Array, colour: Color) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = idx
	var uv := PackedVector2Array()   # how far up the body, or out along an arm, for stripes
	for p in verts:
		var at := (p - Vector3(0, _low, 0)) / _tall
		uv.append(Vector2(0.5, maxf(absf(at.x), 1.0 - at.y)))
	a[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if _per == 8 else 0)
	_pieces.append({"bone": "", "mesh": mesh, "colours": [colour]})


## Cloth round the body: `rings` from the top down, each [height, half width, back, front] in shares of the height. Above the hips it goes with the nearest bit of the
## body; below them it hangs, and each leg pushes its own side.
func _wrap(rings: Array, colour: Color, stiff := 0.62) -> void:
	var near: Array[int] = []
	for v in range(0, _verts.size(), 9):
		if TORSO.has(_main[v]) and not _main[v].ends_with("Leg"):
			near.append(v)
	var hips := _round("Hips").get_center().y
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx := PackedInt32Array()
	var legs := [_bind("LeftUpLeg"), _bind("RightUpLeg")]
	for r in rings.size():
		var ring: Array = rings[r]
		var next: Array = rings[mini(r + 1, rings.size() - 1)]
		var last: Array = rings[maxi(r - 1, 0)]
		var lean: float = (float(next[1]) - float(last[1])) / maxf(float(last[0]) - float(next[0]), 0.001)
		for i in AROUND:
			var a := TAU * i / AROUND
			var deep: float = float(ring[3]) if cos(a) > 0.0 else -float(ring[2])
			var p := Vector3(sin(a) * float(ring[1]), float(ring[0]), cos(a) * deep)
			verts.append(_place(p))
			norms.append(Vector3(sin(a), lean, cos(a)).normalized())
			var four := [0, 0, 0, 0]
			var share := [1.0, 0.0, 0.0, 0.0]
			if p.y < hips:
				var push := (1.0 - stiff) * smoothstep(hips, hips - 0.15, p.y)
				var left := smoothstep(-0.08, 0.08, p.x)
				four = [_bind("Hips"), legs[0], legs[1], 0]
				share = [1.0 - push, push * left, push * (1.0 - left), 0.0]
			else:
				var best := near[0]
				for v in near:
					if _verts[v].distance_squared_to(verts[-1]) < _verts[best].distance_squared_to(verts[-1]):
						best = v
				for j in 4:
					four[j] = _bones[best * _per + j]
					share[j] = _weights[best * _per + j]
			for j in _per:
				b.append(four[j] if j < 4 else 0)
				w.append(share[j] if j < 4 else 0.0)
			if r > 0:
				var here := r * AROUND + i
				var on := r * AROUND + (i + 1) % AROUND
				idx.append_array([here - AROUND, on - AROUND, here, on - AROUND, on, here])
	_skinned(verts, norms, b, w, idx, colour)


## A stiff piece on one bone. `parts`: colour -> a list of rings lists, each a lathe round the upright line through `mid`: [height, radius] in shares of
## the height, seen from both sides when `both`. `tilt` in radians, about `mid`.
func _rigid(bone: String, mid: Vector3, parts: Array, tilt := Vector3.ZERO) -> void:
	var mesh := ArrayMesh.new()
	var colours: Array[Color] = []
	for part: Dictionary in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gap: float = part.get("gap", 0.0)      # radians left open at the front
		var wave: float = part.get("wave", 0.0)    # how much the edge ruffles
		var turns: int = part.get("round", 18)
		var rings: Array = part["rings"]
		for r in rings.size() - 1:
			for i in turns:
				var q: Array[Vector3] = []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := gap * 0.5 + (TAU - gap) * float(i + c.x) / turns
					var ring: Array = rings[r + c.y]
					var ruffle := wave * (float(r + c.y) / (rings.size() - 1)) * (1.0 if (i + c.x) % 2 == 0 else -1.0)
					q.append((Vector3(sin(a) * float(ring[1]), float(ring[0]) + ruffle, cos(a) * float(ring[1])) + part.get("off", Vector3.ZERO)) * _tall)
				for side in (2 if part.get("both", false) else 1):
					st.set_smooth_group(side)   # smooth, or the ink line shows between the panels
					for tri: Array in ([[0, 2, 1], [0, 3, 2]] if side == 1 else [[0, 1, 2], [0, 2, 3]]):
						if q[tri[0]].is_equal_approx(q[tri[1]]) or q[tri[1]].is_equal_approx(q[tri[2]]) or q[tri[0]].is_equal_approx(q[tri[2]]):
							continue
						for k: int in tri:
							st.add_vertex(q[k])
		st.generate_normals()
		mesh = st.commit(mesh)
		colours.append(part["colour"])
	var stand := Transform3D(Basis.from_euler(tilt), _place(mid))
	_pieces.append({"bone": bone, "mesh": mesh, "colours": colours, "at": _skin.get_bind_pose(_bind(bone)) * stand})


# --- The wardrobe --------------------------------------------------------------------------------------------------------------

func _coat(colour: Color, loose: float, hem: float, flare: float) -> void:
	var rings := []
	var neck := _neck() + 0.005
	var most: Array[float] = [0.0, 0.0, 0.0]
	for i in 11:
		var y := lerpf(neck, hem, i / 10.0)
		var g := _girth(y)
		var down := i / 10.0
		for k in 3:   # it hangs from the widest it has been: cloth doesn't follow a belly back in
			var reach := absf(g[k])
			most[k] = maxf(most[k] * 0.985, reach)
		rings.append([y, most[0] + loose + flare * down * down, -(most[1] + loose + flare * down * down), most[2] + loose + flare * down * down])
	_wrap(rings, colour)


## Where the head starts.
func _neck() -> float:
	return _round("Head").position.y


func _head_top() -> Vector3:
	var h := _round("Head")
	return Vector3(h.get_center().x, h.end.y, h.get_center().z)


## The top of the skull itself: where the head splits in two above it (a rabbit's ears), a hat sits under the split and they come up through it.
func _skull_top() -> Vector3:
	var top := _head_top()
	const SLICE := 0.017
	var y := _round("Head").get_center().y
	while y < top.y - SLICE:
		var left := -INF   # the nearest of the head to the middle, each side
		var right := INF
		for v in _verts.size():
			if _main[v] == "Head" and absf((_verts[v].y - _low) / _tall - y) < SLICE * 0.5:
				var x := _verts[v].x / _tall
				if x < 0.0:
					left = maxf(left, x)
				else:
					right = minf(right, x)
		if right - left > 0.06 and left > -INF and right < INF:
			return Vector3(top.x, y, top.z)
		y += SLICE
	return top


func _crown(on: Vector3, wide: float) -> Dictionary:
	return {"colour": REED, "both": true, "wave": 0.035, "round": 14, "off": on, "rings": [[0.0, wide], [0.035, wide * 1.04], [0.075, wide * 1.16]]}


## The Archduke's: a long buttoned coat with a high stiff collar, and a very tall hat. `hat` is how tall, `crowned` puts the reed crown on it.
func _duke(hat: float, crowned: bool) -> void:
	_coat(MUSTARD, 0.022, 0.13, 0.035)
	_shell(["LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftShoulder", "RightShoulder"], 0.02, MUSTARD, Callable(), ["LeftHand", "RightHand"])
	var neck := _neck()
	var g := _girth(neck - 0.03, 0.04)
	var wide := maxf(g[0], (g[2] - g[1]) * 0.5) + 0.02
	_rigid("neck", Vector3(0, neck, (g[1] + g[2]) * 0.5), [
		{"colour": MUSTARD_DARK, "both": true, "gap": 1.5, "rings": [[-0.05, wide * 1.0], [0.02, wide * 1.1], [0.09, wide * 1.24]]}])
	for i in 4:   # brass buttons
		var y := neck - 0.1 - i * 0.085
		var front := maxf(_girth(y)[2], _girth(minf(y + 0.1, neck - 0.05))[2]) + 0.03
		_rigid("Spine02" if i < 3 else "Hips", Vector3(0, y, front), [{"colour": BRASS, "round": 6, "rings": [[0.017, 0.0], [0.0, 0.02], [-0.017, 0.0]]}])
	var top := _head_top()
	var r := _round("Head").size.x * 0.27
	var parts := [
		{"colour": MUSTARD, "rings": [[hat, 0.0], [hat, r * 1.12], [hat * 0.5, r * 0.94], [0.02, r]]},
		{"colour": MUSTARD_DARK, "rings": [[0.085, r * 1.0], [0.085, r * 1.07], [0.02, r * 1.08]]},
		{"colour": MUSTARD, "both": true, "rings": [[0.02, r * 0.9], [0.012, r * 1.65]]}]
	if crowned:
		parts.append(_crown(Vector3(0, hat - 0.05, 0), r * 1.13))
	_rigid("Head", Vector3(top.x, _over_eyes() - 0.015, top.z - 0.02), parts, Vector3(-0.1, 0, 0.03))


func _archduke() -> void:
	_duke(0.6, true)


func _archduke_servant() -> void:
	_duke(0.4, false)


## The Duchess's: a round cape, a big frilly collar, and a lampshade.
func _grand(crowned: bool) -> void:
	var neck := _neck() + 0.01
	var top_g := _girth(neck - 0.03, 0.04)
	var arms := maxf(absf(_round("LeftForeArm").end.x), absf(_round("LeftForeArm").position.x))
	var g := _girth(0.45, 0.08)
	var rings := []
	for i in 9:
		var t := i / 8.0
		var y := lerpf(neck, 0.17, t)
		var out := pow(sin(minf(t * 1.25, 1.0) * PI * 0.5), 0.75)
		rings.append([y, lerpf(top_g[0] + 0.015, arms + 0.05, out), -lerpf(absf(top_g[1]) + 0.015, absf(g[1]) + 0.12, out), lerpf(top_g[2] + 0.015, g[2] + 0.13, out)])
	_wrap(rings, BLUE, 0.85)
	var hem: Array = rings[-1]
	_wrap([[0.2, float(hem[1]) + 0.006, float(hem[2]) - 0.006, float(hem[3]) + 0.006], [0.155, float(hem[1]) + 0.012, float(hem[2]) - 0.012, float(hem[3]) + 0.012]], BLUE_DARK, 0.85)
	_rigid("neck", Vector3(0, neck - 0.055, (top_g[1] + top_g[2]) * 0.5), [
		{"colour": CREAM, "both": true, "wave": 0.022, "round": 26, "rings": [[0.02, top_g[0] * 0.8], [0.02, top_g[0] * 1.25], [-0.015, top_g[0] * 1.6]]}], Vector3(0.12, 0, 0))
	var top := _head_top()
	var r := _round("Head").size.x * 0.5
	var parts := [
		{"colour": BLUE, "both": true, "rings": [[0.27, r * 0.45], [0.0, r * 0.98]]},
		{"colour": BRASS, "both": true, "rings": [[0.285, r * 0.46], [0.255, r * 0.52]]},
		{"colour": CREAM, "both": true, "wave": 0.02, "round": 30, "rings": [[0.02, r * 0.97], [-0.03, r * 1.04]]}]
	if crowned:
		parts.append(_crown(Vector3(0, 0.26, 0), r * 0.5))
	_rigid("Head", Vector3(top.x, _over_eyes() + 0.02, top.z - 0.02), parts, Vector3(-0.2, 0, 0.07))


func _duchess() -> void:
	_grand(true)


func _duchess_servant() -> void:
	_grand(false)


## A red spotted handkerchief tied round the neck, its point on the chest: somebody Pip has helped (InTrouble).
func _neckerchief() -> void:
	var neck := _neck() + 0.03
	var g := _girth(neck - 0.06, 0.04)
	var wide := maxf(g[0], (g[2] - g[1]) * 0.5) + 0.015
	var mid := Vector3(0, neck, (g[1] + g[2]) * 0.5)
	_rigid("neck", mid, [{"colour": CREAM, "both": true, "rings": [[-0.06, wide * 1.04], [-0.01, wide * 1.13], [0.035, wide * 1.0]]}])
	_pieces[-1]["spotted"] = 9.0 / _tall
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 6
	var at := func(across: float, down: float) -> Vector3:   # it lies on the chest
		var x := across * wide * 1.02 * (1.0 - down)
		var y := neck - 0.03 - down * 0.17
		var front := maxf(_girth(y)[2] - mid.z, wide * 0.9) + 0.028
		return (Vector3(x, y - neck, front * sqrt(maxf(1.0 - pow(x / (wide * 1.5), 2.0), 0.1)))) * _tall
	for i in N:
		for j in N:
			var a0 := -1.0 + 2.0 * i / N
			var a1 := -1.0 + 2.0 * (i + 1) / N
			var d0 := float(j) / N
			var d1 := float(j + 1) / N
			for c: Vector2 in [Vector2(a0, d0), Vector2(a1, d0), Vector2(a1, d1), Vector2(a0, d0), Vector2(a1, d1), Vector2(a0, d1)]:
				st.add_vertex(at.call(c.x, c.y))
	st.generate_normals()
	_pieces.append({"bone": "neck", "mesh": st.commit(), "colours": [CREAM], "at": _skin.get_bind_pose(_bind("neck")) * Transform3D(Basis.IDENTITY, _place(mid)), "spotted": 9.0 / _tall})


## A captain's cap: a white top, a dark band and a peak.
func _captain() -> void:
	var r := _round("Head").size.x * 0.44
	_rigid("Head", _head_top() - Vector3(0, 0.055, 0), [
		{"colour": CREAM, "rings": [[0.1, 0.0], [0.095, r * 1.1], [0.05, r * 1.15], [0.04, r * 0.95]]},
		{"colour": Color("26304a"), "rings": [[0.05, r * 0.97], [0.0, r]]},
		{"colour": Color("26304a"), "both": true, "off": Vector3(0, 0.004, r * 0.55), "rings": [[0.01, 0.0], [0.0, r * 0.75]]},
		{"colour": BRASS, "round": 6, "off": Vector3(0, 0.05, r * 0.98), "rings": [[0.022, 0.0], [0.0, 0.022], [-0.022, 0.0]]}], Vector3(-0.1, 0, 0))


## A flat cap for a toad who has opinions.
func _cap() -> void:
	var r := _round("Head").size.x * 0.4
	_rigid("Head", _head_top() - Vector3(0, 0.05, 0), [
		{"colour": Color("6d6457"), "rings": [[0.06, 0.0], [0.05, r * 0.8], [0.02, r * 1.12], [0.0, r]]},
		{"colour": Color("544c42"), "both": true, "off": Vector3(0, 0.0, r * 0.6), "rings": [[0.012, 0.0], [0.0, r * 0.72]]}], Vector3(0.08, 0, 0))


## Hard hats with a lamp on, for the moles in the cave (THE-437).
func _miner() -> void:
	_hard_hat(Color("d8a32c"), Color("9c6f1a"))


func _miner_red() -> void:
	_hard_hat(Color("b8483f"), Color("7d2c28"))


func _hard_hat(shell: Color, band: Color) -> void:
	var r := _round("Head").size.x * 0.4
	_rigid("Head", _head_top() - Vector3(0, 0.05, 0), [
		{"colour": shell, "rings": [[0.10, 0.0], [0.092, r * 0.5], [0.06, r * 0.88], [0.0, r]]},
		{"colour": band, "both": true, "rings": [[0.006, r * 0.95], [-0.004, r * 1.3]]},
		{"colour": band, "round": 10, "off": Vector3(0, 0.05, r * 0.86), "rings": [[0.036, 0.0], [0.026, 0.026], [0.0, 0.036], [-0.026, 0.026], [-0.036, 0.0]]},
		{"colour": Color("fff3c0"), "round": 10, "off": Vector3(0, 0.05, r * 0.86 + 0.018), "rings": [[0.028, 0.0], [0.02, 0.02], [0.0, 0.028], [-0.02, 0.02], [-0.028, 0.0]]}], Vector3(-0.05, 0, 0))


## A straw hat with a flower in it, for somebody with standards.
func _straw() -> void:
	var r := _round("Head").size.x * 0.36
	_rigid("Head", _skull_top() - Vector3(0, 0.03, 0), [
		{"colour": Color("e3c97e"), "rings": [[0.09, 0.0], [0.08, r * 0.8], [0.0, r]]},
		{"colour": Color("e3c97e"), "both": true, "wave": 0.006, "rings": [[0.004, r * 0.9], [-0.01, r * 1.75]]},
		{"colour": Color("b8483f"), "rings": [[0.035, r * 0.96], [0.03, r * 1.03], [0.0, r * 1.08]]},
		{"colour": Color("f2f0ea"), "round": 7, "off": Vector3(r * 0.5, 0.055, r * 0.85), "rings": [[0.03, 0.0], [0.0, 0.035], [-0.03, 0.0]]}], Vector3(-0.12, 0, 0.1))


## No clothes: a mouse's great ears pressed down small and round, which makes a water vole of her.
func _vole() -> void:
	const BASE := 0.79
	var verts := _verts.duplicate()
	for v in verts.size():
		var p := (verts[v] - Vector3(0, _low, 0)) / _tall
		if _main[v] == "Head" and p.y > BASE:
			var up := (p.y - BASE) / (1.0 - BASE)
			p.y = BASE + (p.y - BASE) * lerpf(0.8, 0.42, up)
			p.x *= lerpf(1.0, 0.68, minf(up * 2.0, 1.0))
			verts[v] = _place(p)
	var a := _arrays.duplicate()
	a[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if _per == 8 else 0)
	_pieces.append({"body": mesh})


## A beret.
func _beret() -> void:
	var r := _round("Head").size.x * 0.46
	_rigid("Head", _head_top() - Vector3(0.0, 0.05, 0), [
		{"colour": Color("a4503a"), "rings": [[0.085, 0.0], [0.07, r * 0.9], [0.03, r * 1.25], [0.0, r * 0.85]]}], Vector3(-0.1, 0, 0.18))


## A mime: a striped top, a black beret and white gloves.
func _mime() -> void:
	var neck := _neck()
	_shell(["Hips", "Spine", "Spine01", "Spine02", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm"], 0.012, CREAM,
			func(p: Vector3) -> bool: return p.y < neck + 0.01, ["LeftForeArm", "RightForeArm"])
	_pieces[-1]["striped"] = true
	_shell(["LeftHand", "RightHand"], 0.008, Color("fbf8f0"))
	var r := _round("Head").size.x * 0.46
	_rigid("Head", _head_top() - Vector3(0.0, 0.05, 0), [
		{"colour": Color("26222b"), "rings": [[0.085, 0.0], [0.07, r * 0.9], [0.03, r * 1.25], [0.0, r * 0.85]]}], Vector3(-0.1, 0, 0.18))


## A food critic: a big napkin round the neck and a dark beret. The goose has no bones to hang an outfit on, so they are set on him by hand.
static func _critic_on(body: KitCreature) -> Array[Node3D]:
	var put_on: Array[Node3D] = []
	var tall := body.height
	var bib := PrismMesh.new()
	bib.size = Vector3(0.24, 0.24, 0.02) * tall
	var ring := CylinderMesh.new()
	ring.bottom_radius = 0.1 * tall
	ring.top_radius = 0.085 * tall
	ring.height = 0.06 * tall
	var beret := CylinderMesh.new()
	beret.bottom_radius = 0.1 * tall
	beret.top_radius = 0.06 * tall
	beret.height = 0.05 * tall
	for p: Array in [[ring, Color("e8a0a0"), Vector3(0, 0.62, 0.215), Vector3(-0.25, 0, 0)], [bib, Color("e8a0a0"), Vector3(0, 0.49, 0.325), Vector3(-0.12, 0, PI)], [beret, Color("3a2f4a"), Vector3(0, 1.0, 0.16), Vector3(-0.15, 0, -0.25)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.transform = body._body.transform.affine_inverse() * Transform3D(Basis.from_euler(p[3]), p[2] * tall)
		var m := ShaderMaterial.new()
		m.shader = KitCreature.TOON
		m.set_shader_parameter("use_texture", false)
		m.set_shader_parameter("base_colour", p[1])
		m.next_pass = body._body_mats[0].next_pass
		mi.material_override = m
		body._body.add_child(mi)
		put_on.append(mi)
	return put_on


## A painter: a loose blue smock with its sleeves rolled up, and a beret.
func _painter() -> void:
	_coat(Color("5f86b8"), 0.02, 0.3, 0.03)
	_shell(["LeftArm", "RightArm", "LeftShoulder", "RightShoulder"], 0.02, Color("5f86b8"), Callable(), ["LeftForeArm", "RightForeArm"])
	var r := _round("Head").size.x * 0.4
	_rigid("Head", _skull_top() - Vector3(0.0, 0.07, 0), [
		{"colour": Color("a4503a"), "rings": [[0.085, 0.0], [0.07, r * 0.9], [0.03, r * 1.25], [0.0, r * 0.85]]}], Vector3(-0.1, 0, 0.18))
