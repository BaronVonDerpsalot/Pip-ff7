class_name UIWindow
extends PanelContainer
## One of the game's windows (menus, the dialogue box): FF7's blue box as glass in a wooden frame, drawn by
## LanternPane. Its colours and margins come from the UI theme (UIStyle). Put content in it as children, as in any PanelContainer.

var _pane: LanternPane


func _init() -> void:
	theme = UIStyle.theme()
	var empty := StyleBoxEmpty.new()
	var pad := UIStyle.window_padding()
	empty.content_margin_left = pad
	empty.content_margin_right = pad
	empty.content_margin_top = pad * UIStyle.PAD_TALL
	empty.content_margin_bottom = pad * UIStyle.PAD_TALL
	add_theme_stylebox_override("panel", empty)
	_pane = LanternPane.behind(self)


## On ropes from the top of the screen (LanternPane.hang).
func hang() -> void:
	_pane.hang()
