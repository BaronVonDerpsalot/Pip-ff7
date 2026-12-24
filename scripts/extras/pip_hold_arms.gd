class_name PipHoldArms
extends KitHoldArms
## Pip's own arms, reaching for two places in the world (KitHoldArms on his rig's bone names). Add it to his skeleton after
## PipFace.wake, so it has the last word over his clip and his fidgets. His arms are short: what they can't reach, they
## stretch to, as far as STRETCH times their length.

const STRETCH := 1.7


func _bones(prefix: String) -> PackedStringArray:
	var side := "." + prefix[0]
	return ["upper_arm" + side, "forearm" + side, "hand" + side]


func _reach(skel: Skeleton3D, prefix: String, world_target: Vector3, side: float) -> void:
	var names := _bones(prefix)
	var arm := skel.find_bone(names[0])
	var fore := skel.find_bone(names[1])
	var hand := skel.find_bone(names[2])
	if arm < 0 or fore < 0 or hand < 0:
		return
	var s := skel.get_bone_global_pose(arm).origin
	var e := skel.get_bone_global_pose(fore).origin
	var h := skel.get_bone_global_pose(hand).origin
	var far := s.distance_to(skel.global_transform.affine_inverse() * world_target)
	var longer := clampf(far * 1.03 / maxf(s.distance_to(e) + e.distance_to(h), 0.001), 1.0, STRETCH)
	for bone: int in [fore, hand]:
		skel.set_bone_pose_position(bone, skel.get_bone_pose_position(bone) * longer)
	super(skel, prefix, world_target, side)
