class_name PhotoPose
extends PipTalkPose
## Pip in front of the camera in photo mode (THE-270): he turns to face it, looks into the lens and strikes one of POSES,
## while the rest of the world holds still. `on` gives one to any 3D Pip (the town's, the road's, the 3D marsh's), PhotoMode
## calls `tick` every frame, and `done` puts him back exactly as he was. It only bends bones on top of his standing loop
## and picks one of PipFace's moods, so his walk and his face are untouched.

## One a press, in this order. `face`: a PipFace mood. `turn`: how far his body is turned from the camera, in degrees, and
## `look` how far his head turns back. `up`: his hips off the ground, in model units (he is about 4.4 tall). `wave`: a paw going.
## `bones`: [bone, axis, degrees], done in order about his own left, up and forward.
const POSES := {
	&"hello": {"face": &"happy", "wave": true, "bones": [["upper_arm.R", "z", -86.0], ["forearm.R", "z", -34.0],
			["head", "z", -9.0]]},
	&"ta_da": {"face": &"happy", "bones": [["upper_arm.L", "z", 76.0], ["upper_arm.R", "z", -76.0], ["forearm.L", "z", 14.0],
			["forearm.R", "z", -14.0], ["spine", "x", -8.0], ["thigh.L", "x", -34.0], ["shin.L", "x", 38.0]]},
	&"proud": {"face": &"cheeky", "bones": [["upper_arm.L", "z", 40.0], ["upper_arm.R", "z", -40.0], ["forearm.L", "z", -92.0],
			["forearm.R", "z", 92.0], ["spine", "x", -9.0], ["head", "x", -4.0]]},
	&"pondering": {"face": &"neutral", "bones": [["upper_arm.R", "x", -42.0], ["forearm.R", "x", -88.0], ["forearm.R", "y", 30.0],
			["head", "z", 13.0], ["head", "x", -7.0], ["spine", "z", -4.0]]},
	&"over_the_shoulder": {"face": &"cheeky", "turn": 122.0, "look": -88.0, "bones": [["upper_arm.L", "z", 26.0],
			["upper_arm.R", "z", -26.0], ["spine", "y", -18.0]]},
	&"leap": {"face": &"surprised", "up": 1.1, "bones": [["upper_arm.L", "z", 84.0], ["upper_arm.R", "z", -84.0],
			["thigh.L", "z", 36.0], ["thigh.R", "z", -36.0], ["shin.L", "x", 20.0], ["shin.R", "x", 20.0]]},
}
## The last stop on the way round: whatever he was doing when the camera came out, facing the way he was.
const AS_HE_WAS := &"as_he_was"
const AXES := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}
const TURN := 9.0  ## how quickly he comes round (the share of the way a second, roughly)
const EASE := 5.0  ## poses a second
const LOOK_UP := 24.0  ## the furthest he tips his head to find the camera, in degrees

## The pose he struck last, so the next photo mode opens on a new one.
static var _latest := -1

var pose := AS_HE_WAS

var _body: Node3D
var _anim: AnimationPlayer
var _face: PipFace
var _rest: PipRestPose
var _leaf: PipLeaf
var _amount := {}  # pose -> 0 to 1
var _nod := 0.0
var _hands_full := false
var _was := {}


## Gives `pip` one, already turning, or returns null if there's no live Pip under it.
static func on(pip: Node3D) -> PhotoPose:
	if pip == null:
		return null
	var players := pip.find_children("*", "AnimationPlayer", true, false)
	var skeletons := pip.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty() or not (players[0] as AnimationPlayer).has_animation(&"pip_idle"):
		return null
	var it := PhotoPose.new()
	it._anim = players[0]
	it._body = it._anim.get_parent() as Node3D
	it._face = PipFace.of(it._body)
	for node in skeletons[0].get_children():
		if node is PipRestPose:
			it._rest = node
		elif node is PipLeaf:
			it._leaf = node
	var barrow := it._body.get_node_or_null(^"Barrow") as Node3D
	it._hands_full = barrow != null and barrow.visible
	skeletons[0].add_child(it)
	if it._face != null and it._face.get_index() < it.get_index():
		skeletons[0].move_child(it, it._face.get_index())  # his face goes on last, as it does in play
	it._remember()
	if it._anim.current_animation != "pip_fart":  # a photo of that is a photo of that
		it.next()
	return it


## The next pose round. With the barrow in his paws he only turns and grins.
func next() -> void:
	if _hands_full:
		_strike(&"proud" if pose == AS_HE_WAS else AS_HE_WAS)
		return
	var names := POSES.keys()
	var i := names.find(pose)
	if i == names.size() - 1:
		_strike(AS_HE_WAS)
		return
	i = (_latest + 1) % names.size() if _was.get("fresh", false) else i + 1
	_was["fresh"] = false
	_latest = i
	_strike(names[i])


func _strike(which: StringName) -> void:
	if which == AS_HE_WAS:
		_put_back()
	elif pose == AS_HE_WAS:
		_wake()
	pose = which
	if which != AS_HE_WAS and _face != null:
		_face.mood = POSES[which]["face"]


func _remember() -> void:
	_was = {"fresh": true, "mode": _body.process_mode, "yaw": _body.rotation.y, "clip": _anim.current_animation,
			"pace": _anim.speed_scale, "at": _anim.current_animation_position if _anim.current_animation != "" else 0.0}
	if _face != null:
		_was["mood"] = _face.mood
		_was["fidgets"] = _face.fidgets
		_was["wander"] = _face.wander
		_was["strength"] = _face.strength
	if _rest != null:
		_was["rest"] = [_rest.sit, _rest.lie, _rest.sink, _rest.doze]
	if _leaf != null:
		_was["leaf"] = _leaf.on


## He alone goes on living while the game is paused.
func _wake() -> void:
	_body.process_mode = Node.PROCESS_MODE_ALWAYS
	if _face != null:
		_face.fidgets = false
		_face.wander = false
		_face.gaze = Vector2.ZERO
		_face.strength = 1.0
	if _rest != null:
		_rest.sit = 0.0
		_rest.lie = 0.0
		_rest.sink = 0.0
		_rest.doze = 0.0
	if _leaf != null:
		_leaf.on = false
	if not _hands_full:
		_anim.play(&"pip_idle", 0.0)
		_anim.speed_scale = 1.0


func _put_back() -> void:
	_amount.clear()
	_nod = 0.0
	_body.rotation.y = _was["yaw"]
	if _face != null:
		_face.mood = _was["mood"]
		_face.fidgets = _was["fidgets"]
		_face.wander = _was["wander"]
		_face.strength = _was["strength"]
	if _rest != null:
		var rest: Array = _was["rest"]
		_rest.sit = rest[0]
		_rest.lie = rest[1]
		_rest.sink = rest[2]
		_rest.doze = rest[3]
	if _leaf != null:
		_leaf.on = _was["leaf"]
	if String(_was["clip"]) != "":
		_anim.play(_was["clip"], 0.0)
		_anim.speed_scale = _was["pace"]
		_anim.seek(_was["at"], true)
	_body.process_mode = _was["mode"]


## Photo mode is over.
func done() -> void:
	if pose != AS_HE_WAS:
		_put_back()
	pose = AS_HE_WAS
	queue_free()


## Every frame, with where the camera is.
func tick(camera: Vector3, delta: float) -> void:
	if pose == AS_HE_WAS:
		return
	_time += delta
	if _anim.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		_anim.advance(delta)
	var to := camera - (_body.global_position + Vector3.UP * 0.8)
	var flat := Vector2(to.x, to.z).length()
	var now: Dictionary = POSES[pose]
	if flat > 0.2:
		var ahead := _body.global_basis.z
		var want := atan2(to.x, to.z) + (0.0 if _hands_full else deg_to_rad(float(now.get("turn", 0.0))))
		_body.rotation.y += wrapf(want - atan2(ahead.x, ahead.z), -PI, PI) * (1.0 - exp(-TURN * delta))
	var tip := 0.0 if now.has("turn") else clampf(rad_to_deg(atan2(to.y, maxf(flat, 0.2))) * 0.6, -LOOK_UP, LOOK_UP)
	_nod = lerpf(_nod, tip, 1.0 - exp(-TURN * delta))
	for name_: StringName in POSES:
		_amount[name_] = move_toward(float(_amount.get(name_, 0.0)), 1.0 if name_ == pose and not _hands_full else 0.0, EASE * delta)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or pose == AS_HE_WAS:
		return
	for name_: StringName in _amount:
		var k := smoothstep(0.0, 1.0, float(_amount[name_]))
		if k <= 0.0:
			continue
		var it: Dictionary = POSES[name_]
		var up := float(it.get("up", 0.0)) * k
		if up > 0.0:
			var hips := sk.find_bone("hips")
			sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0.0, up, 0.0))
		for bend: Array in it["bones"]:
			_turn(sk, bend[0], AXES[bend[1]], float(bend[2]) * k)
		if it.get("wave", false):
			_turn(sk, "forearm.R", Vector3.BACK, 18.0 * sin(_time * 9.0) * k)
		_turn(sk, "head", Vector3.UP, float(it.get("look", 0.0)) * k)
	_turn(sk, "head", Vector3.RIGHT, -_nod)
