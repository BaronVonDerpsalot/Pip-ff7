extends Node
## Save toad test: resumes the saved run when this screen is the one saved. In _enter_tree it puts back the
## villagers already woken (before they read it in their _ready), then in _ready puts Pip where he was saved.
## A label in the corner says what was loaded. A real game would do this from the title screen's Continue.

var _data := {}


func _enter_tree() -> void:
	_data = SaveGame.restore_world()


func _ready() -> void:
	var screen := get_parent() as Screen
	var hud := CanvasLayer.new()
	add_child(hud)
	var label := Label.new()
	label.position = Vector2(16, 12)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	hud.add_child(label)
	if _data.is_empty() or screen == null or _data.get("screen", "") != screen.scene_file_path:
		label.text = "No save yet: talk to the toad (E / A)"
		return
	(screen.get_node("World/Pip") as Pip).arrive_at(_data["pip"], _data.get("heading", Vector2.DOWN))
	label.text = "Resumed save %d from %s" % [_data.get("saves", 1), _data.get("saved_at", "?")]
