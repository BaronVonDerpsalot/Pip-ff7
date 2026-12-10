class_name MoveProp
extends Node2D
## Something in the moves test that stands on the ground and may stop Pip (scripts/moves/pip_moves.gd).
## It joins the "villagers" group, which is how a screen asks what blocks his way (Screen.is_walkable),
## so his walking, sliding along edges and the moves all respect it with no change to Pip or the screen.
## Placeholder art: each prop draws itself, sized in Pip-heights from the screen's depth numbers.

## Its footprint on the ground: a box `size` screen pixels wide and tall, centred on the node.
## (A ditch or a gate is a strip; a crate is small.)
@export var size := Vector2(100, 60)
## Low things (a ditch, a log) don't stop Pip while he's in the air.
@export var low := false
## Whether it blocks at all right now.
@export var solid := true

var screen: Screen
var pip: Pip


func _ready() -> void:
	add_to_group(&"villagers")
	add_to_group(&"move_props")
	var node := get_parent()
	while node and not node is Screen:
		node = node.get_parent()
	screen = node as Screen


func _process(_delta: float) -> void:
	if pip == null and screen != null:
		pip = screen.get_node_or_null(^"World/Pip") as Pip
		if pip != null:
			_listen(pip)


## The plain fart (`farted`) counts as this strong. With the fart system on (draft PR 82: `fart_blast`, G),
## the real power comes instead: a toot is 0.35, a blast 0.7, a mega 1.0, combos up to 1.6.
const PLAIN_FART := 0.7


func _listen(who: Pip) -> void:
	who.farted.connect(func(at: Vector2) -> void:
		var system: Variant = who.get(&"fart_power")
		if system != null and (system as Object).get(&"enabled") == true:
			return  # fart_blast follows with the real power
		_on_fart(at, PLAIN_FART))
	if who.has_signal(&"fart_blast"):
		who.connect(&"fart_blast", func(at: Vector2, power: float) -> void: _on_fart(at, power))


## Pip farted at `at` (his feet, screen space) with this power. Props that care override it.
func _on_fart(_at: Vector2, _power: float) -> void:
	pass


func moves() -> PipMoves:
	return pip.get_node_or_null(^"Moves") as PipMoves if pip else null


## Screen.is_walkable asks this of everything in the villagers group.
func blocks(point: Vector2) -> bool:
	if not solid:
		return false
	if low:
		var m := moves()
		if m != null and m.airborne:
			return false
	return contains(point)


## Whether a screen point is on its footprint.
func contains(point: Vector2) -> bool:
	return Rect2(global_position - size * 0.5, size).has_point(point)


## Pip's height in screen pixels at this prop.
func ph() -> float:
	return screen.height_at(global_position.y) if screen else Pip.FRAME_HEIGHT


## Ground distance from a point to this prop's centre, in Pip-heights.
func ground_distance(point: Vector2) -> float:
	var d := point - global_position
	d.y /= pip.vertical_factor if pip else 0.6
	return d.length() / ph()


## A word or two floating over it, for the test scene.
func label(text: String, at: Vector2, colour := Color(1, 0.97, 0.88), font_size := 30) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.1, 0.08, 0.05, 0.9))
	draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


## A flat ellipse on the ground (a shadow or a ring), in local space.
func ground_ellipse(centre: Vector2, radius: float, colour: Color, filled := true, width := 4.0) -> void:
	draw_set_transform(centre, 0.0, Vector2(1.0, 0.4))
	if filled:
		draw_circle(Vector2.ZERO, radius, colour)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, colour, width / 0.4 * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
