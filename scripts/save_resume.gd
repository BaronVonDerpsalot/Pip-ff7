extends Node
## Save toad test: a corner note saying how to try the saves, and what the run holds now (time played, screens
## visited, villagers woken). Loading is the title screen's (Continue, Load); Screen puts Pip back where he was.

var _label: Label


func _ready() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(_label)


func _process(_delta: float) -> void:
	var run := GameState.to_dict()
	_label.text = "Save toad test: talk to the toad (E / A) to save. Load from the title screen.\n" + \
			"Played %s · %d screen(s) visited · %d villager(s) woken" % [
			SaveGame.format_time(run["play_seconds"]), run["visited"].size(), run["woken"].size()]
