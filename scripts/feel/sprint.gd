class_name Sprint
extends Control
## Pip's sprint: hold `sprint` (LB, or B on the keyboard) for a burst over his run, for as long as his puff lasts. The puff
## is one for the whole game, so walking into the next district doesn't refill it. The node is the little bar by him, which
## shows only while there is something to see.

const ACTION := &"sprint"
const GROUP := &"sprint_bar"  ## where there is one, Pip can sprint (TouchControls)
const BOOST := 1.45          ## times his run
const LASTS := 5.0           ## seconds of sprint from full
const BACK_MOVING := 7.0     ## seconds to fill again on the move
const BACK_STILL := 3.5      ## and standing
const AGAIN := 0.3           ## run right out, he needs this much back before he can go again
const SIZE := Vector2(96, 12)

static var puff := 1.0       ## 0 empty to 1 full
static var blown := false    ## run right out, and not yet got his breath back

var on := false              ## sprinting this step
var _pip: Node3D


## One step: how many times faster than his run he goes. `may` is false where he mustn't, such as under a crate.
func step(moving: bool, delta: float, may := true) -> float:
	on = may and moving and not blown and puff > 0.0 and InputMap.has_action(ACTION) and Input.is_action_pressed(ACTION)
	if on:
		puff = maxf(0.0, puff - delta / LASTS)
		blown = puff <= 0.0
	else:
		puff = minf(1.0, puff + delta / (BACK_MOVING if moving else BACK_STILL))
		blown = blown and puff < AGAIN
	return BOOST if on else 1.0


## The bar, hung by `pip`.
static func bar(at: Node, pip: Node3D) -> Sprint:
	var layer := CanvasLayer.new()
	layer.layer = 8
	at.add_child(layer)
	var s := Sprint.new()
	s._pip = pip
	s.add_to_group(GROUP)
	s.size = SIZE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.visible = false
	layer.add_child(s)
	return s


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	visible = puff < 1.0 and is_instance_valid(_pip) and _pip.is_visible_in_tree() and cam != null \
			and not cam.is_position_behind(_pip.global_position)
	if visible:
		position = cam.unproject_position(_pip.global_position + Vector3.UP * 1.7) - Vector2(SIZE.x * 0.5, SIZE.y)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.09, 0.08, 0.2, 0.75))
	draw_rect(Rect2(Vector2(2, 2), Vector2((SIZE.x - 4) * puff, SIZE.y - 4)), Color(0.93, 0.47, 0.36) if blown else Color(1.0, 0.85, 0.45))
