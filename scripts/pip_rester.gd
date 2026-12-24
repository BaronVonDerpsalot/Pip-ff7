class_name PipRester
extends Node
## Left alone, a Pip who stands in a 3D scene sits, lies back, and then rests his eyes under a leaf (PipLeaf), as he does on
## the painted marsh (Pip, PipLive3D). `give` one to a Pip after PipFace.wake, and call `tick` every step.

## Seconds left alone before each. The painted marsh's Pip keeps to these too.
const SIT_AFTER := 8.0
const LIE_AFTER := 16.0
const LEAF_AFTER := 22.0

var alone := 0.0
## Seconds more he stands about first, where his standing idle is worth watching (the town).
var patience := 0.0
var pose: PipRestPose
var leaf: PipLeaf

var _face: PipFace


static func give(model: Node3D) -> PipRester:
	var rester := PipRester.new()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	rester._face = PipFace.of(model)
	rester.pose = PipRestPose.new()
	rester.pose.shut_lids = PipLive3D.shut_lids(PipLive3D.SHUT_UPPER_MORE)
	skeleton.add_child(rester.pose)
	rester.leaf = PipLeaf.give(skeleton, rester.pose, rester._face)
	model.add_child(rester)
	return rester


## On his feet and nothing to get up from: nothing to do until he is left alone again.
func is_up() -> bool:
	return alone <= 0.0 and pose.sit <= 0.0 and pose.lie <= 0.0 and pose.doze <= 0.0


## `idle`: nobody is moving him, talking to him or running a scene.
func tick(idle: bool, delta: float) -> void:
	alone = alone + delta if idle else 0.0
	if not idle:
		var up := delta / PipLive3D.GET_UP_TIME
		pose.sit = move_toward(pose.sit, 0.0, up)
		pose.lie = move_toward(pose.lie, 0.0, up)
		pose.doze = move_toward(pose.doze, 0.0, up * 2.0)
	else:
		if alone >= patience + SIT_AFTER:
			pose.sit = move_toward(pose.sit, 1.0, delta / PipLive3D.SIT_TIME)
		if alone >= patience + LIE_AFTER and pose.sit >= 1.0:
			pose.lie = move_toward(pose.lie, 1.0, delta / PipLive3D.LIE_TIME)
		if alone >= patience + LEAF_AFTER and pose.lie >= 1.0:
			pose.doze = move_toward(pose.doze, 1.0, delta / PipLive3D.DOZE_TIME)
	leaf.on = pose.doze >= 1.0
	_face.fidgets = pose.sit <= 0.0 and alone < patience + SIT_AFTER - 2.0   # his standing fidgets look wrong sitting down
