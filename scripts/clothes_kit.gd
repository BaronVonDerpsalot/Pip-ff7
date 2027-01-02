class_name ClothesKit
extends KitOutfit
## Clothes cut by script for any kit creature with Meshy's biped bones (THE-473, docs/recipes/clothes-kit.md). Where KitOutfit's pieces are flat
## colours hung one by one, a whole outfit here is ONE skinned mesh on one painted cloth, so it costs a body's worth of drawing and no more.
## Every piece is a `sheet`: a function from (u, v) to a place on the body, given thickness, a painted region and bones to hold it.
## Three colours can be changed on any outfit, by name or by hand: main, trim and metal (`PALETTES`, `colours`). The mesh doesn't change for that.
## Cut ahead of time into assets/clothes/ (tools/clothes_kit/fit.tscn -- --bake), or on the spot where there is no such file.

const CLOTH := "res://assets/clothes/cloth.png"
const MASK := "res://assets/clothes/cloth_mask.png"
const CUT := "res://assets/clothes/%s_%s.res"
## tools/clothes_kit/cloth.py paints these: [x, y, wide, high] out of 1024.
const REGIONS := {
	"coat": [0, 0, 512, 512], "skirt": [512, 0, 512, 384], "shade": [512, 384, 512, 128], "pallu": [0, 512, 768, 160],
	"main": [0, 672, 256, 160], "trim": [256, 672, 256, 160], "lace": [512, 672, 256, 160], "metal": [768, 512, 256, 64],
	"reed": [768, 576, 256, 96], "waistcoat": [768, 672, 256, 256], "feather": [0, 832, 512, 96], "hat": [512, 832, 256, 192],
	"print": [0, 928, 512, 96],
}
## Outfit -> the palette it wears unless told otherwise.
const WARDROBE := {"archduke": "gold", "archduke_servant": "mustard", "duchess": "royal", "duchess_servant": "blue"}
## Outfit -> how much it shines (pip_toon's `silk`). Only the cousins' do (the user, 2027-01-01: "shine like the glint from the nebula pools, but more subtly").
const SILK := {"archduke": 1.0, "duchess": 0.7}   # her printed skirt already moves a lot of light and dark about (flash_check, 2027-01-02)
## No purple: that's the murk's.
const PALETTES := {
	"gold": {"main": Color("f2a61c"), "trim": Color("8a4a17"), "metal": Color("ffe07a")},       # the cousins' own: the brightest in town
	"royal": {"main": Color("2760e8"), "trim": Color("182f8c"), "metal": Color("ffc93c")},
	"mustard": {"main": Color("cf9638"), "trim": Color("74502a"), "metal": Color("d8b866")},
	"blue": {"main": Color("42609f"), "trim": Color("26376a"), "metal": Color("cfa650")},
	"brick": {"main": Color("b9493a"), "trim": Color("6b2a25"), "metal": Color("eac25a")},
	"moss": {"main": Color("558a5e"), "trim": Color("2b4f3b"), "metal": Color("eac25a")},
	"teal": {"main": Color("2f8f86"), "trim": Color("1b5754"), "metal": Color("f0c75a")},
	"marigold": {"main": Color("e07b2c"), "trim": Color("8f2f3a"), "metal": Color("f4d468")},
}
const SPINES: Array[String] = ["Hips", "Spine", "Spine01", "Spine02", "LeftShoulder", "RightShoulder"]
const LEAST := 24          ## how many ways round the body is measured
const FLOORS := 30         ## and at how many heights

## Every pattern here is drawn on the plain frog, in shares of his height. These are his heights that matter, and `_measure` finds the same ones on
## whoever is being dressed, so that a coat's waist comes at their waist: [sole, knee, hips, under the chin, top of the head].
const DRAWN_ON: Array[float] = [0.0, 0.204, 0.374, 0.688, 1.0]
const DRAWN_HEAD := 0.453  ## how wide his head is, and his neck, for hats and collars
const DRAWN_NECK := 0.205

static var fresh := false  ## cut again even where there is a file (the fitting room, and the bake)

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _reach := PackedFloat32Array()
var _who := ""             ## the creature
var _mid := -0.037         ## the middle of the body, front to back
var _theirs: Array[float] = DRAWN_ON.duplicate()
var _head := 1.0           ## how wide their head is beside his
var _neck_wide := 1.0
var _near := {}            ## "trunk" or "LeftForeArm" ... -> corners of the body that can hold cloth


## Dresses a creature. `colours`: a palette's name, or any of {"main", "trim", "metal"}; what isn't given is worked out from the main colour.
static func put_on(body: KitCreature, outfit: String, colours: Variant = null) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var skel := body._skeleton
	var found := body._body.find_children("*", "MeshInstance3D", true, false)
	if skel == null or found.is_empty() or skel.find_bone("Head") < 0:
		return out
	var mi := found[0] as MeshInstance3D
	var piece := MeshInstance3D.new()
	piece.mesh = cut(body.creature, outfit, mi, skel)
	_bared(mi, piece.mesh, "%s/%s/body%s" % [body.creature, outfit, "/eyes" if body._swirl_ready else ""])
	piece.set_meta("outfit", true)
	skel.add_child(piece)
	piece.skin = mi.skin
	piece.skeleton = NodePath("..")
	piece.transform = mi.transform
	var m := ShaderMaterial.new()
	m.shader = KitCreature.TOON
	m.set_shader_parameter("base_tex", load(CLOTH))
	m.set_shader_parameter("area_mode", 3)
	m.set_shader_parameter("area_mask", load(MASK))
	m.set_shader_parameter("silk", SILK.get(outfit, 0.0))
	m.next_pass = body._body_mats[0].next_pass
	piece.set_surface_override_material(0, m)
	recolour(piece, colours if colours != null else WARDROBE[outfit])
	body._body_mats.append(m)
	out.append(piece)
	return out


## Another colour for clothes already on.
static func recolour(piece: MeshInstance3D, colours: Variant) -> void:
	var c := {}
	if colours is Dictionary:
		c = (colours as Dictionary).duplicate()
		var main: Color = c.get_or_add("main", PALETTES["mustard"]["main"])
		c.get_or_add("trim", Color.from_hsv(main.h, minf(main.s * 1.05, 1.0), main.v * 0.52))
		c.get_or_add("metal", PALETTES["mustard"]["metal"])
	else:
		c = PALETTES[colours]
	var m := piece.get_surface_override_material(0) as ShaderMaterial
	m.set_shader_parameter("fur_colour", c["main"])
	m.set_shader_parameter("belly_colour", c["trim"])
	m.set_shader_parameter("marking_colour", c["metal"])


## The body without what the clothes hide, for somebody modelled in clothes of their own, which would show through. Its eyes stay marked.
static func _bared(mi: MeshInstance3D, cloth: ArrayMesh, key: String) -> void:
	if not cloth.has_meta("kept"):
		return
	if not _made.has(key):
		var a := mi.mesh.surface_get_arrays(0)
		a[Mesh.ARRAY_INDEX] = cloth.get_meta("kept")
		var flags: int = mi.mesh.surface_get_format(0) & ~((1 << Mesh.ARRAY_MAX) - 1) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags & 0xffffffff)
		_made[key] = mesh
	mi.mesh = _made[key]


## The triangles of the body that still show: all but the trunk and legs between the chin and `low` (a height on the frog).
func _still_shows(low: float) -> PackedInt32Array:
	var kept := PackedInt32Array()
	var idx: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):
		var under := true
		for k in 3:
			var v := idx[t + k]
			var y := _share(v).y
			under = under and (TORSO.has(_main[v]) or _main[v] in ["LeftArm", "RightArm"]) and y > theirs(low) and y < theirs(0.74)
		if not under:
			kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
	return kept


static func cut(creature: String, outfit: String, mi: MeshInstance3D, skel: Skeleton3D) -> ArrayMesh:
	var key := creature + "/" + outfit
	if not _made.has(key):
		var file := CUT % [creature, outfit]
		if not fresh and ResourceLoader.exists(file):
			_made[key] = load(file)
		else:
			var k := ClothesKit.new()
			k._who = creature
			k._read(mi, skel)
			k._measure()
			k.call("_cut_" + outfit)
			_made[key] = k._sewn()
			if creature.ends_with("_bright"):
				(_made[key] as ArrayMesh).set_meta("kept", k._still_shows(0.10 if outfit.begins_with("duchess") else 0.062))
	return _made[key]


# --- Measuring -------------------------------------------------------------------------------------------------------------------

func _share(v: int) -> Vector3:
	return (_verts[v] - Vector3(0, _low, 0)) / _tall


## How far out the trunk comes, every way round at every height, arms left out. Gaps are filled from their neighbours.
func _measure() -> void:
	_theirs = [0.0, _in_shares(_joint("LeftLeg")).y, _in_shares(_joint("Hips")).y, _in_shares(_joint("neck")).y, 1.0]
	_mid = _in_shares(_joint("Spine02")).z - 0.003
	_head = _round("Head").size.x / DRAWN_HEAD
	_reach.resize(FLOORS * LEAST)
	_reach.fill(0.0)
	var trunk: Array[int] = []
	for v in _verts.size():
		if not TORSO.has(_main[v]):
			continue
		var p := _share(v)
		if v % 4 == 0 and not _main[v].ends_with("Leg"):
			trunk.append(v)
		var a := roundi(atan2(p.x, p.z - _mid) / TAU * LEAST)
		var y := roundi(p.y * (FLOORS - 1))
		for dy in [-1, 0, 1]:
			for da in [-1, 0, 1]:
				if y + dy >= 0 and y + dy < FLOORS:
					var i: int = (y + dy) * LEAST + posmod(a + da, LEAST)
					_reach[i] = maxf(_reach[i], Vector2(p.x, p.z - _mid).length())
	_near["trunk"] = trunk
	for step in 2:
		var was := _reach.duplicate()
		for y in FLOORS:
			for a in LEAST:
				var sum := 0.0
				var many := 0
				for d: Vector2i in [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var r := was[clampi(y + d.y, 0, FLOORS - 1) * LEAST + posmod(a + d.x, LEAST)]
					if r > 0.0:
						sum += r
						many += 1
				if many > 0:
					_reach[y * LEAST + a] = maxf(sum / many, was[y * LEAST + a] * 0.97)
	_neck_wide = clampf(maxf(reach(PI * 0.5, 0.66), reach(PI, 0.66)) / DRAWN_NECK, 0.5, 1.3)


## From a height on the frog to the same place on them.
func theirs(y: float) -> float:
	for i in range(1, DRAWN_ON.size()):
		if y <= DRAWN_ON[i] or i == DRAWN_ON.size() - 1:
			return remap(y, DRAWN_ON[i - 1], DRAWN_ON[i], _theirs[i - 1], _theirs[i])
	return y


## Radians round from the front (his left is positive), share of the height -> how far from the middle the trunk is.
func reach(a: float, y: float) -> float:
	var af := fposmod(a / TAU, 1.0) * LEAST
	var yf := clampf(theirs(y), 0.0, 1.0) * (FLOORS - 1)
	var a0 := int(af)
	var y0 := int(yf)
	var get_at := func(i: int, j: int) -> float: return _reach[mini(j, FLOORS - 1) * LEAST + posmod(i, LEAST)]
	return lerpf(lerpf(get_at.call(a0, y0), get_at.call(a0 + 1, y0), af - a0), lerpf(get_at.call(a0, y0 + 1), get_at.call(a0 + 1, y0 + 1), af - a0), yf - y0)


func out_at(a: float, y: float, r: float) -> Vector3:
	return Vector3(sin(a) * r, y, _mid + cos(a) * r)


# --- Sewing ----------------------------------------------------------------------------------------------------------------------

## The one piece there is. `f` takes u and v (0 to 1) to a place in shares of the height; `nu` by `nv` panels. `hold` is a bone's name, or
## "trunk" (goes with the nearest of the body) or "hang" (the same down to the hips, and the legs push it below). `how`:
## round: u joins up with itself; thick: 0 for cloth nobody sees the back of; lined: the region its back shows; flip: the other side is the outside;
## part: [u0, v0, u1, v1] of the region; times: how often it repeats round u, each the mirror of the last so that no seam shows (nu must divide by it); stiff: how little the legs push it.
func sheet(f: Callable, nu: int, nv: int, hold: String, region: String, how := {}) -> void:
	var round_it: bool = how.get("round", false)
	var thick: float = how.get("thick", 0.008)
	var way := -1.0 if how.get("flip", false) else 1.0
	var wide := nu + 1
	var on_body := hold in ["trunk", "hang", "Left", "Right", "Hips"] or hold.begins_with("Spine")
	var spots: Array[Vector3] = []
	for j in nv + 1:
		for i in wide:
			var spot: Vector3 = f.call(float(i % nu if round_it else i) / nu, float(j) / nv)
			if on_body:
				spot.y = theirs(spot.y)
			spots.append(spot)
	var norms: Array[Vector3] = []
	for j in nv + 1:
		for i in wide:
			var l := spots[j * wide + (posmod(i - 1, nu) if round_it else maxi(i - 1, 0))]
			var r := spots[j * wide + (posmod(i + 1, nu) if round_it else mini(i + 1, nu))]
			var up := spots[maxi(j - 1, 0) * wide + i]
			var down := spots[mini(j + 1, nv) * wide + i]
			var n := (down - up).cross(r - l)
			if n.length_squared() < 1e-12:   # a point, where a lathe closes: straight along the next ring's middle
				var ring := spots[(1 if j == 0 else nv - 1) * wide + i] - spots[(1 if j == 0 else nv - 1) * wide + posmod(i + nu / 2, wide)]
				var ring2 := spots[(1 if j == 0 else nv - 1) * wide + posmod(i + nu / 4, wide)] - spots[(1 if j == 0 else nv - 1) * wide + posmod(i + nu * 3 / 4, wide)]
				n = ring.cross(ring2) * (1.0 if j == 0 else -1.0)
			norms.append(n.normalized() * way)
	var held: Array = []
	for p in spots:
		held.append(_held(p, hold, how.get("stiff", 0.5)))
	var first := _v.size()
	var part: Array = how.get("part", [0.0, 0.0, 1.0, 1.0])
	for side in (2 if thick > 0.0 else 1):
		var r: Array = REGIONS[region if side == 0 else how.get("lined", region)]
		for j in nv + 1:
			for i in wide:
				var at := j * wide + i
				_v.append(_place(spots[at] - norms[at] * thick * side))
				_n.append(norms[at] * (1.0 if side == 0 else -1.0))
				var along := float(i) / nu * float(how.get("times", 1))
				along = along if not how.has("times") else pingpong(along, 1.0)
				var q := Vector2(lerpf(part[0], part[2], along), lerpf(part[1], part[3], float(j) / nv))
				_uv.append((Vector2(r[0], r[1]) + Vector2(3, 3) + q * (Vector2(r[2], r[3]) - Vector2(6, 6))) / 1024.0)
				_b.append_array(held[at][0])
				_w.append_array(held[at][1])
	var all := spots.size()
	var quad := func(a: int, b: int, c: int, d: int) -> void:   # clockwise from outside
		for t: Array in ([[a, b, c], [a, c, d]] if way > 0.0 else [[a, c, b], [a, d, c]]):
			if not (_v[t[0]].is_equal_approx(_v[t[1]]) or _v[t[1]].is_equal_approx(_v[t[2]]) or _v[t[0]].is_equal_approx(_v[t[2]])):
				_i.append_array(t)
	for j in nv:
		for i in nu:
			var at := first + j * wide + i
			quad.call(at, at + 1, at + wide + 1, at + wide)
			if thick > 0.0:
				quad.call(all + at, all + at + wide, all + at + wide + 1, all + at + 1)
	if thick > 0.0:
		for i in nu:
			var top := first + i
			var low := first + nv * wide + i
			quad.call(all + top, all + top + 1, top + 1, top)
			quad.call(low, low + 1, all + low + 1, all + low)
		if not round_it:
			for j in nv:
				var l := first + j * wide
				var r := l + nu
				quad.call(all + l, l, l + wide, all + l + wide)
				quad.call(r, all + r, all + r + wide, r + wide)


## Which bones hold a bit of cloth, and how much each.
func _held(p: Vector3, hold: String, stiff: float) -> Array:
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	b.resize(_per)
	w.resize(_per)
	if hold != "trunk" and hold != "hang" and not _near.has(hold):
		b[0] = _bind(hold)
		w[0] = 1.0
		return [b, w]
	var hips := theirs(0.385)
	if hold == "hang" and p.y < hips:
		var push := (1.0 - stiff) * smoothstep(hips, hips - 0.17, p.y)
		var left := smoothstep(-0.09, 0.09, p.x)
		b[0] = _bind("Hips")
		b[1] = _bind("LeftUpLeg")
		b[2] = _bind("RightUpLeg")
		w[0] = 1.0 - push
		w[1] = push * left
		w[2] = push * (1.0 - left)
		return [b, w]
	var best: Array[Vector2] = []   # the nearest few share it, so a fold never splits between two bones
	var at := _place(p)
	for v: int in _near["trunk" if hold == "hang" else hold]:
		var d := _verts[v].distance_squared_to(at)
		if best.size() < 6 or d < best[-1].x:
			best.append(Vector2(d, v))
			best.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
			if best.size() > 6:
				best.pop_back()
	var sums := {}
	for q in best:
		for k in _per:
			var bone := _bones[int(q.y) * _per + k]
			sums[bone] = float(sums.get(bone, 0.0)) + _weights[int(q.y) * _per + k] / (q.x + 0.0004 * _tall * _tall)
	var order := sums.keys()
	order.sort_custom(func(x: int, y: int) -> bool: return sums[x] > sums[y])
	var total := 0.0
	for k in mini(_per, order.size()):
		total += sums[order[k]]
	for k in mini(_per, order.size()):
		b[k] = order[k]
		w[k] = sums[order[k]] / total
	return [b, w]


## Cloth cut from the creature's own skin (KitOutfit._shell), sewn on to the rest in a region.
func skin_cloth(bones: Array[String], off: float, region: String, cuffs: Array[String] = [], where := Callable()) -> void:
	_shell(bones, off, Color.WHITE, where, cuffs)
	if _pieces.is_empty():
		return
	var a := (_pieces.pop_back()["mesh"] as ArrayMesh).surface_get_arrays(0)
	var first := _v.size()
	var r: Array = REGIONS[region]
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		var q := (p - Vector3(0, _low, 0)) / _tall
		q = Vector3(clampf(0.5 + (q.z - _mid) * 1.6, 0.03, 0.97), 0, clampf(absf(q.x) * 2.2, 0.03, 0.97))
		_uv.append((Vector2(r[0], r[1]) + Vector2(q.x, q.z) * Vector2(r[2], r[3])) / 1024.0)
	_v.append_array(a[Mesh.ARRAY_VERTEX])
	_n.append_array(a[Mesh.ARRAY_NORMAL])
	_b.append_array(a[Mesh.ARRAY_BONES])
	_w.append_array(a[Mesh.ARRAY_WEIGHTS])
	for i: int in a[Mesh.ARRAY_INDEX]:
		_i.append(first + i)


## Something turned on a lathe, held by one bone. `rings`: [height, radius] from the top down. `stand` puts it in place, in shares of the height.
func lathe(bone: String, stand: Transform3D, rings: Array, region: String, how := {}) -> void:
	var bend: Vector3 = how.get("bend", Vector3.ZERO)   # how far its top leans over, as a curve
	var high: float = maxf(float(rings[0][0]), 0.001)
	var sides: int = how.get("sides", 18)
	var squash: float = how.get("squash", 1.0)
	how["round"] = true
	sheet(func(u: float, v: float) -> Vector3:
		var ring: Array = rings[roundi(v * (rings.size() - 1))]
		var a := u * TAU
		var r := float(ring[1])
		if how.has("wave"):
			r += float(how["wave"]) * v * cos(a * int(how["waves"]))
		var lean := clampf(float(ring[0]) / high, 0.0, 1.0)
		return stand * (Vector3(sin(a) * r, ring[0], cos(a) * r * squash) + bend * lean * lean), sides, rings.size() - 1, bone, region, how)


## Upright along `axis` at `at`: for a ring round an arm.
func along(at: Vector3, axis: Vector3) -> Transform3D:
	var y := axis.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


## A point along an arm and the way it goes: 0 at the elbow, 1 at the wrist. Negative is up the arm.
func forearm(side: String, t: float) -> Transform3D:
	var elbow := _in_shares(_joint(side + "ForeArm"))
	var other := _in_shares(_joint(side + "Hand")) if t >= 0.0 else _in_shares(_joint(side + "Arm"))
	return along(elbow.lerp(other, absf(t)), elbow - other if t >= 0.0 else other - elbow)


func _in_shares(p: Vector3) -> Vector3:
	return (p - Vector3(0, _low, 0)) / _tall


## How thick the arm is there.
func arm_reach(side: String, t: float) -> float:
	var on := forearm(side, t).affine_inverse()
	var all := PackedFloat32Array([0.02])
	for v in _verts.size():
		if _main[v] == side + ("ForeArm" if t >= 0.0 else "Arm"):
			var p := on * _share(v)
			if absf(p.y) < 0.018:
				all.append(Vector2(p.x, p.z).length())
	all.sort()
	return all[int(all.size() * 0.8)]


func hoop(bone: String, stand: Transform3D, r: float, fat: float, region := "metal", sides := 14) -> void:
	lathe(bone, stand, [[fat, r], [0.0, r + fat], [-fat, r]], region, {"sides": sides, "thick": 0.0})


func bead(bone: String, at: Vector3, r: float, region := "metal", flat := 1.0) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		return at + Vector3(sin(u * TAU) * sin(v * PI) * r, cos(v * PI) * r, cos(u * TAU) * sin(v * PI) * r * flat), 6, 3, bone, region, {"round": true, "thick": 0.0})


func _sewn() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_BONES] = _b
	a[Mesh.ARRAY_WEIGHTS] = _w
	a[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if _per == 8 else 0)
	return mesh


# --- Pieces several outfits share ------------------------------------------------------------------------------------------------

## Hats sit over the middle of the head.
func _skull_z() -> float:
	return _round("Head").get_center().z - 0.033


func _over_eyes() -> float:
	return super() if _who == "frog" else _round("Head").end.y - 0.012


func reeds(stand: Transform3D, r: float) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var tip := 1.0 if roundi(u * 28) % 2 == 1 else 0.45
		var high := (1.0 - v) * 0.085 * tip
		return stand * Vector3(sin(a) * r * (1.0 + high * 1.6), high, cos(a) * r * (1.0 + high * 1.6)), 28, 1, "Head", "reed", {"round": true, "thick": 0.006})


# --- The Archduke's side: French ---------------------------------------------------------------------------------------------------

## The shoulders' skin runs on up into the jaw: cloth stops short of it.
func _off_jaw(p: Vector3) -> bool:
	var arm := _in_shares(_joint("LeftArm")).x
	if absf(p.x) < arm * 0.62:   # the coat itself covers the rest
		return false
	return p.y < theirs(0.695) or absf(p.x) > arm and p.y < theirs(0.688) + 0.03


func _court_coat(loose: float) -> void:
	var neck := 0.728
	var hem := 0.10
	sheet(func(u: float, v: float) -> Vector3:
		var y := lerpf(neck, hem, v)
		var open := 0.62 + 0.10 * sin(v * PI) + 0.55 * smoothstep(0.45, 1.0, v)   # cut away from the waist down
		var a := lerpf(open, TAU - open, u)
		var body := (reach(a, y) + reach(a, y + 0.05) + reach(a, y - 0.05)) / 3.0
		for up in 6:   # it hangs from the widest it has been
			body = maxf(body, reach(a, lerpf(y, 0.5, up / 6.0)) * 0.97 if y < 0.5 else 0.0)
		var skirt := smoothstep(0.50, 1.0, v)
		var back := 0.5 - 0.5 * cos(a)
		var r := body + loose + skirt * (0.045 + 0.05 * back)
		r += skirt * 0.016 * cos(a * 11.0)          # folds in the tails
		r -= 0.007 * exp(-pow((v - 0.50) / 0.10, 2.0))  # taken in at the waist
		return out_at(a, y + 0.018 * skirt * back, r), 44, 16, "hang", "coat", {"lined": "trim", "stiff": 0.55})
	skin_cloth(["LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftShoulder", "RightShoulder"], loose * 0.8, "main", ["LeftHand", "RightHand"], _off_jaw)


func _cuffs(fine: bool) -> void:
	for side: String in ["Left", "Right"]:
		var bone := side + "ForeArm"
		var r := arm_reach(side, 0.7) + 0.020
		lathe(bone, forearm(side, 0.68), [[0.052, r * 1.0], [0.058, r * 1.34], [0.02, r * 1.30], [-0.030, r * 1.14]], "trim", {"sides": 14, "thick": 0.01})
		if fine:
			lathe(bone, forearm(side, 0.92), [[0.02, r * 0.9], [-0.01, r * 1.12], [-0.045, r * 1.35]], "lace", {"sides": 24, "wave": 0.008, "waves": 8, "thick": 0.005})
		var on := forearm(side, 0.68)
		for k in 2:
			bead(bone, on * Vector3(0.0, 0.030 - k * 0.034, r * 1.33), 0.011)


func _stiff_collar(high: float) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := lerpf(0.98, TAU - 0.98, u)
		var front := pow(absf(u * 2.0 - 1.0), 3.0)      # it rises to a point each side of his chin
		var up := (1.0 - v) * (high + 0.035 * front)
		var r := 0.212 * _neck_wide + up * 0.52 - 0.02 * front
		return Vector3(sin(a) * r, 0.690 + up, _mid + 0.022 + cos(a) * (r * 0.98)), 24, 3, "Spine", "trim", {"lined": "main", "flip": false, "thick": 0.011, "part": [0.0, 0.0, 1.0, 0.8]})


func _waistcoat() -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u)
		var low := 0.345 - 0.055 * (1.0 - absf(absf(a) - 0.22) * 1.3)   # two points at the bottom
		var y := lerpf(0.70, low, v)
		return out_at(a, y, maxf(reach(a, y), reach(a, lerpf(y, 0.47, 0.6)) * 0.97) + 0.014), 16, 12, "trunk", "waistcoat", {"thick": 0.007})
	for i in 5:
		var y := 0.565 - i * 0.052
		bead("Spine02", out_at(0.0, y, reach(0.0, y) + 0.021), 0.0125, "metal", 0.7)


func _lace(tiers: int) -> void:
	for k in tiers:
		var top := 0.700 - k * 0.030
		var wide := 0.060 + 0.012 * k
		var long := 0.070 + 0.016 * k
		sheet(func(u: float, v: float) -> Vector3:
			var x := (u * 2.0 - 1.0)
			var y := top - v * long * (1.0 - 0.28 * absf(x))
			var out := 0.030 - 0.007 * k + 0.014 * v + 0.010 * v * cos(x * PI * 3.0)
			var a := x * lerpf(0.16, wide * 5.2, v)
			return out_at(a, y, maxf(reach(a, y), 0.172) + out), 14, 3, "Spine01", "lace", {"thick": 0.005})


## Breeches gathered at the knee, and white stockings.
func _breeches() -> void:
	sheet(func(u: float, v: float) -> Vector3:   # the seat of them
		var a := u * TAU + PI
		var y := lerpf(0.46, 0.27, v)
		return out_at(a, y, (reach(a, y) + 0.004) * (1.0 - 0.25 * smoothstep(0.7, 1.0, v))), 24, 6, "hang", "trim", {"round": true, "thick": 0.0})
	for side: String in ["Left", "Right"]:
		var skin: Array[int] = []
		for v in _verts.size():
			if _main[v] in [side + "UpLeg", side + "Leg", side + "Foot"]:
				skin.append(v)
		_near[side] = skin
		var slice := func(y: float) -> Vector3:   # the middle of the leg there, and how thick it is in y
			var box := AABB()
			var first := true
			for v: int in skin:
				var p := _share(v)
				if absf(p.y - theirs(y)) < 0.016:
					box = AABB(p, Vector3.ZERO) if first else box.expand(p)
					first = false
			return Vector3(box.get_center().x, maxf(box.size.x, box.size.z) * 0.5, box.get_center().z)
		for cloth: Array in [[0.345, 0.185, "trim", 0.016, 7], [0.205, 0.058, "lace", 0.014, 7]]:
			var rings: Array[Vector3] = []
			for k in int(cloth[4]) + 1:
				rings.append(slice.call(lerpf(cloth[0], cloth[1], float(k) / int(cloth[4]))))
			sheet(func(u: float, v: float) -> Vector3:
				var at: Vector3 = rings[roundi(v * int(cloth[4]))]
				var a := u * TAU + PI
				var r: float = minf(at.y, 0.10) + float(cloth[3])
				if cloth[2] == "trim":
					r += 0.014 * sin(v * PI) - 0.008 * smoothstep(0.85, 1.0, v) + 0.004 * cos(a * 7.0) * v
				return Vector3(at.x + sin(a) * r, lerpf(cloth[0], cloth[1], v), at.z + cos(a) * r), 14, cloth[4], side, cloth[2], {"round": true, "thick": 0.0})
		var knee: Vector3 = slice.call(0.19)
		bead(side + "UpLeg", Vector3(knee.x + (1.0 if side == "Left" else -1.0) * minf(knee.y * 0.72 + 0.012, 0.07), 0.196, knee.z + 0.045), 0.011)


func _tall_hat(high: float, grand: bool) -> void:
	var on := Transform3D(Basis.from_euler(Vector3(-0.10, 0, 0.05)).scaled(Vector3.ONE * _head), Vector3(0.0, _over_eyes() - 0.012, _skull_z()))
	var bend := Vector3(-0.045, 0, -0.02) * high / 0.6
	var r := 0.118
	var rings := [[high, 0.0], [high - 0.002, r * 1.06], [high - 0.022, r * 1.16]]
	for i in 7:
		var t := 1.0 - (i + 1) / 7.0
		rings.append([lerpf(0.0, high - 0.022, t), r * (1.0 - 0.17 * sin(t * PI) + 0.14 * t * t)])
	lathe("Head", on, rings, "hat", {"bend": bend, "thick": 0.0, "sides": 22})
	var band := [[0.088, r * 0.985], [0.084, r * 1.07], [0.018, r * 1.11], [0.010, r * 1.05]]
	lathe("Head", on, band, "trim", {"thick": 0.0, "sides": 22})
	lathe("Head", on, [[0.02, r * 0.95], [-0.075, r * 0.98]], "trim", {"thick": 0.0, "sides": 18})   # down on to his head, so no light shows under it
	sheet(func(u: float, v: float) -> Vector3:   # the brim, curled up at the sides
		var a := u * TAU
		var out := lerpf(r * 0.5, r * 1.95, v)
		return on * Vector3(sin(a) * out, 0.006 + 0.045 * v * v * sin(a) * sin(a) - 0.012 * v * v * cos(a) * cos(a), cos(a) * out * 0.96), 26, 3, "Head", "hat", {"round": true, "thick": 0.011, "part": [0.0, 0.05, 1.0, 0.4]})
	if not grand:
		return
	reeds(on * Transform3D(Basis.from_euler(Vector3(-0.03, 0, 0.10)), bend + Vector3(0, high - 0.014, 0)), r * 1.17)
	for k in 2:   # gold cord above the band
		hoop("Head", on * Transform3D(Basis.IDENTITY, Vector3(0, 0.098 + k * 0.018, 0)), r * 0.995, 0.009, "metal", 20)
	var pin := on * Vector3(r * 0.84, 0.055, r * 0.80)
	var face := Transform3D(Basis(Vector3.UP, 0.80) * Basis(Vector3.RIGHT, PI * 0.5), pin)
	lathe("Head", face, [[0.012, 0.0], [0.010, 0.030], [0.0, 0.056]], "lace", {"sides": 20, "wave": 0.005, "waves": 10, "thick": 0.006})
	lathe("Head", face, [[0.022, 0.0], [0.020, 0.022], [0.010, 0.030]], "trim", {"sides": 12, "thick": 0.0})
	bead("Head", face * Vector3(0, 0.024, 0), 0.012)
	for k in 3:   # three feathers, each up, out and over, the longest at the back
		var long := 1.0 + 0.22 * k
		sheet(func(u: float, v: float) -> Vector3:
			var t := u
			var spine := Vector3(0.02 + (0.24 - 0.07 * k) * t, 0.01 + (0.50 * t - 0.17 * t * t * t) * long, -0.02 - 0.06 * k - 0.15 * t * t)
			var wide := 0.066 * pow(sin(PI * clampf(t * 0.93 + 0.05, 0.0, 1.0)), 0.6)
			var x := v * 2.0 - 1.0
			return pin + spine + Vector3(0.72, -0.15, 0.68).normalized() * x * wide + Vector3(0.68, 0.0, -0.72) * (0.016 * (1.0 - x * x)), 10, 4, "Head", "feather", {"thick": 0.006})


func _cut_archduke() -> void:
	_waistcoat()
	_breeches()
	_court_coat(0.026)
	_cuffs(true)
	_stiff_collar(0.145)
	_lace(3)
	_tall_hat(0.74 / minf(_head, 1.0), true)


func _cut_archduke_servant() -> void:
	_waistcoat()
	_breeches()
	_court_coat(0.026)
	_cuffs(false)
	_stiff_collar(0.10)
	_lace(1)
	_tall_hat(0.38, false)


# --- The Duchess's side: Indian ----------------------------------------------------------------------------------------------------

func _skirt_out(a: float, y: float) -> float:
	var down := clampf((0.50 - y) / 0.425, 0.0, 1.0)
	return maxf(reach(a, maxf(y, 0.42)) + 0.016 + 0.02 * down + 0.15 * pow(down, 2.2), reach(a, y) + 0.012)   # clear of a skirt of their own


func _skirt(region: String) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI
		var y := lerpf(0.50, 0.072, v)
		var fold := cos(a * 16.0)
		return out_at(a, y + 0.006 * v * fold, _skirt_out(a, y) + 0.017 * smoothstep(0.1, 1.0, v) * fold), 64, 9, "hang", region, {"round": true, "lined": "trim", "stiff": 0.72, "times": 4})


func _blouse() -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI
		var y := lerpf(0.69, 0.44, v)
		return out_at(a, y, reach(a, y) + 0.010), 28, 6, "trunk", "trim", {"round": true, "thick": 0.0})
	skin_cloth(["LeftArm", "RightArm", "LeftShoulder", "RightShoulder"], 0.014, "trim", ["LeftForeArm", "RightForeArm"], _off_jaw)
	for side: String in ["Left", "Right"]:
		hoop(side + "Arm", forearm(side, -0.06), arm_reach(side, -0.1) + 0.012, 0.009)
		for k in 3:
			var t := 0.50 + k * 0.17
			hoop(side + "ForeArm", forearm(side, t), arm_reach(side, t) + 0.004, 0.0085, "metal" if k != 1 else "trim")


## The long end of the sari: from her right hip across the front and over her left shoulder, then loose down her back.
func _pallu(region: String) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.5, 2.1, u)
		var up := smoothstep(-1.5, 1.2, a)
		var x := v - 0.5
		var y := lerpf(0.43, 0.648, up) - x * lerpf(0.16, 0.13, up)
		a += x * 0.35
		var r := maxf(reach(a, y), reach(a, minf(y, 0.60)) * 0.9) + 0.034
		if y < 0.50:
			r = maxf(r, _skirt_out(a, y) + 0.024)
		r += 0.007 * cos(v * TAU * 3.0) * (1.0 - absf(x))
		return out_at(a, y, r), 26, 8, "hang", region, {"lined": "trim", "stiff": 0.72, "thick": 0.009, "part": [0.0, 0.0, 0.6, 1.0]})
	sheet(func(u: float, v: float) -> Vector3:
		var y := lerpf(0.70, 0.135, u)
		var half := lerpf(0.42, 0.60, u)
		var a := lerpf(2.45, 2.75, u) + (v - 0.5) * 2.0 * half
		var r := maxf(maxf(reach(a, y), reach(a, minf(y, 0.60)) * 0.92) + 0.030, _skirt_out(a, minf(y, 0.5)) + 0.030 if y < 0.52 else 0.0)
		r += (0.004 + 0.012 * u) * cos(v * TAU * 2.5)
		return out_at(a, y, r), 16, 10, "hang", region, {"lined": "trim", "stiff": 0.72, "thick": 0.009, "part": [0.3, 0.0, 1.0, 1.0], "flip": true})
	for i in 9:   # tassels along the end
		var a := 2.75 + (i / 8.0 - 0.5) * 1.16
		bead("Hips", out_at(a, 0.120, _skirt_out(a, 0.135) + 0.028), 0.0135)


func _frill() -> void:
	for k in 2:
		sheet(func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(0.175, 0.300 - k * 0.05, v) * _neck_wide
			var y := 0.712 + k * 0.016 - 0.055 * v * v + 0.016 * v * cos(a * 17.0 + k)
			return Vector3(sin(a) * r * 1.06, y, _mid + 0.025 + cos(a) * r), 68, 3, "Spine", "lace", {"round": true, "thick": 0.006})


## One lampshade: ribbed, printed, corded top and bottom, with beads hanging.
func _shade(on: Transform3D, top: float, low: float, high: float, beads: int, drop := 0.0125) -> void:
	sheet(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var panel := absf(fposmod(u * 10.0, 1.0) - 0.5) * 2.0       # 1 at a rib, 0 between two
		var r := lerpf(top, low, 0.35 * v + 0.65 * pow(v, 2.6)) * (1.0 - 0.05 * (1.0 - panel))
		return on * Vector3(sin(a) * r, high * (1.0 - v) + 0.10 * low * v * (1.0 - panel), cos(a) * r), 40, 6, "Head", "shade", {"round": true, "lined": "trim", "thick": 0.009})
	hoop("Head", on * Transform3D(Basis.IDENTITY, Vector3(0, high, 0)), top, 0.010, "metal", 20)
	for i in beads:
		var a := TAU * i / beads
		var rib := i * 20 % beads == 0      # the big ones hang from the ribs
		bead("Head", on * Vector3(sin(a) * low * 0.985, -0.012 if rib else 0.006, cos(a) * low * 0.985), drop * (1.25 if rib else 0.85))


func _lampshade(grand: bool) -> void:
	var on := Transform3D(Basis.from_euler(Vector3(-0.25, 0, 0.07)).scaled(Vector3.ONE * _head), Vector3(0.0, _over_eyes() + 0.016, _skull_z()))
	var high := 0.40 if grand else 0.22
	_shade(on, 0.105, 0.345 if grand else 0.235, high, 40 if grand else 20)
	lathe("Head", on, [[0.10, 0.155], [0.0, 0.165], [-0.06, 0.15]], "trim", {"thick": 0.0, "sides": 18})   # down on to her head
	var lid := on * Transform3D(Basis.IDENTITY, Vector3(0, high, 0))
	lathe("Head", lid, [[0.030, 0.0], [0.020, 0.06], [-0.002, 0.105]], "trim", {"sides": 20, "thick": 0.0})
	if not grand:
		bead("Head", lid * Vector3(0, 0.040, 0), 0.020)
		return
	# a little one on a brass stalk, knocked sideways, and the crown on that
	lathe("Head", lid, [[0.10, 0.012], [0.05, 0.014], [0.03, 0.03]], "metal", {"sides": 8, "thick": 0.0})
	var hat := lid * Transform3D(Basis.from_euler(Vector3(0.10, 0, -0.38)), Vector3(0.015, 0.065, 0))
	_shade(hat, 0.055, 0.145, 0.135, 10, 0.011)
	lathe("Head", hat, [[0.146, 0.0], [0.140, 0.035], [0.133, 0.055]], "trim", {"sides": 14, "thick": 0.0})
	reeds(hat * Transform3D(Basis.IDENTITY, Vector3(0, 0.136, 0)), 0.056)
	for side: float in [-1.0, 1.0]:   # a long tassel each side of her face
		var at := on * Vector3(side * 0.335, 0.0, 0.05)
		for k in 4:
			bead("Head", at + Vector3(0, -0.035 - k * 0.026, 0), 0.0125, "metal" if k % 2 == 0 else "trim")
		lathe("Head", Transform3D(Basis.IDENTITY, at + Vector3(0, -0.215, 0)), [[0.085, 0.006], [0.065, 0.017], [0.0, 0.025]], "metal", {"sides": 8, "thick": 0.0})


func _cut_duchess() -> void:
	_blouse()
	_skirt("skirt")
	_pallu("pallu")
	_frill()
	_lampshade(true)


func _cut_duchess_servant() -> void:
	_blouse()
	_skirt("skirt")
	_pallu("pallu")
	_frill()
	_lampshade(false)
