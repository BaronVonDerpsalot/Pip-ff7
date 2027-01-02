class_name WorldMapView
extends Control
## Draws a WorldMapData (THE-233): inked paper, districts tinted, roads and squares, gate signposts, doors and games,
## quest markers and Pip, on paper nailed to wood (Rustic, LPR-20). One class for the round corner minimap (follows Pip, north up) and the full map (whole region or
## one district). World x runs east and z south, so a world point maps straight to the screen with y down.

const PAPER := Color("e8d9b4")
const INK := Color("4a3520")
const GOLD := Color("f2b31c")
## The minimap is a scrap torn from a bigger map (THE-285): this shader draws its sheet, cuts the ink to the tear and ages it.
const PAPER_SHADER := preload("res://scripts/minimap_paper.gdshader")
## How far in from the minimap's edge the map's ink is sure to be, past the deepest tear.
const TORN := 24.0
const NAME_FONT := Rustic.FONT
## How far the minimap's barrel lid shows round the paper, and how far its name board hangs below the map.
const RIM := 24.0
const PLATE_DROP := 56.0
const TINTS := {
	"LM": Color("e0a93c"), "OC": Color("4fa59a"), "RR": Color("7cae4e"),
	"BG": Color("e0814a"), "CH": Color("8f6fc4"), "SB": Color("d8869e"),
}

var data: WorldMapData
## The world point at the middle of the view, and how many pixels a metre is.
var centre := Vector2.ZERO
var px_per_m := 1.0
var pip := Vector2.ZERO
var pip_dir := Vector2(0, 1)
## The turning minimap (Options): the whole map is turned this far round its middle, and Pip's arrow points up.
var turn := 0.0
var heading_up := false
## Full map: names every district and square, draws the legend. The minimap shows only the district Pip is in.
var full := false
var highlight := ""
var show_all := false
var markers: Array[Dictionary] = []
## Where he hasn't been yet (MapFinds), in world metres: a purple "?" each.
var finds: Array[Vector2] = []
## The way to the quest to do now (QuestGuide), in world metres: drawn as gold dots along the streets.
var trail := PackedVector2Array()
var _t := 0.0
## Big lakes to draw on the minimap: {c, r}, in world metres.
var lakes: Array = []
var _papers: Array[ShaderMaterial] = []
var _trees: Array[Dictionary] = []
var _trim: Control
var _plate: ColorRect
## The minimap's streets, squares, trees and doors: inked once for a wide patch round Pip and then only slid along under him.
## Drawing them again every frame was the dearest script in the town, about 3 ms (THE-314).
var _land: Node2D   # not a Control: those snap to whole pixels, and the streets would jitter
var _land_mat: ShaderMaterial
var _land_at := Vector2.INF   # the world point in the middle of the inked patch
var _land_key := []
var _trim_key := []
## How many pixels past the minimap's edge the patch reaches: Pip walks that far before it is inked again.
const LAND_SPARE := 90.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	clip_contents = full
	_plant()
	if full:
		return
	var lid := Rustic.surface(Rustic.LID, size + Vector2.ONE * RIM * 2.0, 7.0, 4.0)
	lid.position = -Vector2.ONE * RIM
	lid.show_behind_parent = true
	add_child(lid)
	_plate = Rustic.surface(Rustic.PLATE, Vector2(200, 48), 1.0, 9.0)
	_plate.visible = false
	material = _paper(1)
	var sheet := ColorRect.new()
	sheet.material = _paper(0)
	sheet.show_behind_parent = true
	var wear := ColorRect.new()
	wear.material = _paper(2)
	var trim := Control.new()
	trim.draw.connect(_draw_trim.bind(trim))
	_land = Node2D.new()
	_land_mat = _paper(1)
	_land.material = _land_mat
	_land.show_behind_parent = true
	_land.draw.connect(_draw_land)
	for c: Control in [sheet, wear, trim]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	add_child(_land)
	move_child(_land, sheet.get_index() + 1)
	add_child(_plate)
	move_child(trim, -1)
	_trim = trim
	resized.connect(_fit_paper)
	_fit_paper()


func _paper(part: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PAPER_SHADER
	mat.set_shader_parameter("part", part)
	_papers.append(mat)
	return mat


func _fit_paper() -> void:
	for mat in _papers:
		mat.set_shader_parameter("centre", size * 0.5)
		mat.set_shader_parameter("radius", minf(size.x, size.y) * 0.5 - 6.0)


## Little inked trees in the country between the streets, the same every time: {at, s}, in world metres.
func _plant() -> void:
	if data == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 285
	var land := data.bounds.grow(420.0 if full else 60.0)
	var gap := 30.0 if full else 17.0   # the whole region at once needs fewer
	var y := land.position.y
	while y < land.end.y:
		var x := land.position.x
		while x < land.end.x:
			var p := Vector2(x + rng.randf_range(-0.35, 0.35) * gap, y + rng.randf_range(-0.35, 0.35) * gap)
			var room := rng.randf() < (0.45 if full else 0.62)
			for sq: Dictionary in data.squares:
				room = room and p.distance_to(sq["c"]) > float(sq["r"]) + 9.0
			for st: Dictionary in data.streets:
				room = room and Geometry2D.get_closest_point_to_segment(p, st["a"], st["b"]).distance_to(p) > 13.0
			for lk: Dictionary in lakes:
				room = room and p.distance_to(lk["c"]) > float(lk["r"]) + 6.0
			if room:
				_trees.append({"at": p, "s": rng.randf_range(0.8, 1.25)})
			x += gap
		y += gap


func _draw_country(on: CanvasItem, spare: float) -> void:
	for lk: Dictionary in lakes:
		var c := to_screen(lk["c"])
		var r := float(lk["r"]) * px_per_m
		if c.distance_to(size * 0.5) > r + size.x * 0.75 + spare:
			continue
		on.draw_circle(c, r, Color("8fb9b4"))
		on.draw_arc(c, r, 0.0, TAU, 64, INK, 2.0, true)
		for k in range(1, 4):   # rings of water inside the shore, as old maps have
			on.draw_arc(c, r - 5.0 * k, 0.0, TAU, 64, Color(INK, 0.30 - 0.07 * k), 1.0, true)
	var step := clampf(px_per_m / 2.6, 0.75 if full else 0.6, 1.0)
	for t: Dictionary in _trees:
		var p := to_screen(t["at"])
		if not _inside(p, 20.0 if full else -10.0 - spare):
			continue
		var s := 6.0 * float(t["s"]) * step
		on.draw_line(p, p + Vector2(0, s * 0.8), Color(INK, 0.5), 1.4)
		on.draw_circle(p + Vector2(0, -s * 0.35), s * 0.8, Color("a9ad6c"))
		on.draw_arc(p + Vector2(0, -s * 0.35), s * 0.8, 0.0, TAU, 12, Color(INK, 0.5), 1.2, true)


## What is on the wood and not printed on the map: the nails, the district's name on a board hung under the lid, a sprig and
## a compass rose.
func _draw_trim(on: Control) -> void:
	var reach := size.x * 0.5 - 24.0
	for turn: float in [-2.5, -0.62, 2.45, 0.75]:
		Rustic.nail(on, size * 0.5 + Vector2.RIGHT.rotated(turn) * reach, 5.0)
	var here := data.district_at(pip) if data != null else ""
	_plate.visible = here != ""
	if here != "":
		var text := String(data.district(here).get("name", ""))
		var fs := 27
		var w := NAME_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var board := Vector2(w + 62.0, 50.0)
		if _plate.size != board:
			Rustic.fit(_plate, board)
		_plate.position = Vector2((size.x - board.x) * 0.5, size.y + PLATE_DROP - board.y + 4.0)
		var hook := board.x * 0.5 - 24.0
		for side: float in [-1.0, 1.0]:   # the cords it hangs by
			var foot := Vector2(size.x * 0.5 + side * hook, _plate.position.y + 14.0)
			var x := foot.x - size.x * 0.5
			Rustic.cord(on, Vector2(foot.x, size.y * 0.5 + sqrt(maxf(0.0, (reach + 38.0) ** 2 - x * x))), foot, 4.0)
			Rustic.nail(on, foot, 4.5)
		_burnt(on, Vector2(size.x * 0.5 - w * 0.5, _plate.position.y + board.y * 0.5 + fs * 0.32), text, fs)
	Rustic.sprig(on, Vector2(20.0, size.y * 0.5 + size.y * 0.36), -0.9, 1.15)
	_compass(on, Vector2(size.x - 34.0, 34.0), 1.0, turn)


## A compass rose, `s` times the minimap's. North is up unless the map is turned (`by`); the red point is north.
static func _compass(on: CanvasItem, c: Vector2, s: float, by := 0.0) -> void:
	on.draw_circle(c + Vector2(1.5, 2.5) * s, 21.0 * s, Color(0.1, 0.06, 0.03, 0.35))
	on.draw_circle(c, 21.0 * s, Color("f6ebcc"))
	on.draw_arc(c, 21.0 * s, 0.0, TAU, 40, INK, 1.8 * s, true)
	on.draw_arc(c, 17.5 * s, 0.0, TAU, 40, Color(INK, 0.4), 1.0 * s, true)
	for k in 8:
		var d := Vector2.UP.rotated(TAU * k / 8.0 + by)
		var long := (15.5 if k % 2 == 0 else 8.5) * s
		var side := d.orthogonal() * 3.4 * s
		on.draw_colored_polygon(PackedVector2Array([c, c + d * 4.0 * s + side, c + d * long]), Color("b8322a") if k == 0 else INK)
		on.draw_colored_polygon(PackedVector2Array([c, c + d * long, c + d * 4.0 * s - side]), Color("e8806a") if k == 0 else Color("cdb98c"))


## Pale letters cut into the wood.
static func _burnt(on: CanvasItem, at: Vector2, text: String, fs: int) -> void:
	on.draw_string_outline(NAME_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Rustic.INK)
	on.draw_string(NAME_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Rustic.CREAM)


func _process(delta: float) -> void:
	_t += delta
	if visible and (full or not markers.is_empty() or not finds.is_empty()):
		queue_redraw()   # the quest rings pulse


func to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + ((w - centre) * px_per_m).rotated(turn)


## Fits the whole region (or one district's rect) in the view.
func fit(rect: Rect2, pad := 1.12) -> void:
	centre = rect.get_center()
	px_per_m = minf(size.x / (rect.size.x * pad), size.y / (rect.size.y * pad))


## The minimap circle's radius.
func _radius() -> float:
	return minf(size.x, size.y) * 0.5


## Whether a screen point is on the map's paper, `margin` pixels in from the edge.
func _inside(p: Vector2, margin: float) -> bool:
	if full:
		return Rect2(Vector2.ZERO, size).grow(-margin).has_point(p)
	return p.distance_to(size * 0.5) <= _radius() - TORN - margin


func _seen(short: String) -> bool:
	return show_all or data.is_seen(short)


func _draw() -> void:
	if data == null or data.is_empty():
		return
	var font := get_theme_default_font()
	if _land == null or turn != 0.0:   # a turning map keeps its trees upright, so it is inked afresh
		if _land != null:
			_land.visible = false
		_draw_ink(self, 0.0)
	else:
		_slide_land()
	if _trim != null:
		var key := [data.district_at(pip), turn, size]
		if key != _trim_key:
			_trim_key = key
			_trim.queue_redraw()
	_draw_trail()
	_draw_people()
	for at in finds:
		var p := to_screen(at)
		if _inside(p, 8.0):
			_find_icon(font, p)
	for m: Dictionary in markers:
		_quest_icon(font, to_screen(m["pos"]), String(m["kind"]))
	_pip_icon(to_screen(pip))
	if full:
		_compass(self, Vector2(size.x - 92.0, 96.0), 2.4)
		_legend(font)


## Who is where, on a map that knows (a town's).
func _draw_people() -> void:
	pass


## Moves the inked patch so it lies where the map does now, and has it inked again when Pip nears its end or the map changes.
func _slide_land() -> void:
	_land.visible = true
	var key := [px_per_m, size, highlight, show_all, data.seen_count()]
	if key != _land_key or _land_at.distance_to(centre) * px_per_m > LAND_SPARE - 10.0:
		_land_key = key
		_land_at = centre
		_land.queue_redraw()
	_land.position = (_land_at - centre) * px_per_m
	_land_mat.set_shader_parameter(&"shift", _land.position)


func _draw_land() -> void:
	if data == null or data.is_empty() or turn != 0.0:
		return
	var now := centre
	centre = _land_at
	_draw_ink(_land, LAND_SPARE)
	centre = now


## The map itself, all that stays put: country, roads, squares, names, gates, doors and games. `spare` is how many pixels past
## the view's edge to go on.
func _draw_ink(on: CanvasItem, spare: float) -> void:
	var font := get_theme_default_font()
	_draw_country(on, spare)
	var road_w := clampf(10.0 * px_per_m * 0.7, 3.0, 40.0 if full else 16.0)
	# Roads, then squares: the unseen ones first, as faint ink.
	for pass_seen in [false, true]:
		for ink in [true, false]:   # every outline first, so the pieces of a winding road join up without lines across it
			for st: Dictionary in data.streets:
				if _seen(String(st["district"])) != pass_seen:
					continue
				var a := to_screen(st["a"])
				var b := to_screen(st["b"])
				if not _near(a, b, spare):
					continue
				if ink:
					on.draw_line(a, b, INK if pass_seen else Color(INK, 0.18), road_w + 3.0)
					if pass_seen and st.get("bend", false):
						on.draw_circle(b, road_w * 0.5 + 1.5, INK)
				elif pass_seen:
					on.draw_line(a, b, Color("f3e8c8"), road_w)
					if st.get("bend", false):
						on.draw_circle(b, road_w * 0.5, Color("f3e8c8"))
		for sq: Dictionary in data.squares:
			if _seen(String(sq["district"])) != pass_seen:
				continue
			var c := to_screen(sq["c"])
			var r := float(sq["r"]) * px_per_m
			if not Rect2(Vector2.ZERO, size).grow(r + spare).has_point(c):
				continue
			var tint := _tint(String(sq["district"]), pass_seen)
			if pass_seen:
				on.draw_circle(c, r, Color(tint, 0.55))
				on.draw_arc(c, r, 0.0, TAU, 40, INK, 2.5, true)
				if String(sq["district"]) == highlight:
					on.draw_arc(c, r + 4.0, 0.0, TAU, 40, GOLD, 4.0, true)
			else:
				on.draw_circle(c, r, Color(INK, 0.06))
				on.draw_arc(c, r, 0.0, TAU, 40, Color(INK, 0.22), 1.5, true)
	# Names.
	if full:
		for d: Dictionary in data.districts:
			var seen := _seen(String(d["short"]))
			# the name sits north of a northern district and south of a southern one, so neighbours' names don't collide
			var rect: Rect2 = d["rect"]
			var north: bool = rect.get_center().y < data.bounds.get_center().y
			var at := to_screen(Vector2(rect.get_center().x, rect.position.y if north else rect.end.y)) + Vector2(0, -22.0 if north else 22.0)
			var text := String(d["name"]) if seen else "?"
			_text_centred(on, NAME_FONT, text, at, 38 if seen else 32, INK if seen else Color(INK, 0.4))
		if px_per_m >= 1.5:
			for sq: Dictionary in data.squares:
				if _seen(String(sq["district"])):
					_text_centred(on, font, String(sq["name"]), to_screen(sq["c"]), 17, Color(INK, 0.85))
	# Gates, places, quests, Pip.
	for g: Dictionary in data.gates:
		if _seen(String(g["district"])):
			_gate_icon(on, to_screen(g["pos"]), bool(g["exit"]))
	for p: Dictionary in data.places:
		if _seen(String(p["district"])) or show_all:
			_place_icon(on, to_screen(p["pos"]), String(p["kind"]))


## Gold dots along `trail`, creeping towards the goal; an arrow on the edge when the goal is off the map.
func _draw_trail() -> void:
	if trail.size() < 2:
		return
	var gap := 16.0
	var along := fmod(_t * 10.0, gap)
	for i in range(1, trail.size()):
		var a := to_screen(trail[i - 1])
		var b := to_screen(trail[i])
		var length := a.distance_to(b)
		while along < length:
			var p := a.lerp(b, along / length)
			if _inside(p, 10.0):
				draw_circle(p, 4.2, INK)
				draw_circle(p, 2.8, GOLD)
			along += gap
		along -= length
	var goal := to_screen(trail[trail.size() - 1])
	if _inside(goal, 10.0):
		return
	# where the trail leaves the map
	for i in range(1, trail.size()):
		var a := to_screen(trail[i - 1])
		var b := to_screen(trail[i])
		if _inside(a, 10.0) and not _inside(b, 10.0):
			var lo := 0.0
			var hi := 1.0
			for _k in 12:
				var mid := (lo + hi) * 0.5
				if _inside(a.lerp(b, mid), 10.0):
					lo = mid
				else:
					hi = mid
			var tip := a.lerp(b, lo)
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			var pts := PackedVector2Array([tip, tip - d * 20.0 + n * 12.0, tip - d * 20.0 - n * 12.0])
			draw_colored_polygon(pts, GOLD)
			draw_polyline(_closed(pts), INK, 2.0)
			return


func _near(a: Vector2, b: Vector2, spare: float) -> bool:
	var box := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs()).grow(24.0 + spare)
	return box.intersects(Rect2(Vector2.ZERO, size))


func _tint(short: String, seen: bool) -> Color:
	return TINTS.get(short, Color("a0a0a0")) if seen else Color(INK, 0.1)


func _text_centred(on: CanvasItem, font: Font, text: String, at: Vector2, font_size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at + Vector2(-w * 0.5, font_size * 0.35)
	on.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(PAPER, 0.9))
	on.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _gate_icon(on: CanvasItem, p: Vector2, is_exit: bool) -> void:
	var s := 7.0 if full else 6.0
	var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
	on.draw_colored_polygon(pts, Color("b8322a") if not is_exit else Color("7a2a8a"))
	pts.append(pts[0])
	on.draw_polyline(pts, INK, 1.5)


func _place_icon(on: CanvasItem, p: Vector2, kind: String) -> void:
	match kind:
		"door":
			on.draw_circle(p, 4.5 if full else 3.5, Color("7a4fc0"))
			on.draw_arc(p, 4.5 if full else 3.5, 0.0, TAU, 12, INK, 1.2)
		"game":
			var s := 6.0 if full else 5.0
			on.draw_colored_polygon(_star(p, s, s * 0.45, 5), Color("f08a1c"))
			on.draw_polyline(_closed(_star(p, s, s * 0.45, 5)), INK, 1.2)
		_:
			on.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("8a6a44"))


func _find_icon(font: Font, p: Vector2) -> void:
	var r := 12.0 if full else 9.0
	draw_circle(p, r, MapFinds.COLOUR)
	draw_arc(p, r, 0.0, TAU, 20, INK, 2.0, true)
	draw_string(NAME_FONT, p + Vector2(-r, r * 0.55), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 1.7), Color.WHITE)


func _quest_icon(font: Font, p: Vector2, kind: String) -> void:
	var pulse := 1.0 + 0.18 * sin(_t * 4.0)
	match kind:
		"give":
			var r := (15.0 if full else 11.0) * pulse
			draw_circle(p, r, GOLD)
			draw_arc(p, r, 0.0, TAU, 24, INK, 2.0, true)
			_text_centred(self, font, "!", p, int(r * 1.5), INK)
		"trouble":   # somebody who has asked for help: a green handkerchief
			var h := (15.0 if full else 11.5) * pulse
			var sq := PackedVector2Array([p + Vector2(0, -h), p + Vector2(h, 0), p + Vector2(0, h), p + Vector2(-h, 0)])
			draw_colored_polygon(sq, Color("3d9e45"))
			draw_polyline(_closed(sq), INK, 2.0, true)
			for dot: Vector2 in [Vector2.ZERO, Vector2(0, -0.52), Vector2(0.52, 0), Vector2(0, 0.52), Vector2(-0.52, 0)]:
				draw_circle(p + dot * h, h * 0.15, Color("fff6d8"))
		"item":
			var s := (11.0 if full else 8.5) * pulse
			draw_colored_polygon(_star(p, s, s * 0.4, 4), Color("fff0a0"))
			draw_polyline(_closed(_star(p, s, s * 0.4, 4)), Color("b8860b"), 2.0)
		_:
			var r2 := (13.0 if full else 10.0) * pulse
			draw_arc(p, r2, 0.0, TAU, 28, GOLD, 4.0, true)
			draw_circle(p, 4.0, GOLD)


func _pip_icon(p: Vector2) -> void:
	var d := pip_dir.normalized() if pip_dir.length() > 0.01 else Vector2(0, 1)
	d = Vector2.UP if heading_up else d
	var n := Vector2(-d.y, d.x)
	var s := 11.0 if full else 9.0
	var pts := PackedVector2Array([p + d * s * 1.2, p - d * s * 0.8 + n * s * 0.8, p - d * s * 0.3, p - d * s * 0.8 - n * s * 0.8])
	draw_colored_polygon(pts, Color("4fb04a"))
	draw_polyline(_closed(pts), INK, 2.0)


func _star(p: Vector2, outer: float, inner: float, points: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := -PI * 0.5 + PI * float(i) / float(points)
		var r := outer if i % 2 == 0 else inner
		out.append(p + Vector2(cos(a), sin(a)) * r)
	return out


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


func _legend(font: Font) -> void:
	var x := 62.0
	var y := size.y - 34.0
	var items := [["gate", "Gate sign"], ["door", "Door"], ["game", "Game"], ["give", "New quest"], ["step", "Go here"], ["item", "Find it"]]
	if data is TownMapData:
		items = [["gate", "Way out"], ["door", "Place"], ["trouble", "Asked for help"], ["step", "Go here"], ["item", "Find it"]]
	items.append(["find", "Not been"])
	for it: Array in items:
		var p := Vector2(x, y)
		match String(it[0]):
			"gate":
				_gate_icon(self, p, false)
			"door", "game":
				_place_icon(self, p, String(it[0]))
			"find":
				_find_icon(font, p)
			_:
				_quest_icon(font, p, String(it[0]))
		var w := font.get_string_size(String(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, p + Vector2(21, 7), String(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		x += 58.0 + w
