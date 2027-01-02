class_name PipClimbPose
extends SkeletonModifier3D
## Pip on a wall (QuayClimb): arms over his head, hand over hand, a knee up with each. On top of whatever clip he is playing, as PipFightPose is.

var hold := 0.0        ## 0 to 1: how much of it he is in
var step := 0.0        ## how far he has climbed, in radians of his arms' swing


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or hold <= 0.0:
		return
	var on := smoothstep(0.0, 1.0, hold)
	_turn(sk, "spine", Vector3.RIGHT, -7.0 * on)
	_turn(sk, "spine", Vector3.BACK, 6.0 * sin(step) * on)
	_turn(sk, "head", Vector3.RIGHT, -20.0 * on)
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		var up := 0.5 + 0.5 * sin(step) * float(side[1])
		_turn(sk, "upper_arm" + String(side[0]), Vector3.RIGHT, lerpf(-108.0, -168.0, up) * on)
		_turn(sk, "forearm" + String(side[0]), Vector3.RIGHT, lerpf(-58.0, -12.0, up) * on)
		_turn(sk, "thigh" + String(side[0]), Vector3.RIGHT, lerpf(-78.0, -14.0, up) * on)
		_turn(sk, "shin" + String(side[0]), Vector3.RIGHT, lerpf(86.0, 22.0, up) * on)


func _turn(sk: Skeleton3D, bone: String, axis: Vector3, deg: float) -> void:
	PipLoops.turn(sk, bone, axis, deg)
