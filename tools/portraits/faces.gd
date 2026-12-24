extends Node
## Takes the dialogue box's portraits from the game's own models (THE-241): Pip from his rig, with a face per expression,
## and the villagers from the creature kit. Run it, don't generate Pip (CLAUDE.md, "Never").
## Run: xvfb-run -a godot --path . --rendering-method gl_compatibility tools/portraits/faces.tscn -- out=<dir> [only=pip_happy,mole]
## Writes <name>.png, 400 px square, see-through round the head. Firefly's are painted: tools/portraits/firefly_faces.py.

const SIDE := 400
## Pip's faces. Lids: 0 open, 1 shut, below 0 wider than open. The rest move in his armature's axes (his left, forward,
## up, in model units) or turn in degrees. Small moves only: a hard-pulled face ages him (docs/recipes/pip-rig.md).
const PIP_FACES := {
	"pip": {},
	"pip_neutral": {},
	"pip_happy": {"jaw": 13.0, "corner": Vector3(0.035, 0.0, 0.045), "lid_up": 0.1, "lid_low": 0.45, "brow": 0.05, "tilt": -4.0},
	"pip_worried": {"jaw": 3.0, "corner": Vector3(0.02, 0.0, -0.05), "lip": 0.04, "brow": 0.05, "brow_turn": -18.0, "nod": 5.0},
	"pip_surprised": {"jaw": 17.0, "corner": Vector3(-0.05, 0.0, -0.01), "brow": 0.09, "nod": -5.0},
}
## Everyone else: creature, skin, hue, the middle and height of the frame as shares of the body's height, and how far
## to turn the camera round them.
const CAST := {
	"mole": ["", "", 0.0, 0.70, 0.62],
	"mistle": ["mistle", "", 0.0, 0.80, 0.46, 12.0],
	"frog": ["frog", "", 0.0, 0.78, 0.62],
	"toad": ["frog", "toad_grump", 0.0, 0.78, 0.62],
	"bulratha": ["frog", "bulratha", 0.0, 0.80, 0.66],
	"squirrel": ["squirrel", "", 0.0, 0.70, 0.86, 4.0],
	"nutley": ["squirrel", "nutley", 0.0, 0.70, 0.86, 4.0],
	"pellicott": ["squirrel", "pellicott", 0.0, 0.70, 0.86, 4.0],
	"twitch": ["squirrel", "twitch", 0.0, 0.70, 0.86, 4.0],
	"fennick": ["fennick", "", 0.0, 0.78, 0.60],
	"teeterlow": ["teeterlow", "", 0.0, 0.78, 0.60],
	"the_general": ["general_dark", "", 0.0, 0.80, 0.56, 14.0],
	"badger": ["badger", "", 0.0, 0.80, 0.56],
	"newt": ["newt", "", 0.0, 0.80, 0.56],
	"owl": ["owl", "", 0.0, 0.76, 0.78],
	"otter": ["otter", "", 0.0, 0.82, 0.54],
	"goat": ["goat", "", 0.0, 0.80, 0.72, 14.0],
	"beetle": ["beetle", "", 0.0, 0.66, 0.86],
	"donkey": ["donkey", "", 0.0, 0.82, 0.54],
	"snail": ["snail", "", 0.0, 0.60, 1.0],
	"tadpole": ["tadpole", "", 0.0, 0.55, 1.1],
	"market_badger": ["badger", "", 0.0, 0.76, 0.62],
	"stallholder": ["frog", "spawnbury", 0.0, 0.78, 0.62],
	"steward": ["goose", "", 0.0, 0.80, 0.56],
	"steward_2": ["frog", "croaksworth", 0.0, 0.78, 0.62],
	"marshal": ["goose", "", 0.0, 0.80, 0.56, -24.0],
	"dorrit": ["goose", "", 0.0, 0.80, 0.56, 48.0],
	"wendle": ["goat", "", 0.0, 0.80, 0.56],
	"gideon": ["goat", "", 0.0, 0.80, 0.56, -24.0],
	"pim": ["rabbit", "", 0.0, 0.78, 0.62],
	"tamsin": ["badger", "", 0.0, 0.80, 0.56, -20.0],
	"hobb": ["ox", "", 0.0, 0.42, 1.2, -60.0],
	"ox": ["ox", "", 0.0, 0.42, 1.2, -60.0],
	"fenwick": ["beetle", "", 0.0, 0.66, 0.86, -20.0],
	"barnaby": ["donkey", "", 0.0, 0.82, 0.54, -20.0],
	"tuppence": ["frog", "", 0.0, 0.78, 0.62, -20.0],
	"ottoline": ["snail", "", 0.0, 0.60, 1.1, 0.0],
	"vesper": ["bat", "", 0.0, 0.70, 0.80],
	"nanny_thrupp": ["nanny_thrupp", "", 0.0, 0.80, 0.56, 10.0],
	"villager": ["frog", "bulratha", 0.0, 0.80, 0.66, -20.0],
	"drummer": ["frog", "spawnbury", 0.12, 0.78, 0.62],
	"visitor_1": ["frog", "croaksworth", 0.56, 0.78, 0.62],
	"visitor_2": ["squirrel", "twitch", 0.95, 0.70, 0.86, 4.0],
	"visitor_3": ["frog", "toad_grump", 0.21, 0.78, 0.62],
	"visitor_4": ["squirrel", "pellicott", 0.34, 0.70, 0.86, 4.0],
	"visitor_5": ["squirrel", "nutley", 0.13, 0.70, 0.86, 4.0],
	"visitor_6": ["frog", "spawnbury", 0.52, 0.78, 0.62],
	"visitor_7": ["squirrel", "twitch", 0.78, 0.70, 0.86, 4.0],
	"visitor_8": ["frog", "bulratha", 0.04, 0.80, 0.66],
	"visitor_9": ["frog", "spawnbury", 0.43, 0.78, 0.62],
}
## Stills only the glossary uses (assets/portraits/glossary/), so that nobody in a talk picks one up by name. The same rows.
const GLOSSARY := {
	"owl": ["owl", "", 0.0, 0.72, 0.80],
	"old_mole": ["old_mole", "", 0.0, 0.70, 0.75],
	"bog_organ": ["bog_organ_asleep", "", 0.0, 0.5, 1.5],
	"mushroom_king": ["mushroom_king", "", 0.0, 0.70, 0.85],
	"foreman": ["foreman", "", 0.0, 0.70, 0.90],
	"firefly_model": ["firefly_real", "", 0.0, 0.6, 1.2],
}

var _out := ""
var _only: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",")
	if _out == "":
		return  # only opened, by a test or in the editor
	DirAccess.make_dir_recursive_absolute(_out)
	for face: String in PIP_FACES:
		if _wanted(face):
			await _take_pip(face, PIP_FACES[face])
	for who: String in CAST:
		if _wanted(who):
			await _take_villager(who, CAST[who])
	for who: String in GLOSSARY:
		if _wanted(who):
			await _take_villager(who, GLOSSARY[who])
	if _wanted("purl_and_toaf"):
		await _take_cats()
	if _wanted("ice_cream_tub"):
		await _take_prop("ice_cream_tub")
	get_tree().quit()


func _wanted(face: String) -> bool:
	return _only.is_empty() or face in _only


func _take_pip(face: String, pose: Dictionary) -> void:
	var live := PipLive3D.new()
	add_child(live)
	live.viewport.size = Vector2i(SIDE, SIDE)
	live.viewport.msaa_3d = Viewport.MSAA_8X
	live.set_process(false)
	var skeleton := live._model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mask := PosedFace.new()
	mask.pose = pose
	mask.shut = PipLive3D.shut_lids(1.0)
	skeleton.add_child(mask)
	live.step(Vector2.ZERO, "idle", 1.0, 0.001)
	live._rest_pose.blink = 0.0
	await _frames(2)
	var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	_look(live._camera, head + Vector3(0.0, 0.72, 0.0), 3.5, 20.0, 4.0)
	await _save(live.viewport, face)
	live.queue_free()
	await _frames(1)


func _view() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	return view


func _take_villager(who: String, spec: Array) -> void:
	var view := _view()
	var body := KitCreature.new()
	if spec[0] == "":
		body.model_override = load("res://assets/mole/live3d/mole_live.glb")
	else:
		body.creature = spec[0]
		body.action = "idle"
	body.skin = spec[1]
	body.hue_turn = spec[2]
	view.add_child(body)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	_look(camera, Vector3(0.0, float(spec[3]), 0.0), spec[4], spec[5] if spec.size() > 5 else 24.0, 4.0)
	await _save(view, who)
	view.queue_free()
	await _frames(1)


## Plain daylight, for a model that has no look of its own.
func _light(view: SubViewport) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color.WHITE
	air.environment.ambient_light_energy = 0.7
	view.add_child(air)


## The two cats of the Visitor's Room (scripts/rooms/cat_room.gd), side by side as they lie on the bed.
func _take_cats() -> void:
	var view := _view()
	_light(view)
	for cat: Array in [["cat_purl", 0.33, Vector3(-0.42, 0.0, 0.16), 24.0], ["cat_toaf", 0.5, Vector3(0.3, 0.0, 0.0), -18.0]]:
		var body := (load("res://assets/rooms/%s.glb" % cat[0]) as PackedScene).instantiate() as Node3D
		view.add_child(body)
		var box := AABB()
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mesh.global_transform * mesh.get_aabb())
		body.scale *= float(cat[1]) / box.size.y
		body.position = cat[2] - Vector3(0.0, box.position.y * body.scale.y, 0.0)
		body.rotation_degrees.y = cat[3]
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	_look(camera, Vector3(0.0, 0.22, 0.0), 1.5, 0.0, 24.0)
	await _save(view, "purl_and_toaf")
	view.queue_free()
	await _frames(1)


## A prop as the painted screens show it (assets/props/story/), from a little above, cropped to its edges.
func _take_prop(prop: String) -> void:
	var view := _view()
	var body := (load("res://assets/creatures/props/%s.glb" % prop) as PackedScene).instantiate() as Node3D
	view.add_child(body)
	var box := AABB()
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mesh.global_transform * mesh.get_aabb())
	_light(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	_look(camera, box.get_center(), box.size.length() * 1.1, 24.0, 22.0)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.get_region(image.get_used_rect()).save_png("%s/%s.png" % [_out, prop])
	view.queue_free()


func _look(camera: Camera3D, at: Vector3, height: float, turn: float, up: float) -> void:
	var from := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(up)).rotated(Vector3.UP, deg_to_rad(turn))
	camera.size = height
	camera.near = 0.05
	camera.far = 60.0
	camera.look_at_from_position(at + from * 12.0, at)


func _save(view: SubViewport, face: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("%s/%s.png" % [_out, face])
	print("FACE ", face)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Holds one expression on Pip's face, over his idle.
class PosedFace extends SkeletonModifier3D:
	var pose := {}
	var shut := {}

	func _process_modification() -> void:
		var s := get_skeleton()
		var nod := float(pose.get("nod", 0.0))
		_turn(s, "head", Vector3.RIGHT, nod)
		_turn(s, "head", Vector3.BACK, float(pose.get("tilt", 0.0)))
		for lid: String in shut:
			var i := s.find_bone(lid)
			var amount := float(pose.get("lid_up" if lid.begins_with("lid_upper") else "lid_low", 0.0))
			var open := s.get_bone_pose_rotation(i)
			var turn := open.inverse() * (shut[lid] as Quaternion)
			if absf(amount) > 0.0 and turn.get_angle() > 0.001:
				s.set_bone_pose_rotation(i, open * Quaternion(turn.get_axis(), turn.get_angle() * amount))
		_turn(s, "jaw", Vector3.RIGHT, float(pose.get("jaw", 0.0)))
		var lip := float(pose.get("lip", 0.0))
		_move(s, "upper_lip", Vector3(0.0, 0.0, lip))
		_move(s, "lower_lip", Vector3(0.0, 0.0, lip * 0.6))
		for side: Array in [["L", 1.0], ["R", -1.0]]:
			var c: Vector3 = pose.get("corner", Vector3.ZERO)
			_move(s, "mouth_corner." + side[0], Vector3(c.x * float(side[1]), c.y, c.z))
			_move(s, "brow." + side[0], Vector3(0.0, 0.0, float(pose.get("brow", 0.0))))
			_turn(s, "brow." + side[0], Vector3.BACK, -float(pose.get("brow_turn", 0.0)) * float(side[1]))

	func _move(s: Skeleton3D, bone: String, by: Vector3) -> void:
		var i := s.find_bone(bone)
		var g := s.get_bone_global_pose(i)
		g.origin += Vector3(by.x, by.z, by.y)
		s.set_bone_global_pose(i, g)

	func _turn(s: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
		var i := s.find_bone(bone)
		var g := s.get_bone_global_pose(i)
		g.basis = Basis(axis, deg_to_rad(degrees)) * g.basis
		s.set_bone_global_pose(i, g)
