class_name BattleWindow
extends Control
## One of the battle's menu windows, FF7-style: a rounded box, deep blue fading darker downwards, with a pale
## bevelled border. Drawn by hand so the corners stay clean at any size. Children are laid on top as usual.

const TOP := Color(0.13, 0.22, 0.62)
const BOTTOM := Color(0.02, 0.04, 0.22)
const EDGE := Color(0.86, 0.88, 0.95)
const EDGE_DARK := Color(0.35, 0.38, 0.5)
const RADIUS := 10.0


static func make(at: Vector2, size_px: Vector2) -> BattleWindow:
	var w := BattleWindow.new()
	w.position = at
	w.size = size_px
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return w


## A white label with a dark drop shadow, the battle's text style.
static func text(parent: Node, at: Vector2, line: String, font_size := 36) -> Label:
	var label := Label.new()
	label.position = at
	label.text = line
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.97, 0.97, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0.05, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _draw() -> void:
	var points := _rounded(Rect2(Vector2.ZERO, size), RADIUS)
	var colours := PackedColorArray()
	for p in points:
		colours.append(TOP.lerp(BOTTOM, clampf(p.y / maxf(size.y, 1.0), 0.0, 1.0)))
	draw_polygon(points, colours)
	var outer := points.duplicate()
	outer.append(points[0])
	draw_polyline(outer, EDGE_DARK, 6.0, true)
	draw_polyline(outer, EDGE, 3.0, true)


static func _rounded(r: Rect2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [
		[r.position + Vector2(r.size.x - radius, radius), -PI / 2.0],
		[r.position + Vector2(r.size.x - radius, r.size.y - radius), 0.0],
		[r.position + Vector2(radius, r.size.y - radius), PI / 2.0],
		[r.position + Vector2(radius, radius), PI],
	]
	for c: Array in corners:
		var centre: Vector2 = c[0]
		var start: float = c[1]
		for i in 7:
			var a := start + (PI / 2.0) * i / 6.0
			pts.append(centre + Vector2(cos(a), sin(a)) * radius)
	return pts
