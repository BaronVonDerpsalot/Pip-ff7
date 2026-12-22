extends Node3D
## Repainted NPC test (2026-12-14): the ferret, the mushroom general and the foreman with their textures repainted
## by FLUX from seven sides and baked back onto the models' own UVs (tools/npc_repaint/), on a turntable, above
## the untouched originals. Meshes and rigs are the same files the game uses; only the base colour texture differs.
## Open it from the debug menu's Test scenes page. Left and right (move_left / move_right) spin the turntable by hand.

const C := "res://assets/creatures/"
const CAST := [
	["Fitchwell", "fitchwell"],
	["The general", "general"],
	["The foreman", "foreman"],
]
const HEIGHT := 1.6
const GAP := 2.2

var _spin := 0.0
var _tables: Array[Node3D] = []


func _ready() -> void:
	for row in 2:
		var repainted := row == 0
		for i in CAST.size():
			var id: String = CAST[i][1]
			var table := Node3D.new()
			add_child(table)
			table.position = Vector3((i - 1) * GAP, 2.3 if repainted else 0.0, 0.0)
			_tables.append(table)
			var node := (load(C + id + "/" + id + "_live.glb") as PackedScene).instantiate() as Node3D
			table.add_child(node)
			var box := _bounds(node)
			var s := HEIGHT / maxf(box.size.y, 0.001)
			node.scale = Vector3.ONE * s
			node.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
			if repainted:
				_skin(node, load(C + id + "/repaint/" + id + "_repaint_i2i.png") as Texture2D)
			_play_first(node)
			var label := Label3D.new()
			label.text = "%s (%s)" % [CAST[i][0], "repainted, img2img" if repainted else "original"]
			label.font_size = 28
			label.pixel_size = 0.004
			label.modulate = Color(0.15, 0.1, 0.1)
			label.outline_size = 0
			label.position = table.position + Vector3(0, -0.15, 1.0)
			add_child(label)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.4, 7.0), Vector3(0, 1.95, 0), Vector3.UP)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.89, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.72)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.8, -0.6), Vector3.UP)


func _process(delta: float) -> void:
	var hand := Input.get_axis("move_left", "move_right")
	_spin += delta * (hand * 2.0 if hand != 0.0 else 0.5)
	for t in _tables:
		t.rotation.y = _spin


## Swaps the base colour texture on copies of the model's own materials (same UVs, so the bake lines up).
func _skin(node: Node, tex: Texture2D) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src is BaseMaterial3D:
				var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				mat.albedo_texture = tex
				mat.albedo_color = Color.WHITE
				mi.set_surface_override_material(i, mat)


func _play_first(node: Node) -> void:
	var anims := node.find_children("*", "AnimationPlayer", true, false)
	if anims.is_empty():
		return
	var anim := anims[0] as AnimationPlayer
	var names := anim.get_animation_list()
	if names.size() > 0:
		anim.get_animation(names[0]).loop_mode = Animation.LOOP_LINEAR
		anim.play(names[0])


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
