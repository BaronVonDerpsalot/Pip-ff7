extends Node3D
## The creature kit's lineup (side track, DECISIONS 2026-12-09): every creature made so far, standing in a row
## next to Pip with his toon fill and hull lines, so they can be judged together. Re-skins swap the base colour
## on a family's one rigged body (same UVs), bone-free scaling stands in for build, and props sit on bones.
## Not part of the game: open scenes/creature_lineup.tscn and run it (F6). Each creature holds its walk's first frame.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const C := "res://assets/creatures/"

## name, model, skin (or ""), height in Pip heights, width factor, props as [prop, bone, offset, scale]
var cast := [
	["Pip", "res://assets/pip/live3d/pip_live.glb", "", 1.0, 1.0, []],
	["Frog drummer", C + "frog/frog_live.glb", "", 0.95, 1.0, [["log_drum", "", Vector3(0, 0, 0.4), 0.9]]],
	["The toad who won't", C + "frog/frog_live.glb", C + "frog/skins/toad_grump.png", 0.9, 1.15, []],
	["Bulratha", C + "frog/frog_live.glb", C + "frog/skins/bulratha.png", 1.25, 1.2, [["reed_crown", "Head", Vector3(0, 0.17, -0.02), 0.6]]],
	["Croaksworth", C + "frog/frog_live.glb", C + "frog/skins/croaksworth.png", 1.05, 0.95, [["reed_crown", "Head", Vector3(0.04, 0.17, -0.02), 0.65]]],
	["Spawnbury", C + "frog/frog_live.glb", C + "frog/skins/spawnbury.png", 1.05, 0.95, [["reed_crown_lily", "Head", Vector3(0, 0.17, -0.02), 0.6]]],
	["Post-runner", C + "squirrel/squirrel_live.glb", "", 1.0, 1.0, [["letter_satchel", "Hips", Vector3(0.22, -0.12, 0.1), 0.55]]],
	["Nutley", C + "squirrel/squirrel_live.glb", C + "squirrel/skins/nutley.png", 1.05, 1.25, [["acorn_chain", "Spine02", Vector3(0, -0.04, 0.12), 0.75]]],
	["Pellicott", C + "squirrel/squirrel_live.glb", C + "squirrel/skins/pellicott.png", 1.0, 0.8, [["ledger_pencil", "LeftHand", Vector3(0, -0.05, 0.08), 0.55]]],
	["Twitch", C + "squirrel/squirrel_live.glb", C + "squirrel/skins/twitch.png", 0.8, 0.9, [["quill_paper", "RightHand", Vector3(0, -0.12, 0.08), 0.5]]],
	["Mistle", C + "mistle/mistle_live.glb", "", 0.7, 1.0, []],
	["Firefly", C + "firefly/firefly_live.glb", "", 0.45, 1.0, []],
	["Pip", "res://assets/pip/live3d/pip_live.glb", "", 1.0, 1.0, []],
	["Stilt-licker", C + "stilt_licker/stilt_licker_live.glb", "", 0.5, 1.0, []],
	["Murk blob", C + "murk_blob/murk_blob_live.glb", "", 0.8, 1.0, []],
	["Murk brute", C + "murk_brute/murk_brute_live.glb", "", 2.4, 1.0, []],
	["Murk wraith", C + "murk_wraith/murk_wraith_live.glb", "", 2.2, 1.0, []],
	["The Clog", C + "the_clog/the_clog_live.glb", "", 2.6, 1.0, []],
]
## Pip's height in metres in this scene; everyone else is sized against it.
var pip_height := 1.0
var gap := 0.35
var _pending: Array = []


func _ready() -> void:
	# Two rows: the villagers on top, the murk forces below (each row starts with Pip for scale).
	var row_y := 3.2
	var x := 0.0
	var widest := 0.0
	var count := 0
	for entry: Array in cast:
		if entry[0] == "Pip" and count > 0:
			widest = maxf(widest, x)
			x = 0.0
			row_y = 0.0
		count += 1
		var node := (load(entry[1]) as PackedScene).instantiate() as Node3D
		add_child(node)
		var box := _bounds(node)
		_hold_first_frame(node)
		var s: float = pip_height * float(entry[3]) / maxf(box.size.y, 0.001)
		node.scale = Vector3(s * float(entry[4]), s, s * float(entry[4]))
		var width: float = maxf(box.size.x, box.size.z) * s * float(entry[4])
		x += width / 2.0
		node.position = Vector3(x - (box.position.x + box.size.x / 2.0) * s * float(entry[4]), row_y - box.position.y * s, 0)
		x += width / 2.0 + gap
		var skin: Texture2D = load(entry[2]) if entry[2] != "" else null
		_dress(node, skin, 0.022 / s)
		for p: Array in entry[5]:
			_pending.append([node, p, float(entry[3])])
		var label := Label3D.new()
		label.text = entry[0]
		label.font_size = 32
		label.pixel_size = 0.004
		label.position = Vector3(node.position.x, row_y - 0.14, 1.5)
		label.modulate = Color(0.15, 0.1, 0.1)
		label.outline_size = 0
		add_child(label)
	widest = maxf(widest, x)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = widest + 0.2
	add_child(cam)
	cam.position = Vector3(widest / 2.0 - gap / 2.0, 2.2, 12.0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.91, 0.86)
	add_child(env)
	# Bones have their pose only after a frame, so props go on after it.
	await get_tree().process_frame
	await get_tree().process_frame
	for job: Array in _pending:
		_attach(job[0], job[1], job[2])


## Shows the walk's first frame so a rigged model stands, not in its bind pose.
func _hold_first_frame(node: Node) -> void:
	var anim := _find(node, "AnimationPlayer") as AnimationPlayer
	if anim and anim.get_animation_list().size() > 0:
		anim.play(anim.get_animation_list()[0])
		anim.seek(0.0, true)
		anim.pause()


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		# A skinned Meshy mesh draws at its own size: the bind poses undo the armature's 0.01 scale.
		if not mi.skin:
			b = node.global_transform.affine_inverse() * mi.global_transform * b
		box = b if first else box.merge(b)
		first = false
	return box


func _dress(node: Node, skin: Texture2D, line: float) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", line)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if skin:
				mat.set_shader_parameter("base_tex", skin)
			elif src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			mat.next_pass = hull
			mi.set_surface_override_material(i, mat)


## Puts a prop on a bone (or at the creature's feet when the bone is ""), offset and scaled in the creature's own
## height (so a crown sits the same on a big frog and a small one).
func _attach(node: Node3D, p: Array, height: float) -> void:
	var prop := (load(C + "props/" + p[0] + ".glb") as PackedScene).instantiate() as Node3D
	var holder: Node3D = node
	var skel := _find(node, "Skeleton3D") as Skeleton3D
	if p[1] != "" and skel and skel.find_bone(p[1]) >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = p[1]
		skel.add_child(ba)
		holder = ba
	holder.add_child(prop)
	prop.top_level = true
	prop.global_position = holder.global_position + (p[2] as Vector3) * height
	prop.scale = Vector3.ONE * float(p[3]) * height
	_dress(prop, null, 0.022)


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null
