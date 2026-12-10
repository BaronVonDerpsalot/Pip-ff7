@tool
class_name KitCreature
extends Node3D
## One creature from the kit (side track, DECISIONS 2026-12-09), live 3D with Pip's look (toon fill and hull
## lines), varied per instance in the inspector: which creature, its skin, tint, build, props on bones, and the
## shared states (swirl eyes, glow, bloated or drained). Pick a creature from assets/creatures/; a family's skins
## swap the base colour on its one rigged body. It redraws in the editor as you change it.
##
## Drawn straight into the 3D scene, like the market crowd test, not through a viewport of its own like
## VillagerLive3D, so it has the fill and lines but not the paper grain.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SWIRL := preload("res://scripts/villager_swirl.gdshader")
const GLOW := preload("res://scripts/kit_glow.gdshader")
const DIR := "res://assets/creatures/"
## Pip's height in world units; every creature's height is given in Pips.
const PIP_HEIGHT := 1.0
## Pip's line thickness at that height.
const PIP_LINE := 0.022

## What each model needs for the states, found from its texture (recipes/pip-blender.md, "find a spot on a
## Meshy model from its texture") and checked on a close render. All in the model's own units (bind pose):
## eye centres and the way each looks, the swirl's width, and where the glow sits (radius 0: the whole body).
const KIT := {
	"frog": {
		"eyes": [Vector3(-0.146, 0.95, 0.089), Vector3(0.144, 0.95, 0.091)],
		"facing": [Vector3(-0.52, 0.23, 0.82), Vector3(0.49, 0.22, 0.85)],
		"eye_size": 0.095,
	},
	"squirrel": {
		"eyes": [Vector3(-0.146, 0.71, 0.233), Vector3(0.019, 0.702, 0.237)],
		"facing": [Vector3(-0.62, 0.03, 0.79), Vector3(0.73, -0.04, 0.69)],
		"eye_size": 0.09,
	},
	"firefly": {"glow_at": Vector3(0.04, -0.47, -0.08), "glow_radius": 0.35, "glow_size": 1.1},
	"mistle": {"glow_at": Vector3(0.0, 0.55, 0.0), "glow_radius": 0.0, "glow_size": 1.6},
}

## The creature: a folder in assets/creatures/ holding <name>_live.glb.
@export var creature := "frog":
	set(v):
		creature = v
		notify_property_list_changed()
		_queue_build()
## Any other model instead (Pip's assets/pip/live3d/pip_live.glb, say). Overrides creature.
@export var model_override: PackedScene:
	set(v):
		model_override = v
		_queue_build()
## A skin from the creature's skins/ folder (same UVs, swapped base colour). Empty: the model's own.
@export var skin := "":
	set(v):
		skin = v
		_queue_build()
## Multiplied over the skin.
@export var tint := Color.WHITE:
	set(v):
		tint = v
		_queue_build()

@export_group("Build")
## Height in Pips.
@export_range(0.1, 4.0, 0.01) var height := 1.0:
	set(v):
		height = v
		_queue_build()
## Width and depth, compared with the model's own.
@export_range(0.5, 1.8, 0.01) var width := 1.0:
	set(v):
		width = v
		_queue_build()
## Bone builds (rigged creatures only): head size, belly round the waist, arm length.
@export_range(0.6, 1.6, 0.01) var head := 1.0
@export_range(0.6, 1.6, 0.01) var belly := 1.0
@export_range(0.6, 1.6, 0.01) var arms := 1.0
## Raised off the ground, in Pips (hovering fairies and fireflies).
@export_range(0.0, 3.0, 0.01) var lift := 0.0:
	set(v):
		lift = v
		_queue_build()

@export_group("Props")
@export var props: Array[KitProp] = []:
	set(v):
		for p in props:
			if p and p.changed.is_connected(_queue_build):
				p.changed.disconnect(_queue_build)
		props = v
		for p in props:
			if p and not p.changed.is_connected(_queue_build):
				p.changed.connect(_queue_build)
		_queue_build()

@export_group("States")
## Hypnotised: a turning spiral in each eye (creatures listed in KIT with eyes).
@export var swirl_eyes := false:
	set(v):
		swirl_eyes = v
		_queue_build()
@export var swirl_colour := Color(0.42, 0.12, 0.62):
	set(v):
		swirl_colour = v
		_queue_build()
## How brightly it glows: 0 none (a spent tail-light), 1 full.
@export_range(0.0, 1.0, 0.01) var glow := 0.0:
	set(v):
		glow = v
		_queue_build()
@export var glow_colour := Color(0.85, 1.0, 0.45):
	set(v):
		glow_colour = v
		_queue_build()
## How unevenly the glow flickers: 0 steady, 1 guttering.
@export_range(0.0, 1.0, 0.01) var flicker := 0.0
## Drained (-1: shrunk, sagging, greyed) to bloated (1: swollen to bursting).
@export_range(-1.0, 1.0, 0.01) var bloat := 0.0:
	set(v):
		bloat = v
		_queue_build()

@export_group("Pose")
## Plays the walk in place; off, it holds the walk's first frame.
@export var walking := false

var _body: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _fills: Array[ShaderMaterial] = []
var _glow_mat: ShaderMaterial
var _swirl_mat: ShaderMaterial
var _swirl_rigs: Array[Dictionary] = []
var _model_height := 1.0
var _queued := false
var _time := 0.0


func _ready() -> void:
	_build()


## The creature's width on the ground in world units, for lining creatures up.
func footprint() -> float:
	if _body == null:
		return PIP_HEIGHT * height
	var box := _bounds(_body)
	# A bloated body's swell isn't in its box.
	return maxf(box.size.x * absf(_body.scale.x) * (1.0 + maxf(bloat, 0.0) * 0.08), 0.15)


func _queue_build() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	_build.call_deferred()


func _build() -> void:
	_queued = false
	for child in get_children(true):
		if child.has_meta("kit_built"):
			remove_child(child)
			child.queue_free()
	_body = null
	_anim = null
	_skeleton = null
	_fills.clear()
	_glow_mat = null
	_swirl_mat = null
	_swirl_rigs.clear()

	var scene := model_override
	if scene == null:
		var path := DIR + creature + "/" + creature + "_live.glb"
		if not ResourceLoader.exists(path):
			push_warning("KitCreature: no model at %s" % path)
			return
		scene = load(path) as PackedScene
	_body = scene.instantiate() as Node3D
	_body.set_meta("kit_built", true)
	add_child(_body, false, Node.INTERNAL_MODE_BACK)

	_anim = _find(_body, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find(_body, "Skeleton3D") as Skeleton3D
	if _anim and _anim.get_animation_list().size() > 0:
		# Stepped by hand in _process, so the bone builds can go on after each pose.
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_anim.play(_anim.get_animation_list()[0])
		_anim.seek(0.0, true)

	# Size against Pip, then put the feet on the ground at the node's origin.
	var box := _bounds(_body)
	_model_height = maxf(box.size.y, 0.001)
	var s := PIP_HEIGHT * height / _model_height
	var sag := 1.0 + minf(bloat, 0.0) * 0.3  # drained slumps lower
	var swell := 1.0 + bloat * (0.18 if bloat > 0.0 else 0.1)
	var sx := s * width * swell
	var sy := s * sag * (1.0 + maxf(bloat, 0.0) * 0.05)
	_body.scale = Vector3(sx, sy, sx)
	var centre := box.get_center()
	_body.position = Vector3(-centre.x * sx, -box.position.y * sy + lift * PIP_HEIGHT, -centre.z * sx)

	var skin_tex: Texture2D = null
	if skin != "" and model_override == null:
		var skin_path := DIR + creature + "/skins/" + skin + ".png"
		if ResourceLoader.exists(skin_path):
			skin_tex = load(skin_path)
		else:
			push_warning("KitCreature: no skin at %s" % skin_path)
	var colour := tint
	if bloat < 0.0:
		# Drained: greyer and paler.
		var grey := Color(0.62, 0.6, 0.64)
		colour = Color(colour.r * lerpf(1.0, grey.r, -bloat * 0.7), colour.g * lerpf(1.0, grey.g, -bloat * 0.7),
				colour.b * lerpf(1.0, grey.b, -bloat * 0.7))
	var data: Dictionary = KIT.get(creature, {}) if model_override == null else {}
	# Swelling in the model's own units: a few percent of its height.
	var inflate := maxf(bloat, 0.0) * 0.035 * _model_height
	_dress(_body, skin_tex, colour, PIP_LINE / s, inflate, true, data)

	for p in props:
		if p:
			_attach(p)
	if swirl_eyes:
		_make_swirls(data)
	if glow > 0.0 and data.has("glow_at"):
		_make_glow(data)
	_pose()


func _process(delta: float) -> void:
	if _body == null:
		return
	_time += delta
	if _anim and walking:
		_anim.advance(delta)
		_pose_builds()
	elif _anim:
		_pose()
	if flicker > 0.0 and glow > 0.0:
		var t := _time
		var n := 0.5 + 0.25 * sin(t * 11.0) + 0.15 * sin(t * 23.7 + 1.3) + 0.1 * sin(t * 3.1)
		var level := glow * (1.0 - flicker * clampf(n, 0.0, 1.0))
		_set_glow(level)


func _pose() -> void:
	if _anim and _anim.current_animation != "":
		_anim.seek(0.0, true)
	_pose_builds()


## The builds go on the pose after the clip has set it (the walk only turns bones, but some clips key scale).
func _pose_builds() -> void:
	if _skeleton == null:
		return
	_scale_bone("Head", Vector3.ONE * head)
	_scale_bone("Spine01", Vector3(belly, 1.0, belly))
	_scale_bone("LeftArm", Vector3(1.0, arms, 1.0))
	_scale_bone("RightArm", Vector3(1.0, arms, 1.0))
	if not _swirl_rigs.is_empty():
		_place_swirls()


func _scale_bone(bone: String, s: Vector3) -> void:
	var i := _skeleton.find_bone(bone)
	if i >= 0:
		_skeleton.set_bone_pose_scale(i, s)


func _set_glow(level: float) -> void:
	for mat in _fills:
		mat.set_shader_parameter("glow", level)
	if _glow_mat:
		_glow_mat.set_shader_parameter("strength", level)


## Pip's toon fill over the creature's (or the skin's) base colour, with his hull lines.
func _dress(node: Node, skin_tex: Texture2D, colour: Color, line: float, inflate: float, body: bool,
		data: Dictionary) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", line)
	hull.set_shader_parameter("inflate", inflate)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			mat.set_shader_parameter("base_colour", colour)
			mat.set_shader_parameter("inflate", inflate)
			if skin_tex:
				mat.set_shader_parameter("base_tex", skin_tex)
			elif src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			if body and glow > 0.0:
				mat.set_shader_parameter("glow", glow)
				mat.set_shader_parameter("glow_colour", Vector3(glow_colour.r, glow_colour.g, glow_colour.b))
				mat.set_shader_parameter("glow_centre", data.get("glow_at", Vector3.ZERO))
				mat.set_shader_parameter("glow_radius", data.get("glow_radius", 0.0))
				_fills.append(mat)
			mat.next_pass = hull
			mi.set_surface_override_material(i, mat)


## A prop on a bone, sized and placed in the creature's height. The bone's space carries the armature's 0.01
## scale, so the size and offset are turned into the bone's units (as the market crowd test does).
func _attach(p: KitProp) -> void:
	var path := DIR + "props/" + p.prop + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("KitCreature: no prop at %s" % path)
		return
	var prop := (load(path) as PackedScene).instantiate() as Node3D
	prop.set_meta("kit_built", true)
	var world_height := PIP_HEIGHT * height
	if p.bone != "" and _skeleton and _skeleton.find_bone(p.bone) >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = p.bone
		_skeleton.add_child(ba)
		ba.add_child(prop)
		# Bone units per creature unit: the skeleton's scale relative to this node.
		var k := world_height / (global_transform.affine_inverse() * _skeleton.global_transform).basis.get_scale().y
		prop.scale = Vector3.ONE * p.size * k
		prop.position = p.offset * k
	else:
		add_child(prop, false, Node.INTERNAL_MODE_BACK)
		prop.scale = Vector3.ONE * p.size * world_height
		prop.position = p.offset * world_height
	prop.rotation_degrees = p.turn
	_dress(prop, null, Color.WHITE, PIP_LINE, 0.0, false, {})


## A spiral disc just in front of each eye. On a rigged body it rides the head bone (as VillagerLive3D's do);
## on an unrigged one it sits on the model.
func _make_swirls(data: Dictionary) -> void:
	if not data.has("eyes"):
		push_warning("KitCreature: %s has no eyes listed in KIT for the swirls" % creature)
		return
	_swirl_mat = ShaderMaterial.new()
	_swirl_mat.shader = SWIRL
	_swirl_mat.set_shader_parameter("ink", Vector3(swirl_colour.r, swirl_colour.g, swirl_colour.b))
	_swirl_mat.set_shader_parameter("paper", Vector3(0.96, 0.9, 1.0))
	var quad := QuadMesh.new()
	var eye_size: float = data.get("eye_size", 0.08)
	quad.size = Vector2(eye_size, eye_size)
	var mesh := _find(_body, "MeshInstance3D") as MeshInstance3D
	var eyes: Array = data["eyes"]
	var facing: Array = data.get("facing", [])
	var skinned := mesh != null and mesh.skin != null and _skeleton != null
	var verts := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var per := 4
	if skinned:
		var arrays := mesh.mesh.surface_get_arrays(0)
		verts = arrays[Mesh.ARRAY_VERTEX]
		bones = arrays[Mesh.ARRAY_BONES]
		weights = arrays[Mesh.ARRAY_WEIGHTS]
		per = bones.size() / maxi(verts.size(), 1)
	for i in eyes.size():
		var look: Vector3 = (facing[i] if i < facing.size() else Vector3.BACK).normalized()
		# A hair in front of the surface, so the disc isn't buried in the eye.
		var at: Vector3 = eyes[i] + look * eye_size * 0.3
		var eye := MeshInstance3D.new()
		eye.mesh = quad
		eye.material_override = _swirl_mat
		if not skinned:
			# A quad faces +Z; looking_at points -Z, so look away from where the eye faces.
			eye.transform = Transform3D(Basis.looking_at(-look, Vector3.UP), at)
			(mesh if mesh else _body).add_child(eye)
			continue
		# On a rigged body the disc is skinned like the eye under it: it takes the bones and weights of the
		# nearest vertex and follows them each frame (_place_swirls). Riding the head bone alone drifted off
		# the eye wherever the face is weighted to the neck too.
		var best := 0
		var best_d := INF
		for v in verts.size():
			var d := verts[v].distance_squared_to(eyes[i])
			if d < best_d:
				best_d = d
				best = v
		var rig: Array = []
		for k in per:
			var w := weights[best * per + k]
			if w > 0.0:
				var bind := bones[best * per + k]
				var bone := mesh.skin.get_bind_bone(bind)
				if bone < 0:
					bone = _skeleton.find_bone(mesh.skin.get_bind_name(bind))
				rig.append([bone, mesh.skin.get_bind_pose(bind), w])
		_skeleton.add_child(eye)
		_swirl_rigs.append({"node": eye, "rig": rig, "at": at, "look": look})
	_place_swirls()


## Skins each swirl disc like a vertex: the weighted sum of its bones' poses times their binds.
func _place_swirls() -> void:
	for s: Dictionary in _swirl_rigs:
		var pos := Vector3.ZERO
		var x := Vector3.ZERO
		var y := Vector3.ZERO
		var z := Vector3.ZERO
		for r: Array in s["rig"]:
			var m: Transform3D = _skeleton.get_bone_global_pose(r[0]) * (r[1] as Transform3D)
			var w: float = r[2]
			pos += m * (s["at"] as Vector3) * w
			x += m.basis.x * w
			y += m.basis.y * w
			z += m.basis.z * w
		var skin := Basis(x, y, z)
		var look: Vector3 = (skin * (s["look"] as Vector3)).normalized()
		var up := (skin * Vector3.UP).normalized()
		var grow := skin.get_scale().x
		(s["node"] as Node3D).transform = Transform3D(Basis.looking_at(-look, up).scaled(Vector3.ONE * grow), pos)


## A soft light round the glow spot, always facing the camera.
func _make_glow(data: Dictionary) -> void:
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = GLOW
	_glow_mat.set_shader_parameter("colour", Vector3(glow_colour.r, glow_colour.g, glow_colour.b))
	_glow_mat.set_shader_parameter("strength", glow)
	# In the mesh's own space: an unrigged mesh can sit under a node with its own transform, and a skinned
	# Meshy mesh draws at its own size in the body's space.
	var mesh := _find(_body, "MeshInstance3D") as MeshInstance3D
	var holder: Node3D = _body if mesh == null or mesh.skin else mesh
	var quad := QuadMesh.new()
	var size: float = data.get("glow_size", 1.0) * (mesh.get_aabb().size.y if mesh else _model_height)
	quad.size = Vector2(size, size)
	var halo := MeshInstance3D.new()
	halo.mesh = quad
	halo.material_override = _glow_mat
	halo.position = data["glow_at"]
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		# A skinned Meshy mesh draws at its own size: the bind poses undo the armature's 0.01 scale.
		if not mi.skin:
			b = _relative(node, mi) * b
		box = b if first else box.merge(b)
		first = false
	return box


## mi's transform in node's space, without needing the tree.
func _relative(node: Node3D, mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = mi
	while n != node and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null


func _validate_property(property: Dictionary) -> void:
	if property.name == "creature":
		var names: PackedStringArray = []
		for dir in DirAccess.get_directories_at(DIR):
			if dir != "props":
				names.append(dir)
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
	elif property.name == "skin":
		var names: PackedStringArray = [""]
		var skins := DIR + creature + "/skins"
		for file in DirAccess.get_files_at(skins) if DirAccess.dir_exists_absolute(skins) else PackedStringArray():
			if file.ends_with(".png"):
				names.append(file.get_basename())
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
