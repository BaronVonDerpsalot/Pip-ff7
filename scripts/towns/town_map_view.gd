class_name TownMapView
extends WorldMapView
## Draws a TownMapData on the same torn paper and compass as the squares and streets: the ground as a picture, then the
## streets, bridges and boardwalks as they were drawn on the map tool, and the houses.

const ROAD := Color("f3e8c8")
const WOOD := Color("c99a5b")
const EARTH := Color("9b7a4e")

var _model: TownMap3D   ## the full map's land in 3D. None on the corner map, which stays drawn flat
var _taken: Array[Rect2] = []   ## where the pins and the names already written lie, so the next name can keep clear



func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the children inherit it
	var of := (data as TownMapData).town
	if full and is_instance_valid(of):
		_model = TownMap3D.new(of, (data as TownMapData).ground, size)
		add_child(_model)


## In 3D, everything laid on the map goes where the camera sees that spot.
func to_screen(w: Vector2) -> Vector2:
	if _model == null:
		return super(w)
	_model.look(centre, px_per_m, turn)
	return _model.screen(w)


func _plant() -> void:
	pass   # a town's map has no inked trees: the water and the houses fill it


func _draw_ink(on: CanvasItem, spare: float) -> void:
	var town := data as TownMapData
	if _model != null:
		_model.look(centre, px_per_m, turn)
		_draw_marks(on)
		return
	var pad := Vector2.ONE * TownMapData.PAD
	var corners := [-pad, Vector2(town.bounds.size.x + pad.x, -pad.y), town.bounds.size + pad, Vector2(-pad.x, town.bounds.size.y + pad.y)]
	var at := PackedVector2Array()
	for c: Vector2 in corners:
		at.append(to_screen(c))
	on.draw_polygon(at, PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]),
			town.picture())
	for space: Dictionary in town.ground.spaces:
		var line := _screen(space["line"])
		if not Geometry2D.triangulate_polygon(line).is_empty():
			on.draw_colored_polygon(line, Color(ROAD, 0.8))
		on.draw_polyline(_closed(line), Color(INK, 0.6), 1.5, true)
	# every outline first, so ways that meet join up without lines across them
	for outline in [true, false]:
		for way: Dictionary in town.ground.ways:
			var line := _screen(way["line"])
			var wide := clampf(float(way["w"]) * px_per_m * 0.8, 2.0, 60.0)
			var kind := String(way["kind"])
			if kind == "ferry" or kind == "mud path":
				if not outline:
					for i in line.size() - 1:
						on.draw_dashed_line(line[i], line[i + 1], EARTH if kind == "mud path" else INK, maxf(wide * 0.45, 2.0), 7.0)
				continue
			var colour := ROAD if kind == "street" else WOOD
			on.draw_polyline(line, INK if outline else colour, wide + (3.0 if outline else 0.0))
			for end: Vector2 in [line[0], line[-1]]:
				on.draw_circle(end, wide * 0.5 + (1.5 if outline else 0.0), INK if outline else colour)
	for house: Dictionary in town.ground.houses:
		if house.has("rock"):
			continue
		var c: Vector2 = house["c"]
		if not _inside(to_screen(c), -spare - 40.0):
			continue
		var half := Vector2(float(house["w"]), float(house["d"])) * 0.5
		var roof := PackedVector2Array()
		for q: Vector2 in [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
			roof.append(to_screen(c + q.rotated(-float(house["a"]))))
		on.draw_colored_polygon(roof, Color("b8694a"))
		on.draw_polyline(_closed(roof), INK, 1.2, true)
	_draw_marks(on)


## Ways out and places, the same on the flat map and the 3D one.
func _draw_marks(on: CanvasItem) -> void:
	var town := data as TownMapData
	_taken.clear()
	if _model != null:   # every pin first, so no name is written over one
		var spots: Array = town.places.duplicate()
		spots.append_array(town.people())
		for p: Dictionary in spots:
			_taken.append(Rect2(to_screen(p["pos"]) - Vector2.ONE * 7.0, Vector2.ONE * 14.0))
		for at in finds:   # and clear of every "?"
			_taken.append(Rect2(to_screen(at) - Vector2.ONE * 12.0, Vector2.ONE * 24.0))
	for g: Dictionary in town.gates:
		_gate_icon(on, to_screen(g["pos"]), false)
	var font := get_theme_default_font()
	if _model != null:
		for d: Dictionary in town.next_door:
			if _inside(to_screen(d["pos"]), -40.0):
				_name(on, font, String(d["name"]), to_screen(d["pos"]), 0.0, 24, Color("6b2a18"))
	for p: Dictionary in town.places:
		_place_icon(on, to_screen(p["pos"]), "door")
		if full:
			_name(on, font, String(p["name"]), to_screen(p["pos"]), -23.0, 18, INK)


## The trail, with the stretch that is a boat ride drawn as water rather than a path to walk, and the waypoint he set at the end of it.
func _draw_trail() -> void:
	super()
	var town := data as TownMapData
	if town.ferry_leg.size() == 2 and trail.size() > 1:
		var a := to_screen(town.ferry_leg[0])
		var b := to_screen(town.ferry_leg[1])
		var long := a.distance_to(b)
		var dir := (b - a) / maxf(long, 1.0)
		var side := Vector2(-dir.y, dir.x)
		var at := 0.0
		while at < long:   # little blue waves over the gold dots
			var p := a + dir * at
			if _inside(p, 10.0):
				var wave := PackedVector2Array([p, p + dir * 6.0 + side * 6.0, p + dir * 12.0, p + dir * 18.0 - side * 6.0, p + dir * 24.0])
				draw_polyline(wave, INK, 7.0, true)
				draw_polyline(wave, Color("5fc8ff"), 4.0, true)
			at += 24.0
		var mid := a.lerp(b, 0.5)
		if _inside(mid, 30.0):
			_text_centred(self, get_theme_default_font(), "by ferry", mid + Vector2(0, -18), 20 if full else 15, INK)
	var way := town.town.get("way") as TownTrail if is_instance_valid(town.town) else null
	if way != null and way.flag != Vector2.INF and _inside(to_screen(way.flag), 6.0):
		_flag(to_screen(way.flag))


func _flag(at: Vector2) -> void:
	var top := at + Vector2(0, -30.0 if full else -20.0)
	draw_line(at, top, INK, 3.0)
	var cloth := PackedVector2Array([top, top + Vector2(19, 6), top + Vector2(0, 13)])
	draw_colored_polygon(cloth, Color("d8402c"))
	draw_polyline(_closed(cloth), INK, 1.5, true)
	draw_circle(at, 4.0, INK)


## The person finder: who they are, wherever they are now. Over the ink, so it moves when they do.
func _draw_people() -> void:
	var font := get_theme_default_font()
	for who: Dictionary in (data as TownMapData).people():
		var at := to_screen(who["pos"])
		draw_circle(at, 6.0 if full else 4.0, Color("2f8f6b"))
		draw_arc(at, 6.0 if full else 4.0, 0.0, TAU, 14, INK, 1.4)
		if full:
			_name(self, font, String(who["name"]), at, 17.0, 19, Color("14523c"))


## A name by its pin, `off` pixels under it (over it when negative). On the 3D map, where the camera crowds the near side of
## town together, a name that would land on another moves to the other side of its pin, or further out.
func _name(on: CanvasItem, font: Font, text: String, pin: Vector2, off: float, font_size: int, colour: Color) -> void:
	var at := pin + Vector2(0, off)
	if _model != null:
		var box := Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 4.0, font_size)
		var aside := box.x * 0.5 + 10.0
		for way: Vector2 in [Vector2(0, off), Vector2(0, -off), Vector2(aside, 0), Vector2(-aside, 0), Vector2(0, off * 2.2),
				Vector2(0, -off * 2.2), Vector2(aside, off), Vector2(-aside, off), Vector2(0, off * 3.4), Vector2(0, -off * 3.4)]:
			var rect := Rect2(pin + way - box * 0.5, box)
			if not _taken.any(func(r: Rect2) -> bool: return r.intersects(rect)):
				at = pin + way
				break
		_taken.append(Rect2(at - box * 0.5, box))
	_text_centred(on, font, text, at, font_size, colour)


## On the 3D map the key needs paper of its own to be read against.
func _legend(font: Font) -> void:
	if _model != null:
		var strip := Rect2(36.0, size.y - 56.0, 850.0, 44.0)
		draw_rect(strip, Color(PAPER, 0.92))
		draw_rect(strip, Color(INK, 0.7), false, 2.0)
	super(font)


## On a turned map the arrow still shows which way Pip faces, which is no longer always up: the map turns with the camera.
func _pip_icon(p: Vector2) -> void:
	var up := heading_up
	var dir := pip_dir
	heading_up = false
	pip_dir = dir.rotated(turn)
	super(p)
	heading_up = up
	pip_dir = dir


func _screen(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in line:
		out.append(to_screen(p))
	return out
