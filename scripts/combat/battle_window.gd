class_name BattleWindow
extends Control
## One of the battle's menu windows, the same glass and wood as UIWindow (LanternPane). Children are laid
## on top as usual.

var _pane: LanternPane


func _init() -> void:
	_pane = LanternPane.behind(self)


## A dark wooden board instead of a window, for a line that tells you something.
func as_board() -> BattleWindow:
	_pane.free()
	add_child(LanternBits.board(size), false, Node.INTERNAL_MODE_FRONT)
	return self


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
	label.add_theme_font_override("font", UIStyle.menu_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UIStyle.colour("text"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0.05, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
