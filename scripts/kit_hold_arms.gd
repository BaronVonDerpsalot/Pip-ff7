class_name KitHoldArms
extends SkeletonModifier3D
## Reaches a creature's two arms to two targets (the left and right faces of a prop it holds), so a drum held in
## front of the belly is in its hands. A plain two-bone solve on Meshy's biped arm bones (Arm, ForeArm, Hand),
## the elbows pushed out and back. Runs after the animation each frame, so the arms hold on through a walk.
## (Godot's own TwoBoneIK3D did nothing here in 4.7.2, so this does the arithmetic.)

## Targets in the world: node paths from this modifier, left hand's first.
var left_target: Node3D
var right_target: Node3D


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if left_target != null and is_instance_valid(left_target):
		_reach(skel, "Left", left_target.global_position, 1.0)
	if right_target != null and is_instance_valid(right_target):
		_reach(skel, "Right", right_target.global_position, -1.0)


## What this rig calls an arm's three bones, from the shoulder out (`prefix` is Left or Right).
func _bones(prefix: String) -> PackedStringArray:
	return [prefix + "Arm", prefix + "ForeArm", prefix + "Hand"]


## Two bones, `side` 1 for the left (+x in the skeleton's frame) and -1 for the right.
func _reach(skel: Skeleton3D, prefix: String, world_target: Vector3, side: float) -> void:
	var names := _bones(prefix)
	var arm := skel.find_bone(names[0])
	var fore := skel.find_bone(names[1])
	var hand := skel.find_bone(names[2])
	if arm < 0 or fore < 0 or hand < 0:
		return
	var to_local := skel.global_transform.affine_inverse()
	var target := to_local * world_target
	var s := skel.get_bone_global_pose(arm).origin
	var e := skel.get_bone_global_pose(fore).origin
	var h := skel.get_bone_global_pose(hand).origin
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var reach := s.distance_to(target)
	if reach < 0.001 or a < 0.001 or b < 0.001:
		return
	var d := clampf(reach, absf(a - b) + 0.01, a + b - 0.01)
	var u := (target - s) / reach
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var up := sqrt(maxf(a * a - along * along, 0.0))
	# The elbow bends out to the side and back, down a little.
	var pole := Vector3(side * 0.7, -0.3, -1.0)
	pole -= u * pole.dot(u)
	pole = pole.normalized()
	var new_e := s + u * along + pole * up
	# Turn the upper arm so it points at the new elbow, then the forearm so it points at the target.
	var arm_pose := skel.get_bone_global_pose(arm)
	arm_pose.basis = Basis(Quaternion((e - s).normalized(), (new_e - s).normalized())) * arm_pose.basis
	skel.set_bone_global_pose(arm, arm_pose)
	var fore_pose := skel.get_bone_global_pose(fore)
	var hand_now := skel.get_bone_global_pose(hand).origin
	var goal := s + u * d
	fore_pose.basis = Basis(Quaternion((hand_now - fore_pose.origin).normalized(), (goal - fore_pose.origin).normalized())) * fore_pose.basis
	skel.set_bone_global_pose(fore, fore_pose)
