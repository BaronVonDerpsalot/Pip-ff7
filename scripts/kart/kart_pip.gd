class_name KartPip
extends Node3D
## Pip at the wheel: the live model from his rig with its limbs posed in code, as ZorbPip does (the rig and its clips are
## untouched). The node's origin is the seat; +z is forwards.

const SIZE := 0.235         ## as in the town: 1.15 m tall
const HIPS := 1.45          ## model units from his feet to where he sits
const CROSS := 16.0         ## degrees each eye turns in at the worst of holding one in

var _size := Vector3.ZERO
var shock := 0.0
var standing := false       ## on his feet beside a kart: the origin is then the floor under him
var act := &""              ## a face a talk puts on him (a PipFace mood); "" leaves it to the driving
var act_strain := 0.0       ## holding one in for a talk, 0 to 1, as `body.windup` does on the road
var _model: Node3D
var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _hull: ShaderMaterial
var _t := 0.0
var _lean := 0.0
var _wind := 0.0
var _face: PipFace         ## made the first time he holds one in


func _ready() -> void:
	scale = Vector3.ONE * SIZE
	_model = PipLive3D.MODEL.instantiate() as Node3D
	add_child(_model)
	_model.position.y = 0.0 if standing else -HIPS
	var dresser := PipLive3D.new()
	dresser._dress(_model)
	_hull = dresser._hull_mat
	dresser.free()
	_anim = _model.get_node("AnimationPlayer") as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	PipLoops.learn(_anim, false)
	if _anim.has_animation("pip_idle"):
		_anim.play("pip_idle")
		_anim.seek(0.0, true)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]


## Where his face is in the world, for a camera to go to.
func face_at() -> Vector3:
	var head := _skeleton.find_bone("head")
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(head).origin + Vector3(0.0, 0.5, 0.0))


## `steer` turns his hands and leans him; the faster he goes the more his ears stream.
func sit(delta: float, steer: float, body: KartBody) -> void:
	_t += delta
	_lean = lerpf(_lean, steer, 1.0 - exp(-8.0 * delta))
	_wind = lerpf(_wind, clampf(absf(body.speed) / KartBody.TOP, 0.0, 1.3), 1.0 - exp(-4.0 * delta))
	shock = move_toward(shock, 0.9 if body.airborne or body.boost > 0.3 else 0.0, delta * 5.0)
	if _hull != null:
		_hull.set_shader_parameter("seed", floorf(_t * 4.0))
	# holding one in: he swells, trembles and clenches, more the bigger it is
	var strain := maxf(0.15 + 0.85 * body.windup if body.winding else 0.0, act_strain)
	if _size == Vector3.ZERO:
		_size = _model.scale
	_model.scale = _size * Vector3(1.0 + 0.22 * strain, 1.0 - 0.12 * strain, 1.0 + 0.22 * strain)
	_model.rotation = Vector3(0.0, 0.0, _lean * 0.13 + sin(_t * 47.0) * 0.12 * strain)
	_model.position.x = sin(_t * 61.0) * 0.06 * strain   # and shakes (the user, 2026-12-31)
	if _face == null and (body.winding or act != &""):
		_face = PipFace.new()
		_face.fidgets = false
		_face.follows_talk = false
		_skeleton.add_child(_face)
	if _face != null:
		_face.wander = act != &"wry"   # into the camera
		if act == &"wry":
			_face.gaze = Vector2.ZERO
		_face.mood = act if act != &"" else &"strain" if body.winding else &"neutral"
		_face.crossed = CROSS * (act_strain if act != &"" else strain)
	shock = maxf(shock, strain)
	for side: float in [1.0, -1.0]:
		var end := "L" if side > 0.0 else "R"
		# knees up and out, feet to the pedals
		_point("thigh." + end, Vector3(side * 0.42, 0.12, 1.0))
		_point("shin." + end, Vector3(side * 0.05, -0.55, 1.0))
		# one hand rises as the other falls
		var turn := side * _lean * 0.35
		_point("upper_arm." + end, Vector3(side * 0.62, -0.62 + turn * 0.5, 0.75))
		_point("forearm." + end, Vector3(-side * 0.45, 0.12 + turn, 1.0))
		_point("hand." + end, Vector3(-side * 0.45, 0.05 + turn, 1.0))
		var flap := sin(_t * 21.0 + side) * 0.16 * _wind
		_point("ear_1." + end, Vector3(side, 0.35 + flap, -0.1 - 1.3 * _wind))
	var jaw := _skeleton.find_bone("jaw")
	if jaw >= 0:
		_point("jaw", Vector3(0.0, -sin(shock * 0.45), cos(shock * 0.45)))


## Turns one bone so it points along `direction` (skeleton space), whatever its parents are doing.
func _point(bone_name: String, direction: Vector3) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var parent := _skeleton.get_bone_parent(bone)
	var above := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var rest := above * _skeleton.get_bone_rest(bone).basis.orthonormalized()
	var local := above.inverse() * (Basis(Quaternion(rest.y.normalized(), direction.normalized())) * rest)
	_skeleton.set_bone_pose_rotation(bone, local.get_rotation_quaternion())
