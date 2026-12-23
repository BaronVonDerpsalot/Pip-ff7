class_name HudPop
extends RefCounted
## Small things several minigames' words do: jump when a number goes up, and say how near the end is.


## Makes a label jump and settle. Left-aligned labels grow to the right.
static func pop(label: Label, by := 1.12) -> void:
	var side := 0.5 if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0
	label.pivot_offset = label.size * Vector2(side, 0.5)
	label.scale = Vector2.ONE * by
	label.create_tween().tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The word for having done `done` of `goal`: at half way and for the last three. "" the rest of the time.
static func milestone(done: int, goal: int) -> String:
	var left := goal - done
	if left == 1:
		return "Last one!"
	if left == 2 or left == 3:
		return "%d to go!" % left
	return "Halfway there!" if done == goal / 2 else ""
