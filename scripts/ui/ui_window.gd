class_name UIWindow
extends PanelContainer
## One of the game's windows (menus, the dialogue box): an FF7-style blue box with a bevelled edge, drawn by
## ui_window.gdshader. Its colours, corner and margins come from the UI theme (UIStyle), so a new look is
## one edit there. Put content in it as children, as in any PanelContainer.

const SHADER := preload("res://scripts/ui/ui_window.gdshader")

var _mat: ShaderMaterial


func _init() -> void:
	theme = UIStyle.theme()
	var empty := StyleBoxEmpty.new()
	var pad := UIStyle.window_padding()
	empty.content_margin_left = pad
	empty.content_margin_right = pad
	empty.content_margin_top = pad * 0.75
	empty.content_margin_bottom = pad * 0.75
	add_theme_stylebox_override("panel", empty)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	UIStyle.apply_window_colours(_mat)
	material = _mat
	resized.connect(queue_redraw)


func _draw() -> void:
	_mat.set_shader_parameter("rect_size", size)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
