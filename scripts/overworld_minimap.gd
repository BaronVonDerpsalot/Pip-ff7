class_name OverworldMinimap
extends CanvasLayer
## The overworld's inked paper minimap and full map (THE-145, DECISIONS 2026-12-17). One picture of the land is
## baked once from the same height and road functions the land is built from (no second camera): R is height, G the
## road, B where trees stand, A whether the land was mapped. overworld_paper.gdshader inks it, so it stays crisp when
## zoomed. A fog image starts blank and fills in round Pip as he walks; the save keeps it (a GameState flag). A small
## round map sits in the top-right corner, north-up with Pip as an arrow; the `map` button opens the whole land.
## Icons: regions once seen, reached chokepoints, the next story goal, side spots as "?" once seen.

const MPP := 4.0
const PAPER := preload("res://scripts/overworld_paper.gdshader")
const FLAG := "ow_fog"
const SMALL_PX := 230.0
const SMALL_SPAN := 250.0
const REVEAL_R := 48.0
const INK := Color(0.17, 0.12, 0.09)

var _lay: OverworldLayout
var _done: Callable
var _w := 0
var _h := 0
var _origin := Vector2.ZERO
var _data: Image
var _data_tex: ImageTexture
var _fog: Image
var _fog_tex: ImageTexture
var _wash_tex: ImageTexture
var _small: ColorRect
var _full: ColorRect
var _backdrop: ColorRect
var _caption: Label
var _mats: Array[ShaderMaterial] = []
var _pos := Vector2.ZERO
var _yaw := 0.0
var _open := false
var _dirty := false
var _since := 0.0
var _last_reveal := Vector2(1e9, 1e9)
var _goal := ""


func setup(lay: OverworldLayout, height_cb: Callable, trees: PackedVector2Array, done_cb: Callable) -> void:
	layer = 20
	_lay = lay
	_done = done_cb
	_origin = lay.bounds.position
	_w = ceili(lay.bounds.size.x / MPP)
	_h = ceili(lay.bounds.size.y / MPP)
	_bake(height_cb, trees)
	_load_fog()
	_build_ui()


func _bake(height_cb: Callable, trees: PackedVector2Array) -> void:
	_data = Image.create(_w, _h, false, Image.FORMAT_RGBA8)
	var wash := Image.create(_w, _h, false, Image.FORMAT_RGB8)
	wash.fill(Color(1, 1, 1))
	for y in _h:
		for x in _w:
			var wx := _origin.x + (x + 0.5) * MPP
			var wz := _origin.y + (y + 0.5) * MPP
			var d := _lay.road_dist(wx, wz)
			if d > 170.0 or _lay.inland(wx, wz) < -30.0:
				continue
			var h: float = height_cb.call(wx, wz)
			_data.set_pixel(x, y, Color(clampf((h + 3.0) / 33.0, 0.0, 1.0), clampf(1.0 - d / 7.0, 0.0, 1.0), 0.0, 1.0))
			var lw := OverworldLooks.region_weights(_lay, wx, wz)
			var tint := Color(0, 0, 0)
			for k in 4:
				var base: Color = OverworldLooks.LOOKS[OverworldLooks.NAMES[k]].ground_a
				tint += Color(base.r, base.g, base.b) * lw[k]
			wash.set_pixel(x, y, tint.lerp(Color(1, 1, 1), 0.35))
	_stamp_trees(trees)
	_data_tex = ImageTexture.create_from_image(_data)
	_wash_tex = ImageTexture.create_from_image(wash)


func _stamp_trees(trees: PackedVector2Array) -> void:
	for y in _h:
		for x in _w:
			var c := _data.get_pixel(x, y)
			if c.b != 0.0:
				c.b = 0.0
				_data.set_pixel(x, y, c)
	for t in trees:
		var x := int((t.x - _origin.x) / MPP)
		var y := int((t.y - _origin.y) / MPP)
		if x < 0 or y < 0 or x >= _w or y >= _h:
			continue
		var c := _data.get_pixel(x, y)
		c.b = minf(c.b + 0.5, 1.0)
		_data.set_pixel(x, y, c)


## The trees changed (a scatter reroll): bake their weight again.
func set_trees(trees: PackedVector2Array) -> void:
	_stamp_trees(trees)
	_data_tex.update(_data)


func _load_fog() -> void:
	_fog = Image.create(_w, _h, false, Image.FORMAT_L8)
	var saved: Variant = GameState.get_flag(FLAG, "")
	if saved is String and (saved as String) != "":
		var raw := Marshalls.base64_to_raw(saved as String)
		var bytes := raw.decompress(_w * _h, FileAccess.COMPRESSION_ZSTD)
		if bytes.size() == _w * _h:
			_fog = Image.create_from_data(_w, _h, false, Image.FORMAT_L8, bytes)
	_fog_tex = ImageTexture.create_from_image(_fog)


## Keeps what Pip has seen with the run's save.
func save_fog() -> void:
	if _fog == null:
		return
	var packed := _fog.get_data().compress(FileAccess.COMPRESSION_ZSTD)
	GameState.set_flag(FLAG, Marshalls.raw_to_base64(packed))


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0, 0, 0, 0.55)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = false
	add_child(_backdrop)
	_small = _map_rect(false)
	_small.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_small.offset_left = -SMALL_PX - 26.0
	_small.offset_right = -26.0
	_small.offset_top = 26.0
	_small.offset_bottom = 26.0 + SMALL_PX
	add_child(_small)
	_full = _map_rect(true)
	var fw := 1500.0
	var fh := fw * float(_h) / float(_w)
	_full.set_anchors_preset(Control.PRESET_CENTER)
	_full.offset_left = -fw * 0.5
	_full.offset_right = fw * 0.5
	_full.offset_top = -fh * 0.5
	_full.offset_bottom = fh * 0.5
	_full.visible = false
	add_child(_full)
	_caption = Label.new()
	_caption.text = "Monarch's Wallow     map: close"
	_caption.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	_caption.add_theme_font_size_override("font_size", 28)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_top = -64.0
	_caption.offset_left = -300.0
	_caption.offset_right = 300.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.visible = false
	add_child(_caption)


func _map_rect(full: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = PAPER
	mat.set_shader_parameter("data", _data_tex)
	mat.set_shader_parameter("wash", _wash_tex)
	mat.set_shader_parameter("fog", _fog_tex)
	mat.set_shader_parameter("map_px", Vector2(_w, _h))
	mat.set_shader_parameter("metres_per_px", MPP)
	mat.set_shader_parameter("round_map", 0.0 if full else 1.0)
	if full:
		mat.set_shader_parameter("view_centre", Vector2(0.5, 0.5))
		mat.set_shader_parameter("view_span", Vector2.ONE)
	else:
		mat.set_shader_parameter("view_span", Vector2(SMALL_SPAN / (_w * MPP), SMALL_SPAN / (_h * MPP)))
	r.material = mat
	_mats.append(mat)
	var icons := Control.new()
	icons.set_anchors_preset(Control.PRESET_FULL_RECT)
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.draw.connect(_draw_icons.bind(icons, full))
	r.add_child(icons)
	return r


func is_full() -> bool:
	return _open


func toggle_full() -> void:
	_open = not _open
	_full.visible = _open
	_backdrop.visible = _open
	_caption.visible = _open
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("cancel") or event.is_action_pressed("talk") or event.is_action_pressed("menu")):
		toggle_full()


## Fills in the fog round `at` (world metres, x and z).
func reveal(at: Vector2) -> void:
	if at.distance_to(_last_reveal) < 2.5:
		return
	_last_reveal = at
	var cx := (at.x - _origin.x) / MPP
	var cy := (at.y - _origin.y) / MPP
	var rp := int(REVEAL_R / MPP) + 2
	for y in range(maxi(int(cy) - rp, 0), mini(int(cy) + rp + 1, _h)):
		for x in range(maxi(int(cx) - rp, 0), mini(int(cx) + rp + 1, _w)):
			var dd := Vector2(x + 0.5 - cx, y + 0.5 - cy).length() * MPP
			var v := 1.0 - smoothstep(REVEAL_R * 0.6, REVEAL_R, dd)
			if v > _fog.get_pixel(x, y).r:
				_fog.set_pixel(x, y, Color(v, v, v))
	_dirty = true


func follow(pos: Vector2, yaw: float, _cam_yaw: float) -> void:
	_pos = pos
	_yaw = yaw
	_since += get_process_delta_time()
	if _dirty and _since > 0.15:
		_fog_tex.update(_fog)
		_dirty = false
		_since = 0.0
	var span := Vector2(_w, _h) * MPP
	(_mats[0] as ShaderMaterial).set_shader_parameter("view_centre", (pos - _origin) / span)
	var hidden := (not GameSettings.minimap) or DialogueBox.is_open(get_tree()) or ScreenChanger.busy
	_small.visible = not _open and not hidden
	_goal = ""
	for id in _lay.chain:
		if not bool(_done.call(id)):
			_goal = id
			break
	for c in [_small, _full]:
		(c as Control).get_child(0).queue_redraw()


func _seen(world: Vector2) -> float:
	var x := int((world.x - _origin.x) / MPP)
	var y := int((world.y - _origin.y) / MPP)
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return 0.0
	return _fog.get_pixel(x, y).r


func _to_ctrl(world: Vector2, c: Control, full: bool) -> Vector2:
	var span := Vector2(_w, _h) * MPP
	var uv := (world - _origin) / span
	if full:
		return uv * c.size
	var centre := (_pos - _origin) / span
	var view := Vector2(SMALL_SPAN, SMALL_SPAN) / span
	return ((uv - centre) / view + Vector2(0.5, 0.5)) * c.size


func _draw_icons(c: Control, full: bool) -> void:
	var s := 1.0 if full else 0.7
	var t := Time.get_ticks_msec() * 0.001
	var font := ThemeDB.fallback_font
	for id: String in _lay.regions:
		var r: Dictionary = _lay.regions[id]
		if _seen(r.p) < 0.3:
			continue
		var p := _to_ctrl(r.p, c, full)
		if not c.get_rect().grow(20).has_point(p + c.position) and not full:
			if p.distance_to(c.size * 0.5) > c.size.x * 0.5:
				continue
		_house(c, p, 11.0 * s)
		if full:
			c.draw_string(font, p + Vector2(-40, -18), String(r.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 22, INK)
	for id: String in _lay.chokepoints:
		var cp: Dictionary = _lay.chokepoints[id]
		var seen := _seen(cp.p)
		var p := _to_ctrl(cp.p, c, full)
		if not full and p.distance_to(c.size * 0.5) > c.size.x * 0.46:
			continue
		if bool(_done.call(id)):
			c.draw_circle(p, 4.5 * s, INK)
			c.draw_circle(p, 2.2 * s, Color(0.93, 0.87, 0.73))
		elif seen > 0.5:
			c.draw_arc(p, 4.5 * s, 0.0, TAU, 14, INK, 1.6)
	for spot: Dictionary in _lay.side_spots:
		var sp := Vector2(spot.p[0], spot.p[1])
		if _seen(sp) < 0.5:
			continue
		var p := _to_ctrl(sp, c, full)
		if not full and p.distance_to(c.size * 0.5) > c.size.x * 0.46:
			continue
		var visited := bool(GameState.get_flag("spot:" + String(spot.get("id", "")), false))
		c.draw_string(font, p + Vector2(-6, 8), "*" if visited else "?", HORIZONTAL_ALIGNMENT_CENTER, 14, int(24 * s), INK)
	if _goal != "":
		var gpos := Vector2.ZERO
		if _lay.region_by_chain.has(_goal):
			gpos = _lay.regions[_lay.region_by_chain[_goal]].p
		else:
			gpos = _lay.chokepoints[_goal].p
		var gp := _to_ctrl(gpos, c, full)
		if not full and gp.distance_to(c.size * 0.5) > c.size.x * 0.46:
			var dir := (gp - c.size * 0.5).normalized()
			gp = c.size * 0.5 + dir * c.size.x * 0.44
		c.draw_arc(gp, (7.0 + sin(t * 4.0) * 1.5) * s, 0.0, TAU, 20, Color(0.85, 0.55, 0.05), 2.4)
	var pp := _to_ctrl(_pos, c, full)
	var dirv := Vector2(sin(_yaw), cos(_yaw))
	var side := Vector2(-dirv.y, dirv.x)
	var tip := pp + dirv * 11.0 * s
	var pts := PackedVector2Array([tip, pp - dirv * 6.0 * s + side * 6.0 * s, pp - dirv * 2.0 * s, pp - dirv * 6.0 * s - side * 6.0 * s])
	c.draw_colored_polygon(pts, Color(0.78, 0.18, 0.12))
	pts.append(pts[0])
	c.draw_polyline(pts, INK, 1.6)


func _house(c: Control, p: Vector2, r: float) -> void:
	var roof := PackedVector2Array([p + Vector2(-r, -r * 0.1), p + Vector2(0, -r * 0.95), p + Vector2(r, -r * 0.1)])
	c.draw_colored_polygon(roof, INK)
	c.draw_rect(Rect2(p + Vector2(-r * 0.7, -r * 0.1), Vector2(r * 1.4, r * 0.9)), INK)
	c.draw_rect(Rect2(p + Vector2(-r * 0.2, r * 0.25), Vector2(r * 0.4, r * 0.55)), Color(0.93, 0.87, 0.73))
