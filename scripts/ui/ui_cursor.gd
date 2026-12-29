class_name UICursor
extends Control
## The little pointers of the menus and dialogue box, drawn rather than typed so they don't depend on the font
## having the glyph: HAND points right at the picked row (FF7's glove), MORE is the arrow that bobs
## at the foot of a dialogue box when there's another line.

enum Shape { HAND, MORE }

## The glove's outlines, x and y in turn, 92 by 60.
const CUFF: Array[float] = [4.0, 13.0, 7.3, 11.6, 10.4, 10.7, 13.5, 10.2, 16.4, 10.3, 19.3, 10.9, 22.0, 12.0, 24.0, 50.0, 20.4, 51.1, 16.9, 51.7, 13.5, 51.8, 10.2, 51.3,
		7.1, 50.4, 4.0, 49.0, 2.9, 43.0, 2.2, 37.0, 2.0, 31.0, 2.2, 25.0, 2.9, 19.0]
const GLOVE: Array[float] = [22.0, 14.0, 25.4, 11.0, 29.1, 8.8, 33.0, 7.2, 37.1, 6.4, 41.4, 6.4, 46.0, 7.0, 47.9, 7.7, 49.6, 8.6, 51.0, 9.5, 52.2, 10.6, 53.2, 11.7, 54.0, 13.0,
		82.0, 13.0, 84.4, 13.5, 86.4, 14.2, 88.0, 15.2, 89.1, 16.6, 89.8, 18.1, 90.0, 20.0, 89.8, 21.9, 89.1, 23.4, 88.0, 24.8, 86.4, 25.8, 84.4, 26.5, 82.0, 27.0, 58.0, 28.0,
		59.4, 29.4, 60.2, 30.8, 60.5, 32.2, 60.2, 33.8, 59.4, 35.4, 58.0, 37.0, 58.8, 38.6, 59.0, 40.1, 58.8, 41.5, 58.0, 42.8, 56.8, 43.9, 55.0, 45.0, 54.8, 47.1, 54.0, 48.9,
		52.8, 50.2, 51.0, 51.2, 48.8, 51.8, 46.0, 52.0, 30.0, 52.0, 28.1, 51.6, 26.4, 51.0, 25.0, 50.2, 23.8, 49.3, 22.8, 48.2, 22.0, 47.0]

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
	var white := UIStyle.colour("gold")
	if shape == Shape.MORE:
		var tri := PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(15, 20)])
		draw_colored_polygon(tri, white)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), ink, 2.5, true)
		return
	var nudge := sin(Time.get_ticks_msec() / 140.0) * 3.0
	var ink_brown := Rustic.INK
	draw_set_transform(Vector2(nudge, -3.0), 0.0, Vector2.ONE * 0.64)
	for part: Array in [[CUFF, Color("e9b45c")], [GLOVE, Color("fffaf0")]]:
		var shape_ := _points(part[0])
		draw_colored_polygon(shape_, part[1])
		shape_.append(shape_[0])
		draw_polyline(shape_, ink_brown, 4.0, true)
	for fold: Array in [[58, 28, 44, 28], [58, 37, 45, 37], [55, 45, 45, 45]]:
		draw_line(Vector2(fold[0], fold[1]), Vector2(fold[2], fold[3]), ink_brown, 3.5, true)
	draw_polyline(PackedVector2Array([Vector2(34, 20), Vector2(38, 17.4), Vector2(43, 16.6), Vector2(48, 18)]), ink_brown, 3.5, true)
	draw_set_transform(Vector2.ZERO)


static func _points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out
