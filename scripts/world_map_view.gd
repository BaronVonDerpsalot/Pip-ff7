class_name WorldMapView
extends Control
## Draws a WorldMapData (THE-233): inked paper, districts tinted, roads and squares, gate signposts, doors and games,
## quest markers and Pip. One class for the round corner minimap (follows Pip, north up) and the full map (whole region or
## one district). World x runs east and z south, so a world point maps straight to the screen with y down.

const PAPER := Color("e8d9b4")
const PAPER_DARK := Color("cdb98c")
const INK := Color("4a3520")
const GOLD := Color("f2b31c")
## The minimap is a scrap torn from a bigger map (THE-285): this shader draws its sheet, cuts the ink to the tear and ages it.
const PAPER_SHADER := preload("res://scripts/minimap_paper.gdshader")
## How far in from the minimap's edge the map's ink is sure to be, past the deepest tear.
const TORN := 24.0
const NAME_FONT := preload("res://assets/fonts/almendra/Almendra-Regular.ttf")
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
## Full map: names every district and square, draws the legend. The minimap shows only the district Pip is in.
var full := false
var highlight := ""
var show_all := false
var markers: Array[Dictionary] = []
## The way to the quest to do now (QuestGuide), in world metres: drawn as gold dots along the streets.
var trail := PackedVector2Array()
var _t := 0.0
## Big lakes to draw on the minimap: {c, r}, in world metres.
var lakes: Array = []
var _papers: Array[ShaderMaterial] = []
var _trees: Array[Dictionary] = []
var _trim: Control


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if full:
		return
	material = _paper(1)
	var sheet := ColorRect.new()
	sheet.material = _paper(0)
	sheet.show_behind_parent = true
	var wear := ColorRect.new()
	wear.material = _paper(2)
	var trim := Control.new()
	trim.draw.connect(_draw_trim.bind(trim))
	for c: Control in [sheet, wear, trim]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_trim = trim
	resized.connect(_fit_paper)
	_fit_paper()
	_plant()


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
	var land := data.bounds.grow(60.0)
	var y := land.position.y
	while y < land.end.y:
		var x := land.position.x
		while x < land.end.x:
			var p := Vector2(x + rng.randf_range(-6.0, 6.0), y + rng.randf_range(-6.0, 6.0))
			var room := rng.randf() < 0.62
			for sq: Dictionary in data.squares:
				room = room and p.distance_to(sq["c"]) > float(sq["r"]) + 9.0
			for st: Dictionary in data.streets:
				room = room and Geometry2D.get_closest_point_to_segment(p, st["a"], st["b"]).distance_to(p) > 13.0
			for lk: Dictionary in lakes:
				room = room and p.distance_to(lk["c"]) > float(lk["r"]) + 6.0
			if room:
				_trees.append({"at": p, "s": rng.randf_range(0.8, 1.25)})
			x += 17.0
		y += 17.0


func _draw_country() -> void:
	for lk: Dictionary in lakes:
		var c := to_screen(lk["c"])
		var r := float(lk["r"]) * px_per_m
		if c.distance_to(size * 0.5) > r + size.x * 0.75:
			continue
		draw_circle(c, r, Color("8fb9b4"))
		draw_arc(c, r, 0.0, TAU, 64, INK, 2.0, true)
		for k in range(1, 4):   # rings of water inside the shore, as old maps have
			draw_arc(c, r - 5.0 * k, 0.0, TAU, 64, Color(INK, 0.30 - 0.07 * k), 1.0, true)
	var step := clampf(px_per_m / 2.6, 0.6, 1.0)
	for t: Dictionary in _trees:
		var p := to_screen(t["at"])
		if not _inside(p, -10.0):
			continue
		var s := 6.0 * float(t["s"]) * step
		draw_line(p, p + Vector2(0, s * 0.8), Color(INK, 0.5), 1.4)
		draw_circle(p + Vector2(0, -s * 0.35), s * 0.8, Color("a9ad6c"))
		draw_arc(p + Vector2(0, -s * 0.35), s * 0.8, 0.0, TAU, 12, Color(INK, 0.5), 1.2, true)


## What lies on the scrap, not printed on it: the district's name on a torn slip, and a compass rose.
func _draw_trim(on: Control) -> void:
	var here := data.district_at(pip) if data != null else ""
	if here != "":
		var text := String(data.district(here).get("name", ""))
		var fs := 25
		var w := NAME_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var mid := Vector2(size.x * 0.5, size.y - 33.0)
		var half := Vector2(w * 0.5 + 20.0, 18.0)
		var slip := PackedVector2Array()
		var n := 16
		for i in n + 1:   # along the top, then back along the bottom, both a little ragged
			var t := float(i) / n
			slip.append(mid + Vector2(lerpf(-half.x, half.x, t), -half.y + 2.4 * sin(i * 2.1) * sin(i * 0.9) + 3.0 * (2.0 * t - 1.0) ** 2))
		slip.append(mid + Vector2(half.x - 9.0, 1.0))
		for i in n + 1:
			var t := 1.0 - float(i) / n
			slip.append(mid + Vector2(lerpf(-half.x, half.x, t), half.y + 2.2 * sin(i * 1.7 + 1.0) * sin(i * 1.1) + 3.0 * (2.0 * t - 1.0) ** 2))
		slip.append(mid + Vector2(-half.x + 9.0, 1.0))
		var shade := PackedVector2Array()
		for q in slip:
			shade.append(q + Vector2(2, 3))
		on.draw_colored_polygon(shade, Color(0.1, 0.06, 0.03, 0.4))
		on.draw_colored_polygon(slip, Color("f6ebcc"))
		on.draw_polyline(_closed(slip), Color(INK, 0.75), 1.5, true)
		on.draw_string(NAME_FONT, mid + Vector2(-w * 0.5, fs * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	# compass: north is always up
	var c := Vector2(size.x - 44.0, 46.0)
	on.draw_circle(c + Vector2(1.5, 2.5), 21.0, Color(0.1, 0.06, 0.03, 0.35))
	on.draw_circle(c, 21.0, Color("f6ebcc"))
	on.draw_arc(c, 21.0, 0.0, TAU, 40, INK, 1.8, true)
	on.draw_arc(c, 17.5, 0.0, TAU, 40, Color(INK, 0.4), 1.0, true)
	for k in 8:
		var d := Vector2.UP.rotated(TAU * k / 8.0)
		var long := 15.5 if k % 2 == 0 else 8.5
		var side := d.orthogonal() * 3.4
		on.draw_colored_polygon(PackedVector2Array([c, c + d * 4.0 + side, c + d * long]), Color("b8322a") if k == 0 else INK)
		on.draw_colored_polygon(PackedVector2Array([c, c + d * long, c + d * 4.0 - side]), Color("e8806a") if k == 0 else Color("cdb98c"))


func _process(delta: float) -> void:
	_t += delta
	if visible and (full or not markers.is_empty()):
		queue_redraw()   # the quest rings pulse


func to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + (w - centre) * px_per_m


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
	if full:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
		_paper_grain()
	else:
		_draw_country()
		if _trim != null:
			_trim.queue_redraw()
	var road_w := clampf(10.0 * px_per_m * 0.7, 3.0, 16.0)
	# Roads, then squares: the unseen ones first, as faint ink.
	for pass_seen in [false, true]:
		for ink in [true, false]:   # every outline first, so the pieces of a winding road join up without lines across it
			for st: Dictionary in data.streets:
				if _seen(String(st["district"])) != pass_seen:
					continue
				var a := to_screen(st["a"])
				var b := to_screen(st["b"])
				if not _near(a, b):
					continue
				if ink:
					draw_line(a, b, INK if pass_seen else Color(INK, 0.18), road_w + 3.0)
					if pass_seen and st.get("bend", false):
						draw_circle(b, road_w * 0.5 + 1.5, INK)
				elif pass_seen:
					draw_line(a, b, Color("f3e8c8"), road_w)
					if st.get("bend", false):
						draw_circle(b, road_w * 0.5, Color("f3e8c8"))
		for sq: Dictionary in data.squares:
			if _seen(String(sq["district"])) != pass_seen:
				continue
			var c := to_screen(sq["c"])
			var r := float(sq["r"]) * px_per_m
			if c.x + r < 0.0 or c.y + r < 0.0 or c.x - r > size.x or c.y - r > size.y:
				continue
			var tint := _tint(String(sq["district"]), pass_seen)
			if pass_seen:
				draw_circle(c, r, Color(tint, 0.55))
				draw_arc(c, r, 0.0, TAU, 40, INK, 2.5, true)
				if String(sq["district"]) == highlight:
					draw_arc(c, r + 4.0, 0.0, TAU, 40, GOLD, 4.0, true)
			else:
				draw_circle(c, r, Color(INK, 0.06))
				draw_arc(c, r, 0.0, TAU, 40, Color(INK, 0.22), 1.5, true)
	# Names.
	if full:
		for d: Dictionary in data.districts:
			var seen := _seen(String(d["short"]))
			# the name sits north of a northern district and south of a southern one, so neighbours' names don't collide
			var rect: Rect2 = d["rect"]
			var north: bool = rect.get_center().y < data.bounds.get_center().y
			var at := to_screen(Vector2(rect.get_center().x, rect.position.y if north else rect.end.y)) + Vector2(0, -22.0 if north else 22.0)
			var text := String(d["name"]) if seen else "?"
			_text_centred(font, text, at, 30 if seen else 26, INK if seen else Color(INK, 0.4))
		if px_per_m >= 1.5:
			for sq: Dictionary in data.squares:
				if _seen(String(sq["district"])):
					_text_centred(font, String(sq["name"]), to_screen(sq["c"]), 17, Color(INK, 0.85))
	# Gates, places, quests, Pip.
	for g: Dictionary in data.gates:
		if _seen(String(g["district"])):
			_gate_icon(to_screen(g["pos"]), bool(g["exit"]))
	for p: Dictionary in data.places:
		if _seen(String(p["district"])) or show_all:
			_place_icon(to_screen(p["pos"]), String(p["kind"]))
	_draw_trail()
	for m: Dictionary in markers:
		_quest_icon(font, to_screen(m["pos"]), String(m["kind"]))
	_pip_icon(to_screen(pip))
	if full:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER_DARK, false, 6.0)
		draw_rect(Rect2(Vector2.ZERO, size), INK, false, 2.0)
		_legend(font)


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


func _near(a: Vector2, b: Vector2) -> bool:
	var box := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs()).grow(24.0)
	return box.intersects(Rect2(Vector2.ZERO, size))


func _tint(short: String, seen: bool) -> Color:
	return TINTS.get(short, Color("a0a0a0")) if seen else Color(INK, 0.1)


func _paper_grain() -> void:
	# a few soft bands, the same each frame, so the paper isn't a flat fill
	for i in 6:
		var y := size.y * (float(i) + 0.5) / 6.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(PAPER_DARK, 0.18), size.y / 8.0)


func _text_centred(font: Font, text: String, at: Vector2, font_size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at + Vector2(-w * 0.5, font_size * 0.35)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(PAPER, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _gate_icon(p: Vector2, is_exit: bool) -> void:
	var s := 7.0 if full else 6.0
	var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
	draw_colored_polygon(pts, Color("b8322a") if not is_exit else Color("7a2a8a"))
	pts.append(pts[0])
	draw_polyline(pts, INK, 1.5)


func _place_icon(p: Vector2, kind: String) -> void:
	match kind:
		"door":
			draw_circle(p, 4.5 if full else 3.5, Color("7a4fc0"))
			draw_arc(p, 4.5 if full else 3.5, 0.0, TAU, 12, INK, 1.2)
		"game":
			var s := 6.0 if full else 5.0
			draw_colored_polygon(_star(p, s, s * 0.45, 5), Color("f08a1c"))
			draw_polyline(_closed(_star(p, s, s * 0.45, 5)), INK, 1.2)
		_:
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("8a6a44"))


func _quest_icon(font: Font, p: Vector2, kind: String) -> void:
	var pulse := 1.0 + 0.18 * sin(_t * 4.0)
	match kind:
		"give":
			var r := (15.0 if full else 11.0) * pulse
			draw_circle(p, r, GOLD)
			draw_arc(p, r, 0.0, TAU, 24, INK, 2.0, true)
			_text_centred(font, "!", p, int(r * 1.5), INK)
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
	var x := 22.0
	var y := size.y - 24.0
	var items := [["gate", "Gate sign"], ["door", "Door"], ["game", "Game"], ["give", "New quest"], ["step", "Go here"], ["item", "Find it"]]
	for it: Array in items:
		var p := Vector2(x, y)
		match String(it[0]):
			"gate":
				_gate_icon(p, false)
			"door", "game":
				_place_icon(p, String(it[0]))
			_:
				_quest_icon(font, p, String(it[0]))
		var w := font.get_string_size(String(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, p + Vector2(18, 7), String(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		x += 40.0 + w
