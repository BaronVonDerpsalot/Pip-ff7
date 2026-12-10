class_name UIStyle
extends RefCounted
## The look of every window, menu and dialogue box, read from one Theme: res://assets/ui/ui_theme.tres.
## To try another font, open that file in the editor and set Default Font (or call `set_font` while the game
## runs, as the font shortlist does); everything that uses the theme changes at once. The font is still an open
## decision (BRIEF, open decision 1), so the theme's font is a stand-in.
## The window's colours live in the same theme, under the type UIWindow: colours top, bottom, edge and
## edge_shade, constants radius, edge and padding.

const THEME_PATH := "res://assets/ui/ui_theme.tres"

static var _theme: Theme


## The shared UI theme (loaded once).
static func theme() -> Theme:
	if _theme == null:
		_theme = load(THEME_PATH) as Theme
		if _theme == null:
			push_error("Can't load the UI theme %s" % THEME_PATH)
			_theme = Theme.new()
	return _theme


## Swaps the font of every window at once (null puts Godot's default back).
static func set_font(font: Font) -> void:
	theme().default_font = font


static func window_padding() -> float:
	return float(_constant("padding", 26))


## Gives a window's shader its colours and shape from the theme.
static func apply_window_colours(mat: ShaderMaterial) -> void:
	var t := theme()
	for key: String in ["top", "bottom", "edge", "edge_shade"]:
		if t.has_color(key, "UIWindow"):
			mat.set_shader_parameter(key if key == "edge_shade" else key + "_colour", t.get_color(key, "UIWindow"))
	mat.set_shader_parameter("radius", float(_constant("radius", 12)))
	mat.set_shader_parameter("edge", float(_constant("edge", 4)))


## A colour from the theme's UIPalette type (name, text, dim, gold, hp, wind), with a fallback.
static func colour(key: String, fallback := Color.WHITE) -> Color:
	var t := theme()
	return t.get_color(key, "UIPalette") if t.has_color(key, "UIPalette") else fallback


## A label in the theme's font, at `size` (0 = the theme's default size) and colour.
static func label(text: String, size := 0, colour_key := "text") -> Label:
	var l := Label.new()
	l.text = text
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour(colour_key))
	return l


static func _constant(key: String, fallback: int) -> int:
	var t := theme()
	return t.get_constant(key, "UIWindow") if t.has_constant(key, "UIWindow") else fallback
