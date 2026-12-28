class_name UIStyle
extends RefCounted
## The look of every window, menu and dialogue box, read from one Theme: res://assets/ui/ui_theme.tres.
## Fonts (DECISIONS, 2026-12-11): Alegreya for dialogue and narration, which is the theme's Default Font, and
## Fredoka for menus, buttons and minigame scores, through `menu_theme()` and `menu_font()`. To try another
## font, open the theme in the editor and set Default Font (or call `set_font` while the game runs, as the
## font shortlist does); everything that uses the theme changes at once.
## The window's colours live in the same theme, under the type UIWindow: colours top, bottom, edge and
## edge_shade, constants radius, edge and padding.

const THEME_PATH := "res://assets/ui/ui_theme.tres"

const MENU_FONT_PATH := "res://assets/fonts/fredoka/Fredoka.ttf"

## Lettering on signs in the world from The Divide on (the user, 28 Dec 2026: hand drawn and fancy; the first part keeps its own): `place` carved names of places and roads,
## `shop` a painter's board or banner, `notice` a neat pen, `scrawl` whoever had a brush. Each with how much heavier than the font's own weight.
const SIGN_FONTS := {
	"place": ["res://assets/fonts/uncialantiqua/UncialAntiqua-Regular.ttf", 0.0],
	"shop": ["res://assets/fonts/macondo/Macondo-Regular.ttf", 0.9],
	"notice": ["res://assets/fonts/fondamento/Fondamento-Regular.ttf", 0.5],
	"scrawl": ["res://assets/fonts/patrickhand/PatrickHand-Regular.ttf", 0.5],
}

static var _sign_fonts := {}
static var _theme: Theme
static var _menu_theme: Theme
static var _menu_font: Font


## The shared UI theme (loaded once).
static func theme() -> Theme:
	if _theme == null:
		_theme = load(THEME_PATH) as Theme
		if _theme == null:
			push_error("Can't load the UI theme %s" % THEME_PATH)
			_theme = Theme.new()
	return _theme


## Fredoka (medium weight) for menus, buttons and minigame scores.
static func menu_font() -> Font:
	if _menu_font == null:
		var v := FontVariation.new()
		v.base_font = load(MENU_FONT_PATH) as Font
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
		_menu_font = v
	return _menu_font


## The lettering of a sign: one of SIGN_FONTS.
static func sign_font(kind := "notice") -> Font:
	if not _sign_fonts.has(kind):
		var v := FontVariation.new()
		v.base_font = load(SIGN_FONTS[kind][0]) as Font
		v.variation_embolden = SIGN_FONTS[kind][1]
		_sign_fonts[kind] = v
	return _sign_fonts[kind]


## Letters a sign that has its words and sizes already. Words that would come out wider than in the menus' font, which the boards were cut
## for, are made that much smaller.
static func paint_sign(l: Label3D, kind := "notice") -> Label3D:
	l.font = sign_font(kind)
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var wide := l.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
		var room := menu_font().get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * 1.06
		l.pixel_size *= minf(1.0, room / maxf(wide, 1.0))
	return l


## The UI theme with Fredoka as its font: for the pause menu and other windows that aren't dialogue.
static func menu_theme() -> Theme:
	if _menu_theme == null:
		_menu_theme = theme().duplicate() as Theme
		_menu_theme.default_font = menu_font()
	return _menu_theme


## Gives a plain Label (minigame score, title or settings text) the menu font.
static func menu_font_on(l: Label) -> Label:
	l.add_theme_font_override("font", menu_font())
	return l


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
