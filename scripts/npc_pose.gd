class_name NpcPose
extends KitHoldArms
## What a villager at work adds to whatever clip is playing: a bend and a turn at the waist, then both hands on the tool
## (KitHoldArms). Turns are in the body's own frame, in radians: `lean` bends forward, `twist` turns to the left.

var body: Node3D
var lean := 0.0
var twist := 0.0

var _waist := -2


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null or not is_instance_valid(body):
		return
	if _waist == -2:
		_waist = skel.find_bone("Spine02")   # the lowest of Meshy's three
	if _waist >= 0 and (absf(lean) > 0.001 or absf(twist) > 0.001):
		var frame := (body.global_basis.inverse() * skel.global_basis).orthonormalized()
		var turn := frame.inverse() * Basis.from_euler(Vector3(lean, twist, 0.0)) * frame
		var pose := skel.get_bone_global_pose(_waist)
		pose.basis = turn * pose.basis
		skel.set_bone_global_pose(_waist, pose)
	super()
