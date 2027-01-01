class_name LanternBits
extends RefCounted
## The things pinned to and hung on the game's windows (LanternPane): a small window for the corner of the screen, a scrap of
## paper, a dark name board, a speaker's name plate, a portrait in a barrel lid, a row of a gauge. All made of the map's materials (Rustic).

const RUST := Color("97341c")
const TROUGH := Color("0a1030")

const ROUND := "shader_type canvas_item;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() { COLOR = texture(TEXTURE, UV) * tint; COLOR.a *= 1.0 - smoothstep(0.485, 0.5, length(UV - 0.5)); }"

static var _round: ShaderMaterial


## A scrap of paper nailed up, `size` big and a little crooked, with a heading and what it says, in ink.
static func note(heading: String, words: String, size: Vector2) -> Control:
	var out := Control.new()
	out.size = size
	out.pivot_offset = size * 0.5
	out.rotation_degrees = -1.4
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(Rustic.surface(Rustic.SHEET, size, 1.0, 5.0))
	var pin := Node2D.new()
	pin.draw.connect(func() -> void: Rustic.nail(pin, Vector2(size.x * 0.5, 24.0), 8.0))
	out.add_child(pin)
	var top := inked(UIStyle.label(heading, 44), RUST)
	top.add_theme_font_override("font", UIStyle.sign_font("place"))
	top.position = Vector2(44, 28)
	out.add_child(top)
	var line := inked(UIStyle.label(words, 35), Rustic.INK)
	line.add_theme_font_override("font", UIStyle.theme().default_font)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.position = Vector2(44, 86)
	line.size = Vector2(size.x - 84.0, size.y - 110.0)
	line.add_theme_constant_override("line_spacing", -4)
	out.add_child(line)
	return out


## `label` in ink, for paper and pale wood: no shadow.
static func inked(label: Label, colour := Rustic.INK) -> Label:
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return label


## A small window that takes the size of what is in it, for the corner of the screen. Its frame stands out from it
## (LanternPane.outside), so keep it that far from the screen's edge.
static func card() -> PanelContainer:
	var out := PanelContainer.new()
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_stylebox_override("panel", _padding(26.0, 20.0))
	LanternPane.behind(out)
	return out


## `words` on a wooden plate of its own, as wide as they are. Show and hide the plate, not the label.
static func name_plate(words: Label) -> PanelContainer:
	var out := PanelContainer.new()
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_theme_stylebox_override("panel", _padding(46.0, 2.0))
	var wood := board(Vector2(100, 60))
	var behind := Node2D.new()   # a container lays out any Control put straight in it, and this isn't one
	behind.add_child(wood)
	out.add_child(behind, false, Node.INTERNAL_MODE_FRONT)
	out.resized.connect(func() -> void: Rustic.fit(wood, out.size))
	out.add_child(words)
	return out


static func _padding(across: float, down: float) -> StyleBoxEmpty:
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = across
	pad.content_margin_right = across
	pad.content_margin_top = down
	pad.content_margin_bottom = down
	return pad


## A dark wooden name board, `size` big, with a nail at each end.
static func board(size: Vector2) -> Control:
	var out := Rustic.surface(Rustic.PLATE, size, 1.0, 9.0)
	(out.material as ShaderMaterial).set_shader_parameter("wood", Color(0.43, 0.27, 0.15))
	var nails := Node2D.new()
	nails.draw.connect(func() -> void:
		for x: float in [24.0, out.size.x - 24.0]:
			Rustic.nail(nails, Vector2(x, out.size.y * 0.5), 6.0))
	out.add_child(nails)
	out.resized.connect(nails.queue_redraw)
	return out


## A round picture in a barrel lid with a rope rim, `side` across. Set the picture on the TextureRect named "Picture".
static func portrait(side: float) -> Control:
	var out := Control.new()
	out.custom_minimum_size = Vector2(side, side)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	out.add_child(Rustic.surface(Rustic.LID, Vector2(side, side), 5.0, 2.0))
	var rim := side * 0.095
	var back := Node2D.new()
	back.draw.connect(func() -> void:
		back.draw_circle(Vector2.ONE * side * 0.5, side * 0.5 - rim + 2.0, Rustic.INK, true, -1.0, true)
		back.draw_circle(Vector2.ONE * side * 0.5, side * 0.5 - rim - 1.0, Color("2c4a92"), true, -1.0, true))
	out.add_child(back)
	if _round == null:
		_round = ShaderMaterial.new()
		_round.shader = Shader.new()
		_round.shader.code = ROUND
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.material = _round
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.position = Vector2.ONE * rim
	picture.size = Vector2.ONE * (side - rim * 2.0)
	out.add_child(picture)
	return out


## The trough of a gauge and what is in it, for a ProgressBar.
static func gauge(bar: ProgressBar, colour: Color) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = TROUGH
	back.border_color = Rustic.INK
	back.set_border_width_all(3)
	back.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.border_color = Rustic.INK
	fill.set_border_width_all(3)
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
