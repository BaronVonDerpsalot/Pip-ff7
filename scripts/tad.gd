class_name Tad
extends KitCreature
## Tad Fairweather (THE-362, docs/plans/pilot-mentor.md): the kit creature `tad`, with what only he does.
## `wink()` shuts his left eye. `after_clog` is how he looks once the Clog has had him: a scar, a cracked lens, and his scarf for a sling.
## `look`, `sigh`, `gulp` and `blink` are for the quiet moments, when the camera stays on him and nobody speaks.
## `sit(Seat.CHAIR)` or `sit(Seat.PLANE)` sits him down: put the node where his hips go (TadHome.chair_seat(), TadPlane.BACK).
## +z is forwards. Built from the user's own picture of him (THE-431). His other faces are painted by scratch/tad_look/faces.py, and the hanging
## end of his scarf is a mesh of its own (scratch/tad_look/scarf.py), which comes off to be the sling.

enum Seat { NONE, CHAIR, PLANE }

const TALL := 2.0                   ## to the top of his comb, where Pip is 1.15
const HIPS := 0.398                 ## where they are in the model's own units, and so is everything in `_cloth`
const FACES := "res://assets/creatures/tad/skins/%s.png"
const CREAM := Color(0.93, 0.87, 0.73)
const TAIL := 1.7                   ## the picture's tail is a big one, and the model's is small
const MIDDLE := 0.045               ## how far forward the middle of him is, in the model's units
const FINGERS := ["Middle", "Ring", "Index", "Thumb"]   ## the rig's names, which aren't the right ones: Middle is the top finger
const AHEAD := Vector3.BACK          ## his own forwards
const BEND := [0.95, 1.25, 0.9]     ## knuckle, middle and end joint, in radians, for a fist

var after_clog := false:
	set(v):
		after_clog = v
		_look()
var winking := false:
	set(v):
		winking = v
		_look()
var shut := false:                  ## both eyes
	set(v):
		shut = v
		_look()
var breath := 0.0                   ## 1 is a chest full of air, and -1 is all of it let go
var seat := Seat.NONE
var _down := 1.0                    ## how far into his seat he is
var glance := Vector3.ZERO          ## turns his face this way (his own directions, +z ahead, +x his left); zero leaves it to the clip
var _looks := 1.0                   ## how much of `glance` is in it yet
var _turning: Tween
var _acting := 0                    ## a new breath or blink calls off the one before
var _own_face: Texture2D
var _sling: Node3D
var _scarf: MeshInstance3D          ## the end that hangs down his front
var _square := Basis.IDENTITY       ## from the model's own directions to the skeleton's


func _init() -> void:
	creature = "tad"
	height = TALL
	walking = true
	action = "idle"


func _build() -> void:
	super()
	_sling = null
	_scarf = null
	if _body == null or _skeleton == null:
		return
	_own_face = _body_mats[0].get_shader_parameter("base_tex")
	var mi := _find(_body, "MeshInstance3D") as MeshInstance3D
	_scarf = _body.find_child("scarf", true, false) as MeshInstance3D
	var chest := _skeleton.find_bone("Spine01")
	for i in mi.skin.get_bind_count():
		if mi.skin.get_bind_name(i) == &"Spine01" or mi.skin.get_bind_bone(i) == chest:
			_square = (_skeleton.get_bone_global_rest(chest) * mi.skin.get_bind_pose(i)).basis.orthonormalized()
			_sling = _cloth(mi.skin.get_bind_pose(i))
			break
	_look()


## One slow wink. Awaitable.
func wink(secs := 0.55) -> void:
	winking = true
	await get_tree().create_timer(secs).timeout
	winking = false


## Turns his face to `way` (as `glance`) in his own time. Zero gives it back to the clip.
func look(way: Vector3, secs := 0.9) -> void:
	if _turning != null:
		_turning.kill()
	_turning = create_tween()
	if way == Vector3.ZERO:
		_turning.tween_property(self, "_looks", 0.0, secs).set_trans(Tween.TRANS_SINE)
		_turning.tween_callback(func() -> void:
			glance = Vector3.ZERO
			_looks = 1.0)
		return
	if glance == Vector3.ZERO:
		glance = way.normalized()
		_looks = 0.0
	var from := glance.normalized()
	_turning.set_parallel()
	_turning.tween_property(self, "_looks", 1.0, secs).set_trans(Tween.TRANS_SINE)
	_turning.tween_method(func(k: float) -> void: glance = from.slerp(way.normalized(), k), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)


## ... to a place in the world.
func look_at_spot(at: Vector3, secs := 0.9) -> void:
	var eyes := global_position + Vector3.UP * (TALL * 0.79 - HIPS * TALL * (_down if seat != Seat.NONE else 0.0))
	look((global_basis.orthonormalized().inverse() * (at - eyes)).limit_length(1.0), secs)


func blink(secs := 0.13) -> void:
	_acting += 1
	var mine := _acting
	shut = true
	await get_tree().create_timer(secs).timeout
	if mine == _acting:
		shut = false


## A long breath in, and a longer one out, with his eyes shut for the end of it. Awaitable, and about three seconds.
func sigh() -> void:
	_acting += 1
	var mine := _acting
	var was := glance if glance != Vector3.ZERO else AHEAD
	var t := create_tween()
	t.tween_property(self, "breath", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.15)
	t.tween_callback(func() -> void:
		shut = mine == _acting
		look(was + Vector3.DOWN * 0.38, 1.3))
	t.tween_property(self, "breath", -1.0, 1.3).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void:
		if mine == _acting:
			shut = false)
	t.tween_property(self, "breath", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.9).timeout


## Something in his throat: his chin goes down and comes up again, with a blink.
func gulp() -> void:
	var was := glance if glance != Vector3.ZERO else AHEAD
	look(was + Vector3.DOWN * 0.34, 0.28)
	blink(0.5)
	var t := create_tween()
	t.tween_property(self, "breath", 0.7, 0.28).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "breath", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.45).timeout
	look(was, 0.5)
	await get_tree().create_timer(0.5).timeout


## Sits him down, or stands him up again with Seat.NONE. While he sits, the node's origin is his hips.
func sit(where: Seat) -> void:
	seat = where
	_down = 1.0
	if _body != null:
		_settle()


## Lowers himself from where he stands into a seat whose hips are at `there`. Awaitable.
func sit_down(there: Transform3D, where: Seat, secs := 1.2) -> void:
	var from := transform
	sit(where)
	_down = 0.0
	_settle()
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		_down = k
		transform = from.interpolate_with(there, k), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)
	await t.finished


func _look() -> void:
	if _body_mats.is_empty():
		return
	var face := ("after" if after_clog else "") + ("_wink" if after_clog and winking else "wink" if winking else "shut" if shut and not after_clog else "")
	_body_mats[0].set_shader_parameter("base_tex", _own_face if face == "" else load(FACES % face))
	if _sling != null:
		_sling.visible = after_clog
	if _scarf != null:
		_scarf.visible = not after_clog


func _settle() -> void:
	var drop := HIPS * _body.scale.y * _down if seat != Seat.NONE else 0.0
	_body.position.y = -drop


func _pose_builds() -> void:
	super()
	if _skeleton == null:
		return
	_settle()
	var stood: Array[Quaternion] = []
	if seat != Seat.NONE and _down < 1.0:
		for b in _skeleton.get_bone_count():
			stood.append(_skeleton.get_bone_pose_rotation(b))
	for side: String in ["Left", "Right"]:
		_curl(side, 0.85 if seat == Seat.PLANE else 0.5 if seat == Seat.CHAIR else 0.3)
	if seat != Seat.NONE:
		var plane := seat == Seat.PLANE
		for b: String in ["Hips", "LeftShoulder", "RightShoulder"]:   # square to the seat, whatever way the clip has him turned
			_skeleton.set_bone_pose_rotation(_skeleton.find_bone(b), _skeleton.get_bone_rest(_skeleton.find_bone(b)).basis.get_rotation_quaternion())
		for b: Array in [["Spine02", "Spine01"], ["Spine01", "Spine"], ["Spine", "neck"]]:   # sitting up straight
			_point(b[0], b[1], Vector3.UP)
		for b: String in ["neck", "Head"]:   # looking ahead, or his moustache is in the dashboard
			var h := _skeleton.find_bone(b)
			_skeleton.set_bone_pose_rotation(h, _skeleton.get_bone_rest(h).basis.get_rotation_quaternion())
		for side: float in [-1.0, 1.0]:
			var s := "Left" if side > 0.0 else "Right"
			_point(s + "UpLeg", s + "Leg", Vector3(side * (0.10 if plane else 0.16), 0.10 if plane else -0.16, 1.0))
			_point(s + "Leg", s + "Foot", Vector3(side * 0.04, -0.5 if plane else -1.0, 1.0 if plane else 0.16))
			_point(s + "Foot", s + "ToeBase", Vector3(side * 0.03, -0.6 if plane else -1.0, 0.8 if plane else 0.30))
			if plane:   # both wings on the stick
				_point(s + "Arm", s + "ForeArm", Vector3(side * 0.12, -0.9, 0.42))
				_point(s + "ForeArm", s + "Hand", Vector3(-side * 0.62, 0.10, 0.9))
			else:       # along the arms of the chair
				_point(s + "Arm", s + "ForeArm", Vector3(side * 0.52, -0.86, 0.22))
				_point(s + "ForeArm", s + "Hand", Vector3(side * 0.14, -0.26, 1.0))
				_roll(s + "ForeArm", s + "Hand", side * 0.75)
				_roll(s + "Hand", s + "HandRing1", side * 0.75)
		_tuck(_down, lerpf(1.0, 0.22 if plane else 0.75, _down))
		for b in stood.size():
			_skeleton.set_bone_pose_rotation(b, stood[b].slerp(_skeleton.get_bone_pose_rotation(b), _down))
	else:
		_tuck(0.0, 1.0)
	if breath != 0.0:
		_breathe()
	if glance != Vector3.ZERO:
		if seat == Seat.NONE:   # standing about turns him half round, and then his face has to go the other way
			var mid := _skeleton.find_bone("Hips")
			_skeleton.set_bone_pose_rotation(mid, _skeleton.get_bone_pose_rotation(mid).slerp(_skeleton.get_bone_rest(mid).basis.get_rotation_quaternion(), 0.8 * _looks))
		var h := _skeleton.find_bone("Head")
		var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(h)).basis.orthonormalized()
		var turn := _square * Basis(Quaternion(Vector3.BACK, glance.normalized())) * _square.inverse()
		var to := (above.inverse() * turn * _skeleton.get_bone_global_rest(h).basis.orthonormalized()).get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(h, _skeleton.get_bone_pose_rotation(h).slerp(to, _looks))
	# No hands in the plane: curled on the stick and seen from outside, they looked to be making a rude sign (the user, 2027-01-01).
	for side: String in ["Left", "Right"]:
		_skeleton.set_bone_pose_scale(_skeleton.find_bone(side + "Hand"), Vector3.ONE * (0.02 if seat == Seat.PLANE else 1.0))
	if after_clog:
		_point("LeftArm", "LeftForeArm", Vector3(0.40, -0.65, 0.65))
		_point("LeftForeArm", "LeftHand", Vector3(-0.62, 0.10, 0.78))


## His chest comes up and back, and his shoulders with it, or it all goes down.
func _breathe() -> void:
	for b: Array in [["Spine01", 0.085], ["Spine", 0.05], ["LeftShoulder", 0.16], ["RightShoulder", 0.16]]:
		var i := _skeleton.find_bone(b[0])
		var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.orthonormalized()
		var side := 1.0 if b[0] == "LeftShoulder" else -1.0 if b[0] == "RightShoulder" else 0.0
		var axis := (above.inverse() * _square * (Vector3.LEFT if side == 0.0 else Vector3.BACK * side)).normalized()
		_skeleton.set_bone_pose_rotation(i, Quaternion(axis, float(b[1]) * breath) * _skeleton.get_bone_pose_rotation(i))


## His tail up against his back and drawn in to `size`, out of the way of a seat.
func _tuck(much: float, size: float) -> void:
	var i := _skeleton.find_bone("Bone_011")
	if i < 0:
		return
	var rest := _skeleton.get_bone_global_rest(i).basis.orthonormalized()
	var over := (rest.inverse() * _square * Vector3.RIGHT).normalized()
	_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(over, 0.75 * much))
	_skeleton.set_bone_pose_scale(i, Vector3.ONE * TAIL * size)


## Shuts a hand: 0 is flat out and 1 is a fist.
func _curl(side: String, much: float) -> void:
	var hand := _skeleton.get_bone_global_rest(_skeleton.find_bone(side + "Hand")).origin
	var along := (_skeleton.get_bone_global_rest(_skeleton.find_bone(side + "HandRing1")).origin - hand).normalized()
	var up := _skeleton.get_bone_global_rest(_skeleton.find_bone(side + "HandThumb3")).origin - hand
	up = (up - along * up.dot(along)).normalized()
	var out := 1.0 if side == "Left" else -1.0
	var palm := along.cross(up) * out
	for f: String in FINGERS:
		var axis := (up.cross(palm) + along * 0.35 * out).normalized() if f == "Thumb" else along.cross(palm)
		for j in 3:
			var b := _skeleton.find_bone("%sHand%s%d" % [side, f, j + 1])
			if b >= 0:
				var own := _skeleton.get_bone_global_rest(b).basis.orthonormalized().inverse() * axis
				var far: float = 0.55 if f == "Thumb" else BEND[j]
				_skeleton.set_bone_pose_rotation(b, _skeleton.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(own.normalized(), far * much))


## Turns `bone` so the next one, `on`, is towards `way` (the model's own directions), whatever its parents are doing.
func _point(bone: String, on: String, way: Vector3) -> void:
	var i := _skeleton.find_bone(bone)
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.orthonormalized()
	var now := above * _skeleton.get_bone_rest(i).basis.orthonormalized()
	var along := (now * _skeleton.get_bone_rest(_skeleton.find_bone(on)).origin).normalized()
	var turned := Basis(Quaternion(along, (_square * way).normalized())) * now
	_skeleton.set_bone_pose_rotation(i, (above.inverse() * turned).get_rotation_quaternion())


## Turns `bone` about its own length, which runs to `on`: a palm to the floor instead of to his side.
func _roll(bone: String, on: String, by: float) -> void:
	var i := _skeleton.find_bone(bone)
	var along := _skeleton.get_bone_rest(_skeleton.find_bone(on)).origin.normalized()
	_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i) * Quaternion(along, by))


## The sling: his own scarf, a hammock for the forearm and two straps round his neck. It rides on his chest.
func _cloth(bind: Transform3D) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var from := Vector3(0.150, 0.552, 0.082)     # his elbow
	var to := Vector3(0.070, 0.562, 0.194)       # his wrist
	var hammock: Array = []
	for r in 9:
		var t := r / 8.0
		var mid := from.lerp(to, t) + Vector3(0.02, -0.008, 0.02) * sin(t * PI)
		var fat := 0.030 + 0.034 * sin(clampf(t * 0.86 + 0.10, 0.0, 1.0) * PI)
		hammock.append([mid, fat, fat * 1.12])
	_tube(st, hammock, 12)
	_tube(st, _strap([to + Vector3(0.01, 0.03, 0.0), Vector3(0.02, 0.60, 0.172), Vector3(-0.030, 0.650, 0.140), Vector3(-0.058, 0.690, 0.085), Vector3(-0.045, 0.690, 0.040)]), 8)
	_tube(st, _strap([from + Vector3(0.0, 0.03, 0.02), Vector3(0.125, 0.585, 0.112), Vector3(0.105, 0.642, 0.085), Vector3(0.080, 0.686, 0.050), Vector3(0.035, 0.690, 0.030)]), 8)
	st.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("use_texture", false)
	m.set_shader_parameter("base_colour", CREAM)
	m.next_pass = _body_mats[0].next_pass
	piece.material_override = m
	var on := BoneAttachment3D.new()
	on.bone_name = "Spine01"
	_skeleton.add_child(on)
	on.add_child(piece)
	piece.transform = bind
	return piece


func _strap(through: Array[Vector3]) -> Array:
	var c := Curve3D.new()
	for i in through.size():
		var lean := (through[mini(i + 1, through.size() - 1)] - through[maxi(i - 1, 0)]) / 6.0
		c.add_point(through[i], -lean, lean)
	var out: Array = []
	for i in 11:
		out.append([c.sample_baked(c.get_baked_length() * i / 10.0, true), 0.024, 0.011])
	return out


## A tube through `rings`, each [middle, half height, half depth], closed at both ends.
func _tube(st: SurfaceTool, rings: Array, sides: int) -> void:
	var loops: Array = []
	for r in rings.size():
		var ahead: Vector3 = ((rings[mini(r + 1, rings.size() - 1)][0] as Vector3) - (rings[maxi(r - 1, 0)][0] as Vector3)).normalized()
		var mid: Vector3 = rings[r][0]
		var out := (mid - Vector3(0, mid.y, MIDDLE)).normalized()          # away from the middle of him
		var wide := ahead.cross(out).normalized()
		out = wide.cross(ahead).normalized()
		var loop: Array[Vector3] = []
		for i in sides:
			var a := TAU * i / sides
			loop.append(mid + wide * cos(a) * float(rings[r][1]) + out * sin(a) * float(rings[r][2]))
		loops.append(loop)
	for r in loops.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			for p: Vector3 in [loops[r][i], loops[r][j], loops[r + 1][i], loops[r][j], loops[r + 1][j], loops[r + 1][i]]:
				st.add_vertex(p)
	for end in [0, loops.size() - 1]:
		for i in range(1, sides - 1):
			var three: Array = [loops[end][0], loops[end][i], loops[end][i + 1]]
			if end == 0:
				three.reverse()
			for p: Vector3 in three:
				st.add_vertex(p)
