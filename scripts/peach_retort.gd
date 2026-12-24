class_name PeachRetort
extends CanvasLayer
## Anyone who calls Pip a peach gets corrected: a little tilted comic bubble off to the side, and his voice saying it
## (the user, 24 Dec 2026). Quick and quiet: it never stops the talk and takes no press.
## The takes are `pip_name` and `pip_mynameis` (local_music/sfx/ wins over assets/audio/pip/, as PipSounds does).

## What he says: the kind of take, and the words in the bubble.
const SAYINGS := [["pip_name", "Pip."], ["pip_mynameis", "M'nayhm'Piiiip."]]
const HOLD := 1.5
const VOICE_DB := 0.0   ## the takes are already quiet

static var _next := 0

var _wait := 0.0
var _say: Array = []


## Whether a line calls him that: somebody else speaking (not Pip, not narration) with "peach" in it.
static func calls_him_it(speaker: String, text: String) -> bool:
	return speaker != "" and speaker != "Pip" and text.to_lower().contains("peach")


## Call with every line somebody says. `after` is how long until the word has been heard.
static func hear(from: Node, speaker: String, text: String, after := 0.6) -> void:
	if not calls_him_it(speaker, text) or not from.is_inside_tree():
		return
	if from.get_tree().get_first_node_in_group(&"peach_retorts") != null:
		return
	var r := PeachRetort.new()
	r.layer = 60
	r._wait = after
	r._say = SAYINGS[_next % SAYINGS.size()]
	_next += 1
	r.add_to_group(&"peach_retorts")
	from.get_tree().current_scene.add_child(r)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	set_process(false)
	_pop()


func _pop() -> void:
	PipVoice.play(self, [_say[0]], 1.0, VOICE_DB)
	var bubble := _bubble(String(_say[1]))
	add_child(bubble)
	bubble.position = _where(bubble.size)
	bubble.pivot_offset = Vector2(0.0, bubble.size.y)
	bubble.rotation_degrees = -8.0
	bubble.scale = Vector2.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(bubble, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(HOLD)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


## Up and to the right of Pip when he's on screen, else out to the right; always clear of the talk window.
func _where(size: Vector2) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var at := Vector2(view.x * 0.72, view.y * 0.42)
	var scene := get_tree().current_scene
	var pip: Variant = scene.get("_pip") if scene != null else null
	var cam := get_viewport().get_camera_3d()
	if pip is Node3D and cam != null and (pip as Node3D).is_visible_in_tree():
		var head: Vector3 = (pip as Node3D).global_position + Vector3(0, 1.5, 0)
		if not cam.is_position_behind(head):
			var on := cam.unproject_position(head)
			if Rect2(Vector2.ZERO, view).has_point(on):
				at = on + Vector2(70.0, -size.y - 20.0)
	return Vector2(clampf(at.x, 20.0, view.x - size.x - 20.0), clampf(at.y, 40.0, view.y * 0.6))


## A white comic bubble with an ink line and a tail at its bottom left.
func _bubble(words: String) -> Control:
	var font := UIStyle.menu_font()
	var font_size := 34
	var text_size := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var size := Vector2(text_size.x + 56.0, text_size.y + 30.0)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size + Vector2(0, 26)
	c.draw.connect(func() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.border_color = Color("2a1a10")
		box.set_border_width_all(4)
		box.set_corner_radius_all(int(size.y * 0.5))
		c.draw_style_box(box, Rect2(Vector2.ZERO, size))
		var tail := PackedVector2Array([Vector2(26, size.y - 5), Vector2(4, size.y + 26), Vector2(58, size.y - 5)])
		c.draw_colored_polygon(tail, Color.WHITE)
		c.draw_polyline(PackedVector2Array([tail[0] + Vector2(0, 2), tail[1], tail[2] + Vector2(0, 2)]), Color("2a1a10"), 4.0, true)
		c.draw_string(font, Vector2(28.0, 15.0 + font.get_ascent(font_size)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("2a1a10")))
	return c

