@tool
class_name VillagerLook
extends RefCounted
## Villager variation kit, colour half: gives a kit body (a Meshy Mixamo-rigged .glb) the recolour material
## (villager_recolour.gdshader) and picks a colourway and outfit per villager. Fur and belly are keyed from the
## body's own texture; clothes come from vertex colours baked here once per body from its bone weights, so no
## mask is painted on any model. Build and props stay where they are (the crowd test, KitCreature).

const SHADER := preload("res://scripts/villager_recolour.gdshader")
const PALETTES := "res://assets/creatures/palettes/"

## Bones whose weight makes a vertex "torso" (clothable), "upper arm" (sleeves) or "thigh" (long hems).
const TORSO := ["Hips", "Spine02", "Spine01", "Spine", "LeftShoulder", "RightShoulder"]
const ARMS := ["LeftArm", "RightArm"]
const THIGHS := ["LeftUpLeg", "RightUpLeg"]

## Outfit cuts, as [cloth_lo, cloth_hi, sleeves, front_only, belt_at], heights from hips (0) to neck (1).
## The first is no clothes at all.
const CUTS := {
	"none": [2.0, 2.0, 0.0, 0.0, -2.0],
	"tunic": [-0.25, 0.95, 1.0, 0.0, 0.2],
	"vest": [0.15, 0.95, 0.0, 0.0, -2.0],
	"smock": [-0.55, 1.0, 1.0, 0.0, -2.0],
	"apron": [-0.5, 0.75, 0.0, 1.0, 0.6],
	"scarf": [0.82, 1.08, 0.0, 0.0, -2.0],
	"sash": [0.2, 0.42, 0.0, 0.0, -2.0],
	"kilt": [-0.6, 0.12, 0.0, 0.0, 0.08],
}

## Which palette slot a prop takes (2 cloth main, 3 trim, 4 hat) and its texture's middle brightness.
## Props not listed keep their own colours.
const PROP_SLOTS := {"reed_crown": [4, 0.35], "reed_crown_lily": [4, 0.35], "letter_satchel": [2, 0.57],
	"acorn_chain": [3, 0.57]}

static var _baked := {}
static var _materials := {}


## Bakes the region colours into a copy of `mi`'s mesh (once per mesh; every villager of the body shares
## the copy) and swaps it in. Needs the skeleton for the hips and neck heights.
static func bake(mi: MeshInstance3D, skel: Skeleton3D) -> void:
	var src := mi.mesh as ArrayMesh
	if _baked.has(src):
		mi.mesh = _baked[src]
		return
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	# Skin binds name their bones; sort each bind into the three groups.
	var group := {}
	for b in mi.skin.get_bind_count():
		var n := String(mi.skin.get_bind_name(b))
		if n == "" and mi.skin.get_bind_bone(b) >= 0:
			n = skel.get_bone_name(mi.skin.get_bind_bone(b))
		group[b] = 0 if n in TORSO else (1 if n in ARMS else (2 if n in THIGHS else -1))
	# Hips and neck heights, as a share of the body's height, carried into mesh units.
	var top := skel.get_bone_global_rest(skel.find_bone("head_end")).origin.y
	var mesh_top := src.get_aabb().end.y
	var hips := skel.get_bone_global_rest(skel.find_bone("Hips")).origin.y / top * mesh_top
	var neck := skel.get_bone_global_rest(skel.find_bone("neck")).origin.y / top * mesh_top
	var colours := PackedColorArray()
	colours.resize(verts.size())
	for v in verts.size():
		var w := [0.0, 0.0, 0.0]
		for k in per:
			var g: int = group.get(bones[v * per + k], -1)
			if g >= 0:
				w[g] += weights[v * per + k]
		var h := (verts[v].y - hips) / (neck - hips)
		# Thighs only count below the hips, so a long hem runs down the legs.
		var torso := clampf(w[0] + w[2], 0.0, 1.0)
		colours[v] = Color(torso, w[1], clampf((h + 1.0) / 3.0, 0.0, 1.0), 0.5 + 0.5 * normals[v].z)
	arrays[Mesh.ARRAY_COLOR] = colours
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, src.surface_get_material(0))
	_baked[src] = out
	mi.mesh = out


## The shared recolour material for one body family, with its own texture and fur colour.
static func body_material(family: String, base_tex: Texture2D, fur_key: Color, fur_reach: float,
		hull: Material) -> ShaderMaterial:
	var key := family + str(hull.get_instance_id())
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("base_tex", base_tex)
	mat.set_shader_parameter("fur_key", fur_key)
	mat.set_shader_parameter("fur_reach", fur_reach)
	mat.set_shader_parameter("skin_palettes", load(PALETTES + "skins_" + family + ".png"))
	mat.set_shader_parameter("cloth_palettes", load(PALETTES + "cloth.png"))
	mat.next_pass = hull
	_materials[key] = mat
	return mat


## The shared recolour material for one prop surface: the whole prop takes one palette slot.
static func prop_material(prop: String, base_tex: Texture2D, hull: Material) -> ShaderMaterial:
	var key := prop + str(base_tex.get_instance_id())
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("base_tex", base_tex)
	mat.set_shader_parameter("is_prop", true)
	mat.set_shader_parameter("prop_slot", PROP_SLOTS[prop][0])
	mat.set_shader_parameter("prop_key", PROP_SLOTS[prop][1])
	mat.set_shader_parameter("cloth_palettes", load(PALETTES + "cloth.png"))
	mat.next_pass = hull
	_materials[key] = mat
	return mat


static func skin_rows(family: String) -> int:
	return (load(PALETTES + "skins_" + family + ".png") as Texture2D).get_height()


static func cloth_rows() -> int:
	return (load(PALETTES + "cloth.png") as Texture2D).get_height()


## A cloth row whose main colour stands apart from this fur: the furthest of three tries, so clothes
## don't vanish into a body of the same colour.
static func contrasting_cloth(family: String, skin_row: int, rng: RandomNumberGenerator) -> int:
	var skins := (load(PALETTES + "skins_" + family + ".png") as Texture2D).get_image()
	var cloth := (load(PALETTES + "cloth.png") as Texture2D).get_image()
	var fur := skins.get_pixel(0, skin_row)
	var best := 0
	var best_d := -1.0
	for i in 3:
		var row := rng.randi() % cloth.get_height()
		var c := cloth.get_pixel(0, row)
		var d := Vector3(c.r - fur.r, c.g - fur.g, c.b - fur.b).length()
		if d > best_d:
			best = row
			best_d = d
	return best


## Sets one villager's look on a mesh: skin and cloth rows (-1 = the body's own colours) and an outfit cut.
static func apply(gi: GeometryInstance3D, skin_row: int, cloth_row: int, cut: String) -> void:
	var c: Array = CUTS[cut]
	gi.set_instance_shader_parameter("skin_row", skin_row)
	gi.set_instance_shader_parameter("cloth_row", cloth_row if cut != "none" else -1)
	gi.set_instance_shader_parameter("cloth_lo", c[0])
	gi.set_instance_shader_parameter("cloth_hi", c[1])
	gi.set_instance_shader_parameter("sleeves", c[2])
	gi.set_instance_shader_parameter("front_only", c[3])
	gi.set_instance_shader_parameter("belt_at", c[4])


## Tint by area (creature kit): gives one creature's fill (pip_toon.gdshader) a colour per area of its body,
## for a muddy green toad with a reddish belly. The areas are keyed from the body's own texture as the crowd's
## fur and belly are (the fur's colour is found by looking at the texture), or come from a mask painted on the
## model's UVs (red fur, green belly, blue markings; tools/creature_area_mask.py makes a first one to paint
## over). A colour with alpha 0 leaves its area as it is; `reach` is how far from the fur's colour still counts
## as fur (0 picks it by looking too).
static func tint_areas(mat: ShaderMaterial, tex: Texture2D, fur: Color, belly: Color, marking: Color,
		mask: Texture2D = null, reach := 0.0) -> void:
	var key := fur_key_of(tex)
	mat.set_shader_parameter("area_mode", 2 if mask else 1)
	if mask:
		mat.set_shader_parameter("area_mask", mask)
	mat.set_shader_parameter("fur_key", key)
	mat.set_shader_parameter("fur_reach", reach if reach > 0.0 else float(key.a))
	mat.set_shader_parameter("fur_colour", fur)
	mat.set_shader_parameter("belly_colour", belly)
	mat.set_shader_parameter("marking_colour", marking)


static var _fur_keys := {}


## The body's fur colour, found from its texture: the commonest colour among its mid-bright, coloured texels
## (pale belly and dark eyes left out). Its alpha carries how widely that colour varies, as a fur reach.
static func fur_key_of(tex: Texture2D) -> Color:
	if tex == null:
		return Color(0.44, 0.5, 0.44, 0.22)
	if _fur_keys.has(tex):
		return _fur_keys[tex]
	var img := tex.get_image()
	if img == null:
		return Color(0.44, 0.5, 0.44, 0.22)
	if img.is_compressed():
		img.decompress()
	img.resize(96, 96, Image.INTERPOLATE_NEAREST)
	var bins := {}
	var texels: Array[Color] = []
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			var sat := maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			if l < 0.12 or l > 0.8 or sat < 0.05:
				continue
			texels.append(c)
			var ch := _chroma(c)
			var b := Vector2i(floori(ch.x / 0.025), floori(ch.y / 0.025))
			bins[b] = bins.get(b, 0) + 1
	var key := Color(0.44, 0.5, 0.44, 0.22)
	if not bins.is_empty():
		var best: Vector2i = bins.keys()[0]
		for b: Vector2i in bins:
			if bins[b] > bins[best]:
				best = b
		var centre := (Vector2(best) + Vector2(0.5, 0.5)) * 0.025
		# The key is the mean of the texels near the peak; the reach covers the spread of the colours
		# within a few bins of it, so a fur that runs from red to orange still counts as one.
		var sum := Vector3.ZERO
		var n := 0
		var spread := 0.0
		for c in texels:
			var d := _chroma(c).distance_to(centre)
			if d < 0.05:
				sum += Vector3(c.r, c.g, c.b)
				n += 1
				spread += d
		sum /= maxf(n, 1)
		key = Color(sum.x, sum.y, sum.z, clampf(spread / maxf(n, 1) * 4.0 * 3.0, 0.28, 0.45))
	_fur_keys[tex] = key
	return key


static func _chroma(c: Color) -> Vector2:
	var s := maxf(c.r + c.g + c.b, 0.001)
	return Vector2(c.r / s, c.g / s)
