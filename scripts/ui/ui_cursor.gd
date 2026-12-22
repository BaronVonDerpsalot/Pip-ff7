class_name UICursor
extends Control
## The little pointers of the menus and dialogue box, drawn rather than typed so they don't depend on the font
## having the glyph: HAND points right at the picked row (FF7's glove, simplified), MORE is the arrow that bobs
## at the foot of a dialogue box when there's another line.

enum Shape { HAND, MORE }

## Whether the hand clicks by itself on a press. Menus with their own sounds (MenuPicker) turn it off.
var clicks := true
var shape := Shape.HAND:
	set(value):
		shape = value
		custom_minimum_size = Vector2(52, 32) if value == Shape.HAND else Vector2(30, 22)
		size = custom_minimum_size
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shape = Shape.HAND


const CLICK_ON := ["move_up", "move_down", "move_left", "move_right", "talk", "ui_accept"]


## A window that shows the hand clicks as the player moves or picks (the dialogue box).
func _input(event: InputEvent) -> void:
	if not clicks or shape != Shape.HAND or not is_visible_in_tree() or event.is_echo():
		return
	for action: String in CLICK_ON:
		if event.is_action_pressed(action):
			Sfx.play(self, "menu_click", -8.0)
			return


func _process(_delta: float) -> void:
	if shape == Shape.HAND and visible:
		queue_redraw()  # the hand nudges forward and back


func _draw() -> void:
	var ink := Color(0.08, 0.08, 0.15)
	var white := Color(0.98, 0.98, 1.0)
	if shape == Shape.MORE:
		var tri := PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(15, 20)])
		draw_colored_polygon(tri, white)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), ink, 2.5, true)
		return
	var nudge := sin(Time.get_ticks_msec() / 140.0) * 3.0
	var o := Vector2(nudge, 0)
	# A gloved hand pointing right: the cuff, the palm and one long finger.
	var palm := Rect2(Vector2(10, 6) + o, Vector2(22, 22))
	var finger := Rect2(Vector2(28, 8) + o, Vector2(22, 9))
	var cuff := Rect2(Vector2(0, 4) + o, Vector2(11, 26))
	for r: Rect2 in [cuff, palm, finger]:
		draw_rect(r.grow(2.5), ink)
	draw_rect(cuff, Color(0.82, 0.84, 0.9))
	draw_rect(palm, white)
	draw_rect(finger, white)
	draw_line(Vector2(14, 18) + o, Vector2(30, 18) + o, ink, 2.0)
	draw_line(Vector2(14, 23) + o, Vector2(30, 23) + o, ink, 2.0)
