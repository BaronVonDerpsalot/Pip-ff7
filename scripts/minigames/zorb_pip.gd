class_name ZorbPip
extends Node3D
## Pip strapped in the ball, spread-eagled after the Vitruvian Man: the live model from his rig, dressed as ever,
## with its limbs posed in code (the rig and its clips are untouched). The node's origin is the middle of the pose.

## Model units from his feet to the middle of the spread.
const MIDDLE := 2.25
## The two sets of limbs in the drawing, as degrees: arms above level, legs out from straight down.
const ARMS := [4.0, 34.0]
const LEGS := [12.0, 34.0]

## 0 to 1: how far his mouth hangs open.
var shock := 0.0
## How hard the wind has his ears.
var wind := 0.0
## The dodgy 1990s ski jacket and wraparound shades, for the title card.
var dressed := false:
	set(value):
		dressed = value
		for part in _outfit:
			part.visible = value

var _outfit: Array[Node3D] = []

var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _t := 0.0
var _boil := 0.0
var _hull: ShaderMaterial


func _ready() -> void:
	var model := PipLive3D.MODEL.instantiate() as Node3D
	add_child(model)
	model.position.y = -MIDDLE
	# His usual toon fill and drawn outline.
	var dresser := PipLive3D.new()
	dresser._dress(model)
	_hull = dresser._hull_mat
	dresser.free()
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _anim.has_animation("pip_idle"):
		_anim.play("pip_idle")
		_anim.seek(0.0, true)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_outfit = ZorbOutfit.build(_skeleton)
	dressed = dressed
	pose(0.0)


## `delta` moves his limbs between the drawing's two positions and boils his outline.
func pose(delta: float) -> void:
	_t += delta
	_boil += delta * 4.0
	if _hull != null:
		_hull.set_shader_parameter("seed", floorf(_boil))
	var k := 0.5 + 0.5 * sin(_t * 3.2)
	var arm := deg_to_rad(lerpf(ARMS[0], ARMS[1], k))
	var leg := deg_to_rad(lerpf(LEGS[0], LEGS[1], k))
	for side: float in [1.0, -1.0]:
		var end := "L" if side > 0.0 else "R"
		var out := Vector3(side * cos(arm), sin(arm), 0.0)
		for bone in ["upper_arm.", "forearm.", "hand."]:
			_point(bone + end, out)
		var down := Vector3(side * sin(leg), -cos(leg), 0.0)
		for bone in ["thigh.", "shin."]:
			_point(bone + end, down)
		var ear := Vector3(side, 0.3 + 0.25 * sin(_t * 23.0 + side) * wind, -0.2 - 0.6 * wind)
		_point("ear_1." + end, ear.normalized())
	var jaw := _skeleton.find_bone("jaw")
	if jaw >= 0:
		var rest := _skeleton.get_bone_rest(jaw).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(jaw, rest)
		_point("jaw", Vector3(0.0, -sin(shock * 0.45), cos(shock * 0.45)))


## Turns one bone so it points along `direction` (skeleton space), whatever its parents are doing.
func _point(bone_name: String, direction: Vector3) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var parent := _skeleton.get_bone_parent(bone)
	var above := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var rest := above * _skeleton.get_bone_rest(bone).basis.orthonormalized()
	var turn := Quaternion(rest.y.normalized(), direction.normalized())
	var local := above.inverse() * (Basis(turn) * rest)
	_skeleton.set_bone_pose_rotation(bone, local.get_rotation_quaternion())
