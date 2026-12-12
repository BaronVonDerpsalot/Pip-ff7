class_name RoughRoute
extends Node2D
## The Rough run's "show the way" pointer: a gold arrow on the exit that leads toward the credits. Off by default;
## switched on in the debug menu (Rough run > Show the way). The route is lines/rough_route.txt, made by
## tools/story/make_route.py from the screens' real exits. Screen adds one of these on every screen.

const ROUTE := "res://lines/rough_route.txt"
## Screen -> [exit node name, next screen id].
static var _route := {}
static var show_way := false
## Arrow size, as a share of the first version (it was too big).
const SCALE := 0.55


static func _load() -> void:
	if not _route.is_empty():
		return
	var f := FileAccess.open(ROUTE, FileAccess.READ)
	if f == null:
		return
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var p := line.split("|")
		if p.size() == 3:
			_route[p[0].strip_edges()] = [p[1].strip_edges(), p[2].strip_edges()]


## Adds the pointer to a screen when the route passes through it.
static func attach(screen: Screen) -> void:
	_load()
	var id := screen.scene_file_path.get_file().get_basename()
	if not _route.has(id):
		return
	var pointer := RoughRoute.new()
	pointer.name = "RoughRoute"
	pointer.z_index = 4000
	screen.add_child(pointer)
	var step: Array = _route[id]
	for exit in screen.exits:
		if exit.name == step[0]:
			pointer._setup(screen, exit)
			return


var _label := ""
var _dir := Vector2.UP
var _at := Vector2.ZERO


func _setup(screen: Screen, exit: ScreenExit) -> void:
	var c := Vector2.ZERO
	for p in exit.polygon:
		c += p
	c /= maxf(1.0, exit.polygon.size())
	var centre := screen.to_local(exit.to_global(c))
	var edge := String(exit.name)
	_dir = Vector2.UP if edge.begins_with("top") else Vector2.DOWN if edge.begins_with("bottom") \
			else Vector2.LEFT if edge.begins_with("left") else Vector2.RIGHT
	# Sit just inside the exit, clear of the screen's edge.
	_at = centre - _dir * 90.0
	_label = "THIS WAY"
	visible = show_way


func _process(_delta: float) -> void:
	visible = show_way
	if show_way:
		queue_redraw()


func _draw() -> void:
	var bob := sin(Time.get_ticks_msec() / 160.0) * 14.0
	var k := SCALE
	var tip := _at + _dir * ((60.0 + bob) * k)
	var side := Vector2(-_dir.y, _dir.x)
	var gold := Color(1.0, 0.85, 0.2)
	var dark := Color(0.15, 0.1, 0.0)
	var pts := PackedVector2Array([tip, tip - _dir * 70.0 * k + side * 55.0 * k, tip - _dir * 70.0 * k - side * 55.0 * k])
	draw_colored_polygon(pts, gold)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), dark, 3.0)
	draw_line(tip - _dir * 70.0 * k, tip - _dir * 150.0 * k, gold, 24.0 * k)
	var font := ThemeDB.fallback_font
	var text_at := tip - _dir * 175.0 * k + Vector2(-60, 22) + (side * 0.0)
	draw_string_outline(font, text_at, _label, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, 6, dark)
	draw_string(font, text_at, _label, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, gold)
