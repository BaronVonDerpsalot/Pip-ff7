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
	t.set_color("top", "UIWindow", Color(0.22, 0.32, 0.72, 0.94))
	t.set_color("bottom", "UIWindow", Color(0.03, 0.06, 0.25, 0.94))
	t.set_color("edge", "UIWindow", Color(0.92, 0.93, 0.98))
	t.set_color("edge_shade", "UIWindow", Color(0.42, 0.45, 0.58))
	t.set_constant("radius", "UIWindow", 12)
	t.set_constant("edge", "UIWindow", 4)
	t.set_constant("padding", "UIWindow", 26)
	t.set_color("text", "UIPalette", Color(0.97, 0.97, 1.0))
	t.set_color("name", "UIPalette", Color(0.98, 0.84, 0.45))
	t.set_color("dim", "UIPalette", Color(0.58, 0.6, 0.7))
	t.set_color("gold", "UIPalette", Color(0.98, 0.84, 0.45))
	t.set_color("label", "UIPalette", Color(0.55, 0.78, 1.0))
	t.set_color("hp", "UIPalette", Color(0.45, 0.9, 0.55))
	t.set_color("wind", "UIPalette", Color(0.75, 0.9, 0.35))
	t.set_color("font_color", "Label", Color(0.97, 0.97, 1.0))
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.75))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 3)
	DirAccess.make_dir_recursive_absolute("res://assets/ui")
	var err := ResourceSaver.save(t, "res://assets/ui/ui_theme.tres")
	print("saved ui_theme.tres: ", error_string(err))
	quit()
