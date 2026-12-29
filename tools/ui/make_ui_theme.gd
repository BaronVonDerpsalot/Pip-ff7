extends SceneTree
## Writes res://assets/ui/ui_theme.tres, the UI theme (UIStyle), with its first values. Run once by hand:
##   godot --headless --path . -s res://tools/ui/make_ui_theme.gd
## After that, edit the .tres in the editor (this would overwrite those edits).

const FONT := "res://assets/fonts/alegreya/Alegreya.ttf"  # a stand-in: the font is BRIEF open decision 1


func _init() -> void:
	var t := Theme.new()
	var base := load(FONT) as FontFile
	var font := FontVariation.new()
	font.base_font = base
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	t.default_font = font
	t.default_font_size = 40
	t.set_color("top", "UIWindow", Color(0.19, 0.34, 0.63, 0.9))
	t.set_color("bottom", "UIWindow", Color(0.043, 0.067, 0.22, 0.95))
	t.set_color("wood", "UIWindow", Color(0.62, 0.41, 0.23))
	t.set_constant("padding", "UIWindow", 26)
	t.set_color("text", "UIPalette", Color(0.965, 0.953, 0.902))
	t.set_color("name", "UIPalette", Color(1.0, 0.831, 0.537))
	t.set_color("dim", "UIPalette", Color(0.663, 0.706, 0.839))
	t.set_color("gold", "UIPalette", Color(1.0, 0.831, 0.537))
	t.set_color("label", "UIPalette", Color(0.624, 0.816, 0.949))
	t.set_color("hp", "UIPalette", Color(0.45, 0.9, 0.55))
	t.set_color("wind", "UIPalette", Color(0.73, 0.88, 0.4))
	t.set_color("font_color", "Label", Color(0.965, 0.953, 0.902))
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.75))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 3)
	DirAccess.make_dir_recursive_absolute("res://assets/ui")
	var err := ResourceSaver.save(t, "res://assets/ui/ui_theme.tres")
	print("saved ui_theme.tres: ", error_string(err))
	quit()
