class_name PipGrip
extends PipHoldArms
## Pip's left hand, kept on something he wears (PipWear): the stick the Lamplighter's Jar hangs from. It lets go for anything that wants both
## his arms, such as a steering wheel (another PipHoldArms on the same skeleton).


func _process_modification() -> void:
	for other in get_skeleton().get_children():
		if other is PipHoldArms and other != self and is_instance_valid((other as PipHoldArms).left_target):
			return
	super()
