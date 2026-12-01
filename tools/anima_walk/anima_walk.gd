extends Node
## Style bake-off: walk the Anima test screens one after another (not part of the game).
## Run tools/anima_walk/anima_walk.tscn. Tab: next screen, Shift+Tab: back. F shows the walk area.

const SCREENS := [
	"anima2_marsh_a", "anima2_marsh_b", "anima2_boardwalk_a", "anima2_boardwalk_b", "anima2_stream_a", "anima2_stream_b",
	"anima_marsh_a", "anima_marsh_b", "anima_boardwalk_a", "anima_boardwalk_b", "anima_stream_a", "anima_stream_b",
]

var _index := 0
var _screen: Node
var _label: Label


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	add_child(layer)
	_show()


## Swaps in a fresh copy of the screen, so Pip's light, shadow and the occluder all set up from scratch.
func _show() -> void:
	if _screen != null:
		_screen.free()
	_index = posmod(_index, SCREENS.size())
	var screen_name: String = SCREENS[_index]
	_screen = (load("res://scenes/screens/%s.tscn" % screen_name) as PackedScene).instantiate()
	add_child(_screen)
	move_child(_screen, 0)
	_label.text = "%d/%d  %s   (Tab: next, Shift+Tab: back, F: walk area)" % [_index + 1, SCREENS.size(), screen_name]
	print("Anima walk: ", screen_name)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_focus_prev"):
		_index -= 1
		_show.call_deferred()
	elif event.is_action_pressed("ui_focus_next"):
		_index += 1
		_show.call_deferred()
